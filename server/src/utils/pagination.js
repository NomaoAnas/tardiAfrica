import mongoose from 'mongoose';
import { z } from 'zod';

/// Pagination par curseur (keyset) plutot que par `skip` : le cout d'une page
/// reste constant quelle que soit sa profondeur, et une insertion pendant le
/// defilement ne fait ni sauter ni dupliquer d'element.
///
/// Le curseur encode la valeur du champ de tri et l'_id du dernier element
/// renvoye ; l'_id departage les documents crees a la meme milliseconde.

export const pageQuerySchema = {
  limit: z.coerce.number().int().min(1).max(100).default(20),
  cursor: z.string().trim().max(200).optional(),
};

export function encodeCursor(value, id) {
  const raw = `${value instanceof Date ? value.getTime() : value}_${id}`;
  return Buffer.from(raw).toString('base64url');
}

export function decodeCursor(cursor) {
  if (!cursor) return null;
  try {
    const [value, id] = Buffer.from(cursor, 'base64url').toString().split('_');
    const time = Number(value);
    if (!Number.isFinite(time) || !mongoose.isValidObjectId(id)) return null;
    return { date: new Date(time), id: new mongoose.Types.ObjectId(id) };
  } catch {
    return null;
  }
}

/// Filtre a fusionner dans la requete pour ne garder que les elements situes
/// apres le curseur, dans l'ordre de tri choisi (-1 = plus recents d'abord).
export function afterCursor(field, cursor, direction = -1) {
  const decoded = decodeCursor(cursor);
  if (!decoded) return {};
  const op = direction === -1 ? '$lt' : '$gt';
  return {
    $or: [
      { [field]: { [op]: decoded.date } },
      { [field]: decoded.date, _id: { [op]: decoded.id } },
    ],
  };
}

/// La requete demande `limit + 1` documents : le surplus indique qu'une page
/// suivante existe sans requete de comptage supplementaire.
export function toPage(docs, limit, field) {
  const hasMore = docs.length > limit;
  const items = hasMore ? docs.slice(0, limit) : docs;
  const last = items[items.length - 1];
  return {
    items,
    nextCursor: hasMore && last ? encodeCursor(last[field], last._id) : null,
  };
}
