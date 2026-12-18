// Icônes au trait (1,75 px), dessinées sur une grille de 24.
import type { SVGProps } from 'react';

const P = {
  home: 'M3.5 10.5 12 3.8l8.5 6.7V20a1 1 0 0 1-1 1h-5v-6.2h-5V21h-5a1 1 0 0 1-1-1z',
  search: 'M10.8 18.1a7.3 7.3 0 1 0 0-14.6 7.3 7.3 0 0 0 0 14.6ZM16.1 16.1 21 21',
  plane: 'M10.2 21.2 12.6 14H17l2 2.6h1.6L19.3 12l1.3-4.6H19l-2 2.6h-4.4l-2.4-7.2H8.3l1.3 7.2H5.4L4 8.2H2.6l.9 3.8-.9 3.8H4l1.4-1.8h4.2l-1.3 7.2z',
  box: 'M21 8 12 3 3 8m18 0v8.2L12 21m9-13-9 5m0 8-9-4.8V8m9 13v-8M3 8l9 5M7.5 5.5l9 5',
  chat: 'M20.5 12.2c0 4.3-3.8 7.8-8.5 7.8-1.2 0-2.4-.2-3.4-.6L3.5 20.5l1.4-3.9a7.4 7.4 0 0 1-1.4-4.4C3.5 7.9 7.3 4.4 12 4.4s8.5 3.5 8.5 7.8Z',
  bell: 'M6 9.5a6 6 0 1 1 12 0c0 6 2.5 7.8 2.5 7.8h-17S6 15.5 6 9.5Zm4.2 10.7a2 2 0 0 0 3.6 0',
  user: 'M12 12.2a4.4 4.4 0 1 0 0-8.8 4.4 4.4 0 0 0 0 8.8Zm-8 8.6c.8-3.6 4-6 8-6s7.2 2.4 8 6',
  plus: 'M12 5v14M5 12h14',
  arrowRight: 'M5 12h14m-5.5-5.5L19 12l-5.5 5.5',
  arrowLeft: 'M19 12H5m5.5-5.5L5 12l5.5 5.5',
  chevronRight: 'm9.5 6 6 6-6 6',
  chevronDown: 'm6 9.5 6 6 6-6',
  calendar: 'M4 7.5a2 2 0 0 1 2-2h12a2 2 0 0 1 2 2V19a2 2 0 0 1-2 2H6a2 2 0 0 1-2-2zm0 3h16M8.5 3.5v4m7-4v4',
  weight: 'M7.2 8.5h9.6l2.7 11.5H4.5zM9.6 8.5a2.4 2.4 0 1 1 4.8 0',
  pin: 'M12 21s-7-5.8-7-11.4a7 7 0 1 1 14 0C19 15.2 12 21 12 21Zm0-8.8a2.6 2.6 0 1 0 0-5.2 2.6 2.6 0 0 0 0 5.2Z',
  star: 'm12 3.6 2.6 5.3 5.8.8-4.2 4.1 1 5.8-5.2-2.7-5.2 2.7 1-5.8-4.2-4.1 5.8-.8z',
  shield: 'M12 3 4.5 6v5.6c0 4.6 3.2 8.2 7.5 9.4 4.3-1.2 7.5-4.8 7.5-9.4V6zm-3.2 9 2.3 2.3 4.2-4.6',
  check: 'm5 12.5 4.5 4.5L19 7.5',
  x: 'M6 6l12 12M18 6 6 18',
  send: 'M4.5 12 3 4l18 8-18 8 1.5-8Zm0 0h7',
  logout: 'M9 20.5H5.5a1.5 1.5 0 0 1-1.5-1.5V5a1.5 1.5 0 0 1 1.5-1.5H9M16 16.5l4.5-4.5L16 7.5M20.5 12H9',
  lock: 'M6.5 10.5h11a1.5 1.5 0 0 1 1.5 1.5v7.5a1.5 1.5 0 0 1-1.5 1.5h-11A1.5 1.5 0 0 1 5 19.5V12a1.5 1.5 0 0 1 1.5-1.5Zm2-.5V7.2a3.5 3.5 0 0 1 7 0V10',
  flag: 'M5 21V4.5m0 0h11.5l-2 4 2 4H5',
  ban: 'M12 21a9 9 0 1 0 0-18 9 9 0 0 0 0 18ZM5.6 5.6l12.8 12.8',
  copy: 'M9 9h10.5v11.5H9zM15 9V3.5H4.5V15H9',
  camera: 'M4 8.5a1.5 1.5 0 0 1 1.5-1.5h2.3L9.5 4.5h5L16.2 7h2.3A1.5 1.5 0 0 1 20 8.5v10a1.5 1.5 0 0 1-1.5 1.5h-13A1.5 1.5 0 0 1 4 18.5zM12 16.5a3.5 3.5 0 1 0 0-7 3.5 3.5 0 0 0 0 7Z',
  clock: 'M12 21a9 9 0 1 0 0-18 9 9 0 0 0 0 18Zm0-13.5V12l3 2',
  refresh: 'M20 11.5A8 8 0 0 0 6 6.6L4 8.5m0-5v5h5M4 12.5a8 8 0 0 0 14 4.9l2-1.9m0 5v-5h-5',
  truck: 'M3 6.5h11v10H3zm11 3.5h3.8l3.2 3.4v3.1h-7M7 19a1.8 1.8 0 1 0 0-3.6A1.8 1.8 0 0 0 7 19Zm10.5 0a1.8 1.8 0 1 0 0-3.6 1.8 1.8 0 0 0 0 3.6Z',
  key: 'M14.5 9.5a5 5 0 1 0-4 4.9L12 16h2v2h2v2.5h4.5V18l-6.3-6.3a5 5 0 0 0 .3-2.2ZM8.5 9.5h.01',
  edit: 'M4 20h4L19 9l-4-4L4 16zm9.5-13.5 4 4',
  trash: 'M4.5 6.5h15M9.5 6.5V4h5v2.5m-8 0 1 13.5h9l1-13.5',
  dots: 'M5 12h.01M12 12h.01M19 12h.01',
  sparkle: 'M12 3.5 13.8 10l6.7 2-6.7 2L12 20.5 10.2 14l-6.7-2 6.7-2z',
  phone: 'M7.5 3.5h3l1.5 4-2 1.5a11 11 0 0 0 5 5l1.5-2 4 1.5v3a2 2 0 0 1-2.2 2A17 17 0 0 1 5.5 5.7a2 2 0 0 1 2-2.2Z',
  globe: 'M12 21a9 9 0 1 0 0-18 9 9 0 0 0 0 18Zm-9-9h18M12 3c2.5 2.6 3.7 5.6 3.7 9s-1.2 6.4-3.7 9c-2.5-2.6-3.7-5.6-3.7-9S9.5 5.6 12 3Z',
  filter: 'M4 6h16M7 12h10M10 18h4',
  inbox: 'M3.5 13.5 6 5.5h12l2.5 8V19a1.5 1.5 0 0 1-1.5 1.5H5A1.5 1.5 0 0 1 3.5 19zm0 0H8l1.5 2.5h5L16 13.5h4.5',
  swap: 'M7 4 3.5 7.5 7 11M3.5 7.5h13M17 13l3.5 3.5L17 20m3.5-3.5h-13',
} as const;

export type IconName = keyof typeof P;

export function Icon({
  name,
  size = 20,
  filled = false,
  ...rest
}: { name: IconName; size?: number; filled?: boolean } & SVGProps<SVGSVGElement>) {
  return (
    <svg
      width={size}
      height={size}
      viewBox="0 0 24 24"
      fill={filled ? 'currentColor' : 'none'}
      stroke={filled ? 'none' : 'currentColor'}
      strokeWidth={1.75}
      strokeLinecap="round"
      strokeLinejoin="round"
      aria-hidden="true"
      {...rest}
    >
      <path d={P[name]} />
    </svg>
  );
}

export function Logo({ size = 28 }: { size?: number }) {
  return (
    <svg width={size} height={size} viewBox="0 0 32 32" aria-hidden="true">
      <defs>
        <linearGradient id="ta-logo" x1="0" y1="0" x2="1" y2="1">
          <stop offset="0" stopColor="#f37b4c" />
          <stop offset="1" stopColor="#c44d1d" />
        </linearGradient>
      </defs>
      <rect width="32" height="32" rx="9" fill="url(#ta-logo)" />
      <path d="M8 22c4.6-1.3 9.4-5.4 12.2-10.6" fill="none" stroke="#fff" strokeWidth="1.9" strokeLinecap="round" strokeDasharray="0.1 3.4" />
      <circle cx="8" cy="22" r="2.5" fill="#fff" />
      <path d="m18.6 9 6-1.4-1.3 6-1.6-3.1z" fill="#fff" />
    </svg>
  );
}
