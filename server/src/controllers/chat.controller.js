import { z } from 'zod';
import mongoose from 'mongoose';
import {
  Conversation,
  canonicalPair,
  conversationJSON,
  unreadFieldFor,
} from '../models/Conversation.js';
import { Message, messageJSON } from '../models/Message.js';
import { User, isBlockedBetween } from '../models/User.js';
import { emitMessagesRead, emitNewMessage, emitToUser } from '../socket.js';
import { hydrateConversations } from '../services/hydrate.service.js';
import { afterCursor, pageQuerySchema, toPage } from '../utils/pagination.js';
import { ApiError } from '../utils/ApiError.js';
import { asyncHandler } from '../utils/asyncHandler.js';

const PREVIEW_LENGTH = 140;

export const openConversationSchema = z.object({
  otherUserId: z.string().trim().min(1),
  tripId: z.string().trim().nullable().optional(),
});

export const sendMessageSchema = z.object({
  content: z.string().trim().min(1, 'Le message ne peut pas etre vide').max(4000),
  type: z.enum(['text', 'image']).default('text'),
});

export const listMessagesSchema = z.object({
  limit: z.coerce.number().int().min(1).max(200).default(50),
  before: z.coerce.date().optional(),
});

export const listConversationsSchema = z.object({
  ...pageQuerySchema,
  limit: z.coerce.number().int().min(1).max(100).default(50),
});

async function findConversationForUser(conversationId, userId) {
  if (!mongoose.isValidObjectId(conversationId)) {
    throw ApiError.notFound('Conversation introuvable');
  }

  const conversation = await Conversation.findById(conversationId).lean();
  if (!conversation) throw ApiError.notFound('Conversation introuvable');

  const participants = [
    conversation.participant1Id.toString(),
    conversation.participant2Id.toString(),
  ];
  if (!participants.includes(userId.toString())) throw ApiError.forbidden();

  return conversation;
}

function otherParticipant(conversation, userId) {
  return conversation.participant1Id.toString() === userId.toString()
    ? conversation.participant2Id
    : conversation.participant1Id;
}

/// Ouvre la conversation avec un autre membre, ou la cree si elle n'existe pas.
export const openConversation = asyncHandler(async (req, res) => {
  const { otherUserId, tripId } = req.body;

  if (!mongoose.isValidObjectId(otherUserId)) throw ApiError.notFound('Utilisateur introuvable');
  if (otherUserId === req.user._id.toString()) {
    throw ApiError.badRequest('Impossible de demarrer une conversation avec soi-meme');
  }

  const other = await User.exists({ _id: otherUserId });
  if (!other) throw ApiError.notFound('Utilisateur introuvable');

  if (await isBlockedBetween(req.user._id, otherUserId)) {
    throw ApiError.forbidden('Vous ne pouvez pas echanger avec ce membre');
  }

  const [p1, p2] = canonicalPair(req.user._id, otherUserId);
  const normalizedTripId = tripId && mongoose.isValidObjectId(tripId) ? tripId : null;

  // findOneAndUpdate + upsert evite la course entre deux ouvertures
  // simultanees de la meme conversation.
  const conversation = await Conversation.findOneAndUpdate(
    { participant1Id: p1, participant2Id: p2, tripId: normalizedTripId },
    { $setOnInsert: { participant1Id: p1, participant2Id: p2, tripId: normalizedTripId } },
    { new: true, upsert: true, setDefaultsOnInsert: true },
  ).lean();

  await hydrateConversations([conversation]);
  res.json({ conversation: conversationJSON(conversation, req.user._id) });
});

export const getMyConversations = asyncHandler(async (req, res) => {
  const { limit, cursor } = req.validatedQuery;
  const me = req.user._id;

  const docs = await Conversation.find({
    $and: [
      { $or: [{ participant1Id: me }, { participant2Id: me }] },
      afterCursor('activityAt', cursor),
    ],
  })
    .sort({ activityAt: -1, _id: -1 })
    .limit(limit + 1)
    .lean();

  const { items, nextCursor } = toPage(docs, limit, 'activityAt');
  await hydrateConversations(items);

  res.json({ conversations: items.map((c) => conversationJSON(c, me)), nextCursor });
});

/// Total des messages non lus, pour le badge de l'onglet Messages.
export const getUnreadCount = asyncHandler(async (req, res) => {
  const me = req.user._id;
  const [result] = await Conversation.aggregate([
    { $match: { $or: [{ participant1Id: me }, { participant2Id: me }] } },
    {
      $group: {
        _id: null,
        total: {
          $sum: { $cond: [{ $eq: ['$participant1Id', me] }, '$unreadCount1', '$unreadCount2'] },
        },
      },
    },
  ]);
  res.json({ count: result?.total ?? 0 });
});

export const getMessages = asyncHandler(async (req, res) => {
  const conversation = await findConversationForUser(req.params.id, req.user._id);
  const { limit, before } = req.validatedQuery;

  const filter = { conversationId: conversation._id };
  if (before) filter.createdAt = { $lt: before };

  // On prend les N+1 messages les plus recents (le surplus signale une page
  // plus ancienne) puis on remet l'ordre chronologique attendu par l'affichage.
  const docs = await Message.find(filter)
    .sort({ createdAt: -1 })
    .limit(limit + 1)
    .lean();
  const hasMore = docs.length > limit;
  const messages = (hasMore ? docs.slice(0, limit) : docs).reverse();

  res.json({ messages: messages.map(messageJSON), hasMore });
});

export const sendMessage = asyncHandler(async (req, res) => {
  const conversation = await findConversationForUser(req.params.id, req.user._id);
  const { content, type } = req.body;
  const recipientId = otherParticipant(conversation, req.user._id);

  if (await isBlockedBetween(req.user._id, recipientId)) {
    throw ApiError.forbidden('Vous ne pouvez plus ecrire a ce membre');
  }

  const message = await Message.create({
    conversationId: conversation._id,
    senderId: req.user._id,
    content,
    type,
  });

  const preview = content.length > PREVIEW_LENGTH
    ? `${content.slice(0, PREVIEW_LENGTH - 1)}…`
    : content;

  // Une seule ecriture atomique : apercu, tri et compteur du destinataire.
  const updated = await Conversation.findOneAndUpdate(
    { _id: conversation._id },
    {
      $set: {
        lastMessage: preview,
        lastMessageAt: message.createdAt,
        lastSenderId: req.user._id,
        activityAt: message.createdAt,
      },
      $inc: { [unreadFieldFor(conversation, recipientId)]: 1 },
    },
    { new: true },
  ).lean();

  const json = messageJSON(message);
  emitNewMessage(conversation._id.toString(), json);

  // Met a jour la liste des conversations et le badge sur tous les appareils
  // des deux participants, meme s'ils n'ont pas la conversation ouverte.
  for (const participantId of [req.user._id, recipientId]) {
    emitToUser(participantId, 'conversation:updated', {
      conversationId: conversation._id.toString(),
      lastMessage: preview,
      lastMessageAt: json.createdAt,
      lastSenderId: json.senderId,
      unreadCount: updated[unreadFieldFor(updated, participantId)] ?? 0,
    });
  }

  res.status(201).json({ message: json });
});

/// Marque comme lus les messages recus dans la conversation.
export const markAsRead = asyncHandler(async (req, res) => {
  const conversation = await findConversationForUser(req.params.id, req.user._id);
  const field = unreadFieldFor(conversation, req.user._id);

  const { modifiedCount } = await Message.updateMany(
    { conversationId: conversation._id, isRead: false, senderId: { $ne: req.user._id } },
    { $set: { isRead: true, readAt: new Date() } },
  );
  if (conversation[field] !== 0) {
    await Conversation.updateOne({ _id: conversation._id }, { $set: { [field]: 0 } });
  }

  if (modifiedCount > 0) {
    // Accuse de lecture pour l'expediteur (coches « lu »).
    emitMessagesRead(conversation._id.toString(), req.user._id.toString());
    emitToUser(req.user._id, 'conversation:updated', {
      conversationId: conversation._id.toString(),
      unreadCount: 0,
    });
  }

  res.status(204).send();
});
