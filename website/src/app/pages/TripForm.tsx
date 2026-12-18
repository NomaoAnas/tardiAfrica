import { useEffect, useState, type FormEvent } from 'react';
import { useNavigate, useParams } from 'react-router';
import { api, type Trip, type TripInput } from '../api/client';
import { CURRENCIES } from '../data/currencies';
import { PACKAGE_TYPES } from '../data/packages';
import { useTitle } from '../lib/hooks';
import { useSession } from '../lib/session';
import { toSummary } from '../lib/people';
import { useToast } from '../ui/toast';
import { Button, Card, Chips, ErrorNote, Field, Input, PageHead, PlaceFields, Select, Textarea, TripCard } from '../ui/ui';

const today = () => new Date().toISOString().slice(0, 10);

const blank = (): TripInput => ({
  departureCountry: 'France',
  departureCity: 'Paris',
  arrivalCountry: '',
  arrivalCity: '',
  departureDate: '',
  departureTime: '10:00',
  availableWeight: 10,
  pricePerKg: 10,
  currency: 'eur',
  description: '',
  requestDeadline: '',
  dropZone: '',
  acceptedPackageTypes: ['Documents', 'Vêtements'],
});

export default function TripFormPage() {
  const { id } = useParams();
  const editing = Boolean(id);
  useTitle(editing ? 'Modifier le voyage' : 'Publier un voyage');
  const navigate = useNavigate();
  const toast = useToast();
  const { profile } = useSession();
  const [v, setV] = useState<TripInput>(blank);
  const [loaded, setLoaded] = useState(!editing);
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<string | null>(null);

  useEffect(() => {
    if (!id) return;
    api.trips.get(id).then(
      (t) => {
        setV({
          departureCountry: t.departureCountry,
          departureCity: t.departureCity,
          arrivalCountry: t.arrivalCountry,
          arrivalCity: t.arrivalCity,
          departureDate: t.departureDate.slice(0, 10),
          departureTime: t.departureTime,
          availableWeight: t.availableWeight,
          pricePerKg: t.pricePerKg,
          currency: t.currency,
          description: t.description ?? '',
          requestDeadline: t.requestDeadline?.slice(0, 10) ?? '',
          dropZone: t.dropZone ?? '',
          acceptedPackageTypes: t.acceptedPackageTypes,
        });
        setLoaded(true);
      },
      (e: Error) => setError(e.message),
    );
  }, [id]);

  const set = <K extends keyof TripInput>(k: K, value: TripInput[K]) => setV((x) => ({ ...x, [k]: value }));

  const submit = async (e: FormEvent) => {
    e.preventDefault();
    setError(null);
    if (!v.arrivalCountry || !v.arrivalCity.trim()) return setError('Indiquez la ville d’arrivée.');
    if (v.requestDeadline && v.requestDeadline > v.departureDate) return setError('La date limite des demandes doit précéder le départ.');
    setBusy(true);
    const input: TripInput = {
      ...v,
      departureCity: v.departureCity.trim(),
      arrivalCity: v.arrivalCity.trim(),
      description: v.description?.trim() || null,
      dropZone: v.dropZone?.trim() || null,
      requestDeadline: v.requestDeadline || null,
    };
    try {
      const t = id ? await api.trips.update(id, input) : await api.trips.create(input);
      toast(id ? 'Voyage mis à jour' : 'Voyage publié', 'success');
      navigate(`/voyage/${t.id}`, { replace: true });
    } catch (err) {
      setError((err as Error).message);
    } finally {
      setBusy(false);
    }
  };

  const preview: Trip = {
    id: 'apercu',
    ownerId: profile?.userId ?? '',
    ...v,
    departureCity: v.departureCity || 'Départ',
    arrivalCity: v.arrivalCity || 'Arrivée',
    departureDate: v.departureDate || today(),
    description: null,
    requestDeadline: null,
    dropZone: null,
    status: 'active',
    createdAt: new Date().toISOString(),
  };

  if (!loaded)
    return error ? (
      <ErrorNote error={error} />
    ) : (
      <div className="center-spinner">
        <span className="spinner" />
      </div>
    );

  return (
    <>
      <PageHead
        back={id ? `/voyage/${id}` : undefined}
        title={editing ? 'Modifier le voyage' : 'Publier un voyage'}
        sub={editing ? 'Les demandes déjà acceptées gardent leur prix.' : 'Dites où vous allez et combien de kilos vous pouvez prendre. Vous restez libre d’accepter chaque colis.'}
      />
      <div className="grid-2">
        <form className="stack" onSubmit={submit}>
          <Card title="Trajet">
            <div className="form">
              <div className="form-row">
                <PlaceFields label="Départ" required country={v.departureCountry} city={v.departureCity} onChange={(c, city) => setV((x) => ({ ...x, departureCountry: c, departureCity: city }))} />
                <PlaceFields label="Arrivée" required country={v.arrivalCountry} city={v.arrivalCity} onChange={(c, city) => setV((x) => ({ ...x, arrivalCountry: c, arrivalCity: city }))} />
              </div>
              <div className="form-row">
                <Input label="Date de départ" type="date" required min={editing ? undefined : today()} value={v.departureDate} onChange={(e) => set('departureDate', e.target.value)} />
                <Input label="Heure" type="time" required value={v.departureTime} onChange={(e) => set('departureTime', e.target.value)} />
              </div>
            </div>
          </Card>

          <Card title="Place et prix">
            <div className="form">
              <div className="form-row">
                <Input label="Kilos disponibles" type="number" required min={0.5} step={0.5} inputMode="decimal" suffix="kg" value={v.availableWeight} onChange={(e) => set('availableWeight', Number(e.target.value))} />
                <Input label="Prix par kilo" type="number" required min={0} step={0.5} inputMode="decimal" value={v.pricePerKg} onChange={(e) => set('pricePerKg', Number(e.target.value))} />
                <Select label="Devise" value={v.currency} onChange={(e) => set('currency', e.target.value)}>
                  {CURRENCIES.map((c) => (
                    <option key={c.value} value={c.value}>
                      {c.value.toUpperCase()} · {c.symbol}
                    </option>
                  ))}
                </Select>
              </div>
              <Field label="Ce que vous acceptez">
                <Chips options={PACKAGE_TYPES} value={v.acceptedPackageTypes} onChange={(x) => set('acceptedPackageTypes', x)} />
              </Field>
            </div>
          </Card>

          <Card title="Organisation">
            <div className="form">
              <div className="form-row">
                <Input label="Demandes jusqu’au" type="date" optional min={today()} max={v.departureDate || undefined} value={v.requestDeadline ?? ''} onChange={(e) => set('requestDeadline', e.target.value)} />
                <Input label="Lieu de dépôt" optional placeholder="Gare de Lyon, Paris 12e" value={v.dropZone ?? ''} onChange={(e) => set('dropZone', e.target.value)} />
              </div>
              <Textarea label="Un mot pour les expéditeurs" optional maxLength={1000} placeholder="Je peux récupérer les colis la veille du départ." value={v.description ?? ''} onChange={(e) => set('description', e.target.value)} />
            </div>
          </Card>

          {error && <ErrorNote error={error} />}
          <div className="row">
            <Button type="submit" variant="primary" size="lg" loading={busy}>
              {editing ? 'Enregistrer' : 'Publier le voyage'}
            </Button>
            <Button variant="ghost" size="lg" onClick={() => navigate(-1)}>
              Annuler
            </Button>
          </div>
        </form>

        <aside className="sticky">
          <p className="eyebrow preview-label">Aperçu dans Explorer</p>
          <div style={{ pointerEvents: 'none' }}>
            <TripCard trip={preview} owner={profile ? toSummary(profile) : null} to="#" />
          </div>
        </aside>
      </div>
    </>
  );
}
