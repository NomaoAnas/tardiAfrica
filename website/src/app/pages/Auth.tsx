import { useRef, useState, type FormEvent } from 'react';
import { Link, Navigate, useNavigate, useSearchParams } from 'react-router';
import { api, DEMO_EMAIL, DEMO_OTP, DEMO_PASSWORD, isDemo } from '../api/client';
import { photoSrc } from '../data/photos';
import { useSession } from '../lib/session';
import { useTitle } from '../lib/hooks';
import { Logo } from '../ui/icons';
import { Button, ErrorNote, Input } from '../ui/ui';

type Step = { kind: 'form' } | { kind: 'otp'; userId: string; email: string };

export default function AuthPage({ mode }: { mode: 'signin' | 'signup' }) {
  useTitle(mode === 'signin' ? 'Connexion' : 'Créer un compte');
  const { account, refresh } = useSession();
  const [params] = useSearchParams();
  const next = params.get('suite') || '/';
  const navigate = useNavigate();
  const [step, setStep] = useState<Step>({ kind: 'form' });
  const [fullName, setFullName] = useState('');
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<string | null>(null);

  if (account) return <Navigate to={next} replace />;

  const done = async () => {
    await refresh();
    navigate(next, { replace: true });
  };

  const guard = async (fn: () => Promise<void>) => {
    setBusy(true);
    setError(null);
    try {
      await fn();
    } catch (e) {
      setError((e as Error).message);
    } finally {
      setBusy(false);
    }
  };

  const submit = (e: FormEvent) => {
    e.preventDefault();
    void guard(async () => {
      if (mode === 'signup') {
        if (password.length < 8) throw new Error('Le mot de passe doit faire au moins 8 caractères.');
        const r = await api.auth.signUp(fullName.trim(), email.trim(), password);
        setStep({ kind: 'otp', userId: r.userId, email: r.email });
      } else {
        const r = await api.auth.signIn(email.trim(), password);
        if (r.requiresVerification) setStep({ kind: 'otp', userId: r.userId, email: r.email });
        else await done();
      }
    });
  };

  const demo = () =>
    guard(async () => {
      await api.auth.signIn(DEMO_EMAIL, DEMO_PASSWORD);
      await done();
    });

  return (
    <div className="auth">
      <aside className="auth-visual">
        <img src={photoSrc('packing', 1600)} alt="" />
        <Link to="/" reloadDocument>
          <Logo size={30} />
          TardiAfrica
        </Link>
        <div className="auth-quote">
          <p>Vos colis voyagent avec des gens, pas dans des conteneurs.</p>
          <span>Des voyageurs vérifiés entre l'Europe et l'Afrique emportent vos colis dans leurs kilos libres, à prix fixé d'avance.</span>
        </div>
      </aside>

      <section className="auth-panel">
        {step.kind === 'otp' ? (
          <OtpStep userId={step.userId} email={step.email} onDone={done} />
        ) : (
          <form className="auth-card" onSubmit={submit}>
            <div>
              <h1>{mode === 'signin' ? 'Bon retour' : 'Créer votre compte'}</h1>
              <p className="page-sub">{mode === 'signin' ? 'Connectez-vous pour suivre vos voyages et vos colis.' : 'Un compte suffit pour envoyer et pour transporter.'}</p>
            </div>

            {isDemo && (
              <>
                <Button variant="dark" size="lg" block icon="sparkle" loading={busy} onClick={demo}>
                  Entrer dans la démo
                </Button>
                <div className="divider">ou avec un e-mail</div>
              </>
            )}

            <div className="form">
              {mode === 'signup' && <Input label="Nom complet" autoComplete="name" required value={fullName} onChange={(e) => setFullName(e.target.value)} />}
              <Input label="Adresse e-mail" type="email" autoComplete="email" required value={email} onChange={(e) => setEmail(e.target.value)} />
              <Input
                label="Mot de passe"
                type="password"
                autoComplete={mode === 'signin' ? 'current-password' : 'new-password'}
                required
                hint={mode === 'signup' ? '8 caractères au minimum.' : undefined}
                value={password}
                onChange={(e) => setPassword(e.target.value)}
              />
              {error && <ErrorNote error={error} />}
              <Button type="submit" variant="primary" size="lg" block loading={busy}>
                {mode === 'signin' ? 'Se connecter' : 'Créer mon compte'}
              </Button>
            </div>

            <p className="auth-switch">
              {mode === 'signin' ? (
                <>
                  Pas encore de compte ? <Link to={`/inscription${location.search}`}>Créer un compte</Link>
                </>
              ) : (
                <>
                  Déjà inscrit ? <Link to={`/connexion${location.search}`}>Se connecter</Link>
                </>
              )}
            </p>
          </form>
        )}
      </section>
    </div>
  );
}

function OtpStep({ userId, email, onDone }: { userId: string; email: string; onDone: () => Promise<void> }) {
  const [digits, setDigits] = useState(['', '', '', '', '', '']);
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [sent, setSent] = useState(false);
  const refs = useRef<(HTMLInputElement | null)[]>([]);

  const verify = async (code: string) => {
    setBusy(true);
    setError(null);
    try {
      await api.auth.verifyOtp(userId, code);
      await onDone();
    } catch (e) {
      setError((e as Error).message);
      setDigits(['', '', '', '', '', '']);
      refs.current[0]?.focus();
    } finally {
      setBusy(false);
    }
  };

  const set = (i: number, v: string) => {
    const clean = v.replace(/\D/g, '');
    if (clean.length > 1) {
      const all = clean.slice(0, 6).split('');
      const next = [...digits];
      all.forEach((d, k) => (next[k] = d));
      setDigits(next);
      if (next.every(Boolean)) void verify(next.join(''));
      else refs.current[Math.min(all.length, 5)]?.focus();
      return;
    }
    const next = [...digits];
    next[i] = clean;
    setDigits(next);
    if (clean && i < 5) refs.current[i + 1]?.focus();
    if (next.every(Boolean)) void verify(next.join(''));
  };

  return (
    <div className="auth-card">
      <div>
        <h1>Vérifiez votre e-mail</h1>
        <p className="page-sub">
          Saisissez le code à 6 chiffres envoyé à <strong>{email}</strong>.
        </p>
      </div>
      <div className="otp">
        {digits.map((d, i) => (
          <input
            key={i}
            ref={(el) => {
              refs.current[i] = el;
            }}
            className="input"
            inputMode="numeric"
            autoComplete={i === 0 ? 'one-time-code' : 'off'}
            aria-label={`Chiffre ${i + 1}`}
            value={d}
            autoFocus={i === 0}
            disabled={busy}
            onChange={(e) => set(i, e.target.value)}
            onKeyDown={(e) => e.key === 'Backspace' && !digits[i] && i > 0 && refs.current[i - 1]?.focus()}
          />
        ))}
      </div>
      {isDemo && (
        <p className="notice">
          En démonstration, le code est toujours <strong className="kbd-code">{DEMO_OTP}</strong>.
        </p>
      )}
      {error && <ErrorNote error={error} />}
      <p className="auth-switch">
        {sent ? (
          'Un nouveau code est parti.'
        ) : (
          <button
            type="button"
            className="link"
            onClick={() => {
              void api.auth.resendOtp(email).then(() => setSent(true), (e: Error) => setError(e.message));
            }}
          >
            Renvoyer le code
          </button>
        )}
      </p>
    </div>
  );
}
