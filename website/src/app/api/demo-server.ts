// Serveur de démonstration : il reproduit les routes et les règles de l'API
// Node (server/src) dans le navigateur, sur des données d'exemple gardées en
// localStorage. Rien ne part sur Internet.

import { readToken, writeToken, type CallOptions, type Listener, type Method, type Transport } from './transport';
import {
  ApiError,
  type Conversation,
  type Message,
  type Notification,
  type PackageRequest,
  type Profile,
  type RequestStatus,
  type Review,
  type Trip,
  type UserSummary,
  type VerificationRequest,
} from './types';

export const DEMO_EMAIL = 'aminata@demo.tardiafrica.app';
export const DEMO_PASSWORD = 'tardi2026';
export const DEMO_OTP = '123456';

const KEY = 'tardiafrica-demo-v3';
const ME = 'u-aminata';

interface UserRow extends Profile {
  password: string;
  blocked: string[];
}
interface RequestRow extends Omit<PackageRequest, 'trip' | 'sender' | 'traveler' | 'deliveryCode'> {
  code: string | null;
  attempts: number;
}
interface ConversationRow {
  id: string;
  p1: string;
  p2: string;
  tripId: string | null;
  lastMessage: string | null;
  lastMessageAt: string | null;
  lastSenderId: string | null;
  unread1: number;
  unread2: number;
  createdAt: string;
}
interface NotificationRow extends Notification {
  userId: string;
}
interface State {
  users: Record<string, UserRow>;
  trips: Record<string, Trip>;
  requests: Record<string, RequestRow>;
  conversations: Record<string, ConversationRow>;
  messages: Record<string, Message[]>;
  notifications: NotificationRow[];
  reviews: Review[];
  verifications: VerificationRequest[];
  pendingOtp: Record<string, string>;
  seq: number;
}

// ---------------------------------------------------------------------------
// Données d'exemple

const iso = (d: Date) => d.toISOString();
const day = (n: number) => {
  const d = new Date();
  d.setUTCHours(0, 0, 0, 0);
  d.setUTCDate(d.getUTCDate() + n);
  return d;
};
const minutesAgo = (n: number) => iso(new Date(Date.now() - n * 60_000));
const round = (n: number) => Math.round(n * 1000) / 1000;

function seed(): State {
  const s: State = {
    users: {},
    trips: {},
    requests: {},
    conversations: {},
    messages: {},
    notifications: [],
    reviews: [],
    verifications: [],
    pendingOtp: {},
    seq: 100,
  };

  const user = (
    id: string,
    fullName: string,
    email: string,
    phone: string,
    publicId: string,
    country: string,
    city: string,
    ratingAvg: number,
    ratingCount: number,
    verificationStatus: Profile['verificationStatus'] = 'none',
  ) => {
    s.users[id] = {
      id,
      userId: id,
      publicId,
      fullName,
      email,
      phone,
      avatarUrl: null,
      country,
      city,
      role: 'user',
      isVerified: true,
      verificationStatus,
      ratingAvg,
      ratingCount,
      createdAt: iso(day(-200 - ratingCount * 3)),
      password: DEMO_PASSWORD,
      blocked: [],
    };
  };

  user(ME, 'Aminata Diallo', DEMO_EMAIL, '+33 6 12 34 56 78', 'aminata.d', 'France', 'Paris', 4.8, 23, 'approved');
  user('u-moussa', 'Moussa Traoré', 'moussa@demo.tardiafrica.app', '+33 7 45 11 20 98', 'moussa.t', 'France', 'Paris', 4.9, 41, 'approved');
  user('u-fatou', 'Fatou Ndiaye', 'fatou@demo.tardiafrica.app', '+221 77 640 12 33', 'fatou.nd', 'Sénégal', 'Dakar', 4.6, 12, 'approved');
  user('u-kofi', 'Kofi Mensah', 'kofi@demo.tardiafrica.app', '+44 7700 900 412', 'kofi.m', 'Royaume-Uni', 'Londres', 4.7, 18, 'pending');
  user('u-yasmine', 'Yasmine Ben Ali', 'yasmine@demo.tardiafrica.app', '+216 22 418 703', 'yasmine.ba', 'Tunisie', 'Tunis', 5, 7, 'approved');
  user('u-ibrahim', 'Ibrahim Keïta', 'ibrahim@demo.tardiafrica.app', '+223 76 22 90 14', 'ibrahim.k', 'Mali', 'Bamako', 4.4, 9);
  user('u-chloe', 'Chloé Kouassi', 'chloe@demo.tardiafrica.app', '+1 514 555 0182', 'chloe.k', 'Canada', 'Montréal', 4.8, 15, 'approved');
  user('u-hamid', 'Hamid Ousmane', 'hamid@demo.tardiafrica.app', '+227 90 41 22 08', 'hamid.o', 'Niger', 'Niamey', 4.5, 6);

  const trip = (
    id: string,
    ownerId: string,
    from: [string, string],
    to: [string, string],
    o: {
      inDays: number;
      time: string;
      kg: number;
      price: number;
      currency: string;
      description?: string;
      dropZone?: string;
      types?: string[];
      status?: Trip['status'];
    },
  ) => {
    const date = day(o.inDays);
    const deadline = new Date(date);
    deadline.setUTCDate(deadline.getUTCDate() - 2);
    s.trips[id] = {
      id,
      ownerId,
      departureCountry: from[0],
      departureCity: from[1],
      arrivalCountry: to[0],
      arrivalCity: to[1],
      departureDate: iso(date),
      departureTime: o.time,
      availableWeight: o.kg,
      pricePerKg: o.price,
      currency: o.currency,
      description: o.description ?? null,
      requestDeadline: iso(deadline),
      dropZone: o.dropZone ?? null,
      acceptedPackageTypes: o.types ?? [],
      status: o.status ?? 'active',
      createdAt: iso(day(-((Math.abs(o.inDays) % 6) + 1))),
    };
  };

  trip('t-paris-dakar', 'u-moussa', ['France', 'Paris'], ['Sénégal', 'Dakar'], {
    inDays: 4, time: '10:35', kg: 18, price: 8, currency: 'eur',
    description: "Vol direct. Je récupère les colis à Château-Rouge jusqu'à la veille du départ.",
    dropZone: 'Paris 18e, métro Château-Rouge', types: ['Documents', 'Vêtements', 'Électronique'],
  });
  trip('t-london-accra', 'u-kofi', ['Royaume-Uni', 'Londres'], ['Ghana', 'Accra'], {
    inDays: 6, time: '21:10', kg: 9.5, price: 7, currency: 'gbp',
    description: 'Heathrow → Kotoka. Pas de liquides ni de nourriture périssable.',
    dropZone: 'Peckham, Londres', types: ['Documents', 'Vêtements'],
  });
  trip('t-dakar-paris', 'u-fatou', ['Sénégal', 'Dakar'], ['France', 'Paris'], {
    inDays: 9, time: '23:55', kg: 10, price: 5000, currency: 'fcfa',
    description: 'Je peux prendre des produits secs bien emballés (thiakry, bissap séché).',
    dropZone: 'Dakar, Sacré-Cœur 3', types: ['Alimentation sèche', 'Vêtements'],
  });
  trip('t-tunis-niamey', 'u-yasmine', ['Tunisie', 'Tunis'], ['Niger', 'Niamey'], {
    inDays: 11, time: '06:40', kg: 8, price: 25, currency: 'tnd',
    description: 'Escale à Ouagadougou. Livraison au centre-ville de Niamey.',
    dropZone: 'Tunis, Lac 2', types: ['Documents', 'Médicaments (avec ordonnance)'],
  });
  trip('t-montreal-abidjan', 'u-chloe', ['Canada', 'Montréal'], ["Côte d'Ivoire", 'Abidjan'], {
    inDays: 14, time: '18:20', kg: 23, price: 12, currency: 'cad',
    description: 'Une valise entière disponible. Idéal pour vêtements et chaussures.',
    dropZone: 'Montréal, Côte-des-Neiges', types: ['Vêtements', 'Chaussures', 'Livres'],
  });
  trip('t-bamako-paris', 'u-ibrahim', ['Mali', 'Bamako'], ['France', 'Paris'], {
    inDays: 3, time: '01:15', kg: 6, price: 6000, currency: 'xof',
    dropZone: 'Bamako, ACI 2000', types: ['Documents'],
  });
  trip('t-niamey-tunis', 'u-hamid', ['Niger', 'Niamey'], ['Tunisie', 'Tunis'], {
    inDays: 17, time: '14:00', kg: 15, price: 4000, currency: 'xof',
    description: 'Étudiant, je rentre à Tunis pour le semestre. Colis légers de préférence.',
    dropZone: 'Niamey, Plateau', types: ['Vêtements', 'Documents', 'Alimentation sèche'],
  });
  trip('t-lyon-casa', 'u-moussa', ['France', 'Lyon'], ['Maroc', 'Casablanca'], {
    inDays: 21, time: '07:50', kg: 9, price: 6, currency: 'eur',
    dropZone: 'Lyon, Part-Dieu', types: ['Documents', 'Électronique'],
  });
  trip('t-paris-marrakech', 'u-yasmine', ['France', 'Paris'], ['Maroc', 'Marrakech'], {
    inDays: 7, time: '15:25', kg: 11, price: 7, currency: 'eur',
    description: 'Vol Orly → Menara. Je peux livrer dans la médina.',
    dropZone: 'Paris 13e, place d’Italie', types: ['Vêtements', 'Cosmétiques', 'Documents'],
  });
  trip('t-paris-lagos', 'u-kofi', ['France', 'Paris'], ['Nigeria', 'Lagos'], {
    inDays: 12, time: '13:45', kg: 20, price: 9, currency: 'eur',
    description: 'Escale à Accra. Remise en main propre à Lekki ou Victoria Island.',
    dropZone: 'Paris, gare du Nord', types: ['Électronique', 'Vêtements', 'Documents'],
  });
  trip('t-me-paris-abidjan', ME, ['France', 'Paris'], ["Côte d'Ivoire", 'Abidjan'], {
    inDays: 8, time: '11:05', kg: 9, price: 9, currency: 'eur',
    description: 'Je rentre pour les fêtes. Dépôt possible le soir après 19h.',
    dropZone: 'Saint-Denis, Basilique', types: ['Vêtements', 'Documents', 'Cosmétiques'],
  });
  trip('t-me-abidjan-paris', ME, ["Côte d'Ivoire", 'Abidjan'], ['France', 'Paris'], {
    inDays: 24, time: '22:40', kg: 10, price: 6500, currency: 'fcfa',
    dropZone: 'Abidjan, Cocody Riviera', types: ['Alimentation sèche', 'Vêtements'],
  });
  trip('t-me-past', ME, ['France', 'Paris'], ['Sénégal', 'Dakar'], {
    inDays: -30, time: '09:00', kg: 4, price: 8, currency: 'eur', status: 'completed', types: ['Documents'],
  });

  const request = (
    id: string,
    tripId: string,
    senderId: string,
    weight: number,
    description: string,
    to: [string, string, string?],
    o: { status?: RequestStatus; hoursAgo: number; recipient?: [string, string]; code?: string },
  ) => {
    const t = s.trips[tripId]!;
    const created = minutesAgo(o.hoursAgo * 60);
    const status = o.status ?? 'pending';
    const events: PackageRequest['events'] = [{ status: 'pending', at: created, by: senderId, note: null }];
    const step = (st: RequestStatus, h: number, by: string) => events.push({ status: st, at: minutesAgo(h * 60), by, note: null });
    if (['accepted', 'in_transit', 'completed'].includes(status)) step('accepted', o.hoursAgo - 1, t.ownerId);
    if (['in_transit', 'completed'].includes(status)) step('in_transit', o.hoursAgo - 2, t.ownerId);
    if (status === 'completed') step('completed', o.hoursAgo - 3, t.ownerId);
    if (status === 'rejected') step('rejected', o.hoursAgo - 2, t.ownerId);
    s.requests[id] = {
      id,
      reference: `TA-${id.replace(/[^a-z0-9]/gi, '').toUpperCase().padEnd(8, 'K').slice(-8)}`,
      tripId,
      tripOwnerId: t.ownerId,
      senderId,
      weight,
      description,
      country: to[0],
      city: to[1],
      neighborhood: to[2] ?? null,
      recipientName: o.recipient?.[0] ?? null,
      recipientPhone: o.recipient?.[1] ?? null,
      pricePerKg: t.pricePerKg,
      currency: t.currency,
      totalPrice: round(t.pricePerKg * weight),
      status,
      events,
      code: o.code ?? (['accepted', 'in_transit'].includes(status) ? '482913' : null),
      attempts: 0,
      createdAt: created,
      updatedAt: events[events.length - 1]!.at,
    };
  };

  request('r-me-accra', 't-london-accra', ME, 2.5, 'Deux robes en wax et un sac à main pour ma tante.', ['Ghana', 'Accra', 'Osu'], {
    status: 'accepted', hoursAgo: 30, recipient: ['Akosua Mensah', '+233 24 410 7781'], code: '305177',
  });
  request('r-me-niamey', 't-tunis-niamey', ME, 1, "Dossier d'inscription universitaire (documents originaux).", ['Niger', 'Niamey', 'Plateau'], { hoursAgo: 4 });
  request('r-me-abidjan', 't-montreal-abidjan', ME, 4, 'Paire de baskets et livres scolaires.', ["Côte d'Ivoire", 'Abidjan', 'Yopougon'], { status: 'rejected', hoursAgo: 52 });
  request('r-in-moussa', 't-me-paris-abidjan', 'u-moussa', 3, 'Téléphone neuf dans sa boîte, avec son chargeur.', ["Côte d'Ivoire", 'Abidjan', 'Marcory'], {
    hoursAgo: 2, recipient: ['Seydou Traoré', '+225 07 08 12 44 90'],
  });
  request('r-in-chloe', 't-me-paris-abidjan', 'u-chloe', 5, 'Vêtements pour enfants, sac fermé.', ["Côte d'Ivoire", 'Abidjan', 'Cocody'], { status: 'in_transit', hoursAgo: 20 });
  request('r-in-ibrahim', 't-me-paris-abidjan', 'u-ibrahim', 1.5, 'Médicaments avec ordonnance.', ["Côte d'Ivoire", 'Bouaké'], { hoursAgo: 1 });
  request('r-in-fatou', 't-me-past', 'u-fatou', 2, 'Papiers administratifs.', ['Sénégal', 'Dakar'], { status: 'completed', hoursAgo: 800 });

  const review = (id: string, requestId: string, authorId: string, targetId: string, rating: number, comment: string, role: Review['role'], hoursAgo: number) =>
    s.reviews.push({ id, requestId, authorId, targetId, rating, comment, role, author: null, createdAt: minutesAgo(hoursAgo * 60) });
  review('v1', 'r-in-fatou', 'u-fatou', ME, 5, 'Très sérieuse, papiers remis en main propre le jour même. Merci !', 'sender', 700);
  review('v2', 'x1', 'u-moussa', 'u-kofi', 5, 'Ponctuel et très soigneux avec le colis.', 'sender', 900);
  review('v3', 'x2', 'u-chloe', 'u-moussa', 5, 'Moussa a été parfait du début à la fin, je recommande.', 'sender', 400);
  review('v4', 'x3', 'u-hamid', 'u-yasmine', 5, 'Communication claire, livraison rapide à Niamey.', 'sender', 1200);
  review('v5', 'x4', ME, 'u-kofi', 4, 'Bon contact, un peu de retard au point de dépôt.', 'sender', 2000);

  const conv = (id: string, other: string, tripId: string, lines: [string, string, number][], unreadForMe = 0) => {
    const [p1, p2] = [ME, other].sort() as [string, string];
    s.messages[id] = lines.map(([senderId, content, ago], i) => ({
      id: `${id}-m${i}`,
      conversationId: id,
      senderId,
      content,
      type: 'text',
      isRead: i < lines.length - unreadForMe,
      readAt: null,
      createdAt: minutesAgo(ago),
    }));
    const last = s.messages[id]![s.messages[id]!.length - 1]!;
    s.conversations[id] = {
      id,
      p1,
      p2,
      tripId,
      lastMessage: last.content,
      lastMessageAt: last.createdAt,
      lastSenderId: last.senderId,
      unread1: p1 === ME ? unreadForMe : 0,
      unread2: p2 === ME ? unreadForMe : 0,
      createdAt: minutesAgo(3 * 24 * 60),
    };
  };
  conv('c-kofi', 'u-kofi', 't-london-accra', [
    [ME, "Bonjour Kofi, j'ai envoyé une demande pour 2,5 kg vers Accra.", 1500],
    ['u-kofi', 'Hello Aminata ! Je l’ai acceptée. Tu peux déposer samedi à Peckham ?', 1420],
    [ME, 'Parfait, samedi vers 15 h, ça te va ?', 1400],
    ['u-kofi', "Ça marche, je t'envoie l'adresse exacte vendredi.", 95],
  ], 1);
  conv('c-moussa', 'u-moussa', 't-me-paris-abidjan', [
    ['u-moussa', 'Salut ! Le téléphone est bien emballé, la facture est dans la boîte.', 130],
    ['u-moussa', 'Tu peux le remettre à mon cousin Seydou à Marcory ?', 128],
  ], 2);
  conv('c-yasmine', 'u-yasmine', 't-tunis-niamey', [
    [ME, 'Bonsoir Yasmine, les documents tiennent dans une enveloppe A4.', 300],
    ['u-yasmine', 'Aucun souci, je regarde ta demande ce soir.', 240],
  ]);

  const notif = (type: string, title: string, body: string, data: Record<string, string>, ago: number, read = false) =>
    s.notifications.push({ id: `n${s.notifications.length + 1}`, userId: ME, type, title, body, data, isRead: read, createdAt: minutesAgo(ago) });
  notif('request_new', 'Nouvelle demande', 'Ibrahim Keïta souhaite envoyer 1,5 kg vers Bouaké.', { requestId: 'r-in-ibrahim' }, 60);
  notif('request_new', 'Nouvelle demande', 'Moussa Traoré souhaite envoyer 3 kg vers Abidjan.', { requestId: 'r-in-moussa' }, 120);
  notif('request_accepted', 'Demande acceptée', 'Kofi Mensah a accepté votre colis pour Accra.', { requestId: 'r-me-accra' }, 1740, true);
  notif('review_received', 'Nouvel avis', 'Fatou Ndiaye vous a laissé 5 étoiles.', { userId: 'u-fatou' }, 42000, true);
  return s;
}

const REPLIES = [
  'Bien reçu, merci !',
  'D’accord, je te confirme ça dans la soirée.',
  'Parfait. Ferme bien le colis, on le vérifiera ensemble au dépôt.',
  'Ça me va. On se retrouve au point de dépôt ?',
  'Super, je note.',
];

const wait = (ms: number) => new Promise((r) => setTimeout(r, ms));

const placeKey = (v: string | null | undefined) =>
  (v ?? '')
    .normalize('NFD')
    .replace(/[\u0300-\u036f]/g, '')
    .toLowerCase()
    .replace(/[^a-z0-9]+/g, ' ')
    .trim();

// ---------------------------------------------------------------------------
// Serveur

type Ctx = { me: UserRow | null; query: Record<string, string>; body: any; form?: FormData };
type Handler = (ctx: Ctx, ...params: string[]) => unknown | Promise<unknown>;

export class DemoTransport implements Transport {
  readonly mode = 'demo' as const;
  private s: State;
  private token = readToken('demo');
  private listeners = new Map<string, Set<Listener>>();
  private routes: [Method, RegExp, Handler][] = [];

  constructor() {
    this.s = this.load();
    this.register();
  }

  // --- Stockage ----------------------------------------------------------
  private load(): State {
    try {
      const raw = localStorage.getItem(KEY);
      if (raw) return JSON.parse(raw) as State;
    } catch {
      /* première visite ou stockage indisponible */
    }
    return seed();
  }
  private save() {
    try {
      localStorage.setItem(KEY, JSON.stringify(this.s));
    } catch {
      /* quota plein : la démo continue en mémoire */
    }
  }
  reset() {
    this.s = seed();
    this.save();
  }
  private id(prefix: string) {
    this.s.seq += 1;
    return `${prefix}-${Date.now().toString(36)}${this.s.seq}`;
  }

  // --- Interface Transport --------------------------------------------------
  getToken() {
    return this.token;
  }
  setToken(token: string | null) {
    this.token = token;
    writeToken('demo', token);
  }
  on(event: string, cb: Listener) {
    if (!this.listeners.has(event)) this.listeners.set(event, new Set());
    this.listeners.get(event)!.add(cb);
    return () => this.listeners.get(event)?.delete(cb);
  }
  emit(_event: string, _payload: unknown) {
    /* la démo diffuse tout à l'unique membre connecté */
  }
  private push(userId: string, event: string, payload: unknown) {
    if (this.token === userId) this.listeners.get(event)?.forEach((cb) => cb(payload));
  }

  async call<T>(method: Method, path: string, opts: CallOptions = {}): Promise<T> {
    await wait(method === 'GET' ? 140 : 320);
    const query = Object.fromEntries(
      Object.entries(opts.query ?? {}).filter(([, v]) => v !== undefined && v !== null && v !== '').map(([k, v]) => [k, String(v)]),
    );
    const me = this.token ? this.s.users[this.token] ?? null : null;
    for (const [m, re, handler] of this.routes) {
      if (m !== method) continue;
      const match = re.exec(path);
      if (!match) continue;
      const out = await handler({ me, query, body: opts.body ?? {}, form: opts.form }, ...match.slice(1));
      this.save();
      return structuredClone(out) as T;
    }
    throw new ApiError(`Route inconnue : ${method} ${path}`, 404);
  }

  private route(method: Method, pattern: string, handler: Handler) {
    const re = new RegExp(`^${pattern.replace(/:[a-zA-Z]+/g, '([^/]+)')}$`);
    this.routes.push([method, re, handler]);
  }

  // --- Aides ---------------------------------------------------------------
  private auth(ctx: Ctx): UserRow {
    if (!ctx.me) throw new ApiError('Session expirée, reconnectez-vous.', 401);
    return ctx.me;
  }
  private profile(u: UserRow, viewer?: UserRow | null): Profile {
    const { password: _p, blocked: _b, ...p } = u;
    if (viewer && viewer.id !== u.id) {
      p.email = null;
      const deal = Object.values(this.s.requests).some(
        (r) => ['accepted', 'in_transit'].includes(r.status) &&
          ((r.senderId === viewer.id && r.tripOwnerId === u.id) || (r.senderId === u.id && r.tripOwnerId === viewer.id)),
      );
      if (!deal) p.phone = null;
    }
    return p;
  }
  private summary(id: string): UserSummary | null {
    const u = this.s.users[id];
    if (!u) return null;
    return {
      id: u.id,
      publicId: u.publicId,
      fullName: u.fullName,
      avatarUrl: u.avatarUrl,
      verificationStatus: u.verificationStatus,
      ratingAvg: u.ratingAvg,
      ratingCount: u.ratingCount,
    };
  }
  private trip(id: string) {
    const t = this.s.trips[id];
    if (!t) throw new ApiError('Voyage introuvable', 404);
    return t;
  }
  private requestJSON(r: RequestRow, viewerId: string): PackageRequest {
    const { code, attempts: _a, ...rest } = r;
    const t = this.s.trips[r.tripId];
    return {
      ...rest,
      deliveryCode: viewerId === r.senderId ? code : null,
      trip: t
        ? {
            id: t.id,
            departureCity: t.departureCity,
            departureCountry: t.departureCountry,
            arrivalCity: t.arrivalCity,
            arrivalCountry: t.arrivalCountry,
            departureDate: t.departureDate,
            departureTime: t.departureTime,
            status: t.status,
          }
        : null,
      sender: this.summary(r.senderId),
      traveler: this.summary(r.tripOwnerId),
    };
  }
  private conversationJSON(c: ConversationRow, viewerId: string): Conversation {
    return {
      id: c.id,
      participantIds: [c.p1, c.p2],
      tripId: c.tripId,
      lastMessage: c.lastMessage,
      lastMessageAt: c.lastMessageAt,
      lastSenderId: c.lastSenderId,
      unreadCount: c.p1 === viewerId ? c.unread1 : c.unread2,
      participants: [this.summary(c.p1), this.summary(c.p2)].filter(Boolean) as UserSummary[],
      createdAt: c.createdAt,
    };
  }
  private notify(userId: string, type: string, title: string, body: string, data: Record<string, string>) {
    const n: NotificationRow = { id: this.id('n'), userId, type, title, body, data, isRead: false, createdAt: new Date().toISOString() };
    this.s.notifications.unshift(n);
    const { userId: _u, ...json } = n;
    this.push(userId, 'notification:new', json);
  }
  private startOfToday() {
    return day(0).getTime();
  }
  private event(r: RequestRow, status: RequestStatus, by: string, note: string | null = null) {
    const at = new Date().toISOString();
    r.status = status;
    r.events.push({ status, at, by, note });
    r.updatedAt = at;
  }

  // --- Routes ----------------------------------------------------------------
  private register() {
    const s = () => this.s;

    // Authentification
    this.route('POST', '/auth/signup', ({ body }) => {
      const email = String(body.email ?? '').trim().toLowerCase();
      if (String(body.fullName ?? '').trim().length < 2) throw new ApiError('Le nom doit contenir au moins 2 caractères', 400);
      if (!/^\S+@\S+\.\S+$/.test(email)) throw new ApiError('Adresse email invalide', 400);
      if (String(body.password ?? '').length < 8) throw new ApiError('Le mot de passe doit contenir au moins 8 caractères', 400);
      const existing = Object.values(s().users).find((u) => u.email === email);
      if (existing?.isVerified) throw new ApiError('Un compte existe déjà avec cet email', 409);
      const id = existing?.id ?? this.id('u');
      const name = String(body.fullName).trim();
      s().users[id] = {
        ...(existing ?? {
          id,
          userId: id,
          publicId: `${placeKey(name).replace(/ /g, '.')}.${id.slice(-5)}`,
          phone: null,
          avatarUrl: null,
          country: null,
          city: null,
          role: 'user',
          verificationStatus: 'none',
          ratingAvg: 0,
          ratingCount: 0,
          createdAt: new Date().toISOString(),
          blocked: [],
        }),
        fullName: name,
        email,
        password: String(body.password),
        isVerified: false,
      } as UserRow;
      s().pendingOtp[id] = DEMO_OTP;
      return { userId: id, email };
    });
    this.route('POST', '/auth/verify-otp', ({ body }) => {
      const u = s().users[String(body.userId)];
      if (!u || s().pendingOtp[u.id] !== String(body.code).trim()) throw new ApiError('Code invalide ou expiré', 400);
      delete s().pendingOtp[u.id];
      u.isVerified = true;
      this.setToken(u.id);
      return { token: u.id, user: { id: u.id, fullName: u.fullName, email: u.email, phone: u.phone ?? '', role: u.role } };
    });
    this.route('POST', '/auth/resend-otp', ({ body }) => {
      const u = Object.values(s().users).find((x) => x.email === String(body.email).trim().toLowerCase());
      if (!u) throw new ApiError('Aucun compte avec cet email', 404);
      s().pendingOtp[u.id] = DEMO_OTP;
      return { userId: u.id, email: u.email };
    });
    this.route('POST', '/auth/signin', ({ body }) => {
      const email = String(body.email ?? '').trim().toLowerCase();
      const u = Object.values(s().users).find((x) => x.email === email);
      if (!u || u.password !== body.password) throw new ApiError('Email ou mot de passe incorrect', 401);
      if (!u.isVerified) {
        s().pendingOtp[u.id] = DEMO_OTP;
        return { requiresVerification: true, userId: u.id, email: u.email };
      }
      this.setToken(u.id);
      return { requiresVerification: false, token: u.id, user: { id: u.id, fullName: u.fullName, email: u.email, phone: u.phone ?? '', role: u.role } };
    });
    this.route('POST', '/auth/signout', () => ({ ok: true }));
    this.route('POST', '/auth/signout-all', () => ({ ok: true }));
    this.route('GET', '/auth/me', (ctx) => {
      const me = this.auth(ctx);
      return { user: { id: me.id, fullName: me.fullName, email: me.email, phone: me.phone ?? '', role: me.role }, profile: this.profile(me) };
    });
    this.route('POST', '/auth/change-password', (ctx) => {
      const me = this.auth(ctx);
      if (ctx.body.currentPassword !== me.password) throw new ApiError('Mot de passe actuel incorrect', 400);
      if (String(ctx.body.newPassword ?? '').length < 8) throw new ApiError('Le mot de passe doit contenir au moins 8 caractères', 400);
      me.password = ctx.body.newPassword;
      this.notify(me.id, 'security_alert', 'Mot de passe modifié', 'Votre mot de passe vient d’être changé. Les autres appareils ont été déconnectés.', {});
      return { token: me.id, user: { id: me.id, fullName: me.fullName, email: me.email, phone: me.phone ?? '', role: me.role } };
    });

    // Profils
    this.route('GET', '/profiles/me', (ctx) => ({ profile: this.profile(this.auth(ctx)) }));
    this.route('PATCH', '/profiles/me', (ctx) => {
      const me = this.auth(ctx);
      const b = ctx.body;
      if (b.publicId !== undefined) {
        if (!/^[a-z0-9.]{3,40}$/.test(b.publicId)) throw new ApiError("L'identifiant ne peut contenir que des lettres minuscules, chiffres et points", 400);
        if (Object.values(s().users).some((u) => u.publicId === b.publicId && u.id !== me.id)) throw new ApiError('Cet identifiant public est déjà utilisé', 409);
        me.publicId = b.publicId;
      }
      for (const k of ['fullName', 'phone', 'country', 'city'] as const) if (b[k] !== undefined) (me as any)[k] = b[k] || null;
      return { profile: this.profile(me) };
    });
    this.route('POST', '/profiles/me/avatar', async (ctx) => {
      const me = this.auth(ctx);
      const file = ctx.form?.get('file');
      if (!(file instanceof Blob)) throw new ApiError('Aucun fichier reçu', 400);
      me.avatarUrl = await shrinkImage(file);
      return { avatarUrl: me.avatarUrl, profile: this.profile(me) };
    });
    this.route('GET', '/profiles/check-public-id', (ctx) => {
      const me = this.auth(ctx);
      const id = ctx.query.publicId ?? '';
      return { available: !Object.values(s().users).some((u) => u.publicId === id && u.id !== me.id) };
    });
    this.route('GET', '/profiles/me/blocked', (ctx) => ({ users: this.auth(ctx).blocked.map((id) => this.summary(id)).filter(Boolean) }));
    this.route('GET', '/profiles/public-id/:publicId', (ctx, publicId) => {
      const u = Object.values(s().users).find((x) => x.publicId === decodeURIComponent(publicId!));
      if (!u) throw new ApiError('Profil introuvable', 404);
      return { profile: this.profile(u, this.auth(ctx)) };
    });
    this.route('GET', '/profiles/:id/relationship', (ctx, id) => {
      const me = this.auth(ctx);
      const other = s().users[id!];
      return { blockedByMe: me.blocked.includes(id!), blockedMe: Boolean(other?.blocked.includes(me.id)) };
    });
    this.route('POST', '/profiles/:id/block', (ctx, id) => {
      const me = this.auth(ctx);
      if (!me.blocked.includes(id!)) me.blocked.push(id!);
      return { ok: true };
    });
    this.route('DELETE', '/profiles/:id/block', (ctx, id) => {
      const me = this.auth(ctx);
      me.blocked = me.blocked.filter((x) => x !== id);
      return { ok: true };
    });
    this.route('GET', '/profiles/:id', (ctx, id) => {
      const u = s().users[id!];
      if (!u) throw new ApiError('Profil introuvable', 404);
      return { profile: this.profile(u, this.auth(ctx)) };
    });

    // Voyages
    const upcoming = (t: Trip) => t.status === 'active' && new Date(t.departureDate).getTime() >= this.startOfToday();
    const byDate = (a: Trip, b: Trip) => a.departureDate.localeCompare(b.departureDate);
    this.route('GET', '/trips', () => ({ trips: Object.values(s().trips).filter(upcoming).sort(byDate), nextCursor: null }));
    this.route('GET', '/trips/mine', (ctx) => {
      const me = this.auth(ctx);
      return { trips: Object.values(s().trips).filter((t) => t.ownerId === me.id).sort((a, b) => b.createdAt.localeCompare(a.createdAt)) };
    });
    this.route('GET', '/trips/search', ({ query: q }) => {
      const match = (field: string, value?: string) => !value || placeKey(field) === placeKey(value);
      const trips = Object.values(s().trips)
        .filter((t) => t.status === 'active')
        .filter((t) => match(t.departureCountry, q.departureCountry) && match(t.departureCity, q.departureCity))
        .filter((t) => match(t.arrivalCountry, q.arrivalCountry) && match(t.arrivalCity, q.arrivalCity))
        .filter((t) => !q.minWeight || t.availableWeight >= Number(q.minWeight))
        .filter((t) => (q.date ? t.departureDate.slice(0, 10) === q.date : new Date(t.departureDate).getTime() >= this.startOfToday()))
        .sort(byDate);
      return { trips, nextCursor: null };
    });
    this.route('GET', '/trips/user/:id', (_ctx, id) => ({
      trips: Object.values(s().trips).filter((t) => t.ownerId === id && ['active', 'full'].includes(t.status)).sort(byDate),
    }));
    const tripFields = (b: any) => {
      const need = ['departureCountry', 'departureCity', 'arrivalCountry', 'arrivalCity', 'departureDate', 'departureTime'];
      for (const k of need) if (b[k] !== undefined && !String(b[k]).trim()) throw new ApiError('Tous les champs du trajet sont requis', 400);
      if (b.availableWeight !== undefined && !(Number(b.availableWeight) > 0)) throw new ApiError('Le poids disponible doit être supérieur à 0', 400);
      if (b.pricePerKg !== undefined && Number(b.pricePerKg) < 0) throw new ApiError('Le prix ne peut pas être négatif', 400);
    };
    this.route('POST', '/trips', (ctx) => {
      const me = this.auth(ctx);
      const b = ctx.body;
      tripFields(b);
      const id = this.id('t');
      const t: Trip = {
        id,
        ownerId: me.id,
        departureCountry: b.departureCountry,
        departureCity: b.departureCity,
        arrivalCountry: b.arrivalCountry,
        arrivalCity: b.arrivalCity,
        departureDate: new Date(b.departureDate).toISOString(),
        departureTime: b.departureTime,
        availableWeight: Number(b.availableWeight),
        pricePerKg: Number(b.pricePerKg),
        currency: b.currency || 'fcfa',
        description: b.description || null,
        requestDeadline: b.requestDeadline ? new Date(b.requestDeadline).toISOString() : null,
        dropZone: b.dropZone || null,
        acceptedPackageTypes: b.acceptedPackageTypes ?? [],
        status: 'active',
        createdAt: new Date().toISOString(),
      };
      s().trips[id] = t;
      return { trip: t };
    });
    this.route('GET', '/trips/:id', (_ctx, id) => ({ trip: this.trip(id!) }));
    this.route('PATCH', '/trips/:id', (ctx, id) => {
      const me = this.auth(ctx);
      const t = this.trip(id!);
      if (t.ownerId !== me.id) throw new ApiError('Action réservée au voyageur', 403);
      tripFields(ctx.body);
      Object.assign(t, ctx.body);
      if (ctx.body.departureDate) t.departureDate = new Date(ctx.body.departureDate).toISOString();
      if (ctx.body.availableWeight !== undefined) t.availableWeight = Number(ctx.body.availableWeight);
      if (ctx.body.pricePerKg !== undefined) t.pricePerKg = Number(ctx.body.pricePerKg);
      return { trip: t };
    });
    this.route('PATCH', '/trips/:id/status', (ctx, id) => {
      const me = this.auth(ctx);
      const t = this.trip(id!);
      if (t.ownerId !== me.id) throw new ApiError('Action réservée au voyageur', 403);
      t.status = ctx.body.status;
      if (t.status === 'cancelled') {
        for (const r of Object.values(s().requests)) {
          if (r.tripId === t.id && ['pending', 'accepted'].includes(r.status)) {
            this.event(r, 'rejected', me.id, 'Voyage annulé');
            this.notify(r.senderId, 'request_rejected', 'Voyage annulé', `Le voyage vers ${t.arrivalCity} a été annulé.`, { requestId: r.id });
          }
        }
      }
      return { trip: t };
    });
    this.route('DELETE', '/trips/:id', (ctx, id) => {
      const me = this.auth(ctx);
      const t = this.trip(id!);
      if (t.ownerId !== me.id) throw new ApiError('Action réservée au voyageur', 403);
      if (Object.values(s().requests).some((r) => r.tripId === t.id && ['accepted', 'in_transit', 'completed'].includes(r.status)))
        throw new ApiError('Ce voyage a des colis acceptés : annule-le plutôt que de le supprimer.', 409);
      delete s().trips[t.id];
      return { ok: true };
    });

    // Demandes
    const findReq = (id: string) => {
      const r = s().requests[id];
      if (!r) throw new ApiError('Demande introuvable', 404);
      return r;
    };
    const list = (me: UserRow, pick: (r: RequestRow) => boolean, status?: string) => ({
      requests: Object.values(s().requests)
        .filter(pick)
        .filter((r) => !status || r.status === status)
        .sort((a, b) => b.createdAt.localeCompare(a.createdAt))
        .map((r) => this.requestJSON(r, me.id)),
      nextCursor: null,
    });
    this.route('GET', '/requests/mine', (ctx) => {
      const me = this.auth(ctx);
      return list(me, (r) => r.senderId === me.id, ctx.query.status);
    });
    this.route('GET', '/requests/received', (ctx) => {
      const me = this.auth(ctx);
      return list(me, (r) => r.tripOwnerId === me.id, ctx.query.status);
    });
    this.route('GET', '/requests/trip/:id', (ctx, id) => {
      const me = this.auth(ctx);
      if (this.trip(id!).ownerId !== me.id) throw new ApiError('Action réservée au voyageur', 403);
      return { requests: list(me, (r) => r.tripId === id).requests };
    });
    this.route('POST', '/requests', (ctx) => {
      const me = this.auth(ctx);
      const b = ctx.body;
      const t = this.trip(b.tripId);
      if (t.ownerId === me.id) throw new ApiError('Vous ne pouvez pas envoyer une demande sur votre propre voyage', 400);
      if (t.status !== 'active') throw new ApiError("Ce voyage n'accepte plus de demandes", 409);
      if (me.blocked.includes(t.ownerId) || s().users[t.ownerId]?.blocked.includes(me.id)) throw new ApiError('Action impossible avec ce membre', 403);
      const weight = Number(b.weight);
      if (!(weight > 0)) throw new ApiError('Le poids doit être supérieur à 0', 400);
      if (weight > t.availableWeight) throw new ApiError(`Il reste ${t.availableWeight} kg sur ce voyage`, 409);
      if (!String(b.country ?? '').trim() || !String(b.city ?? '').trim()) throw new ApiError('Pays et ville de livraison requis', 400);
      if (Object.values(s().requests).some((r) => r.tripId === t.id && r.senderId === me.id && ['pending', 'accepted', 'in_transit'].includes(r.status)))
        throw new ApiError('Vous avez déjà une demande en cours sur ce voyage', 409);
      const id = this.id('r');
      const now = new Date().toISOString();
      const r: RequestRow = {
        id,
        reference: `TA-${Math.random().toString(36).slice(2, 10).toUpperCase()}`,
        tripId: t.id,
        tripOwnerId: t.ownerId,
        senderId: me.id,
        weight,
        description: b.description || null,
        country: b.country,
        city: b.city,
        neighborhood: b.neighborhood || null,
        recipientName: b.recipientName || null,
        recipientPhone: b.recipientPhone || null,
        pricePerKg: t.pricePerKg,
        currency: t.currency,
        totalPrice: round(t.pricePerKg * weight),
        status: 'pending',
        events: [{ status: 'pending', at: now, by: me.id, note: null }],
        code: null,
        attempts: 0,
        createdAt: now,
        updatedAt: now,
      };
      s().requests[id] = r;
      this.notify(t.ownerId, 'request_new', 'Nouvelle demande', `${me.fullName} souhaite envoyer ${weight} kg vers ${r.city}.`, { requestId: id });
      // La voyageuse ou le voyageur fictif répond tout seul au bout de quelques secondes.
      if (t.ownerId !== ME || me.id !== ME) setTimeout(() => this.autoAccept(id), 6000);
      return { request: this.requestJSON(r, me.id) };
    });
    this.route('GET', '/requests/:id', (ctx, id) => {
      const me = this.auth(ctx);
      const r = findReq(id!);
      if (r.senderId !== me.id && r.tripOwnerId !== me.id) throw new ApiError('Accès refusé', 403);
      const canReview = r.status === 'completed' && !s().reviews.some((v) => v.requestId === r.id && v.authorId === me.id);
      return { request: this.requestJSON(r, me.id), canReview };
    });
    const RULES: Record<string, { role: 'owner' | 'sender'; from: RequestStatus[] }> = {
      accepted: { role: 'owner', from: ['pending'] },
      rejected: { role: 'owner', from: ['pending', 'accepted'] },
      in_transit: { role: 'owner', from: ['accepted'] },
      cancelled: { role: 'sender', from: ['pending', 'accepted'] },
    };
    this.route('PATCH', '/requests/:id/status', (ctx, id) => {
      const me = this.auth(ctx);
      const r = findReq(id!);
      const next = ctx.body.status as RequestStatus;
      const rule = RULES[next];
      if (!rule) throw new ApiError('Statut non autorisé', 400);
      const isOwner = r.tripOwnerId === me.id;
      if ((rule.role === 'owner' && !isOwner) || (rule.role === 'sender' && r.senderId !== me.id)) throw new ApiError('Action non autorisée', 403);
      if (!rule.from.includes(r.status)) throw new ApiError('Cette demande a déjà changé de statut', 409);
      const t = s().trips[r.tripId];
      const wasReserved = ['accepted', 'in_transit'].includes(r.status);
      if (next === 'accepted') {
        if (!t || t.status !== 'active' || t.availableWeight < r.weight) throw new ApiError('Il ne reste pas assez de place sur ce voyage', 409);
        t.availableWeight = round(t.availableWeight - r.weight);
        if (t.availableWeight <= 0) t.status = 'full';
        r.code = String(Math.floor(Math.random() * 1_000_000)).padStart(6, '0');
      }
      if ((next === 'rejected' || next === 'cancelled') && wasReserved && t) {
        t.availableWeight = round(t.availableWeight + r.weight);
        if (t.status === 'full') t.status = 'active';
        r.code = null;
      }
      this.event(r, next, me.id, ctx.body.note ?? null);
      const words: Record<string, [string, string]> = {
        accepted: ['request_accepted', 'Demande acceptée'],
        rejected: ['request_rejected', 'Demande refusée'],
        in_transit: ['request_in_transit', 'Colis en route'],
        cancelled: ['request_cancelled', 'Demande annulée'],
      };
      const [type, title] = words[next]!;
      const target = next === 'cancelled' ? r.tripOwnerId : r.senderId;
      this.notify(target, type, title, `${me.fullName} · colis ${r.reference} vers ${r.city}.`, { requestId: r.id });
      return { request: this.requestJSON(r, me.id) };
    });
    this.route('POST', '/requests/:id/deliver', (ctx, id) => {
      const me = this.auth(ctx);
      const r = findReq(id!);
      if (r.tripOwnerId !== me.id) throw new ApiError('Seul le voyageur confirme la remise', 403);
      if (!['accepted', 'in_transit'].includes(r.status)) throw new ApiError('Ce colis ne peut pas être livré maintenant', 409);
      if (r.attempts >= 5) throw new ApiError("Trop d'essais : demande un nouveau code à l'expéditeur", 429);
      if (String(ctx.body.code).trim() !== r.code) {
        r.attempts += 1;
        throw new ApiError(`Code incorrect (${5 - r.attempts} essai${5 - r.attempts > 1 ? 's' : ''} restant${5 - r.attempts > 1 ? 's' : ''})`, 400);
      }
      this.event(r, 'completed', me.id);
      this.notify(r.senderId, 'request_delivered', 'Colis livré', `Votre colis ${r.reference} a été remis à ${r.city}.`, { requestId: r.id });
      return { request: this.requestJSON(r, me.id) };
    });
    this.route('POST', '/requests/:id/delivery-code', (ctx, id) => {
      const me = this.auth(ctx);
      const r = findReq(id!);
      if (r.senderId !== me.id) throw new ApiError('Seul l’expéditeur peut changer le code', 403);
      if (!['accepted', 'in_transit'].includes(r.status)) throw new ApiError('Aucun code à renouveler', 409);
      r.code = String(Math.floor(Math.random() * 1_000_000)).padStart(6, '0');
      r.attempts = 0;
      return { request: this.requestJSON(r, me.id) };
    });

    // Messagerie
    this.route('GET', '/chat/conversations', (ctx) => {
      const me = this.auth(ctx);
      const conversations = Object.values(s().conversations)
        .filter((c) => c.p1 === me.id || c.p2 === me.id)
        .sort((a, b) => (b.lastMessageAt ?? b.createdAt).localeCompare(a.lastMessageAt ?? a.createdAt))
        .map((c) => this.conversationJSON(c, me.id));
      return { conversations, nextCursor: null };
    });
    this.route('GET', '/chat/unread-count', (ctx) => {
      const me = this.auth(ctx);
      return { count: Object.values(s().conversations).reduce((n, c) => n + (c.p1 === me.id ? c.unread1 : c.p2 === me.id ? c.unread2 : 0), 0) };
    });
    this.route('POST', '/chat/conversations', (ctx) => {
      const me = this.auth(ctx);
      const other = String(ctx.body.otherUserId);
      if (!s().users[other] || other === me.id) throw new ApiError('Membre introuvable', 404);
      if (me.blocked.includes(other) || s().users[other]!.blocked.includes(me.id)) throw new ApiError('Conversation impossible avec ce membre', 403);
      const [p1, p2] = [me.id, other].sort() as [string, string];
      let c = Object.values(s().conversations).find((x) => x.p1 === p1 && x.p2 === p2);
      if (!c) {
        c = { id: this.id('c'), p1, p2, tripId: ctx.body.tripId ?? null, lastMessage: null, lastMessageAt: null, lastSenderId: null, unread1: 0, unread2: 0, createdAt: new Date().toISOString() };
        s().conversations[c.id] = c;
        s().messages[c.id] = [];
      }
      return { conversation: this.conversationJSON(c, me.id) };
    });
    const findConv = (me: UserRow, id: string) => {
      const c = s().conversations[id];
      if (!c || (c.p1 !== me.id && c.p2 !== me.id)) throw new ApiError('Conversation introuvable', 404);
      return c;
    };
    this.route('GET', '/chat/conversations/:id/messages', (ctx, id) => {
      const me = this.auth(ctx);
      findConv(me, id!);
      return { messages: s().messages[id!] ?? [], hasMore: false };
    });
    this.route('POST', '/chat/conversations/:id/messages', (ctx, id) => {
      const me = this.auth(ctx);
      const c = findConv(me, id!);
      const content = String(ctx.body.content ?? '').trim();
      if (!content) throw new ApiError('Le message ne peut pas être vide', 400);
      const other = c.p1 === me.id ? c.p2 : c.p1;
      if (me.blocked.includes(other) || s().users[other]?.blocked.includes(me.id)) throw new ApiError('Vous ne pouvez plus écrire à ce membre', 403);
      const m = this.addMessage(c, me.id, content);
      setTimeout(() => this.autoReply(c.id, other), 1800 + Math.random() * 1200);
      return { message: m };
    });
    this.route('PATCH', '/chat/conversations/:id/read', (ctx, id) => {
      const me = this.auth(ctx);
      const c = findConv(me, id!);
      if (c.p1 === me.id) c.unread1 = 0;
      else c.unread2 = 0;
      for (const m of s().messages[c.id] ?? []) if (m.senderId !== me.id && !m.isRead) {
        m.isRead = true;
        m.readAt = new Date().toISOString();
      }
      return { ok: true };
    });

    // Notifications
    this.route('GET', '/notifications', (ctx) => {
      const me = this.auth(ctx);
      const items = s().notifications.filter((n) => n.userId === me.id && (ctx.query.unreadOnly !== 'true' || !n.isRead));
      return { notifications: items.map(({ userId: _u, ...n }) => n), nextCursor: null };
    });
    this.route('GET', '/notifications/unread-count', (ctx) => {
      const me = this.auth(ctx);
      return { count: s().notifications.filter((n) => n.userId === me.id && !n.isRead).length };
    });
    this.route('PATCH', '/notifications/:id/read', (ctx, id) => {
      const me = this.auth(ctx);
      const n = s().notifications.find((x) => x.id === id && x.userId === me.id);
      if (n) n.isRead = true;
      return { ok: true };
    });
    this.route('POST', '/notifications/read-all', (ctx) => {
      const me = this.auth(ctx);
      for (const n of s().notifications) if (n.userId === me.id) n.isRead = true;
      return { ok: true };
    });

    // Avis
    this.route('POST', '/reviews', (ctx) => {
      const me = this.auth(ctx);
      const r = findReq(ctx.body.requestId);
      if (r.status !== 'completed') throw new ApiError('Vous pourrez laisser un avis une fois le colis livré', 409);
      const role = r.senderId === me.id ? 'sender' : r.tripOwnerId === me.id ? 'traveler' : null;
      if (!role) throw new ApiError('Accès refusé', 403);
      if (s().reviews.some((v) => v.requestId === r.id && v.authorId === me.id)) throw new ApiError('Vous avez déjà noté cette livraison', 409);
      const rating = Math.round(Number(ctx.body.rating));
      if (!(rating >= 1 && rating <= 5)) throw new ApiError('Note entre 1 et 5', 400);
      const targetId = role === 'sender' ? r.tripOwnerId : r.senderId;
      const review: Review = { id: this.id('v'), requestId: r.id, authorId: me.id, targetId, rating, comment: ctx.body.comment || null, role, author: null, createdAt: new Date().toISOString() };
      s().reviews.unshift(review);
      const target = s().users[targetId]!;
      const all = s().reviews.filter((v) => v.targetId === targetId);
      target.ratingCount = all.length;
      target.ratingAvg = Math.round((all.reduce((n, v) => n + v.rating, 0) / all.length) * 10) / 10;
      this.notify(targetId, 'review_received', 'Nouvel avis', `${me.fullName} vous a laissé ${rating} étoile${rating > 1 ? 's' : ''}.`, { userId: me.id });
      return { review: { ...review, author: this.summary(me.id) } };
    });
    this.route('GET', '/reviews/user/:id', (_ctx, id) => ({
      reviews: s().reviews.filter((v) => v.targetId === id).map((v) => ({ ...v, author: this.summary(v.authorId) })),
      nextCursor: null,
    }));

    // Signalements
    this.route('POST', '/reports', (ctx) => {
      const me = this.auth(ctx);
      return { report: { id: this.id('rep'), reporterId: me.id, ...ctx.body, status: 'pending', createdAt: new Date().toISOString() } };
    });

    // Vérification d'identité
    this.route('GET', '/verification/me', (ctx) => {
      const me = this.auth(ctx);
      return { request: [...s().verifications].reverse().find((v) => v.userId === me.id) ?? null };
    });
    this.route('POST', '/verification', (ctx) => {
      const me = this.auth(ctx);
      const files = ctx.form?.getAll('documents') ?? [];
      if (files.length === 0) throw new ApiError('Ajoute au moins une photo du document', 400);
      const v: VerificationRequest = {
        id: this.id('ver'),
        userId: me.id,
        documentUrls: files.map((_, i) => `document-${i + 1}`),
        documentType: (ctx.form?.get('documentType') as VerificationRequest['documentType']) ?? 'national_id',
        status: 'pending',
        submittedAt: new Date().toISOString(),
        reviewedAt: null,
        reviewNote: null,
      };
      s().verifications.push(v);
      me.verificationStatus = 'pending';
      return { request: v };
    });

    // Tableau de bord
    this.route('GET', '/dashboard', (ctx) => {
      const me = this.auth(ctx);
      const all = Object.values(s().requests);
      const counts = (rows: RequestRow[]) => rows.reduce<Record<string, number>>((acc, r) => ((acc[r.status] = (acc[r.status] ?? 0) + 1), acc), {});
      const sum = (rows: RequestRow[]) =>
        Object.entries(rows.reduce<Record<string, number>>((acc, r) => ((acc[r.currency] = (acc[r.currency] ?? 0) + r.totalPrice), acc), {})).map(([currency, amount]) => ({ currency, amount }));
      const sent = all.filter((r) => r.senderId === me.id);
      const received = all.filter((r) => r.tripOwnerId === me.id);
      const done = received.filter((r) => r.status === 'completed');
      return {
        sender: { counts: counts(sent), spent: sum(sent.filter((r) => r.status === 'completed')) },
        traveler: { counts: counts(received), earned: sum(done), kgTransported: done.reduce((n, r) => n + r.weight, 0) },
        unreadMessages: Object.values(s().conversations).reduce((n, c) => n + (c.p1 === me.id ? c.unread1 : c.p2 === me.id ? c.unread2 : 0), 0),
        unreadNotifications: s().notifications.filter((n) => n.userId === me.id && !n.isRead).length,
        upcomingTrips: Object.values(s().trips).filter((t) => t.ownerId === me.id && ['active', 'full'].includes(t.status)).sort(byDate).slice(0, 3),
        actionRequired: received
          .filter((r) => ['pending', 'accepted', 'in_transit'].includes(r.status))
          .sort((a, b) => b.createdAt.localeCompare(a.createdAt))
          .slice(0, 5)
          .map((r) => this.requestJSON(r, me.id)),
      };
    });
  }

  // --- Membres fictifs -------------------------------------------------------
  private addMessage(c: ConversationRow, senderId: string, content: string) {
    const m: Message = { id: this.id('m'), conversationId: c.id, senderId, content, type: 'text', isRead: false, readAt: null, createdAt: new Date().toISOString() };
    (this.s.messages[c.id] ??= []).push(m);
    c.lastMessage = content;
    c.lastMessageAt = m.createdAt;
    c.lastSenderId = senderId;
    if (c.p1 === senderId) c.unread2 += 1;
    else c.unread1 += 1;
    this.save();
    for (const uid of [c.p1, c.p2]) {
      this.push(uid, 'message:new', m);
      this.push(uid, 'conversation:updated', this.conversationJSON(c, uid));
    }
    return m;
  }
  private autoReply(conversationId: string, from: string) {
    const c = this.s.conversations[conversationId];
    if (!c || from === this.token) return;
    this.push(this.token!, 'typing', { conversationId, userId: from, isTyping: true });
    setTimeout(() => {
      this.push(this.token!, 'typing', { conversationId, userId: from, isTyping: false });
      this.addMessage(c, from, REPLIES[Math.floor(Math.random() * REPLIES.length)]!);
    }, 1400);
  }
  private autoAccept(requestId: string) {
    const r = this.s.requests[requestId];
    const t = r && this.s.trips[r.tripId];
    if (!r || !t || r.status !== 'pending' || r.tripOwnerId === this.token) return;
    if (t.availableWeight < r.weight) return;
    t.availableWeight = round(t.availableWeight - r.weight);
    if (t.availableWeight <= 0) t.status = 'full';
    r.code = String(Math.floor(Math.random() * 1_000_000)).padStart(6, '0');
    this.event(r, 'accepted', r.tripOwnerId);
    const owner = this.s.users[r.tripOwnerId]!;
    this.notify(r.senderId, 'request_accepted', 'Demande acceptée', `${owner.fullName} a accepté votre colis pour ${r.city}.`, { requestId: r.id });
    this.save();
  }
}

function shrinkImage(file: Blob): Promise<string> {
  return new Promise((resolve, reject) => {
    const img = new Image();
    const url = URL.createObjectURL(file);
    img.onload = () => {
      const size = 320;
      const canvas = document.createElement('canvas');
      canvas.width = size;
      canvas.height = size;
      const ctx = canvas.getContext('2d')!;
      const side = Math.min(img.width, img.height);
      ctx.drawImage(img, (img.width - side) / 2, (img.height - side) / 2, side, side, 0, 0, size, size);
      URL.revokeObjectURL(url);
      resolve(canvas.toDataURL('image/jpeg', 0.82));
    };
    img.onerror = () => reject(new ApiError("Cette image n'a pas pu être lue", 400));
    img.src = url;
  });
}
