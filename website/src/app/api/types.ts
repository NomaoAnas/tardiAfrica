// Formes renvoyées par l'API Node de TardiAfrica (server/src/models/*).
// Le site et l'application mobile parlent exactement la même langue.

export type TripStatus = 'active' | 'full' | 'completed' | 'cancelled' | 'expired';
export type RequestStatus = 'pending' | 'accepted' | 'in_transit' | 'rejected' | 'completed' | 'cancelled';
export type VerificationStatus = 'none' | 'pending' | 'approved' | 'rejected';
export type DocumentType = 'national_id' | 'passport' | 'driving_license';
export type ReportReason = 'fraud' | 'prohibited_item' | 'harassment' | 'no_show' | 'damaged_package' | 'fake_profile' | 'other';
export type ReportTarget = 'user' | 'trip' | 'request' | 'message';

export interface Account {
  id: string;
  fullName: string;
  email: string;
  phone: string;
  role: 'user' | 'admin';
}

export interface Profile {
  id: string;
  userId: string;
  publicId: string;
  fullName: string;
  email: string | null;
  phone: string | null;
  avatarUrl: string | null;
  country: string | null;
  city: string | null;
  role: 'user' | 'admin';
  isVerified: boolean;
  verificationStatus: VerificationStatus;
  ratingAvg: number;
  ratingCount: number;
  createdAt: string | null;
}

export interface UserSummary {
  id: string;
  publicId: string;
  fullName: string;
  avatarUrl: string | null;
  verificationStatus: VerificationStatus;
  ratingAvg: number;
  ratingCount: number;
}

export interface Trip {
  id: string;
  ownerId: string;
  departureCountry: string;
  departureCity: string;
  arrivalCountry: string;
  arrivalCity: string;
  departureDate: string;
  departureTime: string;
  availableWeight: number;
  pricePerKg: number;
  currency: string;
  description: string | null;
  requestDeadline: string | null;
  dropZone: string | null;
  acceptedPackageTypes: string[];
  status: TripStatus;
  createdAt: string;
}

export interface TripInput {
  departureCountry: string;
  departureCity: string;
  arrivalCountry: string;
  arrivalCity: string;
  departureDate: string;
  departureTime: string;
  availableWeight: number;
  pricePerKg: number;
  currency: string;
  description?: string | null;
  requestDeadline?: string | null;
  dropZone?: string | null;
  acceptedPackageTypes: string[];
}

export interface TripSummary {
  id: string;
  departureCity: string;
  departureCountry: string;
  arrivalCity: string;
  arrivalCountry: string;
  departureDate: string | null;
  departureTime: string | null;
  status: TripStatus;
}

export interface RequestEvent {
  status: RequestStatus;
  at: string;
  by: string | null;
  note: string | null;
}

export interface PackageRequest {
  id: string;
  reference: string | null;
  tripId: string;
  tripOwnerId: string;
  senderId: string;
  weight: number;
  description: string | null;
  country: string;
  city: string;
  neighborhood: string | null;
  recipientName: string | null;
  recipientPhone: string | null;
  pricePerKg: number;
  currency: string;
  totalPrice: number;
  status: RequestStatus;
  events: RequestEvent[];
  deliveryCode: string | null;
  trip: TripSummary | null;
  sender: UserSummary | null;
  traveler: UserSummary | null;
  createdAt: string;
  updatedAt: string | null;
}

export interface RequestInput {
  tripId: string;
  weight: number;
  description?: string | null;
  country: string;
  city: string;
  neighborhood?: string | null;
  recipientName?: string | null;
  recipientPhone?: string | null;
}

export interface Conversation {
  id: string;
  participantIds: string[];
  tripId: string | null;
  lastMessage: string | null;
  lastMessageAt: string | null;
  lastSenderId: string | null;
  unreadCount: number;
  participants: UserSummary[];
  createdAt: string;
}

export interface Message {
  id: string;
  conversationId: string;
  senderId: string;
  content: string;
  type: 'text' | 'image';
  isRead: boolean;
  readAt: string | null;
  createdAt: string;
}

export interface Notification {
  id: string;
  type: string;
  title: string;
  body: string;
  data: Record<string, string>;
  isRead: boolean;
  createdAt: string;
}

export interface Review {
  id: string;
  requestId: string;
  authorId: string;
  targetId: string;
  rating: number;
  comment: string | null;
  role: 'sender' | 'traveler';
  author: UserSummary | null;
  createdAt: string;
}

export interface VerificationRequest {
  id: string;
  userId: string;
  documentUrls: string[];
  documentType: DocumentType;
  status: 'pending' | 'approved' | 'rejected';
  submittedAt: string;
  reviewedAt: string | null;
  reviewNote: string | null;
}

export interface Money {
  currency: string;
  amount: number;
}

export interface Dashboard {
  sender: { counts: Record<string, number>; spent: Money[] };
  traveler: { counts: Record<string, number>; earned: Money[]; kgTransported: number };
  unreadMessages: number;
  unreadNotifications: number;
  upcomingTrips: Trip[];
  actionRequired: PackageRequest[];
}

export interface TripSearch {
  departureCountry?: string;
  departureCity?: string;
  arrivalCountry?: string;
  arrivalCity?: string;
  date?: string;
  minWeight?: number;
}

export class ApiError extends Error {
  constructor(message: string, public status = 0) {
    super(message);
  }
}
