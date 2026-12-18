import { useEffect, useId, useRef, type ReactNode, type ButtonHTMLAttributes, type InputHTMLAttributes, type SelectHTMLAttributes, type TextareaHTMLAttributes } from 'react';
import { Link } from 'react-router';
import type { PackageRequest, RequestStatus, Trip, TripStatus, UserSummary, VerificationStatus } from '../api/types';
import { CITIES, COUNTRIES } from '../data/geo';
import { money } from '../data/currencies';
import { cityCode, cityPhoto, photoSrc, PHOTOS } from '../data/photos';
import { daysUntil, initials, kg, relativeDay, shortDate } from '../lib/format';
import { Icon, type IconName } from './icons';

// ---------------------------------------------------------------------------
// Boutons

type Variant = 'primary' | 'secondary' | 'ghost' | 'danger' | 'dark';
interface ButtonProps extends ButtonHTMLAttributes<HTMLButtonElement> {
  variant?: Variant;
  size?: 'sm' | 'md' | 'lg';
  icon?: IconName;
  iconRight?: IconName;
  loading?: boolean;
  to?: string;
  block?: boolean;
}

export function Button({ variant = 'secondary', size = 'md', icon, iconRight, loading, to, block, children, className = '', ...rest }: ButtonProps) {
  const cls = `btn btn-${variant} btn-${size}${block ? ' btn-block' : ''}${loading ? ' is-loading' : ''} ${className}`;
  const inner = (
    <>
      {loading ? <span className="spinner" aria-hidden="true" /> : icon && <Icon name={icon} size={size === 'sm' ? 16 : 18} />}
      {children && <span>{children}</span>}
      {iconRight && !loading && <Icon name={iconRight} size={size === 'sm' ? 16 : 18} />}
    </>
  );
  if (to) {
    return (
      <Link to={to} className={cls}>
        {inner}
      </Link>
    );
  }
  return (
    <button type="button" className={cls} disabled={loading || rest.disabled} {...rest}>
      {inner}
    </button>
  );
}

export function IconButton({ icon, label, badge, to, ...rest }: { icon: IconName; label: string; badge?: number; to?: string } & ButtonHTMLAttributes<HTMLButtonElement>) {
  const inner = (
    <>
      <Icon name={icon} size={20} />
      {badge ? <span className="dot-badge num">{badge > 9 ? '9+' : badge}</span> : null}
      <span className="visually-hidden">{label}</span>
    </>
  );
  if (to)
    return (
      <Link to={to} className="icon-btn" title={label}>
        {inner}
      </Link>
    );
  return (
    <button type="button" className="icon-btn" title={label} {...rest}>
      {inner}
    </button>
  );
}

// ---------------------------------------------------------------------------
// Champs

export function Field({ label, hint, error, children, htmlFor, optional }: { label: string; hint?: ReactNode; error?: string | null; children: ReactNode; htmlFor?: string; optional?: boolean }) {
  return (
    <div className={`field${error ? ' has-error' : ''}`}>
      <label className="field-label" htmlFor={htmlFor}>
        {label}
        {optional && <span className="field-optional">facultatif</span>}
      </label>
      {children}
      {error ? <p className="field-error">{error}</p> : hint ? <p className="field-hint">{hint}</p> : null}
    </div>
  );
}

export function Input({ label, hint, error, optional, suffix, ...rest }: InputHTMLAttributes<HTMLInputElement> & { label: string; hint?: ReactNode; error?: string | null; optional?: boolean; suffix?: ReactNode }) {
  const id = useId();
  return (
    <Field label={label} hint={hint} error={error} htmlFor={id} optional={optional}>
      <div className="control">
        <input id={id} className="input" {...rest} />
        {suffix && <span className="control-suffix">{suffix}</span>}
      </div>
    </Field>
  );
}

export function Textarea({ label, hint, error, optional, ...rest }: TextareaHTMLAttributes<HTMLTextAreaElement> & { label: string; hint?: ReactNode; error?: string | null; optional?: boolean }) {
  const id = useId();
  return (
    <Field label={label} hint={hint} error={error} htmlFor={id} optional={optional}>
      <textarea id={id} className="input textarea" {...rest} />
    </Field>
  );
}

export function Select({ label, hint, error, optional, children, ...rest }: SelectHTMLAttributes<HTMLSelectElement> & { label: string; hint?: ReactNode; error?: string | null; optional?: boolean }) {
  const id = useId();
  return (
    <Field label={label} hint={hint} error={error} htmlFor={id} optional={optional}>
      <div className="control control-select">
        <select id={id} className="input" {...rest}>
          {children}
        </select>
        <Icon name="chevronDown" size={16} className="select-chevron" />
      </div>
    </Field>
  );
}

/** Pays puis ville, avec les mêmes listes que l'appli mobile ; la ville reste libre. */
export function PlaceFields({
  label,
  country,
  city,
  onChange,
  required,
}: {
  label: string;
  country: string;
  city: string;
  onChange: (country: string, city: string) => void;
  required?: boolean;
}) {
  const listId = useId();
  const cities = CITIES[country] ?? [];
  return (
    <fieldset className="place">
      <legend className="field-label">{label}</legend>
      <div className="place-row">
        <div className="control control-select">
          <select className="input" aria-label={`${label} : pays`} value={country} required={required} onChange={(e) => onChange(e.target.value, '')}>
            <option value="">Pays</option>
            {COUNTRIES.map((c) => (
              <option key={c}>{c}</option>
            ))}
          </select>
          <Icon name="chevronDown" size={16} className="select-chevron" />
        </div>
        <input
          className="input"
          aria-label={`${label} : ville`}
          placeholder="Ville"
          list={listId}
          value={city}
          required={required}
          onChange={(e) => onChange(country, e.target.value)}
        />
        <datalist id={listId}>
          {cities.map((c) => (
            <option key={c} value={c} />
          ))}
        </datalist>
      </div>
    </fieldset>
  );
}

export function Segmented<T extends string>({ value, options, onChange, label }: { value: T; options: { value: T; label: string; count?: number }[]; onChange: (v: T) => void; label: string }) {
  return (
    <div className="segmented" role="tablist" aria-label={label}>
      {options.map((o) => (
        <button key={o.value} type="button" role="tab" aria-selected={value === o.value} className={value === o.value ? 'is-active' : ''} onClick={() => onChange(o.value)}>
          {o.label}
          {o.count ? <span className="segmented-count num">{o.count}</span> : null}
        </button>
      ))}
    </div>
  );
}

export function Chips({ options, value, onChange }: { options: string[]; value: string[]; onChange: (v: string[]) => void }) {
  return (
    <div className="chips">
      {options.map((o) => {
        const on = value.includes(o);
        return (
          <button key={o} type="button" aria-pressed={on} className={`chip${on ? ' is-on' : ''}`} onClick={() => onChange(on ? value.filter((x) => x !== o) : [...value, o])}>
            {on && <Icon name="check" size={14} />}
            {o}
          </button>
        );
      })}
    </div>
  );
}

// ---------------------------------------------------------------------------
// Personnes

const AVATAR_TONES = ['#17536d', '#9c3c17', '#1b6b4f', '#5b3f8c', '#8a5a00', '#0c3444', '#7a3015'];

export function Avatar({ name, url, size = 40, verified }: { name: string; url?: string | null; size?: number; verified?: boolean }) {
  const tone = AVATAR_TONES[[...name].reduce((n, c) => n + c.charCodeAt(0), 0) % AVATAR_TONES.length];
  return (
    <span className="avatar" style={{ width: size, height: size, fontSize: size * 0.38, background: url ? undefined : tone }}>
      {url ? <img src={url} alt="" /> : <span aria-hidden="true">{initials(name)}</span>}
      {verified && (
        <span className="avatar-check" title="Identité vérifiée" style={{ width: Math.max(14, size * 0.34), height: Math.max(14, size * 0.34) }}>
          <Icon name="check" size={Math.max(9, size * 0.22)} strokeWidth={3} />
        </span>
      )}
    </span>
  );
}

export function Rating({ value, count, compact }: { value: number; count: number; compact?: boolean }) {
  if (!count) return <span className="rating rating-new">Nouveau membre</span>;
  return (
    <span className="rating num">
      <Icon name="star" filled size={14} />
      {value.toFixed(1).replace('.', ',')}
      {!compact && <span className="rating-count">({count} avis)</span>}
    </span>
  );
}

export function PersonLine({ user, sub, to }: { user: UserSummary | null; sub?: ReactNode; to?: string }) {
  if (!user) return null;
  const inner = (
    <>
      <Avatar name={user.fullName} url={user.avatarUrl} size={40} verified={user.verificationStatus === 'approved'} />
      <span className="person-text">
        <span className="person-name">{user.fullName}</span>
        <span className="person-sub">{sub ?? <Rating value={user.ratingAvg} count={user.ratingCount} />}</span>
      </span>
    </>
  );
  return to ? (
    <Link to={to} className="person">
      {inner}
    </Link>
  ) : (
    <div className="person">{inner}</div>
  );
}

// ---------------------------------------------------------------------------
// Statuts

const REQUEST_LABEL: Record<RequestStatus, [string, string]> = {
  pending: ['En attente', 'warning'],
  accepted: ['Acceptée', 'anchor'],
  in_transit: ['En route', 'accent'],
  completed: ['Livrée', 'success'],
  rejected: ['Refusée', 'muted'],
  cancelled: ['Annulée', 'muted'],
};
const TRIP_LABEL: Record<TripStatus, [string, string]> = {
  active: ['Ouvert', 'success'],
  full: ['Complet', 'anchor'],
  completed: ['Terminé', 'muted'],
  cancelled: ['Annulé', 'muted'],
  expired: ['Passé', 'muted'],
};
export const requestLabel = (s: RequestStatus) => REQUEST_LABEL[s][0];

export function StatusPill({ request, trip }: { request?: RequestStatus; trip?: TripStatus }) {
  const [label, tone] = request ? REQUEST_LABEL[request] : TRIP_LABEL[trip!];
  return <span className={`pill pill-${tone}`}>{label}</span>;
}

export function VerifiedBadge({ status }: { status: VerificationStatus }) {
  if (status === 'approved')
    return (
      <span className="pill pill-anchor">
        <Icon name="shield" size={14} /> Identité vérifiée
      </span>
    );
  if (status === 'pending') return <span className="pill pill-warning">Vérification en cours</span>;
  return null;
}

// ---------------------------------------------------------------------------
// Trajet : la signature visuelle (deux codes, une ligne pointillée, un avion)

export function RouteLine({ from, to, size = 'md', light }: { from: string; to: string; size?: 'sm' | 'md' | 'lg'; light?: boolean }) {
  return (
    <div className={`route route-${size}${light ? ' route-light' : ''}`}>
      <div className="route-end">
        <span className="route-code">{cityCode(from)}</span>
        <span className="route-city">{from}</span>
      </div>
      <div className="route-track" aria-hidden="true">
        <span className="route-dot" />
        <span className="route-dash" />
        <Icon name="plane" size={size === 'lg' ? 22 : 16} className="route-plane" />
        <span className="route-dash" />
        <span className="route-dot" />
      </div>
      <div className="route-end route-end-right">
        <span className="route-code">{cityCode(to)}</span>
        <span className="route-city">{to}</span>
      </div>
    </div>
  );
}

export function CityVisual({ city, country, className = '', children }: { city: string; country?: string; className?: string; children?: ReactNode }) {
  const key = cityPhoto(city);
  return (
    <div className={`city-visual ${key ? 'has-photo' : 'is-type'} ${className}`}>
      {key ? (
        <img src={photoSrc(key, 800)} srcSet={`${photoSrc(key, 800)} 800w, ${photoSrc(key, 1600)} 1600w`} sizes="(max-width: 700px) 100vw, 480px" alt={PHOTOS[key].alt} loading="lazy" style={{ objectPosition: PHOTOS[key].position }} />
      ) : (
        <span className="city-visual-code" aria-hidden="true">
          {cityCode(city)}
        </span>
      )}
      <div className="city-visual-shade" />
      <div className="city-visual-caption">
        <span className="city-visual-city">{city}</span>
        {country && <span className="city-visual-country">{country}</span>}
      </div>
      {children}
    </div>
  );
}

export function TripCard({ trip, owner, to }: { trip: Trip; owner?: UserSummary | null; to: string }) {
  const d = daysUntil(trip.departureDate);
  const soon = d >= 0 && d <= 3;
  return (
    <Link to={to} className="trip-card">
      <CityVisual city={trip.arrivalCity} country={trip.arrivalCountry} className="trip-card-visual">
        <span className={`trip-card-when${soon ? ' is-soon' : ''}`}>{relativeDay(trip.departureDate)}</span>
      </CityVisual>
      <div className="trip-card-body">
        <RouteLine from={trip.departureCity} to={trip.arrivalCity} size="sm" />
        <div className="trip-card-facts">
          <span>
            <Icon name="calendar" size={15} /> {shortDate(trip.departureDate)} · {trip.departureTime}
          </span>
          <span>
            <Icon name="weight" size={15} /> {kg(trip.availableWeight)} libres
          </span>
        </div>
        <div className="trip-card-foot">
          {owner ? (
            <span className="trip-card-owner">
              <Avatar name={owner.fullName} url={owner.avatarUrl} size={28} verified={owner.verificationStatus === 'approved'} />
              <span>
                <span className="trip-card-owner-name">{owner.fullName.split(' ')[0]}</span>
                <Rating value={owner.ratingAvg} count={owner.ratingCount} compact />
              </span>
            </span>
          ) : (
            <StatusPill trip={trip.status} />
          )}
          <span className="trip-card-price">
            <strong className="num">{money(trip.pricePerKg, trip.currency)}</strong>
            <span>/kg</span>
          </span>
        </div>
      </div>
    </Link>
  );
}

export function RequestRow({ request, side, to }: { request: PackageRequest; side: 'sender' | 'traveler'; to: string }) {
  const other = side === 'sender' ? request.traveler : request.sender;
  const t = request.trip;
  return (
    <Link to={to} className="req-row">
      <span className="req-row-icon">
        <Icon name="box" size={20} />
      </span>
      <span className="req-row-main">
        <span className="req-row-title">
          {t ? `${t.departureCity} → ${request.city}` : request.city}
          <span className="req-row-ref num">{request.reference}</span>
        </span>
        <span className="req-row-sub">
          {kg(request.weight)} · {money(request.totalPrice, request.currency)}
          {other && ` · ${side === 'sender' ? 'avec' : 'de'} ${other.fullName}`}
        </span>
      </span>
      <StatusPill request={request.status} />
      <Icon name="chevronRight" size={18} className="req-row-chev" />
    </Link>
  );
}

// ---------------------------------------------------------------------------
// États

export function Empty({ icon = 'inbox', title, text, action }: { icon?: IconName; title: string; text?: ReactNode; action?: ReactNode }) {
  return (
    <div className="empty">
      <span className="empty-icon">
        <Icon name={icon} size={26} />
      </span>
      <h3>{title}</h3>
      {text && <p>{text}</p>}
      {action}
    </div>
  );
}

export function ErrorNote({ error, onRetry }: { error: Error | string; onRetry?: () => void }) {
  return (
    <div className="error-note" role="alert">
      <span>{typeof error === 'string' ? error : error.message}</span>
      {onRetry && (
        <Button size="sm" variant="ghost" icon="refresh" onClick={onRetry}>
          Réessayer
        </Button>
      )}
    </div>
  );
}

export function Skeleton({ h = 16, w = '100%', r = 8 }: { h?: number; w?: number | string; r?: number }) {
  return <span className="skeleton" style={{ height: h, width: w, borderRadius: r }} />;
}

export function CardsSkeleton({ n = 3 }: { n?: number }) {
  return (
    <div className="trip-grid">
      {Array.from({ length: n }, (_, i) => (
        <div key={i} className="trip-card is-skeleton">
          <Skeleton h={150} r={0} />
          <div className="trip-card-body">
            <Skeleton h={22} w="70%" />
            <Skeleton h={14} w="50%" />
            <Skeleton h={28} />
          </div>
        </div>
      ))}
    </div>
  );
}

export function Card({ children, className = '', title, action }: { children: ReactNode; className?: string; title?: ReactNode; action?: ReactNode }) {
  return (
    <section className={`card ${className}`}>
      {(title || action) && (
        <header className="card-head">
          {title && <h2 className="card-title">{title}</h2>}
          {action}
        </header>
      )}
      {children}
    </section>
  );
}

export function PageHead({ title, sub, back, actions }: { title: ReactNode; sub?: ReactNode; back?: string; actions?: ReactNode }) {
  return (
    <header className="page-head">
      <div>
        {back && (
          <Link to={back} className="back-link">
            <Icon name="arrowLeft" size={16} /> Retour
          </Link>
        )}
        <h1 className="page-title">{title}</h1>
        {sub && <p className="page-sub">{sub}</p>}
      </div>
      {actions && <div className="page-actions">{actions}</div>}
    </header>
  );
}

// ---------------------------------------------------------------------------
// Fenêtre modale (dialog natif : focus, Échap et fond gérés par le navigateur)

export function Dialog({ open, onClose, title, children, footer }: { open: boolean; onClose: () => void; title: string; children: ReactNode; footer?: ReactNode }) {
  const ref = useRef<HTMLDialogElement>(null);
  useEffect(() => {
    const d = ref.current;
    if (!d) return;
    if (open && !d.open) d.showModal();
    if (!open && d.open) d.close();
  }, [open]);
  return (
    <dialog ref={ref} className="dialog" onClose={onClose} onClick={(e) => e.target === ref.current && onClose()}>
      <div className="dialog-inner">
        <header className="dialog-head">
          <h2>{title}</h2>
          <IconButton icon="x" label="Fermer" onClick={onClose} />
        </header>
        <div className="dialog-body">{children}</div>
        {footer && <footer className="dialog-foot">{footer}</footer>}
      </div>
    </dialog>
  );
}

export function Stat({ label, value, sub }: { label: string; value: ReactNode; sub?: ReactNode }) {
  return (
    <div className="stat">
      <span className="stat-label">{label}</span>
      <span className="stat-value num">{value}</span>
      {sub && <span className="stat-sub">{sub}</span>}
    </div>
  );
}
