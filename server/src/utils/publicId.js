import { User } from '../models/User.js';

function slugify(value) {
  return value
    .normalize('NFD')
    .replace(/[\u0300-\u036f]/g, '')
    .toLowerCase()
    .replace(/[^a-z0-9]+/g, '.')
    .replace(/\.+/g, '.')
    .replace(/^\.|\.$/g, '');
}

/// Construit un identifiant public unique a partir du nom, en ajoutant un
/// suffixe numerique tant que la valeur est deja prise.
export async function generatePublicId(fullName) {
  const base = slugify(fullName) || 'membre';
  let candidate = base;
  let suffix = 0;

  // eslint-disable-next-line no-await-in-loop
  while (await User.exists({ publicId: candidate })) {
    suffix += 1;
    candidate = `${base}.${suffix}`;
  }
  return candidate;
}

export { slugify };
