import { useState } from 'react';
import { Link, useNavigate } from 'react-router';
import { api } from '../api/client';
import { money } from '../data/currencies';
import { photoSrc } from '../data/photos';
import { firstName, kg } from '../lib/format';
import { useAsync, useTitle } from '../lib/hooks';
import { usePeople } from '../lib/people';
import { useSession } from '../lib/session';
import { Icon } from '../ui/icons';
import { Button, CardsSkeleton, Empty, ErrorNote, IconButton, PlaceFields, RequestRow, Stat, TripCard } from '../ui/ui';

function greeting() {
  const h = new Date().getHours();
  return h < 5 || h >= 18 ? 'Bonsoir' : 'Bonjour';
}

export default function HomePage() {
  useTitle('Accueil');
  const { profile, account } = useSession();
  const navigate = useNavigate();
  const dash = useAsync(() => api.dashboard(), []);
  const trips = useAsync(() => api.trips.upcoming(), []);
  const others = (trips.data ?? []).filter((t) => t.ownerId !== account?.id).slice(0, 6);
  const owners = usePeople(others.map((t) => t.ownerId));

  const [from, setFrom] = useState({ country: '', city: '' });
  const [to, setTo] = useState({ country: '', city: '' });

  const search = () => {
    const q = new URLSearchParams();
    if (from.country) q.set('de', from.country);
    if (from.city) q.set('deVille', from.city);
    if (to.country) q.set('vers', to.country);
    if (to.city) q.set('versVille', to.city);
    navigate(`/explorer?${q}`);
  };

  const d = dash.data;
  const earned = d?.traveler.earned.map((m) => money(m.amount, m.currency)).join(' · ') || money(0, 'eur');
  const spent = d?.sender.spent.map((m) => money(m.amount, m.currency)).join(' · ') || money(0, 'eur');
  const inFlight = (d?.sender.counts.in_transit ?? 0) + (d?.sender.counts.accepted ?? 0);

  return (
    <>
      <section className="hello">
        <img src={photoSrc('lagos', 1600)} alt="" />
        <span className="eyebrow" style={{ color: 'rgb(255 255 255 / .7)' }}>
          {greeting()} {profile ? firstName(profile.fullName) : ''}
        </span>
        <h1>Qui part bientôt vers chez vous ?</h1>
        <p>Trouvez un voyageur sur votre route, ou rentabilisez les kilos libres de votre valise.</p>
        <div className="hello-actions">
          <Button to="/publier" variant="primary" icon="plus">
            Publier un voyage
          </Button>
          <Button to="/explorer" variant="secondary" icon="search">
            Tous les départs
          </Button>
        </div>
      </section>

      <form
        className="quick-search"
        onSubmit={(e) => {
          e.preventDefault();
          search();
        }}
      >
        <PlaceFields label="Départ" country={from.country} city={from.city} onChange={(country, city) => setFrom({ country, city })} />
        <span className="swap">
          <IconButton
            icon="swap"
            label="Inverser départ et arrivée"
            onClick={() => {
              setFrom(to);
              setTo(from);
            }}
          />
        </span>
        <PlaceFields label="Arrivée" country={to.country} city={to.city} onChange={(country, city) => setTo({ country, city })} />
        <span />
        <Button type="submit" variant="dark" icon="search">
          Rechercher
        </Button>
      </form>

      {dash.error && (
        <div style={{ marginTop: 24 }}>
          <ErrorNote error={dash.error} onRetry={dash.reload} />
        </div>
      )}

      {d && d.actionRequired.length > 0 && (
        <>
          <div className="section-title">
            <h2>
              {d.actionRequired.length === 1 ? 'Une demande attend votre réponse' : `${d.actionRequired.length} demandes attendent votre réponse`}
            </h2>
          </div>
          <div className="req-list">
            {d.actionRequired.slice(0, 4).map((r) => (
              <RequestRow key={r.id} request={r} side="traveler" to={`/colis/${r.id}`} />
            ))}
          </div>
        </>
      )}

      {d && (
        <>
          <div className="section-title">
            <h2>Votre activité</h2>
            <Link to="/colis">Mes colis</Link>
          </div>
          <div className="stats">
            <Stat label="Colis en cours" value={inFlight} sub="envoyés par vous" />
            <Stat label="Gagné en voyageant" value={earned} sub={`${kg(d.traveler.kgTransported)} transportés`} />
            <Stat label="Dépensé en envois" value={spent} sub={`${d.sender.counts.completed ?? 0} colis livrés`} />
            <Stat label="Voyages à venir" value={d.upcomingTrips.length} sub={d.upcomingTrips[0] ? `prochain : ${d.upcomingTrips[0].arrivalCity}` : 'aucun prévu'} />
          </div>
        </>
      )}

      <div className="section-title">
        <h2>Prochains départs</h2>
        <Link to="/explorer">
          Tout voir <Icon name="arrowRight" size={14} />
        </Link>
      </div>
      {trips.loading && !trips.data ? (
        <CardsSkeleton n={3} />
      ) : trips.error ? (
        <ErrorNote error={trips.error} onRetry={trips.reload} />
      ) : others.length ? (
        <div className="trip-grid">
          {others.map((t) => (
            <TripCard key={t.id} trip={t} owner={owners[t.ownerId]} to={`/voyage/${t.id}`} />
          ))}
        </div>
      ) : (
        <Empty icon="plane" title="Aucun départ pour l'instant" text="Les voyages publiés par les membres s'afficheront ici." />
      )}
    </>
  );
}
