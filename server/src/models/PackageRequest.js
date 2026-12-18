import crypto from 'node:crypto';
import mongoose from 'mongoose';
import { userSummary } from './User.js';

export const REQUEST_STATUSES = [
  'pending',
  'accepted',
  'in_transit',
  'rejected',
  'completed',
  'cancelled',
];

/// Statuts ou la demande mobilise encore du poids sur le voyage.
export const OPEN_STATUSES = ['pending', 'accepted', 'in_transit'];
export const CLOSED_STATUSES = ['rejected', 'completed', 'cancelled'];

/// Etape de l'historique : qui a fait quoi, et quand. C'est la trace que les
/// deux parties consultent en cas de desaccord.
const eventSchema = new mongoose.Schema(
  {
    status: { type: String, enum: REQUEST_STATUSES, required: true },
    at: { type: Date, default: Date.now },
    by: { type: mongoose.Schema.Types.ObjectId, ref: 'User', default: null },
    note: { type: String, default: null, maxlength: 300 },
  },
  { _id: false },
);

const packageRequestSchema = new mongoose.Schema(
  {
    /// Reference lisible a communiquer au support ou au destinataire.
    /// `sparse` : les demandes creees avant l'ajout du champ n'en ont pas
    /// encore (la migration de demarrage les complete).
    reference: { type: String, unique: true, sparse: true },

    tripId: { type: mongoose.Schema.Types.ObjectId, ref: 'Trip', required: true },
    tripOwnerId: { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true },
    senderId: { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true },

    weight: { type: Number, required: true, min: 0 },
    description: { type: String, default: null },

    country: { type: String, required: true, trim: true },
    city: { type: String, required: true, trim: true },
    neighborhood: { type: String, default: null, trim: true },

    recipientName: { type: String, default: null, trim: true },
    recipientPhone: { type: String, default: null, trim: true },

    /// Tarif fige au moment de la demande : si le voyageur modifie ensuite son
    /// prix au kilo, le montant convenu pour ce colis ne bouge pas.
    pricePerKg: { type: Number, default: 0, min: 0 },
    currency: { type: String, default: 'FCFA' },
    totalPrice: { type: Number, default: 0, min: 0 },

    status: { type: String, enum: REQUEST_STATUSES, default: 'pending' },
    events: { type: [eventSchema], default: [] },

    /// Code a 6 chiffres remis a l'expediteur a l'acceptation. Le voyageur ne
    /// peut declarer la livraison qu'en le saisissant : il prouve que le colis
    /// a bien ete remis au destinataire. Jamais renvoye au voyageur.
    deliveryCode: { type: String, default: null, select: false },
    deliveryCodeAttempts: { type: Number, default: 0, select: false },
  },
  { timestamps: true },
);

packageRequestSchema.index({ senderId: 1, createdAt: -1, _id: -1 });
packageRequestSchema.index({ tripId: 1, createdAt: -1 });
packageRequestSchema.index({ tripOwnerId: 1, status: 1, createdAt: -1 });

/// Un expediteur ne peut pas spammer le meme voyage avec plusieurs demandes
/// actives ; on ne contraint que les demandes encore ouvertes.
packageRequestSchema.index(
  { tripId: 1, senderId: 1 },
  {
    unique: true,
    name: 'uniq_open_request_per_sender_v2',
    partialFilterExpression: { status: { $in: OPEN_STATUSES } },
  },
);

const REFERENCE_ALPHABET = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';

/// `TA-` suivi de 8 caracteres sans ambiguite visuelle (ni O/0 ni I/1).
export function generateReference() {
  const bytes = crypto.randomBytes(8);
  let out = '';
  for (const byte of bytes) out += REFERENCE_ALPHABET[byte % REFERENCE_ALPHABET.length];
  return `TA-${out}`;
}

export function generateDeliveryCode() {
  return crypto.randomInt(0, 1_000_000).toString().padStart(6, '0');
}

function idOf(value) {
  if (!value) return null;
  return (value._id ?? value).toString();
}

function tripSummary(trip) {
  if (!trip?._id || !trip.departureCity) return null;
  return {
    id: trip._id.toString(),
    departureCity: trip.departureCity,
    departureCountry: trip.departureCountry,
    arrivalCity: trip.arrivalCity,
    arrivalCountry: trip.arrivalCountry,
    departureDate: trip.departureDate?.toISOString() ?? null,
    departureTime: trip.departureTime ?? null,
    status: trip.status,
  };
}

/// Serialise une demande (document ou objet `lean`). Le code de remise n'est
/// inclus que pour l'expediteur, et seulement s'il a ete explicitement charge.
export function requestJSON(request, viewerId) {
  const senderId = idOf(request.senderId);
  const isSender = viewerId && senderId === viewerId.toString();
  const tripOwnerId = idOf(request.tripOwnerId);

  return {
    id: request._id.toString(),
    reference: request.reference ?? null,
    tripId: idOf(request.tripId),
    tripOwnerId,
    senderId,
    weight: request.weight,
    description: request.description ?? null,
    country: request.country,
    city: request.city,
    neighborhood: request.neighborhood ?? null,
    recipientName: request.recipientName ?? null,
    recipientPhone: request.recipientPhone ?? null,
    pricePerKg: request.pricePerKg ?? 0,
    currency: request.currency ?? 'FCFA',
    totalPrice: request.totalPrice ?? 0,
    status: request.status,
    events: (request.events ?? []).map((e) => ({
      status: e.status,
      at: e.at.toISOString(),
      by: idOf(e.by),
      note: e.note ?? null,
    })),
    deliveryCode: isSender ? request.deliveryCode ?? null : null,
    // Resumes attaches par `hydrateRequests` : absents (null) sinon.
    trip: tripSummary(request.trip),
    sender: userSummary(request.sender),
    traveler: userSummary(request.traveler),
    createdAt: request.createdAt.toISOString(),
    updatedAt: request.updatedAt?.toISOString() ?? null,
  };
}

packageRequestSchema.methods.toPublicJSON = function toPublicJSON(viewerId) {
  return requestJSON(this, viewerId);
};

export const PackageRequest = mongoose.model('PackageRequest', packageRequestSchema);
