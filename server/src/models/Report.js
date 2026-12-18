import mongoose from 'mongoose';
import { userSummary } from './User.js';

export const REPORT_TARGETS = ['user', 'trip', 'request', 'message'];
export const REPORT_REASONS = [
  'fraud',
  'prohibited_item',
  'harassment',
  'no_show',
  'damaged_package',
  'fake_profile',
  'other',
];
export const REPORT_STATUSES = ['pending', 'reviewed', 'closed'];

/// Signalement adresse a la moderation.
const reportSchema = new mongoose.Schema(
  {
    reporterId: { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true },
    targetType: { type: String, enum: REPORT_TARGETS, required: true },
    targetId: { type: mongoose.Schema.Types.ObjectId, required: true },
    reason: { type: String, enum: REPORT_REASONS, required: true },
    details: { type: String, default: null, trim: true, maxlength: 2000 },
    status: { type: String, enum: REPORT_STATUSES, default: 'pending' },
    resolutionNote: { type: String, default: null },
    reviewedBy: { type: mongoose.Schema.Types.ObjectId, ref: 'User', default: null },
    reviewedAt: { type: Date, default: null },
  },
  { timestamps: true },
);

reportSchema.index({ status: 1, createdAt: -1, _id: -1 });
// Un meme membre ne peut pas empiler des signalements ouverts sur la meme cible.
reportSchema.index(
  { reporterId: 1, targetType: 1, targetId: 1 },
  { unique: true, partialFilterExpression: { status: 'pending' } },
);

/// `report.author` (l'auteur du signalement) est attache par `hydrateAuthors`.
export function reportJSON(report) {
  return {
    id: report._id.toString(),
    reporterId: report.reporterId.toString(),
    reporter: userSummary(report.author),
    targetType: report.targetType,
    targetId: report.targetId.toString(),
    reason: report.reason,
    details: report.details ?? null,
    status: report.status,
    resolutionNote: report.resolutionNote ?? null,
    createdAt: report.createdAt.toISOString(),
    reviewedAt: report.reviewedAt ? report.reviewedAt.toISOString() : null,
  };
}

export const Report = mongoose.model('Report', reportSchema);
