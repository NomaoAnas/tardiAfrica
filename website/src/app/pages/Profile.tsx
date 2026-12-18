import { useEffect, useRef, useState, type FormEvent } from 'react';
import { useNavigate, useSearchParams } from 'react-router';
import { api, isDemo, transport, type DocumentType } from '../api/client';
import { COUNTRIES } from '../data/geo';
import { longDate } from '../lib/format';
import { useAsync, useTitle } from '../lib/hooks';
import { forgetPeople } from '../lib/people';
import { useSession } from '../lib/session';
import { Icon } from '../ui/icons';
import { useToast } from '../ui/toast';
import { Avatar, Button, Card, Dialog, Empty, ErrorNote, Input, PersonLine, Rating, Segmented, Select, VerifiedBadge } from '../ui/ui';

type Tab = 'profil' | 'verification' | 'securite' | 'bloques';

export default function ProfilePage() {
  useTitle('Profil');
  const { profile, setProfile, signOut } = useSession();
  const navigate = useNavigate();
  const toast = useToast();
  const [params, setParams] = useSearchParams();
  const tab = (params.get('onglet') as Tab) || 'profil';
  const file = useRef<HTMLInputElement>(null);
  const [uploading, setUploading] = useState(false);

  if (!profile) return null;

  const upload = async (f: File) => {
    setUploading(true);
    try {
      setProfile(await api.profiles.uploadAvatar(f));
      forgetPeople();
      toast('Photo mise à jour', 'success');
    } catch (e) {
      toast((e as Error).message, 'danger');
    } finally {
      setUploading(false);
    }
  };

  return (
    <>
      <header className="profile-head" style={{ margin: '8px 0 28px' }}>
        <button type="button" className="avatar-edit" style={{ border: 0, background: 'none', padding: 0 }} onClick={() => file.current?.click()} aria-label="Changer la photo">
          <Avatar name={profile.fullName} url={profile.avatarUrl} size={88} />
          <span className="avatar-edit-btn">{uploading ? <span className="spinner" /> : <Icon name="camera" size={15} />}</span>
        </button>
        <input ref={file} type="file" accept="image/*" hidden onChange={(e) => e.target.files?.[0] && upload(e.target.files[0])} />
        <div style={{ flex: 1, minWidth: 200 }}>
          <h1>{profile.fullName}</h1>
          <div className="profile-handle">@{profile.publicId}</div>
          <div className="profile-badges">
            <Rating value={profile.ratingAvg} count={profile.ratingCount} />
            <VerifiedBadge status={profile.verificationStatus} />
          </div>
        </div>
        <Button variant="secondary" icon="user" to={`/u/${profile.publicId}`}>
          Voir mon profil public
        </Button>
      </header>

      <div style={{ marginBottom: 20 }}>
        <Segmented
          label="Réglages"
          value={tab}
          onChange={(v) => setParams(v === 'profil' ? {} : { onglet: v })}
          options={[
            { value: 'profil', label: 'Profil' },
            { value: 'verification', label: 'Vérification' },
            { value: 'securite', label: 'Sécurité' },
            { value: 'bloques', label: 'Bloqués' },
          ]}
        />
      </div>

      <div style={{ maxWidth: 680 }}>
        {tab === 'profil' && <ProfileForm />}
        {tab === 'verification' && <Verification />}
        {tab === 'securite' && <Security />}
        {tab === 'bloques' && <Blocked />}

        <Card>
          <div className="stack">
            {isDemo && (
              <div className="spread">
                <span>
                  <strong>Données de démonstration</strong>
                  <br />
                  <span className="muted small">Remet les voyages, colis et messages comme au départ.</span>
                </span>
                <Button
                  variant="secondary"
                  icon="refresh"
                  onClick={async () => {
                    (transport as unknown as { reset: () => void }).reset();
                    forgetPeople();
                    await signOut();
                    navigate('/connexion');
                  }}
                >
                  Réinitialiser
                </Button>
              </div>
            )}
            <Button
              variant="ghost"
              icon="logout"
              onClick={async () => {
                await signOut();
                forgetPeople();
                navigate('/connexion');
              }}
            >
              Se déconnecter
            </Button>
          </div>
        </Card>
      </div>
    </>
  );
}

function ProfileForm() {
  const { profile, setProfile, account } = useSession();
  const toast = useToast();
  const [fullName, setFullName] = useState(profile!.fullName);
  const [publicId, setPublicId] = useState(profile!.publicId);
  const [phone, setPhone] = useState(profile!.phone ?? '');
  const [country, setCountry] = useState(profile!.country ?? '');
  const [city, setCity] = useState(profile!.city ?? '');
  const [available, setAvailable] = useState<boolean | null>(null);
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<string | null>(null);

  const idValid = /^[a-z0-9.]{3,40}$/.test(publicId);
  useEffect(() => {
    if (publicId === profile!.publicId || !idValid) return setAvailable(null);
    const t = setTimeout(() => void api.profiles.checkPublicId(publicId).then(setAvailable, () => setAvailable(null)), 350);
    return () => clearTimeout(t);
  }, [publicId, idValid, profile]);

  const submit = async (e: FormEvent) => {
    e.preventDefault();
    setBusy(true);
    setError(null);
    try {
      setProfile(await api.profiles.update({ fullName: fullName.trim(), publicId, phone: phone.trim() || null, country: country || null, city: city.trim() || null }));
      forgetPeople();
      toast('Profil enregistré', 'success');
    } catch (err) {
      setError((err as Error).message);
    } finally {
      setBusy(false);
    }
  };

  const idHint = !idValid ? 'De 3 à 40 caractères : lettres minuscules, chiffres et points.' : available === false ? null : available ? 'Disponible.' : 'Votre adresse publique sur TardiAfrica.';

  return (
    <Card title="Informations">
      <form className="form" onSubmit={submit}>
        <Input label="Nom complet" required value={fullName} onChange={(e) => setFullName(e.target.value)} />
        <Input
          label="Identifiant public"
          value={publicId}
          onChange={(e) => setPublicId(e.target.value.toLowerCase())}
          error={publicId && !idValid ? idHint : available === false ? 'Déjà pris, essayez une variante.' : null}
          hint={idHint}
        />
        <Input label="Adresse e-mail" value={account?.email ?? ''} disabled hint="Visible seulement par vous." />
        <Input label="Téléphone" type="tel" optional value={phone} onChange={(e) => setPhone(e.target.value)} hint="Montré au voyageur ou à l’expéditeur seulement pendant un colis en cours." />
        <div className="form-row">
          <Select label="Pays" optional value={country} onChange={(e) => setCountry(e.target.value)}>
            <option value="">—</option>
            {COUNTRIES.map((c) => (
              <option key={c}>{c}</option>
            ))}
          </Select>
          <Input label="Ville" optional value={city} onChange={(e) => setCity(e.target.value)} />
        </div>
        {error && <ErrorNote error={error} />}
        <div>
          <Button type="submit" variant="primary" loading={busy} disabled={!idValid || available === false}>
            Enregistrer
          </Button>
        </div>
      </form>
    </Card>
  );
}

const DOCS: { value: DocumentType; label: string }[] = [
  { value: 'national_id', label: 'Carte d’identité' },
  { value: 'passport', label: 'Passeport' },
  { value: 'driving_license', label: 'Permis de conduire' },
];

function Verification() {
  const { refresh } = useSession();
  const toast = useToast();
  const req = useAsync(() => api.verification.mine(), []);
  const [type, setType] = useState<DocumentType>('national_id');
  const [files, setFiles] = useState<File[]>([]);
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<string | null>(null);

  const submit = async () => {
    setBusy(true);
    setError(null);
    try {
      req.setData(await api.verification.submit(type, files));
      void refresh();
      toast('Documents envoyés pour vérification', 'success');
    } catch (e) {
      setError((e as Error).message);
    } finally {
      setBusy(false);
    }
  };

  const r = req.data;
  return (
    <Card title="Vérification d’identité">
      {req.error ? (
        <ErrorNote error={req.error} onRetry={req.reload} />
      ) : req.loading && !r ? (
        <span className="spinner" />
      ) : r?.status === 'approved' ? (
        <div className="notice">
          <Icon name="shield" size={20} />
          <span>
            <strong>Identité vérifiée</strong> depuis le {longDate(r.reviewedAt ?? r.submittedAt)}. Le badge bleu apparaît sur votre profil et vos voyages.
          </span>
        </div>
      ) : r?.status === 'pending' ? (
        <div className="notice notice-warm">
          <Icon name="clock" size={20} />
          <span>
            <strong>En cours d’examen.</strong> Documents envoyés le {longDate(r.submittedAt)}. Vous recevez une notification dès que c’est fait.
          </span>
        </div>
      ) : (
        <div className="form">
          {r?.status === 'rejected' && (
            <div className="notice notice-warm">
              <Icon name="x" size={20} />
              <span>
                <strong>Demande refusée.</strong> {r.reviewNote ?? 'Les documents n’étaient pas lisibles.'} Vous pouvez en envoyer de nouveaux.
              </span>
            </div>
          )}
          <p className="muted" style={{ margin: 0 }}>
            Les membres vérifiés reçoivent plus de demandes. Vos documents ne sont vus que par l’équipe de modération.
          </p>
          <Select label="Document" value={type} onChange={(e) => setType(e.target.value as DocumentType)}>
            {DOCS.map((d) => (
              <option key={d.value} value={d.value}>
                {d.label}
              </option>
            ))}
          </Select>
          <label className="field">
            <span className="field-label">Photos du document</span>
            <input type="file" accept="image/*,application/pdf" multiple className="input" style={{ paddingTop: 10 }} onChange={(e) => setFiles([...(e.target.files ?? [])].slice(0, 5))} />
            <span className="field-hint">Recto et verso, 5 fichiers au maximum.</span>
          </label>
          {error && <ErrorNote error={error} />}
          <div>
            <Button variant="primary" icon="shield" loading={busy} disabled={!files.length} onClick={submit}>
              Envoyer pour vérification
            </Button>
          </div>
        </div>
      )}
    </Card>
  );
}

function Security() {
  const toast = useToast();
  const navigate = useNavigate();
  const { signOut } = useSession();
  const [current, setCurrent] = useState('');
  const [next, setNext] = useState('');
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [confirmAll, setConfirmAll] = useState(false);

  const submit = async (e: FormEvent) => {
    e.preventDefault();
    if (next.length < 8) return setError('Le nouveau mot de passe doit faire au moins 8 caractères.');
    setBusy(true);
    setError(null);
    try {
      await api.auth.changePassword(current, next);
      setCurrent('');
      setNext('');
      toast('Mot de passe changé. Vos autres appareils sont déconnectés.', 'success');
    } catch (err) {
      setError((err as Error).message);
    } finally {
      setBusy(false);
    }
  };

  return (
    <>
      <Card title="Mot de passe">
        <form className="form" onSubmit={submit}>
          <Input label="Mot de passe actuel" type="password" autoComplete="current-password" required value={current} onChange={(e) => setCurrent(e.target.value)} />
          <Input label="Nouveau mot de passe" type="password" autoComplete="new-password" required value={next} onChange={(e) => setNext(e.target.value)} hint="8 caractères au minimum." />
          {error && <ErrorNote error={error} />}
          <div>
            <Button type="submit" variant="primary" icon="lock" loading={busy}>
              Changer le mot de passe
            </Button>
          </div>
        </form>
      </Card>
      <Card title="Sessions">
        <div className="spread">
          <span className="muted">Déconnectez TardiAfrica de tous vos appareils, celui-ci compris.</span>
          <Button variant="danger" icon="logout" onClick={() => setConfirmAll(true)}>
            Tout déconnecter
          </Button>
        </div>
      </Card>
      <Dialog
        open={confirmAll}
        onClose={() => setConfirmAll(false)}
        title="Déconnecter tous les appareils ?"
        footer={
          <>
            <Button variant="ghost" onClick={() => setConfirmAll(false)}>
              Annuler
            </Button>
            <Button
              variant="danger"
              onClick={async () => {
                try {
                  await api.auth.signOutAll();
                } finally {
                  await signOut();
                  navigate('/connexion');
                }
              }}
            >
              Tout déconnecter
            </Button>
          </>
        }
      >
        <p className="muted" style={{ margin: 0 }}>
          Il faudra vous reconnecter partout, y compris sur l’application mobile.
        </p>
      </Dialog>
    </>
  );
}

function Blocked() {
  const toast = useToast();
  const list = useAsync(() => api.profiles.blocked(), []);
  return (
    <Card title="Membres bloqués">
      {list.error ? (
        <ErrorNote error={list.error} onRetry={list.reload} />
      ) : !list.data ? (
        <span className="spinner" />
      ) : list.data.length === 0 ? (
        <Empty icon="ban" title="Personne n’est bloqué" text="Un membre bloqué ne peut plus vous écrire ni vous envoyer de demande." />
      ) : (
        <div className="list" style={{ marginBottom: -22 }}>
          {list.data.map((u) => (
            <div key={u.id} className="list-row">
              <div style={{ flex: 1 }}>
                <PersonLine user={u} />
              </div>
              <Button
                size="sm"
                variant="secondary"
                onClick={async () => {
                  await api.profiles.unblock(u.id);
                  list.setData((xs) => xs?.filter((x) => x.id !== u.id));
                  toast(`${u.fullName} est débloqué`, 'success');
                }}
              >
                Débloquer
              </Button>
            </div>
          ))}
        </div>
      )}
    </Card>
  );
}
