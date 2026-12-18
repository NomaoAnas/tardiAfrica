import { z } from 'zod';
import mongoose from 'mongoose';
import { User, USER_SUMMARY_FIELDS, userSummary } from '../models/User.js';
import { PackageRequest } from '../models/PackageRequest.js';
import { uploadFile, buckets } from '../services/storage.service.js';
import { slugify } from '../utils/publicId.js';
import { ApiError } from '../utils/ApiError.js';
import { asyncHandler } from '../utils/asyncHandler.js';

export const updateProfileSchema = z
  .object({
    fullName: z.string().trim().min(2).max(80).optional(),
    publicId: z
      .string()
      .trim()
      .min(3, "L'identifiant doit contenir au moins 3 caracteres")
      .max(40)
      .regex(/^[a-z0-9.]+$/, "L'identifiant ne peut contenir que des lettres minuscules, chiffres et points")
      .optional(),
    phone: z.string().trim().max(30).nullable().optional(),
    country: z.string().trim().max(80).nullable().optional(),
    city: z.string().trim().max(80).nullable().optional(),
  })
  .refine((data) => Object.keys(data).length > 0, { message: 'Aucun champ a mettre a jour' });

export const checkPublicIdSchema = z.object({
  publicId: z.string().trim().min(1),
});

async function findUserOr404(userId) {
  if (!mongoose.isValidObjectId(userId)) throw ApiError.notFound('Profil introuvable');
  const user = await User.findById(userId);
  if (!user) throw ApiError.notFound('Profil introuvable');
  return user;
}

export const getMyProfile = asyncHandler(async (req, res) => {
  res.json({ profile: req.user.toPublicJSON() });
});

/// Profil vu par un autre membre : l'email n'est jamais expose, et le
/// telephone seulement quand un colis est en cours entre les deux (il faut
/// alors pouvoir s'appeler pour la remise).
async function profileFor(user, viewer) {
  const json = user.toPublicJSON();
  if (user._id.equals(viewer._id)) return json;

  json.email = null;
  const dealInProgress = await PackageRequest.exists({
    status: { $in: ['accepted', 'in_transit'] },
    $or: [
      { senderId: viewer._id, tripOwnerId: user._id },
      { senderId: user._id, tripOwnerId: viewer._id },
    ],
  });
  if (!dealInProgress) json.phone = null;
  return json;
}

export const getProfile = asyncHandler(async (req, res) => {
  const user = await findUserOr404(req.params.userId);
  res.json({ profile: await profileFor(user, req.user) });
});

export const getProfileByPublicId = asyncHandler(async (req, res) => {
  const user = await User.findOne({ publicId: slugify(req.params.publicId) });
  if (!user) throw ApiError.notFound('Aucun utilisateur avec cet identifiant');
  res.json({ profile: await profileFor(user, req.user) });
});

/// Un identifiant est disponible s'il n'est pris par personne, ou s'il est
/// deja celui de l'utilisateur courant (aucun changement reel).
export const checkPublicIdAvailability = asyncHandler(async (req, res) => {
  const publicId = slugify(req.validatedQuery.publicId);
  const owner = await User.findOne({ publicId }).select('_id');
  const available = !owner || owner._id.equals(req.user._id);
  res.json({ available });
});

export const updateMyProfile = asyncHandler(async (req, res) => {
  const { fullName, publicId, phone, country, city } = req.body;
  const user = req.user;

  if (publicId !== undefined) {
    const normalized = slugify(publicId);
    if (normalized !== user.publicId) {
      const taken = await User.exists({ publicId: normalized, _id: { $ne: user._id } });
      if (taken) throw ApiError.conflict('Cet identifiant public est deja utilise');
      user.publicId = normalized;
    }
  }
  if (fullName !== undefined) user.fullName = fullName;
  if (phone !== undefined) user.phone = phone;
  if (country !== undefined) user.country = country;
  if (city !== undefined) user.city = city;

  await user.save();
  res.json({ profile: user.toPublicJSON() });
});

/// L'avatar utilise l'identifiant de l'utilisateur comme fileId : chaque
/// nouvel upload remplace le precedent au lieu d'empiler des fichiers morts.
export const uploadAvatar = asyncHandler(async (req, res) => {
  if (!req.file) throw ApiError.badRequest('Aucun fichier recu');

  const { url } = await uploadFile({
    bucketId: buckets.avatars,
    buffer: req.file.buffer,
    filename: req.file.originalname || 'avatar.jpg',
    fileId: req.user._id.toString(),
    publicRead: true,
  });

  // Le parametre de cache-busting force les clients a recharger l'image
  // alors que l'URL Appwrite reste identique d'un upload a l'autre.
  const avatarUrl = `${url}&v=${Date.now()}`;
  req.user.avatarUrl = avatarUrl;
  await req.user.save();

  res.json({ avatarUrl, profile: req.user.toPublicJSON() });
});

// --- Blocage ---

export const getBlockedUsers = asyncHandler(async (req, res) => {
  const me = await User.findById(req.user._id).select('blockedUserIds').lean();
  const users = await User.find({ _id: { $in: me?.blockedUserIds ?? [] } })
    .select(USER_SUMMARY_FIELDS)
    .lean();
  res.json({ users: users.map(userSummary) });
});

/// Bloquer un membre : il ne peut plus ouvrir de conversation ni ecrire,
/// dans un sens comme dans l'autre. `$addToSet` rend l'operation idempotente.
export const blockUser = asyncHandler(async (req, res) => {
  const target = await findUserOr404(req.params.userId);
  if (target._id.equals(req.user._id)) {
    throw ApiError.badRequest('Vous ne pouvez pas vous bloquer vous-meme');
  }
  await User.updateOne({ _id: req.user._id }, { $addToSet: { blockedUserIds: target._id } });
  res.status(204).send();
});

export const unblockUser = asyncHandler(async (req, res) => {
  if (!mongoose.isValidObjectId(req.params.userId)) throw ApiError.notFound('Profil introuvable');
  await User.updateOne({ _id: req.user._id }, { $pull: { blockedUserIds: req.params.userId } });
  res.status(204).send();
});

/// Relation entre le membre courant et un autre : sert a l'ecran de profil
/// public pour afficher « Bloquer » ou « Debloquer ».
export const getRelationship = asyncHandler(async (req, res) => {
  if (!mongoose.isValidObjectId(req.params.userId)) throw ApiError.notFound('Profil introuvable');
  const [blockedByMe, blockedMe] = await Promise.all([
    User.exists({ _id: req.user._id, blockedUserIds: req.params.userId }),
    User.exists({ _id: req.params.userId, blockedUserIds: req.user._id }),
  ]);
  res.json({ blockedByMe: Boolean(blockedByMe), blockedMe: Boolean(blockedMe) });
});
