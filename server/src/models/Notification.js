import mongoose from 'mongoose';

export const NOTIFICATION_TYPES = [
  'request_new',
  'request_accepted',
  'request_rejected',
  'request_cancelled',
  'request_in_transit',
  'request_delivered',
  'review_received',
  'verification_approved',
  'verification_rejected',
  'security_alert',
];

/// Notification in-app. Le `data` porte les identifiants utiles a la
/// navigation (demande, voyage…) ; le texte est calcule au moment de l'envoi
/// pour rester lisible meme si la ressource change ensuite.
const notificationSchema = new mongoose.Schema(
  {
    userId: { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true },
    type: { type: String, enum: NOTIFICATION_TYPES, required: true },
    title: { type: String, required: true },
    body: { type: String, required: true },
    data: { type: mongoose.Schema.Types.Mixed, default: {} },
    readAt: { type: Date, default: null },
  },
  { timestamps: { createdAt: true, updatedAt: false } },
);

// Liste paginee et comptage des non-lues : les deux requetes les plus
// frequentes, couvertes chacune par un index.
notificationSchema.index({ userId: 1, createdAt: -1, _id: -1 });
notificationSchema.index({ userId: 1, readAt: 1 });
// Purge automatique : une notification de plus de 90 jours n'a plus d'interet
// et ferait grossir la collection sans limite.
notificationSchema.index({ createdAt: 1 }, { expireAfterSeconds: 90 * 24 * 3600 });

export function notificationJSON(n) {
  return {
    id: n._id.toString(),
    type: n.type,
    title: n.title,
    body: n.body,
    data: n.data ?? {},
    isRead: Boolean(n.readAt),
    createdAt: n.createdAt.toISOString(),
  };
}

export const Notification = mongoose.model('Notification', notificationSchema);
