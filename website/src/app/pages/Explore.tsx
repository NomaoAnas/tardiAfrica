import { useState, type FormEvent } from 'react';
import { useSearchParams } from 'react-router';
import { api, type TripSearch } from '../api/client';
import { useAsync, useTitle } from '../lib/hooks';
import { usePeople } from '../lib/people';
import { useSession } from '../lib/session';
import { Button, CardsSkeleton, Empty, ErrorNote, Input, PageHead, PlaceFields, TripCard } from '../ui/ui';

export default function ExplorePage() {
  useTitle('Explorer');
  const { account } = useSession();
  const [params, setParams] = useSearchParams();
  const [from, setFrom] = useState({ country: params.get('de') ?? '', city: params.get('deVille') ?? '' });
  const [to, setTo] = useState({ country: params.get('vers') ?? '', city: params.get('versVille') ?? '' });
  const [date, setDate] = useState(params.get('date') ?? '');
  const [weight, setWeight] = useState(params.get('kg') ?? '');

  const query: TripSearch = {
    departureCountry: params.get('de') || undefined,
    departureCity: params.get('deVille') || undefined,
    arrivalCountry: params.get('vers') || undefined,
    arrivalCity: params.get('versVille') || undefined,
    date: params.get('date') || undefined,
    minWeight: params.get('kg') ? Number(params.get('kg')) : undefined,
  };
  const filtered = Object.values(query).some((v) => v !== undefined);
  const key = params.toString();
  const res = useAsync(() => (filtered ? api.trips.search(query) : api.trips.upcoming()), [key]);
  const trips = (res.data ?? []).filter((t) => t.ownerId !== account?.id);
  const owners = usePeople(trips.map((t) => t.ownerId));

  const submit = (e: FormEvent) => {
    e.preventDefault();
    const q = new URLSearchParams();
    if (from.country) q.set('de', from.country);
    if (from.city.trim()) q.set('deVille', from.city.trim());
    if (to.country) q.set('vers', to.country);
    if (to.city.trim()) q.set('versVille', to.city.trim());
    if (date) q.set('date', date);
    if (weight) q.set('kg', weight);
    setParams(q);
  };

  const clear = () => {
    setFrom({ country: '', city: '' });
    setTo({ country: '', city: '' });
    setDate('');
    setWeight('');
    setParams(new URLSearchParams());
  };

  return (
    <>
      <PageHead title="Explorer" sub="Les voyageurs qui ont de la place dans leur valise." />

      <form className="filters" onSubmit={submit}>
        <PlaceFields label="Départ" country={from.country} city={from.city} onChange={(country, city) => setFrom({ country, city })} />
        <PlaceFields label="Arrivée" country={to.country} city={to.city} onChange={(country, city) => setTo({ country, city })} />
        <Input label="Date de départ" type="date" value={date} onChange={(e) => setDate(e.target.value)} />
        <Input label="Poids minimum" type="number" min={0} step={0.5} inputMode="decimal" suffix="kg" value={weight} onChange={(e) => setWeight(e.target.value)} />
        <Button type="submit" variant="dark" icon="search">
          Rechercher
        </Button>
      </form>

      {res.data && (
        <p className="result-count">
          {trips.length === 0 ? 'Aucun voyage' : trips.length === 1 ? '1 voyage' : `${trips.length} voyages`}
          {filtered ? ' correspondent à votre recherche.' : ' à venir.'}
          {filtered && (
            <>
              {' '}
              <button type="button" className="link" onClick={clear}>
                Effacer les filtres
              </button>
            </>
          )}
        </p>
      )}

      {res.loading && !res.data ? (
        <CardsSkeleton n={6} />
      ) : res.error ? (
        <ErrorNote error={res.error} onRetry={res.reload} />
      ) : trips.length ? (
        <div className="trip-grid">
          {trips.map((t) => (
            <TripCard key={t.id} trip={t} owner={owners[t.ownerId]} to={`/voyage/${t.id}`} />
          ))}
        </div>
      ) : (
        <Empty
          icon="search"
          title="Personne sur ce trajet pour l'instant"
          text="Essayez une autre date ou seulement le pays d'arrivée. Les recherches se font sur le nom exact de la ville."
          action={
            <Button variant="secondary" onClick={clear}>
              Voir tous les départs
            </Button>
          }
        />
      )}
    </>
  );
}
