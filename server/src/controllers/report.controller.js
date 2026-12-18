import { z } from 'zod';
import mongoose from 'mongoose';
import {
  Report,
  REPORT_REASONS,
  REPORT_STATUSES,
  REPORT_TARGETS,
  reportJSON,
} from '../models/Report.js';
import { User } from '../models/User.js';
import { Trip } from '../models/Trip.js';
import { PackageRequest } from '../models/PackageRequest.js';
import { Message } from '../models/Message.js';
import { hydrateAuthors } from '../services/hydrate.service.js';
import { afterCursor, pageQuerySchema, toPage } from '../utils/pagination.js';
import { ApiError } from '../utils/ApiError.js';
import { asyncHandler } from '../utils/asyncHandler.js';

export const createReportSchema = z.object({
  targetType: z.enum(REPORT_TARGETS),
  targetId: z.string().trim().min(1),
  reason: z.enum(REPORT_REASONS),
  details: z.string().trim().max(2000).nullable().optional(),
});

export const listReportsSchema = z.object({
  ...pageQuerySchema,
  status: z.enum(REPORT_STATUSES).default('pending'),
});

export const resolveReportSchema = z.object({
  status: z.enum(['reviewed', 'closed']),
  resolutionNote: z.string().trim().max(500).nullable().optional(),
});

const TARGET_MODELS = {
  user: User,
  trip: Trip,
  request: PackageRequest,
  message: Message,
};

export const createReport = asyncHandler(async (req, res) => {
  const { targetType, targetId, reason, details } = req.body;

  if (!mongoose.isValidObjectId(targetId)) throw ApiError.notFound('Element introuvable');
  if (targetType === 'user' && targetId === req.user._id.toString()) {
    throw ApiError.badRequest('Vous ne pouvez pas vous signaler vous-meme');
  }

  const exists = await TARGET_MODELS[targetType].exists({ _id: targetId });
  if (!exists) throw ApiError.notFound('Element introuvable');

  try {
    const report = await Report.create({
      reporterId: req.user._id,
      targetType,
      targetId,
      reason,
      details: details || null,
    });
    res.status(201).json({ report: reportJSON(report) });
  } catch (error) {
    if (error?.code === 11000) {
      throw ApiError.conflict('Vous avez deja signale cet element, il est en cours d\'examen');
    }
    throw error;
  }
});

// --- Moderation (role admin) ---

export const listReports = asyncHandler(async (req, res) => {
  const { limit, cursor, status } = req.validatedQuery;
  const docs = await Report.find({ status, ...afterCursor('createdAt', cursor) })
    .sort({ createdAt: -1, _id: -1 })
    .limit(limit + 1)
    .lean();
  const { items, nextCursor } = toPage(docs, limit, 'createdAt');
  await hydrateAuthors(items, 'reporterId');
  res.json({ reports: items.map(reportJSON), nextCursor });
});

export const resolveReport = asyncHandler(async (req, res) => {
  if (!mongoose.isValidObjectId(req.params.id)) throw ApiError.notFound('Signalement introuvable');

  const report = await Report.findOneAndUpdate(
    { _id: req.params.id, status: 'pending' },
    {
      $set: {
        status: req.body.status,
        resolutionNote: req.body.resolutionNote ?? null,
        reviewedBy: req.user._id,
        reviewedAt: new Date(),
      },
    },
    { new: true },
  ).lean();
  if (!report) throw ApiError.badRequest('Signalement introuvable ou deja traite');

  res.json({ report: reportJSON(report) });
});
