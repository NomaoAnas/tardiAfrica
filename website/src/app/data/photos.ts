// Photos libres de droits (licence Pexels : usage libre, attribution non obligatoire).
// Elles sont copiées sur le site au moment du build (dossier /photos), ce qui évite
// toute dépendance à un service tiers une fois en ligne.

export interface Photo {
  id: number;
  file: string; // /photos/<file>-800.jpg et -1600.jpg
  alt: string;
  credit: string;
  position?: string; // object-position
}

export const PHOTOS = {
  lagos: { id: 36602313, file: 'lagos', alt: 'Les tours de Lagos au coucher du soleil', credit: 'Pexels', position: '50% 40%' },
  packing: { id: 7365303, file: 'valise', alt: 'Une voyageuse range ses affaires dans une valise', credit: 'Pexels', position: '50% 45%' },
  wax: { id: 8655018, file: 'wax', alt: 'Une femme présente des tissus wax colorés', credit: 'Pexels', position: '50% 30%' },
  dakar: { id: 18189731, file: 'dakar', alt: 'Une pirogue sur la plage de Dakar', credit: 'Pexels', position: '50% 60%' },
  marrakech: { id: 35216129, file: 'marrakech', alt: 'Une ruelle ocre de Marrakech', credit: 'Pexels', position: '50% 50%' },
  paris: { id: 30008385, file: 'paris', alt: 'Les toits de Paris et la tour Eiffel dans la brume', credit: 'Pexels', position: '50% 50%' },
  tunis: { id: 38203210, file: 'tunis', alt: 'Une rue blanche et bleue de Sidi Bou Saïd, près de Tunis', credit: 'Pexels', position: '50% 50%' },
} satisfies Record<string, Photo>;

export type PhotoKey = keyof typeof PHOTOS;

export const photoSrc = (key: PhotoKey, w: 800 | 1600 = 800) => `/photos/${PHOTOS[key].file}-${w}.jpg`;
export const photoSrcSet = (key: PhotoKey) => `${photoSrc(key, 800)} 800w, ${photoSrc(key, 1600)} 1600w`;

const norm = (v: string) => v.toLowerCase().normalize('NFD').replace(/[\u0300-\u036f]/g, '');

const CITY_PHOTO: Record<string, PhotoKey> = {
  dakar: 'dakar',
  marrakech: 'marrakech',
  casablanca: 'marrakech',
  paris: 'paris',
  lyon: 'paris',
  tunis: 'tunis',
  lagos: 'lagos',
};

/** Photo de la ville d'arrivée quand on en a une, sinon rien (carte typographique). */
export const cityPhoto = (city: string): PhotoKey | null => CITY_PHOTO[norm(city)] ?? null;

/** Code court façon carte d'embarquement : « Paris » → PAR. */
export function cityCode(city: string) {
  const known: Record<string, string> = {
    paris: 'PAR', dakar: 'DKR', londres: 'LON', accra: 'ACC', tunis: 'TUN', niamey: 'NIM', montreal: 'YUL',
    abidjan: 'ABJ', bamako: 'BKO', lyon: 'LYS', casablanca: 'CAS', marrakech: 'RAK', lagos: 'LOS', bouake: 'BYK',
    bruxelles: 'BRU', douala: 'DLA', yaounde: 'YAO', kinshasa: 'FIH', cotonou: 'COO', lome: 'LFW', conakry: 'CKY',
    ouagadougou: 'OUA', alger: 'ALG', 'new york': 'NYC', marseille: 'MRS', nairobi: 'NBO', kigali: 'KGL',
  };
  const n = norm(city);
  return known[n] ?? n.replace(/[^a-z]/g, '').slice(0, 3).toUpperCase();
}
