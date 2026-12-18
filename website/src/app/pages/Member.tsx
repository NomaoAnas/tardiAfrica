import { useState } from 'react';
import { Navigate, useNavigate, useParams } from 'react-router';
import { api } from '../api/client';
import { ago } from '../lib/format';
import { useAsync, useTitle } from '../lib/hooks';
import { toSummary } from '../lib/people';
import { useSession } from '../lib/session';
import { Icon } from '../ui/icons';
import { ReportDialog } from '../ui/report';
import { useToast } from '../ui/toast';
import { Avatar, Button, Card, Dialog, Empty, ErrorNote, Rating, TripCard, VerifiedBadge } from '../ui/ui';

export default function MemberPage() {
  const { publicId = '' } = useParams();
  const { account } = useSession();
  const navigate = useNavigate();
  const toast = useToast();
  const res = useAsync(async () => {
    const profile = await api.profiles.byPublicId(publicId);
    const uid = profile.userId ?? profile.id;
    const [trips, reviews, rel] = await Promise.all([
      api.trips.ofUser(uid).catch(() => []),
      api.reviews.ofUser(uid).catch(() => []),
      uid === account?.id ? Promise.resolve({ blockedByMe: false, blockedMe: false }) : api.profiles.relationship(uid),
    ]);
    return { profile, uid, trips, reviews, rel };
  }, [publicId]);
  useTitle(res.data?.profile.fullName ?? 'Membre');
  const [report, setReport] = useState(false);
  const [block, setBlock] = useState(false);
  const [busy, setBusy] = useState(false);

  if (res.error) return <ErrorNote error={res.error} onRetry={res.reload} />;
  if (!res.data)
    return (
      <div className="center-spinner">
        <span className="spinner" />
      </div>
    );

  const { profile: p, uid, trips, reviews, rel } = res.data;
  const me = uid === account?.id;
  if (rel.blockedMe) return <Navigate to="/" replace />;
  const owner = toSummary(p);
  const since = p.createdAt ? new Intl.DateTimeFormat('fr-FR', { month: 'long', year: 'numeric' }).format(new Date(p.createdAt)) : null;

  const write = async () => {
    setBusy(true);
    try {
      const c = await api.chat.open(uid);
      navigate(`/messages/${c.id}`);
    } catch (e) {
      toast((e as Error).message, 'danger');
    } finally {
      setBusy(false);
    }
  };

  const toggleBlock = async () => {
    setBusy(true);
    try {
      if (rel.blockedByMe) await api.profiles.unblock(uid);
      else await api.profiles.block(uid);
      res.setData({ ...res.data!, rel: { ...rel, blockedByMe: !rel.blockedByMe } });
      toast(rel.blockedByMe ? 'Membre débloqué' : 'Membre bloqué', 'success');
      setBlock(false);
    } catch (e) {
      toast((e as Error).message, 'danger');
    } finally {
      setBusy(false);
    }
  };

  return (
    <>
      <header className="profile-head" style={{ margin: '8px 0 28px' }}>
        <Avatar name={p.fullName} url={p.avatarUrl} size={96} verified={p.verificationStatus === 'approved'} />
        <div style={{ flex: 1, minWidth: 220 }}>
          <h1>{p.fullName}</h1>
          <div className="profile-handle">
            @{p.publicId}
            {p.city && ` · ${p.city}`}
            {since && ` · membre depuis ${since}`}
          </div>
          <div className="profile-badges">
            <Rating value={p.ratingAvg} count={p.ratingCount} />
            <VerifiedBadge status={p.verificationStatus} />
          </div>
        </div>
        {me ? (
          <Button to="/profil" icon="edit">
            Modifier mon profil
          </Button>
        ) : (
          <div className="row">
            {!rel.blockedByMe && (
              <Button variant="dark" icon="chat" loading={busy} onClick={write}>
                Écrire
              </Button>
            )}
            <Button variant="ghost" icon="ban" onClick={() => (rel.blockedByMe ? toggleBlock() : setBlock(true))}>
              {rel.blockedByMe ? 'Débloquer' : 'Bloquer'}
            </Button>
            <Button variant="ghost" icon="flag" onClick={() => setReport(true)}>
              Signaler
            </Button>
          </div>
        )}
      </header>

      {rel.blockedByMe && (
        <div className="notice" style={{ marginBottom: 20 }}>
          <Icon name="ban" size={20} />
          <span>Vous avez bloqué ce membre : il ne peut ni vous écrire ni vous envoyer de demande.</span>
        </div>
      )}

      <div className="section-title" style={{ marginTop: 0 }}>
        <h2>Voyages à venir</h2>
      </div>
      {trips.length ? (
        <div className="trip-grid">
          {trips.map((t) => (
            <TripCard key={t.id} trip={t} owner={owner} to={`/voyage/${t.id}`} />
          ))}
        </div>
      ) : (
        <Empty icon="plane" title="Aucun voyage prévu" text={`${p.fullName.split(' ')[0]} n’a pas de départ publié pour l’instant.`} />
      )}

      <div className="section-title">
        <h2>Avis</h2>
        {reviews.length > 0 && <Rating value={p.ratingAvg} count={p.ratingCount} />}
      </div>
      <Card>
        {reviews.length === 0 ? (
          <p className="muted" style={{ margin: 0 }}>
            Pas encore d’avis.
          </p>
        ) : (
          reviews.map((r) => (
            <article key={r.id} className="review">
              <div className="review-head">
                <span className="person">
                  <Avatar name={r.author?.fullName ?? '?'} url={r.author?.avatarUrl} size={32} />
                  <span className="person-text">
                    <span className="person-name" style={{ fontSize: 14 }}>
                      {r.author?.fullName ?? 'Un membre'}
                    </span>
                    <span className="person-sub" style={{ fontSize: 12.5 }}>
                      {r.role === 'sender' ? 'a envoyé un colis' : 'a voyagé avec un colis'} · {ago(r.createdAt)}
                    </span>
                  </span>
                </span>
                <span className="stars" aria-label={`${r.rating} sur 5`}>
                  {[1, 2, 3, 4, 5].map((n) => (
                    <Icon key={n} name="star" size={14} filled className={n <= r.rating ? '' : 'off'} />
                  ))}
                </span>
              </div>
              {r.comment && <p style={{ margin: 0 }}>{r.comment}</p>}
            </article>
          ))
        )}
      </Card>

      <ReportDialog open={report} onClose={() => setReport(false)} target="user" id={uid} what={p.fullName.split(' ')[0]} />
      <Dialog
        open={block}
        onClose={() => setBlock(false)}
        title={`Bloquer ${p.fullName.split(' ')[0]} ?`}
        footer={
          <>
            <Button variant="ghost" onClick={() => setBlock(false)}>
              Annuler
            </Button>
            <Button variant="danger" loading={busy} onClick={toggleBlock}>
              Bloquer
            </Button>
          </>
        }
      >
        <p className="muted" style={{ margin: 0 }}>
          Vous ne pourrez plus vous écrire ni vous envoyer de demande. Vous pouvez le débloquer à tout moment depuis votre profil.
        </p>
      </Dialog>
    </>
  );
}
