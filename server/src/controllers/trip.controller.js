import { z } from 'zod';
import mongoose from 'mongoose';
import { Trip, placeKey, tripJSON } from '../models/Trip.js';
import { PackageRequest } from '../models/PackageRequest.js';
import { notify } from '../services/notification.service.js';
import { afterCursor, pageQuerySchema, toPage } from '../utils/pagination.js';
import { ApiError } from '../utils/ApiError.js';
import { asyncHandler } from '../utils/asyncHandler.js';

const TRIP_STATUSES = ['active', 'full', 'completed', 'cancelled', 'expired'];

const tripBase = {
  departureCountry: z.string().trim().min(1, 'Pays de depart requis').max(80),
  departureCity: z.string().trim().min(1, 'Ville de depart requise').max(80),
  arrivalCountry: z.string().trim().min(1, "Pays d'arrivee requis").max(80),
  arrivalCity: z.string().trim().min(1, "Ville d'arrivee requise").max(80),
  departureDate: z.coerce.date(),
  departureTime: z.string().trim().min(1, 'Heure de depart requise').max(10),
  availableWeight: z.coerce.number().positive('Le poids disponible doit etre superieur a 0').max(1000),
  pricePerKg: z.coerce.number().nonnegative('Le prix ne peut pas etre negatif'),
  currency: z.string().trim().min(1).max(10).default('FCFA'),
  description: z.string().trim().max(1000).nullable().optional(),
  requestDeadline: z.coerce.date().nullable().optional(),
  dropZone: z.string().trim().max(200).nullable().optional(),
  acceptedPackageTypes: z.array(z.string().trim().max(40)).max(20).default([]),
};

export const createTripSchema = z.object(tripBase);

export const updateTripSchema = z
  .object({
    ...Object.fromEntries(Object.entries(tripBase).map(([k, v]) => [k, v.optional()])),
    status: z.enum(TRIP_STATUSES).optional(),
  })
  .refine((data) => Object.keys(data).length > 0, { message: 'Aucun champ a mettre a jour' });

export const updateStatusSchema = z.object({ status: z.enum(TRIP_STATUSES) });

export const searchTripsSchema = z.object({
  departureCountry: z.string().trim().max(80).optional(),
  departureCity: z.string().trim().max(80).optional(),
  arrivalCountry: z.string().trim().max(80).optional(),
  arrivalCity: z.string().trim().max(80).optional(),
  date: z.coerce.date().optional(),
  minWeight: z.coerce.number().positive().optional(),
  ...pageQuerySchema,
  limit: z.coerce.number().int().min(1).max(100).default(50),
});

export const listTripsSchema = z.object({
  ...pageQuerySchema,
});

async function findTripOr404(tripId) {
  if (!mongoose.isValidObjectId(tripId)) throw ApiError.notFound('Voyage introuvable');
  const trip = await Trip.findById(tripId);
  if (!trip) throw ApiError.notFound('Voyage introuvable');
  return trip;
}

/// Verifie la propriete du voyage. C'est le remplacement cote serveur des
/// permissions par document d'Appwrite.
function assertOwner(trip, user, action) {
  if (!trip.ownerId.equals(user._id)) {
    throw ApiError.forbidden(`Vous n'etes pas autorise a ${action} ce voyage`);
  }
}

function startOfToday() {
  const now = new Date();
  return new Date(Date.UTC(now.getUTCFullYear(), now.getUTCMonth(), now.getUTCDate()));
}

/// Quand un voyage est annule, les demandes encore ouvertes sont refusees et
/// leurs expediteurs prevenus : sans cela, ils attendraient un colis qui ne
/// partira jamais.
async function closeOpenRequests(trip, userId) {
  const open = await PackageRequest.find({
    tripId: trip._id,
    status: { $in: ['pending', 'accepted'] },
  })
    .select('_id senderId reference')
    .lean();
  if (open.length === 0) return;

  await PackageRequest.updateMany(
    { _id: { $in: open.map((r) => r._id) }, status: { $in: ['pending', 'accepted'] } },
    {
      $set: { status: 'rejected', deliveryCode: null },
      $push: {
        events: { status: 'rejected', by: userId, at: new Date(), note: 'Voyage annule' },
      },
    },
  );

  for (const request of open) {
    notify(request.senderId, {
      type: 'request_rejected',
      title: 'Voyage annule',
      body: `Le voyage ${trip.departureCity} → ${trip.arrivalCity} est annule : `
        + `votre colis ${request.reference ?? ''} ne sera pas transporte.`,
      data: { requestId: request._id.toString() },
    });
  }
}

export const createTrip = asyncHandler(async (req, res) => {
  // Un jour de tolerance : le client envoie une date locale, et un membre a
  // UTC-5 peut encore etre « aujourd'hui » quand le serveur est deja demain.
  const yesterday = new Date(startOfToday().getTime() - 24 * 3600 * 1000);
  if (req.body.departureDate < yesterday) {
    throw ApiError.badRequest('La date de depart est deja passee');
  }
  const trip = await Trip.create({ ...req.body, ownerId: req.user._id });
  res.status(201).json({ trip: trip.toPublicJSON() });
});

export const getTrip = asyncHandler(async (req, res) => {
  if (!mongoose.isValidObjectId(req.params.id)) throw ApiError.notFound('Voyage introuvable');
  const trip = await Trip.findById(req.params.id).lean();
  if (!trip) throw ApiError.notFound('Voyage introuvable');
  res.json({ trip: tripJSON(trip) });
});

export const updateTrip = asyncHandler(async (req, res) => {
  const trip = await findTripOr404(req.params.id);
  assertOwner(trip, req.user, 'modifier');

  const wasCancelled = trip.status === 'cancelled';
  Object.assign(trip, req.body);
  await trip.save();
  if (!wasCancelled && trip.status === 'cancelled') await closeOpenRequests(trip, req.user._id);

  res.json({ trip: trip.toPublicJSON() });
});

export const updateTripStatus = asyncHandler(async (req, res) => {
  const trip = await findTripOr404(req.params.id);
  assertOwner(trip, req.user, 'modifier');

  const wasCancelled = trip.status === 'cancelled';
  trip.status = req.body.status;
  await trip.save();
  if (!wasCancelled && trip.status === 'cancelled') await closeOpenRequests(trip, req.user._id);

  res.json({ trip: trip.toPublicJSON() });
});

/// Un voyage qui transporte deja des colis ne peut pas disparaitre : cela
/// effacerait la trace de colis confies. Il faut l'annuler a la place.
export const deleteTrip = asyncHandler(async (req, res) => {
  const trip = await findTripOr404(req.params.id);
  assertOwner(trip, req.user, 'supprimer');

  const engaged = await PackageRequest.exists({
    tripId: trip._id,
    status: { $in: ['accepted', 'in_transit', 'completed'] },
  });
  if (engaged) {
    throw ApiError.conflict(
      'Ce voyage a des colis acceptes ou livres : annulez-le plutot que de le supprimer',
    );
  }

  await closeOpenRequests(trip, req.user._id);
  await trip.deleteOne();
  res.status(204).send();
});

export const getMyTrips = asyncHandler(async (req, res) => {
  const trips = await Trip.find({ ownerId: req.user._id })
    .sort({ createdAt: -1 })
    .limit(200)
    .lean();
  res.json({ trips: trips.map(tripJSON) });
});

/// Voyages publics d'un autre membre, pour son profil public : on n'expose
/// que les voyages encore ouverts ou terminés, jamais les brouillons annulés.
export const getUserTrips = asyncHandler(async (req, res) => {
  const { userId } = req.params;
  if (!mongoose.isValidObjectId(userId)) throw ApiError.notFound('Profil introuvable');

  const trips = await Trip.find({
    ownerId: userId,
    status: { $in: ['active', 'full', 'completed'] },
  })
    .sort({ departureDate: -1 })
    .limit(50)
    .lean();

  res.json({ trips: trips.map(tripJSON) });
});

async function pageOfTrips(filter, { limit, cursor }) {
  const docs = await Trip.find({ ...filter, ...afterCursor('departureDate', cursor, 1) })
    .sort({ departureDate: 1, _id: 1 })
    .limit(limit + 1)
    .lean();
  const { items, nextCursor } = toPage(docs, limit, 'departureDate');
  return { trips: items.map(tripJSON), nextCursor };
}

/// Prochains departs : les voyages dont la date est passee n'ont plus leur
/// place dans le fil, meme si leur proprietaire ne les a pas clotures.
export const getAvailableTrips = asyncHandler(async (req, res) => {
  const filter = { status: 'active', departureDate: { $gte: startOfToday() } };
  res.json(await pageOfTrips(filter, req.validatedQuery));
});

export const searchTrips = asyncHandler(async (req, res) => {
  const {
    departureCountry, departureCity, arrivalCountry, arrivalCity, date, minWeight,
  } = req.validatedQuery;

  const filter = { status: 'active' };

  // Egalite sur les cles normalisees : insensible a la casse et aux accents,
  // et servie par les index composes du modele.
  if (departureCountry) filter['search.depCountry'] = placeKey(departureCountry);
  if (departureCity) filter['search.depCity'] = placeKey(departureCity);
  if (arrivalCountry) filter['search.arrCountry'] = placeKey(arrivalCountry);
  if (arrivalCity) filter['search.arrCity'] = placeKey(arrivalCity);
  if (minWeight) filter.availableWeight = { $gte: minWeight };

  if (date) {
    const start = new Date(date);
    start.setUTCHours(0, 0, 0, 0);
    const end = new Date(start);
    end.setUTCDate(end.getUTCDate() + 1);
    filter.departureDate = { $gte: start, $lt: end };
  } else {
    filter.departureDate = { $gte: startOfToday() };
  }

  res.json(await pageOfTrips(filter, req.validatedQuery));
});
