import { z } from 'zod';
import { User, hashPassword } from '../models/User.js';
import { issueOtp, consumeOtp } from '../services/otp.service.js';
import { signAccessToken } from '../services/token.service.js';
import { notify } from '../services/notification.service.js';
import { disconnectUser } from '../socket.js';
import { generatePublicId } from '../utils/publicId.js';
import { ApiError } from '../utils/ApiError.js';
import { asyncHandler } from '../utils/asyncHandler.js';

export const signUpSchema = z.object({
  fullName: z.string().trim().min(2, 'Le nom doit contenir au moins 2 caracteres').max(80),
  email: z.string().trim().toLowerCase().email('Adresse email invalide'),
  password: z.string().min(8, 'Le mot de passe doit contenir au moins 8 caracteres').max(128),
});

export const verifyOtpSchema = z.object({
  userId: z.string().trim().min(1),
  code: z.string().trim().min(4).max(10),
});

export const resendOtpSchema = z.object({
  email: z.string().trim().toLowerCase().email('Adresse email invalide'),
});

export const signInSchema = z.object({
  email: z.string().trim().toLowerCase().email('Adresse email invalide'),
  password: z.string().min(1, 'Mot de passe requis'),
});

/// Cree le compte (non verifie) et envoie le code OTP.
/// Un compte existant mais jamais verifie est reutilise : cela evite de
/// bloquer definitivement une adresse dont la premiere inscription a echoue.
export const signUp = asyncHandler(async (req, res) => {
  const { fullName, email, password } = req.body;

  const existing = await User.findOne({ email });
  if (existing) {
    if (existing.isVerified) {
      throw ApiError.conflict('Un compte existe deja avec cet email');
    }
    existing.fullName = fullName;
    existing.passwordHash = await hashPassword(password);
    await existing.save();
    await issueOtp(existing);
    return res.status(200).json({ userId: existing._id.toString(), email: existing.email });
  }

  const user = await User.create({
    fullName,
    email,
    passwordHash: await hashPassword(password),
    publicId: await generatePublicId(fullName),
  });

  await issueOtp(user);
  res.status(201).json({ userId: user._id.toString(), email: user.email });
});

/// Valide le code OTP, marque le compte verifie et renvoie le token.
export const verifyOtp = asyncHandler(async (req, res) => {
  const { userId, code } = req.body;

  const user = await User.findById(userId).catch(() => null);
  if (!user) throw ApiError.notFound('Compte introuvable');

  await consumeOtp(user._id, code);

  if (!user.isVerified) {
    user.isVerified = true;
    await user.save();
  }

  res.json({ token: signAccessToken(user), user: user.toAccountJSON() });
});

export const resendOtp = asyncHandler(async (req, res) => {
  const { email } = req.body;

  const user = await User.findOne({ email });
  if (!user) throw ApiError.notFound('Aucun compte avec cet email');

  await issueOtp(user);
  res.json({ userId: user._id.toString(), email: user.email });
});

/// Connexion. Un compte non verifie ne recoit pas de token : on renvoie
/// `requiresVerification` et un nouveau code est envoye automatiquement.
export const signIn = asyncHandler(async (req, res) => {
  const { email, password } = req.body;

  const user = await User.findOne({ email }).select('+passwordHash');
  if (!user || !(await user.comparePassword(password))) {
    throw ApiError.unauthorized('Email ou mot de passe incorrect');
  }

  if (!user.isVerified) {
    await issueOtp(user);
    return res.json({
      requiresVerification: true,
      userId: user._id.toString(),
      email: user.email,
    });
  }

  res.json({
    requiresVerification: false,
    token: signAccessToken(user),
    user: user.toAccountJSON(),
  });
});

/// Les JWT sont sans etat : la deconnexion consiste a jeter le token cote
/// client. L'endpoint existe pour garder un point d'extension (revocation).
export const signOut = asyncHandler(async (_req, res) => {
  res.status(204).send();
});

export const me = asyncHandler(async (req, res) => {
  res.json({ user: req.user.toAccountJSON(), profile: req.user.toPublicJSON() });
});

export const changePasswordSchema = z.object({
  currentPassword: z.string().min(1, 'Mot de passe actuel requis'),
  newPassword: z
    .string()
    .min(8, 'Le nouveau mot de passe doit contenir au moins 8 caracteres')
    .max(128),
});

/// Change le mot de passe et revoque toutes les autres sessions : un mot de
/// passe change parce qu'il a fuite ne doit laisser aucun appareil connecte.
/// Un nouveau token est renvoye pour que l'appareil courant reste connecte.
export const changePassword = asyncHandler(async (req, res) => {
  const { currentPassword, newPassword } = req.body;

  const user = await User.findById(req.user._id).select('+passwordHash');
  if (!(await user.comparePassword(currentPassword))) {
    throw ApiError.badRequest('Le mot de passe actuel est incorrect');
  }
  if (currentPassword === newPassword) {
    throw ApiError.badRequest("Le nouveau mot de passe doit etre different de l'ancien");
  }

  user.passwordHash = await hashPassword(newPassword);
  user.tokenVersion = (user.tokenVersion ?? 0) + 1;
  await user.save();

  disconnectUser(user._id);
  notify(user._id, {
    type: 'security_alert',
    title: 'Mot de passe modifie',
    body: "Votre mot de passe a ete change et vos autres appareils ont ete deconnectes. Si ce n'est pas vous, contactez le support.",
  });

  res.json({ token: signAccessToken(user), user: user.toAccountJSON() });
});

/// Deconnecte tous les appareils, y compris celui qui fait la demande.
export const signOutAll = asyncHandler(async (req, res) => {
  await User.updateOne({ _id: req.user._id }, { $inc: { tokenVersion: 1 } });
  disconnectUser(req.user._id);
  res.status(204).send();
});
