const dayFmt = new Intl.DateTimeFormat('fr-FR', { weekday: 'short', day: 'numeric', month: 'short' });
const longFmt = new Intl.DateTimeFormat('fr-FR', { weekday: 'long', day: 'numeric', month: 'long' });
const timeFmt = new Intl.DateTimeFormat('fr-FR', { hour: '2-digit', minute: '2-digit' });

const startOfDay = (d: Date) => new Date(d.getFullYear(), d.getMonth(), d.getDate());

export function daysUntil(iso: string) {
  const ms = startOfDay(new Date(iso)).getTime() - startOfDay(new Date()).getTime();
  return Math.round(ms / 86400000);
}

export function shortDate(iso: string) {
  return dayFmt.format(new Date(iso)).replace('.', '');
}

export function longDate(iso: string) {
  const s = longFmt.format(new Date(iso));
  return s.charAt(0).toUpperCase() + s.slice(1);
}

export function relativeDay(iso: string) {
  const d = daysUntil(iso);
  if (d === 0) return "Aujourd'hui";
  if (d === 1) return 'Demain';
  if (d > 1 && d < 7) return `Dans ${d} jours`;
  return shortDate(iso);
}

export function ago(iso: string) {
  const s = Math.max(1, Math.round((Date.now() - new Date(iso).getTime()) / 1000));
  if (s < 60) return "à l'instant";
  const m = Math.round(s / 60);
  if (m < 60) return `il y a ${m} min`;
  const h = Math.round(m / 60);
  if (h < 24) return `il y a ${h} h`;
  const d = Math.round(h / 24);
  if (d < 7) return `il y a ${d} j`;
  return shortDate(iso);
}

export const clock = (iso: string) => timeFmt.format(new Date(iso));

export const kg = (n: number) => `${new Intl.NumberFormat('fr-FR', { maximumFractionDigits: 1 }).format(n)}\u202fkg`;

export function initials(name: string) {
  return name
    .split(/\s+/)
    .filter(Boolean)
    .slice(0, 2)
    .map((p) => p[0]!.toUpperCase())
    .join('');
}

export const firstName = (name: string) => name.split(/\s+/)[0] ?? name;
