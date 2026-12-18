import { useState, type FormEvent } from 'react';
import { Link, useNavigate, useParams } from 'react-router';
import { api, type Trip, type TripStatus } from '../api/client';
import { money } from '../data/currencies';
import { daysUntil, kg, longDate, relativeDay } from '../lib/format';
import { useAsync, useTitle } from '../lib/hooks';
import { usePeople } from '../lib/people';
import { useSession } from '../lib/session';
import { Icon } from '../ui/icons';
import { ReportDialog } from '../ui/report';
import { useToast } from '../ui/toast';
import { Button, Card, CityVisual, Dialog, Empty, ErrorNote, Input, PersonLine, RequestRow, RouteLine, StatusPill, Textarea, VerifiedBadge } from '../ui/ui';

export default function TripPage() {
  const { id = '' } = useParams();
  const { account } = useSession();
  const trip = useAsync(() => api.trips.get(id), [id]);
  useTitle(trip.data ? `${trip.data.departureCity} → ${trip.data.arrivalCity}` : 'Voyage');

  if (trip.error) return <ErrorNote error={trip.error} onRetry={trip.reload} />;
  if (!trip.data)
    return (
      <div className="center-spinner">
        <span className="spinner" />
      </div>
    );

  const t = trip.data;
  const mine = t.ownerId === account?.id;
  return (
    <>
      <Link to={mine ? '/voyages' : '/explorer'} className="back-link">
        <Icon name="arrowLeft" size={16} /> {mine ? 'Mes voyages' : 'Explorer'}
      </Link>
      <TripHero trip={t} />
      <div className="grid-2" style={{ marginTop: 20 }}>
        <div className="stack">
          <TripFacts trip={t} />
          {mine ? <OwnerRequests trip={t} /> : <Traveler trip={t} />}
        </div>
        <div className="sticky stack">{mine ? <OwnerPanel trip={t} onChange={(x) => trip.setData(x)} /> : <RequestForm trip={t} />}</div>
      </div>
    </>
  );
}

function TripHero({ trip }: { trip: Trip }) {
  const d = daysUntil(trip.departureDate);
  return (
    <section className="trip-hero">
      <CityVisual city={trip.arrivalCity} country={trip.arrivalCountry} />
      <div className="trip-hero-inner">
        <div className="trip-hero-top">
          <span className="glass-pill">
            <Icon name="calendar" size={15} /> {relativeDay(trip.departureDate)}
            {d >= 0 && ` · ${trip.departureTime}`}
          </span>
          <span className="glass-pill num">
            {money(trip.pricePerKg, trip.currency)} / kg
          </span>
        </div>
        <RouteLine from={trip.departureCity} to={trip.arrivalCity} size="lg" light />
      </div>
    </section>
  );
}

function TripFacts({ trip }: { trip: Trip }) {
  return (
    <Card>
      <div className="facts">
        <Fact label="Départ" value={`${longDate(trip.departureDate)}, ${trip.departureTime}`} />
        <Fact label="Trajet" value={`${trip.departureCountry} → ${trip.arrivalCountry}`} />
        <Fact label="Place libre" value={kg(trip.availableWeight)} />
        <Fact label="Prix" value={`${money(trip.pricePerKg, trip.currency)} le kilo`} />
        {trip.requestDeadline && <Fact label="Demandes jusqu’au" value={longDate(trip.requestDeadline)} />}
        {trip.dropZone && <Fact label="Dépôt du colis" value={trip.dropZone} />}
      </div>
      {trip.acceptedPackageTypes.length > 0 && (
        <div style={{ marginTop: 20 }}>
          <span className="fact-label">Accepte</span>
          <div className="tags" style={{ marginTop: 8 }}>
            {trip.acceptedPackageTypes.map((p) => (
              <span key={p} className="tag">
                {p}
              </span>
            ))}
          </div>
        </div>
      )}
      {trip.description && (
        <p style={{ margin: '20px 0 0', whiteSpace: 'pre-wrap' }} className="muted">
          {trip.description}
        </p>
      )}
    </Card>
  );
}

function Fact({ label, value }: { label: string; value: string }) {
  return (
    <div className="fact">
      <span className="fact-label">{label}</span>
      <span className="fact-value">{value}</span>
    </div>
  );
}

function Traveler({ trip }: { trip: Trip }) {
  const navigate = useNavigate();
  const toast = useToast();
  const owner = usePeople([trip.ownerId])[trip.ownerId];
  const [report, setReport] = useState(false);
  const [busy, setBusy] = useState(false);

  const write = async () => {
    setBusy(true);
    try {
      const c = await api.chat.open(trip.ownerId, trip.id);
      navigate(`/messages/${c.id}`);
    } catch (e) {
      toast((e as Error).message, 'danger');
    } finally {
      setBusy(false);
    }
  };

  return (
    <Card title="Le voyageur">
      {owner ? (
        <div className="stack">
          <div className="spread">
            <PersonLine user={owner} to={`/u/${owner.publicId}`} />
            <VerifiedBadge status={owner.verificationStatus} />
          </div>
          <div className="row">
            <Button icon="chat" loading={busy} onClick={write}>
              Écrire à {owner.fullName.split(' ')[0]}
            </Button>
            <Button variant="ghost" icon="flag" onClick={() => setReport(true)}>
              Signaler ce voyage
            </Button>
          </div>
        </div>
      ) : (
        <span className="spinner" />
      )}
      <ReportDialog open={report} onClose={() => setReport(false)} target="trip" id={trip.id} what="ce voyage" />
    </Card>
  );
}

function RequestForm({ trip }: { trip: Trip }) {
  const navigate = useNavigate();
  const toast = useToast();
  const [weight, setWeight] = useState('');
  const [description, setDescription] = useState('');
  const [city, setCity] = useState(trip.arrivalCity);
  const [neighborhood, setNeighborhood] = useState('');
  const [recipientName, setRecipientName] = useState('');
  const [recipientPhone, setRecipientPhone] = useState('');
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<string | null>(null);

  const w = Number(weight.replace(',', '.')) || 0;
  const tooMuch = w > trip.availableWeight;
  const closed = trip.status !== 'active' || daysUntil(trip.departureDate) < 0;

  if (closed)
    return (
      <Card>
        <Empty icon="lock" title="Ce voyage ne prend plus de colis" text="Le voyageur a fermé les demandes ou la date est passée." action={<Button to="/explorer">Voir d’autres départs</Button>} />
      </Card>
    );

  const submit = async (e: FormEvent) => {
    e.preventDefault();
    setBusy(true);
    setError(null);
    try {
      const r = await api.requests.create({
        tripId: trip.id,
        weight: w,
        description: description.trim() || null,
        country: trip.arrivalCountry,
        city: city.trim(),
        neighborhood: neighborhood.trim() || null,
        recipientName: recipientName.trim() || null,
        recipientPhone: recipientPhone.trim() || null,
      });
      toast('Demande envoyée au voyageur', 'success');
      navigate(`/colis/${r.id}`);
    } catch (err) {
      setError((err as Error).message);
    } finally {
      setBusy(false);
    }
  };

  return (
    <Card title="Envoyer un colis">
      <form className="form" onSubmit={submit}>
        <Input
          label="Poids du colis"
          type="number"
          inputMode="decimal"
          min={0.1}
          step={0.1}
          max={trip.availableWeight}
          required
          suffix="kg"
          value={weight}
          onChange={(e) => setWeight(e.target.value)}
          error={tooMuch ? `Il reste ${kg(trip.availableWeight)} sur ce voyage.` : null}
          hint={`Jusqu’à ${kg(trip.availableWeight)}.`}
        />
        <Textarea label="Contenu" placeholder="Deux paires de chaussures, des livres…" required maxLength={500} value={description} onChange={(e) => setDescription(e.target.value)} />
        <div className="form-row">
          <Input label="Ville de remise" required value={city} onChange={(e) => setCity(e.target.value)} hint={trip.arrivalCountry} />
          <Input label="Quartier" optional value={neighborhood} onChange={(e) => setNeighborhood(e.target.value)} />
        </div>
        <div className="form-row">
          <Input label="Destinataire" optional autoComplete="off" value={recipientName} onChange={(e) => setRecipientName(e.target.value)} />
          <Input label="Son téléphone" optional type="tel" autoComplete="off" value={recipientPhone} onChange={(e) => setRecipientPhone(e.target.value)} />
        </div>

        <div className="price-box">
          <div className="price-line">
            <span>
              {w ? kg(w) : '0 kg'} × {money(trip.pricePerKg, trip.currency)}
            </span>
          </div>
          <div className="price-total">
            <span>Total</span>
            <strong className="num">{money(Math.round(w * trip.pricePerKg * 100) / 100, trip.currency)}</strong>
          </div>
        </div>
        <p className="muted small" style={{ margin: 0 }}>
          Le prix est fixé maintenant. Vous payez le voyageur à la remise, rien n’est débité ici.
        </p>
        {error && <ErrorNote error={error} />}
        <Button type="submit" variant="primary" size="lg" block loading={busy} disabled={!w || tooMuch}>
          Envoyer la demande
        </Button>
      </form>
    </Card>
  );
}

// ----------------------------------------------------------------- Côté voyageur

const NEXT: { status: TripStatus; label: string; when: TripStatus[] }[] = [
  { status: 'full', label: 'Marquer complet', when: ['active'] },
  { status: 'active', label: 'Rouvrir aux demandes', when: ['full'] },
  { status: 'completed', label: 'Voyage terminé', when: ['active', 'full'] },
];

function OwnerPanel({ trip, onChange }: { trip: Trip; onChange: (t: Trip) => void }) {
  const toast = useToast();
  const navigate = useNavigate();
  const [confirm, setConfirm] = useState<'cancel' | 'delete' | null>(null);
  const [busy, setBusy] = useState(false);

  const set = async (status: TripStatus) => {
    setBusy(true);
    try {
      onChange(await api.trips.setStatus(trip.id, status));
      toast(status === 'cancelled' ? 'Voyage annulé, les demandes ouvertes sont refusées' : 'Voyage mis à jour', 'success');
      setConfirm(null);
    } catch (e) {
      toast((e as Error).message, 'danger');
    } finally {
      setBusy(false);
    }
  };

  const remove = async () => {
    setBusy(true);
    try {
      await api.trips.remove(trip.id);
      toast('Voyage supprimé', 'success');
      navigate('/voyages');
    } catch (e) {
      toast((e as Error).message, 'danger');
      setConfirm(null);
    } finally {
      setBusy(false);
    }
  };

  const open = trip.status === 'active' || trip.status === 'full';
  return (
    <Card
      title="Votre voyage"
      action={<StatusPill trip={trip.status} />}
    >
      <div className="stack">
        {open && (
          <Button to={`/voyage/${trip.id}/modifier`} icon="edit" block>
            Modifier
          </Button>
        )}
        {NEXT.filter((n) => n.when.includes(trip.status)).map((n) => (
          <Button key={n.status} variant="secondary" block disabled={busy} onClick={() => set(n.status)}>
            {n.label}
          </Button>
        ))}
        {open && (
          <Button variant="ghost" block onClick={() => setConfirm('cancel')}>
            Annuler le voyage
          </Button>
        )}
        <Button variant="danger" icon="trash" block onClick={() => setConfirm('delete')}>
          Supprimer
        </Button>
      </div>
      <Dialog
        open={confirm !== null}
        onClose={() => setConfirm(null)}
        title={confirm === 'delete' ? 'Supprimer ce voyage ?' : 'Annuler ce voyage ?'}
        footer={
          <>
            <Button variant="ghost" onClick={() => setConfirm(null)}>
              Garder
            </Button>
            <Button variant="danger" loading={busy} onClick={() => (confirm === 'delete' ? remove() : set('cancelled'))}>
              {confirm === 'delete' ? 'Supprimer' : 'Annuler le voyage'}
            </Button>
          </>
        }
      >
        <p style={{ margin: 0 }} className="muted">
          {confirm === 'delete'
            ? 'Il disparaît pour de bon. Ce n’est pas possible si un colis a déjà été accepté ou livré.'
            : 'Les demandes en attente ou acceptées seront refusées et les expéditeurs prévenus.'}
        </p>
      </Dialog>
    </Card>
  );
}

function OwnerRequests({ trip }: { trip: Trip }) {
  const toast = useToast();
  const list = useAsync(() => api.requests.forTrip(trip.id), [trip.id]);
  const decide = async (id: string, status: 'accepted' | 'rejected') => {
    try {
      await api.requests.setStatus(id, status);
      toast(status === 'accepted' ? 'Colis accepté' : 'Demande refusée', 'success');
      void list.reload();
    } catch (e) {
      toast((e as Error).message, 'danger');
    }
  };
  const reserved = (list.data ?? []).filter((r) => ['accepted', 'in_transit', 'completed'].includes(r.status)).reduce((n, r) => n + r.weight, 0);
  const total = reserved + trip.availableWeight;

  return (
    <Card title="Colis sur ce voyage" action={<span className="muted small num">{kg(reserved)} réservés sur {kg(total)}</span>}>
      <div className="meter" style={{ marginBottom: 18 }}>
        <span style={{ width: `${total ? (reserved / total) * 100 : 0}%` }} />
      </div>
      {list.error ? (
        <ErrorNote error={list.error} onRetry={list.reload} />
      ) : !list.data ? (
        <span className="spinner" />
      ) : list.data.length === 0 ? (
        <p className="muted" style={{ margin: 0 }}>
          Aucune demande pour l’instant. Les membres vous verront dans Explorer.
        </p>
      ) : (
        <div className="list" style={{ marginBottom: -22 }}>
          {list.data.map((r) => (
            <div key={r.id}>
              <RequestRow request={r} side="traveler" to={`/colis/${r.id}`} />
              {r.status === 'pending' && (
                <div className="row" style={{ padding: '0 18px 14px 74px' }}>
                  <Button size="sm" variant="dark" icon="check" onClick={() => decide(r.id, 'accepted')}>
                    Accepter
                  </Button>
                  <Button size="sm" variant="ghost" onClick={() => decide(r.id, 'rejected')}>
                    Refuser
                  </Button>
                </div>
              )}
            </div>
          ))}
        </div>
      )}
    </Card>
  );
}
