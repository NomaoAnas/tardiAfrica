import { useState } from 'react';
import { Link, useNavigate, useParams } from 'react-router';
import { api, type PackageRequest, type RequestStatus } from '../api/client';
import { money } from '../data/currencies';
import { ago, kg, longDate, shortDate } from '../lib/format';
import { useAsync, useTitle } from '../lib/hooks';
import { useSession } from '../lib/session';
import { Icon, type IconName } from '../ui/icons';
import { ReportDialog } from '../ui/report';
import { useToast } from '../ui/toast';
import { Button, Card, Dialog, ErrorNote, Input, PersonLine, RouteLine, StatusPill, Textarea } from '../ui/ui';

const STEPS: { status: RequestStatus; title: string; icon: IconName }[] = [
  { status: 'pending', title: 'Demande envoyée', icon: 'send' },
  { status: 'accepted', title: 'Acceptée par le voyageur', icon: 'check' },
  { status: 'in_transit', title: 'Colis en route', icon: 'plane' },
  { status: 'completed', title: 'Remis au destinataire', icon: 'box' },
];

export default function RequestPage() {
  const { id = '' } = useParams();
  const { account } = useSession();
  const res = useAsync(() => api.requests.get(id), [id]);
  useTitle(res.data?.request.reference ?? 'Colis');

  if (res.error) return <ErrorNote error={res.error} onRetry={res.reload} />;
  if (!res.data)
    return (
      <div className="center-spinner">
        <span className="spinner" />
      </div>
    );

  const r = res.data.request;
  const role = r.tripOwnerId === account?.id ? 'owner' : 'sender';
  const update = (request: PackageRequest, canReview = res.data!.canReview) => res.setData({ request, canReview });
  const other = role === 'owner' ? r.sender : r.traveler;

  return (
    <>
      <Link to={role === 'owner' ? '/colis?vue=recus' : '/colis'} className="back-link">
        <Icon name="arrowLeft" size={16} /> Mes colis
      </Link>
      <header className="page-head" style={{ marginTop: 0 }}>
        <div>
          <span className="eyebrow num">{r.reference}</span>
          <h1 className="page-title">
            {kg(r.weight)} pour {r.city}
          </h1>
          <p className="page-sub">
            {role === 'owner' ? `Confié par ${r.sender?.fullName ?? 'un membre'}` : `Avec ${r.traveler?.fullName ?? 'le voyageur'}`} · demandé {ago(r.createdAt)}
          </p>
        </div>
        <StatusPill request={r.status} />
      </header>

      <div className="grid-2">
        <div className="stack">
          {r.trip && (
            <Card>
              <Link to={`/voyage/${r.trip.id}`} style={{ textDecoration: 'none' }}>
                <RouteLine from={r.trip.departureCity} to={r.city} />
              </Link>
              <p className="muted small" style={{ margin: '14px 0 0' }}>
                Départ le {r.trip.departureDate ? longDate(r.trip.departureDate) : '—'}
                {r.trip.departureTime && ` à ${r.trip.departureTime}`}
              </p>
            </Card>
          )}
          <Card title="Suivi">
            <Timeline request={r} />
          </Card>
          <Card title="Détails">
            <div className="facts">
              <Fact label="Contenu" value={r.description || '—'} />
              <Fact label="Remise" value={[r.neighborhood, r.city, r.country].filter(Boolean).join(', ')} />
              <Fact label="Destinataire" value={r.recipientName || 'L’expéditeur'} />
              {r.recipientPhone && <Fact label="Téléphone" value={r.recipientPhone} />}
            </div>
            <div className="price-box" style={{ marginTop: 20 }}>
              <div className="price-line">
                <span>
                  {kg(r.weight)} × {money(r.pricePerKg, r.currency)}
                </span>
                <span>prix fixé à la demande</span>
              </div>
              <div className="price-total">
                <span>Total</span>
                <strong className="num">{money(r.totalPrice, r.currency)}</strong>
              </div>
            </div>
          </Card>
        </div>

        <div className="sticky stack">
          {role === 'owner' ? <OwnerActions request={r} onChange={update} /> : <SenderActions request={r} canReview={res.data.canReview} onChange={update} />}
          {other && <Contact request={r} otherId={other.id} />}
        </div>
      </div>
    </>
  );
}

function Fact({ label, value }: { label: string; value: string }) {
  return (
    <div className="fact">
      <span className="fact-label">{label}</span>
      <span className="fact-value" style={{ fontWeight: 520 }}>
        {value}
      </span>
    </div>
  );
}

function Timeline({ request: r }: { request: PackageRequest }) {
  const at = (s: RequestStatus) => r.events.find((e) => e.status === s)?.at;
  if (r.status === 'rejected' || r.status === 'cancelled') {
    const ev = r.events.find((e) => e.status === r.status);
    return (
      <ol className="timeline">
        <li className="done">
          <span className="tl-dot">
            <Icon name="send" size={14} />
          </span>
          <div>
            <div className="tl-title">Demande envoyée</div>
            <div className="tl-sub">{shortDate(r.createdAt)}</div>
          </div>
        </li>
        <li className="current">
          <span className="tl-dot" style={{ background: 'var(--label-3)', boxShadow: 'none' }}>
            <Icon name="x" size={14} />
          </span>
          <div>
            <div className="tl-title">{r.status === 'rejected' ? 'Refusée par le voyageur' : 'Annulée par l’expéditeur'}</div>
            <div className="tl-sub">
              {ev ? shortDate(ev.at) : ''}
              {ev?.note ? ` · ${ev.note}` : ''}
            </div>
          </div>
        </li>
      </ol>
    );
  }
  const reached = STEPS.findIndex((s) => s.status === r.status);
  return (
    <ol className="timeline">
      {STEPS.map((s, i) => {
        const state = i < reached || r.status === 'completed' ? 'done' : i === reached ? 'current' : 'todo';
        const when = i === 0 ? r.createdAt : at(s.status);
        return (
          <li key={s.status} className={state}>
            <span className="tl-dot">
              <Icon name={state === 'todo' ? s.icon : state === 'done' ? 'check' : s.icon} size={14} strokeWidth={2.2} />
            </span>
            <div>
              <div className="tl-title">{s.title}</div>
              {when && state !== 'todo' && <div className="tl-sub">{shortDate(when)}</div>}
            </div>
          </li>
        );
      })}
    </ol>
  );
}

function useStep(onChange: (r: PackageRequest) => void) {
  const toast = useToast();
  const [busy, setBusy] = useState<string | null>(null);
  const run = async (key: string, fn: () => Promise<PackageRequest>, ok: string) => {
    setBusy(key);
    try {
      onChange(await fn());
      toast(ok, 'success');
      return true;
    } catch (e) {
      toast((e as Error).message, 'danger');
      return false;
    } finally {
      setBusy(null);
    }
  };
  return { busy, run };
}

function OwnerActions({ request: r, onChange }: { request: PackageRequest; onChange: (r: PackageRequest) => void }) {
  const { busy, run } = useStep(onChange);
  const [deliver, setDeliver] = useState(false);
  const [code, setCode] = useState('');
  const [error, setError] = useState<string | null>(null);
  const [checking, setChecking] = useState(false);

  const confirm = async () => {
    setChecking(true);
    setError(null);
    try {
      onChange(await api.requests.deliver(r.id, code.trim()));
      setDeliver(false);
    } catch (e) {
      setError((e as Error).message);
    } finally {
      setChecking(false);
    }
  };

  const body = {
    pending: (
      <>
        <p className="muted small" style={{ margin: 0 }}>
          En acceptant, vous réservez {kg(r.weight)} sur votre voyage.
        </p>
        <Button variant="primary" icon="check" block loading={busy === 'a'} onClick={() => run('a', () => api.requests.setStatus(r.id, 'accepted'), 'Colis accepté')}>
          Accepter le colis
        </Button>
        <Button variant="ghost" block loading={busy === 'r'} onClick={() => run('r', () => api.requests.setStatus(r.id, 'rejected'), 'Demande refusée')}>
          Refuser
        </Button>
      </>
    ),
    accepted: (
      <>
        <p className="muted small" style={{ margin: 0 }}>
          Quand vous avez le colis en main, passez-le en route : l’expéditeur est prévenu.
        </p>
        <Button variant="primary" icon="plane" block loading={busy === 't'} onClick={() => run('t', () => api.requests.setStatus(r.id, 'in_transit'), 'Colis en route')}>
          J’ai le colis, je pars
        </Button>
        <Button variant="ghost" block loading={busy === 'r'} onClick={() => run('r', () => api.requests.setStatus(r.id, 'rejected'), 'Demande refusée')}>
          Finalement refuser
        </Button>
      </>
    ),
    in_transit: (
      <>
        <p className="muted small" style={{ margin: 0 }}>
          À la remise, demandez au destinataire le code à 6 chiffres reçu par l’expéditeur.
        </p>
        <Button variant="primary" icon="key" block onClick={() => setDeliver(true)}>
          Confirmer la remise
        </Button>
      </>
    ),
    completed: <p style={{ margin: 0 }}>Colis remis. Merci pour le voyage.</p>,
    rejected: <p style={{ margin: 0 }} className="muted">Vous avez refusé cette demande.</p>,
    cancelled: <p style={{ margin: 0 }} className="muted">L’expéditeur a annulé sa demande.</p>,
  }[r.status];

  return (
    <Card title="Ce que vous pouvez faire">
      <div className="stack">{body}</div>
      <Dialog
        open={deliver}
        onClose={() => setDeliver(false)}
        title="Code de remise"
        footer={
          <>
            <Button variant="ghost" onClick={() => setDeliver(false)}>
              Plus tard
            </Button>
            <Button variant="primary" loading={checking} disabled={code.trim().length !== 6} onClick={confirm}>
              Valider la remise
            </Button>
          </>
        }
      >
        <div className="form">
          <Input
            label="Code donné par le destinataire"
            inputMode="numeric"
            maxLength={6}
            autoComplete="off"
            placeholder="••••••"
            value={code}
            onChange={(e) => setCode(e.target.value.replace(/\D/g, ''))}
            style={{ fontSize: 24, letterSpacing: '0.3em', textAlign: 'center', height: 58 }}
            error={error}
            hint="5 essais au maximum, ensuite l’expéditeur doit générer un nouveau code."
          />
        </div>
      </Dialog>
    </Card>
  );
}

function SenderActions({ request: r, canReview, onChange }: { request: PackageRequest; canReview: boolean; onChange: (r: PackageRequest, canReview?: boolean) => void }) {
  const { busy, run } = useStep(onChange);
  const toast = useToast();
  const [cancel, setCancel] = useState(false);
  const [review, setReview] = useState(false);
  const open = r.status === 'pending' || r.status === 'accepted';

  return (
    <>
      {r.deliveryCode && (r.status === 'accepted' || r.status === 'in_transit') && (
        <div className="code-box">
          <span className="eyebrow" style={{ color: 'rgb(255 255 255 / .6)' }}>
            Code de remise
          </span>
          <span className="code-digits">{r.deliveryCode}</span>
          <p>Donnez-le au destinataire. Le voyageur le saisit pour confirmer la livraison.</p>
          <button
            type="button"
            className="link"
            style={{ color: 'var(--brand-300)', marginTop: 4 }}
            onClick={() => {
              void navigator.clipboard?.writeText(r.deliveryCode!).then(() => toast('Code copié'));
            }}
          >
            Copier
          </button>
        </div>
      )}
      <Card title="Ce que vous pouvez faire">
        <div className="stack">
          {r.status === 'pending' && <p className="muted small" style={{ margin: 0 }}>Le voyageur doit encore accepter votre colis. Vous êtes prévenu dès qu’il répond.</p>}
          {r.status === 'in_transit' && <p className="muted small" style={{ margin: 0 }}>Votre colis voyage. La livraison se valide avec le code ci-dessus.</p>}
          {r.status === 'completed' && (canReview ? <Button variant="primary" icon="star" block onClick={() => setReview(true)}>Noter le voyageur</Button> : <p style={{ margin: 0 }}>Colis livré. Merci d’avoir utilisé TardiAfrica.</p>)}
          {(r.status === 'rejected' || r.status === 'cancelled') && (
            <Button to="/explorer" icon="search" block>
              Trouver un autre voyageur
            </Button>
          )}
          {(r.status === 'accepted' || r.status === 'in_transit') && r.deliveryCode && (
            <Button variant="secondary" icon="refresh" block loading={busy === 'c'} onClick={() => run('c', () => api.requests.newCode(r.id), 'Nouveau code créé, l’ancien ne marche plus')}>
              Générer un nouveau code
            </Button>
          )}
          {open && (
            <Button variant="ghost" block onClick={() => setCancel(true)}>
              Annuler l’envoi
            </Button>
          )}
        </div>
      </Card>
      <Dialog
        open={cancel}
        onClose={() => setCancel(false)}
        title="Annuler cet envoi ?"
        footer={
          <>
            <Button variant="ghost" onClick={() => setCancel(false)}>
              Garder
            </Button>
            <Button
              variant="danger"
              loading={busy === 'x'}
              onClick={async () => {
                if (await run('x', () => api.requests.setStatus(r.id, 'cancelled'), 'Envoi annulé')) setCancel(false);
              }}
            >
              Annuler l’envoi
            </Button>
          </>
        }
      >
        <p className="muted" style={{ margin: 0 }}>
          Le voyageur est prévenu et les kilos réservés redeviennent libres.
        </p>
      </Dialog>
      {r.traveler && <ReviewDialog open={review} onClose={() => setReview(false)} request={r} name={r.traveler.fullName} onDone={() => onChange(r, false)} />}
    </>
  );
}

function ReviewDialog({ open, onClose, request, name, onDone }: { open: boolean; onClose: () => void; request: PackageRequest; name: string; onDone: () => void }) {
  const toast = useToast();
  const [rating, setRating] = useState(5);
  const [comment, setComment] = useState('');
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const send = async () => {
    setBusy(true);
    setError(null);
    try {
      await api.reviews.create(request.id, rating, comment.trim());
      toast('Merci pour votre avis', 'success');
      onDone();
      onClose();
    } catch (e) {
      setError((e as Error).message);
    } finally {
      setBusy(false);
    }
  };
  const words = ['', 'Décevant', 'Moyen', 'Bien', 'Très bien', 'Parfait'];
  return (
    <Dialog
      open={open}
      onClose={onClose}
      title={`Noter ${name.split(' ')[0]}`}
      footer={
        <Button variant="primary" loading={busy} onClick={send}>
          Publier l’avis
        </Button>
      }
    >
      <div className="form">
        <div className="spread">
          <div className="star-input" role="radiogroup" aria-label="Note">
            {[1, 2, 3, 4, 5].map((n) => (
              <button key={n} type="button" role="radio" aria-checked={rating === n} aria-label={`${n} sur 5`} className={n <= rating ? 'on' : ''} onClick={() => setRating(n)}>
                <Icon name="star" size={30} filled />
              </button>
            ))}
          </div>
          <span className="muted">{words[rating]}</span>
        </div>
        <Textarea label="Votre commentaire" optional maxLength={500} placeholder="Ponctuel, colis en parfait état…" value={comment} onChange={(e) => setComment(e.target.value)} />
        {error && <ErrorNote error={error} />}
      </div>
    </Dialog>
  );
}

function Contact({ request: r, otherId }: { request: PackageRequest; otherId: string }) {
  const navigate = useNavigate();
  const toast = useToast();
  const [report, setReport] = useState(false);
  const other = r.tripOwnerId === otherId ? r.traveler : r.sender;
  return (
    <Card>
      <div className="stack">
        <PersonLine user={other} to={other ? `/u/${other.publicId}` : undefined} />
        <div className="row">
          <Button
            icon="chat"
            onClick={async () => {
              try {
                const c = await api.chat.open(otherId, r.tripId);
                navigate(`/messages/${c.id}`);
              } catch (e) {
                toast((e as Error).message, 'danger');
              }
            }}
          >
            Écrire
          </Button>
          <Button variant="ghost" icon="flag" onClick={() => setReport(true)}>
            Signaler
          </Button>
        </div>
      </div>
      <ReportDialog open={report} onClose={() => setReport(false)} target="request" id={r.id} what="ce colis" />
    </Card>
  );
}
