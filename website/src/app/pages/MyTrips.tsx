import { useState } from 'react';
import { api } from '../api/client';
import { daysUntil } from '../lib/format';
import { useAsync, useTitle } from '../lib/hooks';
import { Button, CardsSkeleton, Empty, ErrorNote, PageHead, Segmented, TripCard } from '../ui/ui';

export default function MyTripsPage() {
  useTitle('Mes voyages');
  const trips = useAsync(() => api.trips.mine(), []);
  const [tab, setTab] = useState<'next' | 'past'>('next');
  const all = trips.data ?? [];
  const isNext = (t: (typeof all)[number]) => ['active', 'full'].includes(t.status) && daysUntil(t.departureDate) >= 0;
  const next = all.filter(isNext).sort((a, b) => a.departureDate.localeCompare(b.departureDate));
  const past = all.filter((t) => !isNext(t)).sort((a, b) => b.departureDate.localeCompare(a.departureDate));
  const shown = tab === 'next' ? next : past;

  return (
    <>
      <PageHead
        title="Mes voyages"
        sub="Les trajets où vous emportez des colis."
        actions={
          <Button to="/publier" variant="primary" icon="plus">
            Publier un voyage
          </Button>
        }
      />
      <div style={{ marginBottom: 20 }}>
        <Segmented
          label="Période"
          value={tab}
          onChange={setTab}
          options={[
            { value: 'next', label: 'À venir', count: next.length },
            { value: 'past', label: 'Passés et fermés' },
          ]}
        />
      </div>
      {trips.loading && !trips.data ? (
        <CardsSkeleton n={3} />
      ) : trips.error ? (
        <ErrorNote error={trips.error} onRetry={trips.reload} />
      ) : shown.length ? (
        <div className="trip-grid">
          {shown.map((t) => (
            <TripCard key={t.id} trip={t} to={`/voyage/${t.id}`} />
          ))}
        </div>
      ) : (
        <Empty
          icon="plane"
          title={tab === 'next' ? 'Aucun voyage prévu' : 'Rien ici pour l’instant'}
          text={tab === 'next' ? 'Vous partez bientôt ? Publiez votre trajet et choisissez les colis que vous prenez.' : 'Vos voyages terminés ou annulés apparaîtront ici.'}
          action={
            tab === 'next' ? (
              <Button to="/publier" variant="primary" icon="plus">
                Publier un voyage
              </Button>
            ) : undefined
          }
        />
      )}
    </>
  );
}
