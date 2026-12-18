import { useEffect, useState } from 'react';
import { api, type Profile, type UserSummary } from '../api/client';

// Les voyages ne portent que l'id du voyageur : on charge chaque profil une fois et on le garde.
const cache = new Map<string, Promise<UserSummary | null>>();

export const toSummary = (p: Profile): UserSummary => ({
  id: p.userId ?? p.id,
  publicId: p.publicId,
  fullName: p.fullName,
  avatarUrl: p.avatarUrl,
  verificationStatus: p.verificationStatus,
  ratingAvg: p.ratingAvg,
  ratingCount: p.ratingCount,
});

export function person(id: string) {
  let p = cache.get(id);
  if (!p) {
    p = api.profiles.get(id).then(toSummary).catch(() => null);
    cache.set(id, p);
  }
  return p;
}

export const forgetPeople = () => cache.clear();

export function usePeople(ids: string[]) {
  const key = [...new Set(ids)].sort().join(',');
  const [map, setMap] = useState<Record<string, UserSummary | null>>({});
  useEffect(() => {
    let live = true;
    const list = key ? key.split(',') : [];
    void Promise.all(list.map(async (id) => [id, await person(id)] as const)).then((pairs) => {
      if (live) setMap(Object.fromEntries(pairs));
    });
    return () => {
      live = false;
    };
  }, [key]);
  return map;
}
