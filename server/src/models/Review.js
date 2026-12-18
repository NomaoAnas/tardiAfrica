import mongoose from 'mongoose';
import { userSummary } from './User.js';

/// Avis laisse apres une livraison. Il est rattache a une demande reelle et
/// terminee : on ne peut noter que quelqu'un avec qui on a fait affaire, et
/// une seule fois par demande.
const reviewSchema = new mongoose.Schema(
  {
    requestId: { type: mongoose.Schema.Types.ObjectId, ref: 'PackageRequest', required: true },
    authorId: { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true },
    targetId: { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true },
    rating: { type: Number, required: true, min: 1, max: 5 },
    comment: { type: String, default: null, trim: true, maxlength: 1000 },
    role: { type: String, enum: ['sender', 'traveler'], required: true },
  },
  { timestamps: true },
);

reviewSchema.index({ requestId: 1, authorId: 1 }, { unique: true });
reviewSchema.index({ targetId: 1, createdAt: -1, _id: -1 });

/// `review.author` est attache par `hydrateAuthors` quand il est connu.
export function reviewJSON(review) {
  return {
    id: review._id.toString(),
    requestId: review.requestId.toString(),
    authorId: review.authorId.toString(),
    targetId: review.targetId.toString(),
    rating: review.rating,
    comment: review.comment ?? null,
    role: review.role,
    author: userSummary(review.author),
    createdAt: review.createdAt.toISOString(),
  };
}

export const Review = mongoose.model('Review', reviewSchema);
