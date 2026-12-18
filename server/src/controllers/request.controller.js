import crypto from 'node:crypto';
import { z } from 'zod';
import mongoose from 'mongoose';
import {
  PackageRequest,
  REQUEST_STATUSES,
  OPEN_STATUSES,
  generateReference,
  generateDeliveryCode,
  requestJSON,
} from '../models/PackageRequest.js';
import { Trip } from '../models/Trip.js';
import { Review } from '../models/Review.js';
import { hydrateRequests } from '../services/hydrate.service.js';
import { notify, requestNotifications } from '../services/notification.service.js';
import { afterCursor, pageQuerySchema, toPage } from '../utils/pagination.js';
import { ApiError } from '../utils/ApiError.js';
import { asyncHandler } from '../utils/asyncHandler.js';

const MAX_CODE_ATTEMPTS = 5;

export const createRequestSchema = z.object({
  tripId: z.string().trim().min(1),
  weight: z.coerce.number().positive('Le poids doit etre superieur a 0').max(1000),
  description: z.string().trim().max(1000).nullable().optional(),
  country: z.string().trim().min(1, 'Pays requis').max(80),
  city: z.string().trim().min(1, 'Ville requise').max(80),
  neighborhood: z.string().trim().max(120).nullable().optional(),
  recipientName: z.string().trim().max(80).nullable().optional(),
  recipientPhone: z
    .string()
    .trim()
    .max(30)
    .regex(/^[+0-9 ().-]*$/, 'Numero de telephone invalide')
    .nullable()
    .optional(),
});

export const updateStatusSchema = z.object({
  status: z.enum(REQUEST_STATUSES),
  note: z.string().trim().max(300).nullable().optional(),
});

export const deliverSchema = z.object({
  code: z.string().trim().regex(/^\d{6}$/, 'Le code de remise contient 6 chiffres'),
});

export const listRequestsSchema = z.object({
  ...pageQuerySchema,
  limit: z.coerce.number().int().min(1).max(100).default(50),
  status: z.enum(REQUEST_STATUSES).optional(),
});

/// Qui peut faire passer une demande dans un statut, et depuis quels statuts.
/// Remplace les permissions par document d'Appwrite, qui laissaient en
/// pratique n'importe quel utilisateur connecte modifier n'importe quelle
/// demande. `completed` n'y figure pas : la livraison passe obligatoirement
/// par le code de remise (`POST /:id/deliver`).
const TRANSITIONS = {
  accepted: { roles: ['owner'], from: ['pending'] },
  rejected: { roles: ['owner'], from: ['pending', 'accepted'] },
  in_transit: { roles: ['owner'], from: ['accepted'] },
  cancelled: { roles: ['sender'], from: ['pending', 'accepted'] },
};

function roundKg(value) {
  return Math.round(value * 1000) / 1000;
}

async function findRequestOr404(requestId, select) {
  if (!mongoose.isValidObjectId(requestId)) throw ApiError.notFound('Demande introuvable');
  const query = PackageRequest.findById(requestId);
  if (select) query.select(select);
  const request = await query;
  if (!request) throw ApiError.notFound('Demande introuvable');
  return request;
}

function rolesOf(request, user) {
  const roles = [];
  if (request.tripOwnerId.equals(user._id)) roles.push('owner');
  if (request.senderId.equals(user._id)) roles.push('sender');
  return roles;
}

/// Serialise une demande isolee avec ses resumes (voyage, parties).
async function detailJSON(request, viewerId) {
  const plain = request.toObject ? request.toObject() : request;
  await hydrateRequests([plain]);
  return requestJSON(plain, viewerId);
}

// --- Poids du voyage ------------------------------------------------------
//
// Les deux operations sont des mises a jour « pipeline » atomiques : la
// verification du poids restant et sa decrementation se font en une seule
// ecriture. Deux acceptations simultanees ne peuvent donc plus surreserver
// le voyage, ce que permettait l'ancien lire-modifier-sauvegarder.

async function reserveWeight(tripId, weight) {
  return Trip.findOneAndUpdate(
    { _id: tripId, status: 'active', availableWeight: { $gte: weight } },
    [
      { $set: { availableWeight: { $round: [{ $subtract: ['$availableWeight', weight] }, 3] } } },
      {
        $set: {
          status: { $cond: [{ $lte: ['$availableWeight', 0] }, 'full', '$status'] },
        },
      },
    ],
    { new: true },
  );
}

async function releaseWeight(tripId, weight) {
  await Trip.updateOne({ _id: tripId }, [
    {
      $set: {
        availableWeight: { $round: [{ $add: ['$availableWeight', weight] }, 3] },
        status: { $cond: [{ $eq: ['$status', 'full'] }, 'active', '$status'] },
      },
    },
  ]);
}

// --- Handlers -------------------------------------------------------------

export const createRequest = asyncHandler(async (req, res) => {
  const { tripId, ...rest } = req.body;

  if (!mongoose.isValidObjectId(tripId)) throw ApiError.notFound('Voyage introuvable');
  const trip = await Trip.findById(tripId).lean();
  if (!trip) throw ApiError.notFound('Voyage introuvable');

  if (trip.ownerId.equals(req.user._id)) {
    throw ApiError.badRequest('Vous ne pouvez pas envoyer une demande sur votre propre voyage');
  }
  if (trip.status !== 'active') {
    throw ApiError.badRequest("Ce voyage n'accepte plus de demandes");
  }
  if (trip.requestDeadline && trip.requestDeadline.getTime() < Date.now()) {
    throw ApiError.badRequest('La date limite de demande est depassee');
  }
  if (rest.weight > trip.availableWeight) {
    throw ApiError.badRequest(
      `Le poids demande depasse le poids disponible (${trip.availableWeight} kg)`,
    );
  }

  const duplicate = await PackageRequest.exists({
    tripId: trip._id,
    senderId: req.user._id,
    status: { $in: OPEN_STATUSES },
  });
  if (duplicate) throw ApiError.conflict('Vous avez deja une demande en cours sur ce voyage');

  const request = await PackageRequest.create({
    ...rest,
    reference: generateReference(),
    tripId: trip._id,
    tripOwnerId: trip.ownerId,
    senderId: req.user._id,
    pricePerKg: trip.pricePerKg,
    currency: trip.currency,
    totalPrice: Math.round(rest.weight * trip.pricePerKg * 100) / 100,
    events: [{ status: 'pending', by: req.user._id }],
  });

  notify(trip.ownerId, requestNotifications.created(request, req.user.fullName));

  res.status(201).json({ request: await detailJSON(request, req.user._id) });
});

async function listRequests(filter, query, viewerId) {
  const { limit, cursor, status } = query;
  if (status) filter.status = status;

  const docs = await PackageRequest.find({ ...filter, ...afterCursor('createdAt', cursor) })
    .sort({ createdAt: -1, _id: -1 })
    .limit(limit + 1)
    .lean();

  const { items, nextCursor } = toPage(docs, limit, 'createdAt');
  await hydrateRequests(items);
  return { requests: items.map((r) => requestJSON(r, viewerId)), nextCursor };
}

/// Demandes envoyees par le membre (cote expediteur). Le code de remise n'est
/// pas inclus dans les listes : il ne s'affiche que dans le suivi detaille.
export const getMyRequests = asyncHandler(async (req, res) => {
  res.json(await listRequests({ senderId: req.user._id }, req.validatedQuery, req.user._id));
});

/// Toutes les demandes recues sur les voyages du membre (cote voyageur).
export const getReceivedRequests = asyncHandler(async (req, res) => {
  res.json(await listRequests({ tripOwnerId: req.user._id }, req.validatedQuery, req.user._id));
});

/// Les demandes recues sur un voyage : reservees a son proprietaire.
export const getTripRequests = asyncHandler(async (req, res) => {
  const { tripId } = req.params;
  if (!mongoose.isValidObjectId(tripId)) throw ApiError.notFound('Voyage introuvable');

  const trip = await Trip.findById(tripId).select('ownerId').lean();
  if (!trip) throw ApiError.notFound('Voyage introuvable');
  if (!trip.ownerId.equals(req.user._id)) {
    throw ApiError.forbidden('Vous ne pouvez consulter que les demandes de vos propres voyages');
  }

  const requests = await PackageRequest.find({ tripId: trip._id })
    .sort({ createdAt: -1 })
    .limit(200)
    .lean();
  await hydrateRequests(requests);
  res.json({ requests: requests.map((r) => requestJSON(r, req.user._id)) });
});

/// Suivi detaille d'une demande, pour ses deux parties uniquement.
export const getRequest = asyncHandler(async (req, res) => {
  const request = await findRequestOr404(req.params.id, '+deliveryCode');
  const roles = rolesOf(request, req.user);
  if (roles.length === 0) throw ApiError.forbidden();

  const alreadyReviewed =
    request.status === 'completed'
      ? await Review.exists({ requestId: request._id, authorId: req.user._id })
      : true;

  res.json({
    request: await detailJSON(request, req.user._id),
    canReview: !alreadyReviewed,
  });
});

export const updateRequestStatus = asyncHandler(async (req, res) => {
  const { status, note } = req.body;
  const request = await findRequestOr404(req.params.id);

  const roles = rolesOf(request, req.user);
  if (roles.length === 0) throw ApiError.forbidden();

  if (status === 'completed') {
    throw ApiError.badRequest('La livraison se confirme avec le code de remise du destinataire');
  }

  const rule = TRANSITIONS[status];
  if (!rule || !roles.some((role) => rule.roles.includes(role))) {
    throw ApiError.forbidden("Vous n'etes pas autorise a effectuer cette action");
  }
  if (!rule.from.includes(request.status)) {
    throw ApiError.badRequest(
      ['completed', 'cancelled', 'rejected'].includes(request.status)
        ? 'Cette demande est deja cloturee'
        : 'Cette action n\'est pas possible a cette etape',
    );
  }

  // Accepter reserve le poids AVANT de changer le statut : si la reservation
  // echoue, rien n'a ete modifie.
  if (status === 'accepted') {
    const trip = await reserveWeight(request.tripId, request.weight);
    if (!trip) {
      throw ApiError.badRequest('Le poids demande depasse le poids encore disponible');
    }
  }

  const set = { status };
  if (status === 'accepted') {
    set.deliveryCode = generateDeliveryCode();
    set.deliveryCodeAttempts = 0;
  }

  // Le filtre sur le statut courant rend la transition atomique : si l'autre
  // partie a agi entre-temps (annulation pendant l'acceptation), la mise a
  // jour ne s'applique pas.
  const updated = await PackageRequest.findOneAndUpdate(
    { _id: request._id, status: request.status },
    {
      $set: set,
      $push: { events: { status, by: req.user._id, note: note ?? null, at: new Date() } },
    },
    { new: true },
  ).select('+deliveryCode');

  if (!updated) {
    if (status === 'accepted') await releaseWeight(request.tripId, request.weight);
    throw ApiError.conflict('La demande a ete modifiee entre-temps, rechargez-la');
  }

  // Annuler ou refuser une demande deja acceptee restitue le poids reserve.
  if (request.status === 'accepted' && ['cancelled', 'rejected'].includes(status)) {
    await releaseWeight(request.tripId, request.weight);
  }

  const notification = {
    accepted: () => [updated.senderId, requestNotifications.accepted(updated)],
    rejected: () => [updated.senderId, requestNotifications.rejected(updated)],
    in_transit: () => [updated.senderId, requestNotifications.inTransit(updated)],
    cancelled: () => [updated.tripOwnerId, requestNotifications.cancelled(updated)],
  }[status]?.();
  if (notification) notify(...notification);

  res.json({ request: await detailJSON(updated, req.user._id) });
});

/// Le voyageur declare la livraison en saisissant le code que le destinataire
/// lui communique. Le nombre d'essais est borne pour empecher de deviner le
/// code par force brute (10^6 combinaisons, 5 essais).
export const deliverRequest = asyncHandler(async (req, res) => {
  const request = await findRequestOr404(req.params.id, '+deliveryCode +deliveryCodeAttempts');

  if (!request.tripOwnerId.equals(req.user._id)) {
    throw ApiError.forbidden('Seul le voyageur peut confirmer la remise du colis');
  }
  if (!['accepted', 'in_transit'].includes(request.status)) {
    throw ApiError.badRequest('Ce colis ne peut pas etre marque comme livre a cette etape');
  }
  if (!request.deliveryCode) {
    throw ApiError.badRequest("Aucun code de remise n'est associe a cette demande");
  }
  if (request.deliveryCodeAttempts >= MAX_CODE_ATTEMPTS) {
    throw new ApiError(
      429,
      "Trop d'essais. Demandez a l'expediteur de generer un nouveau code.",
    );
  }

  const expected = Buffer.from(request.deliveryCode);
  const given = Buffer.from(req.body.code);
  const matches = expected.length === given.length && crypto.timingSafeEqual(expected, given);

  if (!matches) {
    const after = await PackageRequest.findOneAndUpdate(
      { _id: request._id },
      { $inc: { deliveryCodeAttempts: 1 } },
      { new: true },
    ).select('+deliveryCodeAttempts');
    const left = Math.max(0, MAX_CODE_ATTEMPTS - after.deliveryCodeAttempts);
    throw ApiError.badRequest(
      left > 0
        ? `Code incorrect. ${left} essai${left > 1 ? 's' : ''} restant${left > 1 ? 's' : ''}.`
        : "Code incorrect. Demandez a l'expediteur de generer un nouveau code.",
    );
  }

  const now = new Date();
  const events = [];
  // Un voyageur peut oublier l'etape « pris en charge » : l'historique la
  // reconstitue pour rester lisible.
  if (request.status === 'accepted') {
    events.push({ status: 'in_transit', by: req.user._id, at: now });
  }
  events.push({ status: 'completed', by: req.user._id, at: now, note: 'Code de remise valide' });

  const updated = await PackageRequest.findOneAndUpdate(
    { _id: request._id, status: request.status },
    {
      $set: { status: 'completed', deliveryCode: null, deliveryCodeAttempts: 0 },
      $push: { events: { $each: events } },
    },
    { new: true },
  );
  if (!updated) throw ApiError.conflict('La demande a ete modifiee entre-temps, rechargez-la');

  notify(updated.senderId, requestNotifications.delivered(updated));

  res.json({ request: await detailJSON(updated, req.user._id) });
});

/// L'expediteur regenere le code (code divulgue par erreur, essais epuises).
export const regenerateDeliveryCode = asyncHandler(async (req, res) => {
  const request = await findRequestOr404(req.params.id);
  if (!request.senderId.equals(req.user._id)) throw ApiError.forbidden();
  if (!['accepted', 'in_transit'].includes(request.status)) {
    throw ApiError.badRequest('Le code ne peut plus etre modifie a cette etape');
  }

  const updated = await PackageRequest.findOneAndUpdate(
    { _id: request._id, status: { $in: ['accepted', 'in_transit'] } },
    { $set: { deliveryCode: generateDeliveryCode(), deliveryCodeAttempts: 0 } },
    { new: true },
  ).select('+deliveryCode');
  if (!updated) throw ApiError.conflict('La demande a ete modifiee entre-temps, rechargez-la');

  res.json({ request: await detailJSON(updated, req.user._id) });
});
