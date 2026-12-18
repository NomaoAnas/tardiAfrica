// Deux façons de parler à l'API, avec la même interface :
// - le vrai serveur Node (fetch + Socket.IO) quand PUBLIC_API_URL est défini ;
// - un serveur de démonstration qui tourne dans le navigateur, sinon.

import { ApiError } from './types';

export type Method = 'GET' | 'POST' | 'PATCH' | 'DELETE';
export interface CallOptions {
  query?: Record<string, string | number | boolean | undefined | null>;
  body?: unknown;
  form?: FormData;
}
export type Listener = (payload: any) => void;

export interface Transport {
  readonly mode: 'demo' | 'live';
  call<T>(method: Method, path: string, opts?: CallOptions): Promise<T>;
  /** Abonnement temps réel (message:new, conversation:updated, notification:new…). */
  on(event: string, cb: Listener): () => void;
  emit(event: string, payload: unknown): void;
  setToken(token: string | null): void;
  getToken(): string | null;
}

const TOKEN_KEY = 'tardiafrica-token';

export function readToken(prefix: string) {
  try {
    return localStorage.getItem(`${TOKEN_KEY}-${prefix}`);
  } catch {
    return null;
  }
}
export function writeToken(prefix: string, token: string | null) {
  try {
    if (token) localStorage.setItem(`${TOKEN_KEY}-${prefix}`, token);
    else localStorage.removeItem(`${TOKEN_KEY}-${prefix}`);
  } catch {
    /* navigation privée : la session reste en mémoire */
  }
}

export class LiveTransport implements Transport {
  readonly mode = 'live' as const;
  private token = readToken('live');
  private socket: any = null;
  private listeners = new Map<string, Set<Listener>>();
  private joined = new Set<string>();

  constructor(private baseUrl: string) {
    this.baseUrl = baseUrl.replace(/\/$/, '');
    if (this.token) void this.connect();
  }

  getToken() {
    return this.token;
  }

  setToken(token: string | null) {
    this.token = token;
    writeToken('live', token);
    this.socket?.disconnect();
    this.socket = null;
    if (token) void this.connect();
  }

  private async connect() {
    const { io } = await import('socket.io-client');
    const socket = io(this.baseUrl, { auth: { token: this.token }, transports: ['websocket', 'polling'] });
    this.socket = socket;
    socket.onAny((event: string, payload: unknown) => this.listeners.get(event)?.forEach((cb) => cb(payload)));
    socket.on('connect', () => this.joined.forEach((id) => socket.emit('conversation:join', id)));
  }

  on(event: string, cb: Listener) {
    if (!this.listeners.has(event)) this.listeners.set(event, new Set());
    this.listeners.get(event)!.add(cb);
    return () => this.listeners.get(event)?.delete(cb);
  }

  emit(event: string, payload: unknown) {
    if (event === 'conversation:join') this.joined.add(String(payload));
    if (event === 'conversation:leave') this.joined.delete(String(payload));
    this.socket?.emit(event, payload);
  }

  async call<T>(method: Method, path: string, opts: CallOptions = {}): Promise<T> {
    const url = new URL(`${this.baseUrl}/api${path}`);
    for (const [k, v] of Object.entries(opts.query ?? {})) if (v !== undefined && v !== null && v !== '') url.searchParams.set(k, String(v));
    const headers: Record<string, string> = { Accept: 'application/json' };
    if (this.token) headers.Authorization = `Bearer ${this.token}`;
    let body: BodyInit | undefined;
    if (opts.form) body = opts.form;
    else if (opts.body !== undefined) {
      headers['Content-Type'] = 'application/json';
      body = JSON.stringify(opts.body);
    }
    let res: Response;
    try {
      res = await fetch(url, { method, headers, body });
    } catch {
      throw new ApiError('Le serveur ne répond pas. Vérifiez votre connexion et réessayez.', 0);
    }
    const data = res.status === 204 ? {} : await res.json().catch(() => ({}));
    if (!res.ok) {
      if (res.status === 401 && this.token && !path.startsWith('/auth/sign')) this.setToken(null);
      throw new ApiError(data?.error?.message ?? 'Une erreur est survenue.', res.status);
    }
    return data as T;
  }
}
