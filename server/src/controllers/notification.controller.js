import { z } from 'zod';
import mongoose from 'mongoose';
import { Notification, notificationJSON } from '../models/Notification.js';
import { emitToUser } from '../socket.js';
import { afterCursor, pageQuerySchema, toPage } from '../utils/pagination.js';
import { ApiError } from '../utils/ApiError.js';
import { asyncHandler } from '../utils/asyncHandler.js';

export const listNotificationsSchema = z.object({
  ...pageQuerySchema,
  unreadOnly: z
    .enum(['true', 'false'])
    .transform((v) => v === 'true')
    .optional(),
});

export const listNotifications = asyncHandler(async (req, res) => {
  const { limit, cursor, unreadOnly } = req.validatedQuery;
  const filter = { userId: req.user._id, ...afterCursor('createdAt', cursor) };
  if (unreadOnly) filter.readAt = null;

  const docs = await Notification.find(filter)
    .sort({ createdAt: -1, _id: -1 })
    .limit(limit + 1)
    .lean();
  const { items, nextCursor } = toPage(docs, limit, 'createdAt');

  res.json({ notifications: items.map(notificationJSON), nextCursor });
});

export const getUnreadCount = asyncHandler(async (req, res) => {
  const count = await Notification.countDocuments({ userId: req.user._id, readAt: null });
  res.json({ count });
});

export const markRead = asyncHandler(async (req, res) => {
  if (!mongoose.isValidObjectId(req.params.id)) throw ApiError.notFound('Notification introuvable');
  const { matchedCount } = await Notification.updateOne(
    { _id: req.params.id, userId: req.user._id, readAt: null },
    { $set: { readAt: new Date() } },
  );
  if (matchedCount > 0) emitToUser(req.user._id, 'notification:read', { id: req.params.id });
  res.status(204).send();
});

export const markAllRead = asyncHandler(async (req, res) => {
  await Notification.updateMany(
    { userId: req.user._id, readAt: null },
    { $set: { readAt: new Date() } },
  );
  emitToUser(req.user._id, 'notification:read', { all: true });
  res.status(204).send();
});
