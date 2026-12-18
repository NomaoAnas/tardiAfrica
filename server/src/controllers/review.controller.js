import { z } from 'zod';
import mongoose from 'mongoose';
import { Review, reviewJSON } from '../models/Review.js';
import { PackageRequest } from '../models/PackageRequest.js';
import { User } from '../models/User.js';
import { hydrateAuthors } from '../services/hydrate.service.js';
import { notify } from '../services/notification.service.js';
import { afterCursor, pageQuerySchema, toPage } from '../utils/pagination.js';
import { ApiError } from '../utils/ApiError.js';
import { asyncHandler } from '../utils/asyncHandler.js';

export const createReviewSchema = z.object({
  requestId: z.string().trim().min(1),
  rating: z.coerce.number().int().min(1, 'Note entre 1 et 5').max(5, 'Note entre 1 et 5'),
  comment: z.string().trim().max(1000).nullable().optional(),
});

export const listReviewsSchema = z.object({ ...pageQuerySchema });

/// Recalcule la moyenne a partir des avis plutot que de l'incrementer :
/// la valeur reste juste meme apres une suppression par la moderation.
async function refreshRating(userId) {
  const [stats] = await Review.aggregate([
    { $match: { targetId: new mongoose.Types.ObjectId(userId.toString()) } },
    { $group: { _id: null, avg: { $avg: '$rating' }, count: { $sum: 1 } } },
  ]);
  await User.updateOne(
    { _id: userId },
    {
      $set: {
        ratingAvg: stats ? Math.round(stats.avg * 10) / 10 : 0,
        ratingCount: stats?.count ?? 0,
      },
    },
  );
}

/// Un avis n'est possible que sur une demande livree, par l'une de ses deux
/// parties, a propos de l'autre : pas de faux avis entre inconnus.
export const createReview = asyncHandler(async (req, res) => {
  const { requestId, rating, comment } = req.body;
  if (!mongoose.isValidObjectId(requestId)) throw ApiError.notFound('Demande introuvable');

  const request = await PackageRequest.findById(requestId)
    .select('senderId tripOwnerId status reference')
    .lean();
  if (!request) throw ApiError.notFound('Demande introuvable');

  const me = req.user._id;
  const isSender = request.senderId.equals(me);
  const isTraveler = request.tripOwnerId.equals(me);
  if (!isSender && !isTraveler) throw ApiError.forbidden();
  if (request.status !== 'completed') {
    throw ApiError.badRequest('Vous pourrez laisser un avis une fois le colis livre');
  }

  const targetId = isSender ? request.tripOwnerId : request.senderId;

  let review;
  try {
    review = await Review.create({
      requestId,
      authorId: me,
      targetId,
      rating,
      comment: comment || null,
      role: isSender ? 'sender' : 'traveler',
    });
  } catch (error) {
    if (error?.code === 11000) throw ApiError.conflict('Vous avez deja note cette livraison');
    throw error;
  }

  await refreshRating(targetId);

  notify(targetId, {
    type: 'review_received',
    title: 'Nouvel avis',
    body: `${req.user.fullName} vous a attribue ${rating}/5 (colis ${request.reference ?? ''}).`,
    data: { requestId: requestId.toString(), userId: targetId.toString() },
  });

  const plain = review.toObject();
  plain.author = req.user;
  res.status(201).json({ review: reviewJSON(plain) });
});

export const listUserReviews = asyncHandler(async (req, res) => {
  const { userId } = req.params;
  if (!mongoose.isValidObjectId(userId)) throw ApiError.notFound('Profil introuvable');
  const { limit, cursor } = req.validatedQuery;

  const docs = await Review.find({ targetId: userId, ...afterCursor('createdAt', cursor) })
    .sort({ createdAt: -1, _id: -1 })
    .limit(limit + 1)
    .lean();
  const { items, nextCursor } = toPage(docs, limit, 'createdAt');
  await hydrateAuthors(items, 'authorId');

  res.json({ reviews: items.map(reviewJSON), nextCursor });
});
