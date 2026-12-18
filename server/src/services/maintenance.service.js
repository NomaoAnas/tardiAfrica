import { Trip, placeKey } from '../models/Trip.js';
import { PackageRequest, generateReference } from '../models/PackageRequest.js';
import { Conversation } from '../models/Conversation.js';
import { logger } from '../utils/logger.js';

const BATCH_SIZE = 500;

/// Applique des operations `bulkWrite` par paquets, pour ne jamais garder
/// toute une collection en memoire.
async function flushInBatches(model, cursor, toOperation) {
  let batch = [];
  let total = 0;
  for await (const doc of cursor) {
    batch.push(toOperation(doc));
    if (batch.length >= BATCH_SIZE) {
      await model.bulkWrite(batch, { ordered: false });
      total += batch.length;
      batch = [];
    }
  }
  if (batch.length > 0) {
    await model.bulkWrite(batch, { ordered: false });
    total += batch.length;
  }
  return total;
}

/// Complete les documents crees avant l'ajout de nouveaux champs. Chaque
/// etape ne touche que les documents incomplets : relancer est sans effet.
export async function runStartupMigrations() {
  const trips = await flushInBatches(
    Trip,
    Trip.find({ 'search.depCity': { $exists: false } })
      .select('departureCountry departureCity arrivalCountry arrivalCity')
      .lean()
      .cursor(),
    (t) => ({
      updateOne: {
        filter: { _id: t._id },
        update: {
          $set: {
            search: {
              depCountry: placeKey(t.departureCountry),
              depCity: placeKey(t.departureCity),
              arrCountry: placeKey(t.arrivalCountry),
              arrCity: placeKey(t.arrivalCity),
            },
          },
        },
      },
    }),
  );

  const requests = await flushInBatches(
    PackageRequest,
    PackageRequest.find({ reference: { $exists: false } })
      .select('status createdAt')
      .lean()
      .cursor(),
    (r) => ({
      updateOne: {
        filter: { _id: r._id },
        update: {
          $set: { reference: generateReference() },
          // Historique minimal reconstitue a partir de ce que l'on sait.
          $push: {
            events: { status: r.status, at: r.createdAt, by: null, note: 'Historique importe' },
          },
        },
      },
    }),
  );

  const conversations = await Conversation.updateMany({ activityAt: { $exists: false } }, [
    { $set: { activityAt: { $ifNull: ['$lastMessageAt', '$createdAt'] } } },
  ]);

  const touched = trips + requests + conversations.modifiedCount;
  if (touched > 0) {
    logger.info(
      `Migrations : ${trips} voyage(s), ${requests} demande(s), `
        + `${conversations.modifiedCount} conversation(s) completes`,
    );
  }
}

/// Passe en « expire » les voyages dont le depart date de plus d'un jour, et
/// refuse les demandes restees sans reponse. Idempotent : plusieurs instances
/// peuvent l'executer en parallele sans dommage.
export async function expirePastTrips() {
  const limit = new Date(Date.now() - 24 * 3600 * 1000);
  const past = await Trip.find({
    status: { $in: ['active', 'full'] },
    departureDate: { $lt: limit },
  })
    .select('_id')
    .limit(5000)
    .lean();
  if (past.length === 0) return 0;

  const ids = past.map((t) => t._id);
  await Trip.updateMany(
    { _id: { $in: ids }, status: { $in: ['active', 'full'] } },
    { $set: { status: 'expired' } },
  );
  await PackageRequest.updateMany(
    { tripId: { $in: ids }, status: 'pending' },
    {
      $set: { status: 'rejected' },
      $push: { events: { status: 'rejected', at: new Date(), by: null, note: 'Voyage expire' } },
    },
  );
  logger.info(`${ids.length} voyage(s) passe(s) en expire`);
  return ids.length;
}

/// Lance la tache de fond toutes les heures. `unref` : elle n'empeche pas le
/// processus de s'arreter.
export function scheduleMaintenance() {
  const run = () =>
    expirePastTrips().catch((e) => logger.error('Expiration des voyages', e?.message ?? e));
  run();
  return setInterval(run, 60 * 60 * 1000).unref();
}
