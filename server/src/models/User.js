import mongoose from 'mongoose';
import bcrypt from 'bcryptjs';

/// Un seul document par utilisateur : il porte a la fois le compte
/// (email / mot de passe / verification) et le profil public, la ou Appwrite
/// separait `Account` et la collection `users`.
const userSchema = new mongoose.Schema(
  {
    publicId: { type: String, required: true, unique: true, index: true, trim: true },
    fullName: { type: String, required: true, trim: true },
    email: { type: String, required: true, unique: true, lowercase: true, trim: true, index: true },
    passwordHash: { type: String, required: true, select: false },
    phone: { type: String, default: null, trim: true },
    avatarUrl: { type: String, default: null },
    country: { type: String, default: null, trim: true },
    city: { type: String, default: null, trim: true },
    role: { type: String, enum: ['user', 'admin'], default: 'user' },

    /// Email confirme via OTP. Tant que c'est faux, la connexion renvoie
    /// `requiresVerification` au lieu d'un token.
    isVerified: { type: Boolean, default: false },

    verificationStatus: {
      type: String,
      enum: ['none', 'pending', 'approved', 'rejected'],
      default: 'none',
    },

    ratingAvg: { type: Number, default: 0, min: 0, max: 5 },
    ratingCount: { type: Number, default: 0, min: 0 },

    /// Incremente a chaque changement de mot de passe ou « deconnexion de
    /// tous les appareils » : les JWT portent cette valeur et ceux emis avant
    /// l'incrementation sont refuses.
    tokenVersion: { type: Number, default: 0 },

    /// Membres bloques : ils ne peuvent plus ecrire a cet utilisateur.
    blockedUserIds: {
      type: [{ type: mongoose.Schema.Types.ObjectId, ref: 'User' }],
      default: [],
    },
  },
  { timestamps: true },
);

userSchema.methods.comparePassword = function comparePassword(plain) {
  return bcrypt.compare(plain, this.passwordHash);
};

/// Representation renvoyee par l'API. Les noms de champs sont identiques a
/// ceux des documents Appwrite pour que les modeles Flutter restent valides.
userSchema.methods.toPublicJSON = function toPublicJSON() {
  return {
    id: this._id.toString(),
    userId: this._id.toString(),
    publicId: this.publicId,
    fullName: this.fullName,
    email: this.email,
    phone: this.phone,
    avatarUrl: this.avatarUrl,
    country: this.country,
    city: this.city,
    role: this.role,
    isVerified: this.isVerified,
    verificationStatus: this.verificationStatus,
    ratingAvg: this.ratingAvg,
    ratingCount: this.ratingCount,
    createdAt: this.createdAt?.toISOString() ?? null,
  };
};

/// Version minimale utilisee par les routes d'authentification.
userSchema.methods.toAccountJSON = function toAccountJSON() {
  return {
    id: this._id.toString(),
    fullName: this.fullName,
    email: this.email,
    phone: this.phone ?? '',
    role: this.role,
  };
};

/// Resume public embarque dans les listes (demandes, conversations, avis) :
/// le client n'a plus a charger chaque profil un par un.
export const USER_SUMMARY_FIELDS = 'publicId fullName avatarUrl verificationStatus ratingAvg ratingCount';

export function userSummary(user) {
  if (!user?._id) return null;
  return {
    id: user._id.toString(),
    publicId: user.publicId,
    fullName: user.fullName,
    avatarUrl: user.avatarUrl ?? null,
    verificationStatus: user.verificationStatus ?? 'none',
    ratingAvg: user.ratingAvg ?? 0,
    ratingCount: user.ratingCount ?? 0,
  };
}

/// Vrai si l'un des deux membres a bloque l'autre.
export async function isBlockedBetween(userIdA, userIdB) {
  return Boolean(
    await User.exists({
      $or: [
        { _id: userIdA, blockedUserIds: userIdB },
        { _id: userIdB, blockedUserIds: userIdA },
      ],
    }),
  );
}

export const User = mongoose.model('User', userSchema);

export async function hashPassword(plain) {
  return bcrypt.hash(plain, 12);
}
