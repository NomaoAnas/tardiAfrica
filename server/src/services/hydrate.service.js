import { Trip } from '../models/Trip.js';
import { User, USER_SUMMARY_FIELDS } from '../models/User.js';

const TRIP_SUMMARY_FIELDS =
  'departureCity departureCountry arrivalCity arrivalCountry departureDate departureTime status';

const uniqueIds = (values) => [...new Set(values.filter(Boolean).map((v) => v.toString()))];

async function usersById(ids) {
  if (ids.length === 0) return new Map();
  const users = await User.find({ _id: { $in: ids } }).select(USER_SUMMARY_FIELDS).lean();
  return new Map(users.map((u) => [u._id.toString(), u]));
}

/// Attache a chaque demande le resume du voyage et des deux parties.
///
/// Deux requetes groupees (`$in`) quel que soit le nombre de demandes, au lieu
/// d'un appel de profil par carte cote client : une liste de 20 demandes
/// passait de ~41 requetes HTTP a une seule.
export async function hydrateRequests(requests) {
  if (requests.length === 0) return requests;

  const tripIds = uniqueIds(requests.map((r) => r.tripId));
  const userIds = uniqueIds(requests.flatMap((r) => [r.senderId, r.tripOwnerId]));

  const [trips, users] = await Promise.all([
    Trip.find({ _id: { $in: tripIds } }).select(TRIP_SUMMARY_FIELDS).lean(),
    usersById(userIds),
  ]);
  const tripMap = new Map(trips.map((t) => [t._id.toString(), t]));

  for (const request of requests) {
    request.trip = tripMap.get(request.tripId.toString()) ?? null;
    request.sender = users.get(request.senderId.toString()) ?? null;
    request.traveler = users.get(request.tripOwnerId.toString()) ?? null;
  }
  return requests;
}

/// Attache a chaque conversation le resume de ses deux participants.
export async function hydrateConversations(conversations) {
  const users = await usersById(
    uniqueIds(conversations.flatMap((c) => [c.participant1Id, c.participant2Id])),
  );
  for (const conversation of conversations) {
    conversation.participants = [conversation.participant1Id, conversation.participant2Id]
      .map((id) => users.get(id.toString()))
      .filter(Boolean);
  }
  return conversations;
}

/// Attache l'auteur a une liste d'objets portant `authorField`.
export async function hydrateAuthors(items, authorField) {
  const users = await usersById(uniqueIds(items.map((i) => i[authorField])));
  for (const item of items) {
    item.author = users.get(item[authorField].toString()) ?? null;
  }
  return items;
}
