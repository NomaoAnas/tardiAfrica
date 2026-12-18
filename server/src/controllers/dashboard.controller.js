import { PackageRequest, requestJSON } from '../models/PackageRequest.js';
import { Trip, tripJSON } from '../models/Trip.js';
import { Conversation } from '../models/Conversation.js';
import { Notification } from '../models/Notification.js';
import { hydrateRequests } from '../services/hydrate.service.js';
import { asyncHandler } from '../utils/asyncHandler.js';

const ZERO_COUNTS = { pending: 0, accepted: 0, in_transit: 0, completed: 0, rejected: 0, cancelled: 0 };

function countsByStatus(rows) {
  const counts = { ...ZERO_COUNTS };
  for (const row of rows) counts[row._id] = row.count;
  return counts;
}

/// Vue d'ensemble de l'activite du membre, en une requete HTTP.
///
/// Les compteurs viennent d'une seule agregation `$facet` sur les demandes
/// (au lieu d'une dizaine de `countDocuments`), et les autres lectures
/// partent en parallele.
export const getDashboard = asyncHandler(async (req, res) => {
  const me = req.user._id;

  const [[stats], upcomingTrips, actionable, [unread], unreadNotifications] = await Promise.all([
    PackageRequest.aggregate([
      { $match: { $or: [{ senderId: me }, { tripOwnerId: me }] } },
      {
        $facet: {
          asSender: [
            { $match: { senderId: me } },
            { $group: { _id: '$status', count: { $sum: 1 } } },
          ],
          asTraveler: [
            { $match: { tripOwnerId: me } },
            { $group: { _id: '$status', count: { $sum: 1 } } },
          ],
          spent: [
            { $match: { senderId: me, status: 'completed' } },
            { $group: { _id: '$currency', amount: { $sum: '$totalPrice' } } },
          ],
          earned: [
            { $match: { tripOwnerId: me, status: 'completed' } },
            {
              $group: {
                _id: '$currency',
                amount: { $sum: '$totalPrice' },
                kg: { $sum: '$weight' },
              },
            },
          ],
        },
      },
    ]),
    Trip.find({ ownerId: me, status: { $in: ['active', 'full'] } })
      .sort({ departureDate: 1 })
      .limit(3)
      .lean(),
    // Ce qui attend une action du membre en tant que voyageur.
    PackageRequest.find({ tripOwnerId: me, status: { $in: ['pending', 'accepted', 'in_transit'] } })
      .sort({ createdAt: -1 })
      .limit(5)
      .lean(),
    Conversation.aggregate([
      { $match: { $or: [{ participant1Id: me }, { participant2Id: me }] } },
      {
        $group: {
          _id: null,
          total: {
            $sum: { $cond: [{ $eq: ['$participant1Id', me] }, '$unreadCount1', '$unreadCount2'] },
          },
        },
      },
    ]),
    Notification.countDocuments({ userId: me, readAt: null }),
  ]);

  await hydrateRequests(actionable);

  const money = (rows) => rows.map((r) => ({ currency: r._id ?? 'FCFA', amount: r.amount }));

  res.json({
    sender: {
      counts: countsByStatus(stats?.asSender ?? []),
      spent: money(stats?.spent ?? []),
    },
    traveler: {
      counts: countsByStatus(stats?.asTraveler ?? []),
      earned: money(stats?.earned ?? []),
      kgTransported: (stats?.earned ?? []).reduce((sum, r) => sum + r.kg, 0),
    },
    unreadMessages: unread?.total ?? 0,
    unreadNotifications,
    upcomingTrips: upcomingTrips.map(tripJSON),
    actionRequired: actionable.map((r) => requestJSON(r, me)),
  });
});
