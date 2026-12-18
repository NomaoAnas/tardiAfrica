import mongoose from 'mongoose';
import { userSummary } from './User.js';

/// Les deux participants sont stockes dans un ordre canonique
/// (participant1Id < participant2Id) pour qu'une paire donnee ne puisse
/// produire qu'une seule conversation, peu importe qui l'initie.
const conversationSchema = new mongoose.Schema(
  {
    participant1Id: { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true },
    participant2Id: { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true },
    tripId: { type: mongoose.Schema.Types.ObjectId, ref: 'Trip', default: null },
    lastMessage: { type: String, default: null },
    lastMessageAt: { type: Date, default: null },
    lastSenderId: { type: mongoose.Schema.Types.ObjectId, ref: 'User', default: null },

    /// Cle de tri de la liste : dernier message, ou creation a defaut.
    activityAt: { type: Date, default: Date.now },

    /// Compteurs de messages non lus, par participant. Tenus a jour a
    /// l'envoi (+1) et a la lecture (remise a 0) : la liste et le badge de
    /// l'onglet n'ont plus a compter les messages un par un.
    unreadCount1: { type: Number, default: 0, min: 0 },
    unreadCount2: { type: Number, default: 0, min: 0 },
  },
  { timestamps: true },
);

conversationSchema.index({ participant1Id: 1, participant2Id: 1, tripId: 1 }, { unique: true });
conversationSchema.index({ participant1Id: 1, activityAt: -1, _id: -1 });
conversationSchema.index({ participant2Id: 1, activityAt: -1, _id: -1 });

/// Champ du compteur de non-lus propre a un participant.
export function unreadFieldFor(conversation, userId) {
  return conversation.participant1Id.toString() === userId.toString()
    ? 'unreadCount1'
    : 'unreadCount2';
}

/// Serialise une conversation du point de vue de `viewerId`. Les resumes
/// `participants` sont attaches par `hydrateConversations`.
export function conversationJSON(conversation, viewerId) {
  const unread = viewerId ? conversation[unreadFieldFor(conversation, viewerId)] ?? 0 : 0;
  return {
    id: conversation._id.toString(),
    participant1Id: conversation.participant1Id.toString(),
    participant2Id: conversation.participant2Id.toString(),
    tripId: conversation.tripId ? conversation.tripId.toString() : null,
    lastMessage: conversation.lastMessage ?? null,
    lastMessageAt: conversation.lastMessageAt ? conversation.lastMessageAt.toISOString() : null,
    lastSenderId: conversation.lastSenderId ? conversation.lastSenderId.toString() : null,
    unreadCount: unread,
    participants: (conversation.participants ?? []).map(userSummary),
    createdAt: conversation.createdAt.toISOString(),
  };
}

conversationSchema.methods.toPublicJSON = function toPublicJSON(viewerId) {
  return conversationJSON(this, viewerId);
};

export const Conversation = mongoose.model('Conversation', conversationSchema);

/// Ordonne deux identifiants de facon deterministe.
export function canonicalPair(idA, idB) {
  const a = idA.toString();
  const b = idB.toString();
  return a <= b ? [a, b] : [b, a];
}
