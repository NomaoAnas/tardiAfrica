// Toutes les routes de l'API, typées. Le reste de l'appli ne parle qu'à ce fichier.
import { DemoTransport } from './demo-server';
import { LiveTransport, type Transport } from './transport';
import type {
  Account,
  Conversation,
  Dashboard,
  DocumentType,
  Message,
  Notification,
  PackageRequest,
  Profile,
  ReportReason,
  ReportTarget,
  RequestInput,
  RequestStatus,
  Review,
  Trip,
  TripInput,
  TripSearch,
  TripStatus,
  UserSummary,
  VerificationRequest,
} from './types';

const API_URL = (import.meta.env.PUBLIC_API_URL as string | undefined)?.trim();

export const transport: Transport = API_URL ? new LiveTransport(API_URL) : new DemoTransport();
export const isDemo = transport.mode === 'demo';
const t = transport;

type SignIn =
  | { requiresVerification: true; userId: string; email: string }
  | { requiresVerification: false; token: string; user: Account };

export const api = {
  auth: {
    signUp: (fullName: string, email: string, password: string) =>
      t.call<{ userId: string; email: string }>('POST', '/auth/signup', { body: { fullName, email, password } }),
    verifyOtp: async (userId: string, code: string) => {
      const r = await t.call<{ token: string; user: Account }>('POST', '/auth/verify-otp', { body: { userId, code } });
      t.setToken(r.token);
      return r;
    },
    resendOtp: (email: string) => t.call<{ userId: string; email: string }>('POST', '/auth/resend-otp', { body: { email } }),
    signIn: async (email: string, password: string) => {
      const r = await t.call<SignIn>('POST', '/auth/signin', { body: { email, password } });
      if (!r.requiresVerification) t.setToken(r.token);
      return r;
    },
    signOut: async () => {
      await t.call('POST', '/auth/signout').catch(() => undefined);
      t.setToken(null);
    },
    signOutAll: async () => {
      await t.call('POST', '/auth/signout-all');
      t.setToken(null);
    },
    me: () => t.call<{ user: Account; profile: Profile }>('GET', '/auth/me'),
    changePassword: async (currentPassword: string, newPassword: string) => {
      const r = await t.call<{ token: string }>('POST', '/auth/change-password', { body: { currentPassword, newPassword } });
      t.setToken(r.token);
    },
    hasSession: () => Boolean(t.getToken()),
  },
  profiles: {
    me: () => t.call<{ profile: Profile }>('GET', '/profiles/me').then((r) => r.profile),
    update: (patch: Partial<Pick<Profile, 'fullName' | 'publicId' | 'phone' | 'country' | 'city'>>) =>
      t.call<{ profile: Profile }>('PATCH', '/profiles/me', { body: patch }).then((r) => r.profile),
    uploadAvatar: (file: File) => {
      const form = new FormData();
      form.append('file', file);
      return t.call<{ profile: Profile }>('POST', '/profiles/me/avatar', { form }).then((r) => r.profile);
    },
    checkPublicId: (publicId: string) =>
      t.call<{ available: boolean }>('GET', '/profiles/check-public-id', { query: { publicId } }).then((r) => r.available),
    get: (userId: string) => t.call<{ profile: Profile }>('GET', `/profiles/${userId}`).then((r) => r.profile),
    byPublicId: (publicId: string) =>
      t.call<{ profile: Profile }>('GET', `/profiles/public-id/${encodeURIComponent(publicId)}`).then((r) => r.profile),
    relationship: (userId: string) => t.call<{ blockedByMe: boolean; blockedMe: boolean }>('GET', `/profiles/${userId}/relationship`),
    block: (userId: string) => t.call('POST', `/profiles/${userId}/block`),
    unblock: (userId: string) => t.call('DELETE', `/profiles/${userId}/block`),
    blocked: () => t.call<{ users: UserSummary[] }>('GET', '/profiles/me/blocked').then((r) => r.users),
  },
  trips: {
    upcoming: () => t.call<{ trips: Trip[] }>('GET', '/trips', { query: { limit: 50 } }).then((r) => r.trips),
    search: (q: TripSearch) => t.call<{ trips: Trip[] }>('GET', '/trips/search', { query: { ...q } }).then((r) => r.trips),
    mine: () => t.call<{ trips: Trip[] }>('GET', '/trips/mine').then((r) => r.trips),
    ofUser: (userId: string) => t.call<{ trips: Trip[] }>('GET', `/trips/user/${userId}`).then((r) => r.trips),
    get: (id: string) => t.call<{ trip: Trip }>('GET', `/trips/${id}`).then((r) => r.trip),
    create: (input: TripInput) => t.call<{ trip: Trip }>('POST', '/trips', { body: input }).then((r) => r.trip),
    update: (id: string, input: Partial<TripInput>) => t.call<{ trip: Trip }>('PATCH', `/trips/${id}`, { body: input }).then((r) => r.trip),
    setStatus: (id: string, status: TripStatus) =>
      t.call<{ trip: Trip }>('PATCH', `/trips/${id}/status`, { body: { status } }).then((r) => r.trip),
    remove: (id: string) => t.call('DELETE', `/trips/${id}`),
  },
  requests: {
    sent: (status?: RequestStatus) => t.call<{ requests: PackageRequest[] }>('GET', '/requests/mine', { query: { status } }).then((r) => r.requests),
    received: (status?: RequestStatus) =>
      t.call<{ requests: PackageRequest[] }>('GET', '/requests/received', { query: { status } }).then((r) => r.requests),
    forTrip: (tripId: string) => t.call<{ requests: PackageRequest[] }>('GET', `/requests/trip/${tripId}`).then((r) => r.requests),
    get: (id: string) => t.call<{ request: PackageRequest; canReview: boolean }>('GET', `/requests/${id}`),
    create: (input: RequestInput) => t.call<{ request: PackageRequest }>('POST', '/requests', { body: input }).then((r) => r.request),
    setStatus: (id: string, status: RequestStatus, note?: string) =>
      t.call<{ request: PackageRequest }>('PATCH', `/requests/${id}/status`, { body: { status, note: note ?? null } }).then((r) => r.request),
    deliver: (id: string, code: string) =>
      t.call<{ request: PackageRequest }>('POST', `/requests/${id}/deliver`, { body: { code } }).then((r) => r.request),
    newCode: (id: string) => t.call<{ request: PackageRequest }>('POST', `/requests/${id}/delivery-code`).then((r) => r.request),
  },
  chat: {
    conversations: () => t.call<{ conversations: Conversation[] }>('GET', '/chat/conversations').then((r) => r.conversations),
    unread: () => t.call<{ count: number }>('GET', '/chat/unread-count').then((r) => r.count),
    open: (otherUserId: string, tripId?: string | null) =>
      t.call<{ conversation: Conversation }>('POST', '/chat/conversations', { body: { otherUserId, tripId: tripId ?? null } }).then((r) => r.conversation),
    messages: (id: string) => t.call<{ messages: Message[]; hasMore: boolean }>('GET', `/chat/conversations/${id}/messages`, { query: { limit: 200 } }),
    send: (id: string, content: string) =>
      t.call<{ message: Message }>('POST', `/chat/conversations/${id}/messages`, { body: { content, type: 'text' } }).then((r) => r.message),
    markRead: (id: string) => t.call('PATCH', `/chat/conversations/${id}/read`),
  },
  notifications: {
    list: () => t.call<{ notifications: Notification[] }>('GET', '/notifications').then((r) => r.notifications),
    unread: () => t.call<{ count: number }>('GET', '/notifications/unread-count').then((r) => r.count),
    markRead: (id: string) => t.call('PATCH', `/notifications/${id}/read`),
    markAllRead: () => t.call('POST', '/notifications/read-all'),
  },
  reviews: {
    create: (requestId: string, rating: number, comment: string) =>
      t.call<{ review: Review }>('POST', '/reviews', { body: { requestId, rating, comment: comment || null } }).then((r) => r.review),
    ofUser: (userId: string) => t.call<{ reviews: Review[] }>('GET', `/reviews/user/${userId}`).then((r) => r.reviews),
  },
  reports: {
    create: (targetType: ReportTarget, targetId: string, reason: ReportReason, details: string) =>
      t.call('POST', '/reports', { body: { targetType, targetId, reason, details: details || null } }),
  },
  verification: {
    mine: () => t.call<{ request: VerificationRequest | null }>('GET', '/verification/me').then((r) => r.request),
    submit: (documentType: DocumentType, files: File[]) => {
      const form = new FormData();
      form.append('documentType', documentType);
      for (const f of files) form.append('documents', f);
      return t.call<{ request: VerificationRequest }>('POST', '/verification', { form }).then((r) => r.request);
    },
  },
  dashboard: () => t.call<Dashboard>('GET', '/dashboard'),
};

export { DEMO_EMAIL, DEMO_OTP, DEMO_PASSWORD } from './demo-server';
export * from './types';
