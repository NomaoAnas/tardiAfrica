import { z } from 'zod';
import mongoose from 'mongoose';
import { VerificationRequest } from '../models/VerificationRequest.js';
import { User } from '../models/User.js';
import { uploadFile, buckets, readFile, fileIdFromUrl } from '../services/storage.service.js';
import { notify } from '../services/notification.service.js';
import { hydrateAuthors } from '../services/hydrate.service.js';
import { userSummary } from '../models/User.js';
import { ApiError } from '../utils/ApiError.js';
import { asyncHandler } from '../utils/asyncHandler.js';

const DOCUMENT_TYPES = ['national_id', 'passport', 'driving_license'];

export const submitSchema = z.object({
  documentType: z.enum(DOCUMENT_TYPES),
});

export const reviewSchema = z.object({
  status: z.enum(['approved', 'rejected']),
  reviewNote: z.string().trim().max(500).nullable().optional(),
});

/// Depose une demande de verification d'identite. Les documents partent vers
/// le bucket Appwrite prive : ils ne sont jamais lisibles publiquement, seul
/// le serveur (via sa cle API) peut les relire pour la moderation.
export const submitVerification = asyncHandler(async (req, res) => {
  const files = req.files ?? [];
  if (files.length === 0) throw ApiError.badRequest('Aucun document recu');

  const pending = await VerificationRequest.exists({ userId: req.user._id, status: 'pending' });
  if (pending) throw ApiError.conflict('Une demande de verification est deja en cours');

  const documentUrls = [];
  for (const file of files) {
    // Sequentiel volontairement : deux ou trois fichiers au plus, et cela
    // evite de saturer le quota Appwrite en cas de rafale.
    // eslint-disable-next-line no-await-in-loop
    const { url } = await uploadFile({
      bucketId: buckets.verification,
      buffer: file.buffer,
      filename: file.originalname || 'document',
      publicRead: false,
    });
    documentUrls.push(url);
  }

  const request = await VerificationRequest.create({
    userId: req.user._id,
    documentUrls,
    documentType: req.body.documentType,
    status: 'pending',
    submittedAt: new Date(),
  });

  req.user.verificationStatus = 'pending';
  await req.user.save();

  res.status(201).json({ request: request.toPublicJSON() });
});

export const getMyLatestRequest = asyncHandler(async (req, res) => {
  const request = await VerificationRequest.findOne({ userId: req.user._id }).sort({
    submittedAt: -1,
  });
  res.json({ request: request ? request.toPublicJSON() : null });
});

/// Statut public d'un autre membre : on n'expose que le statut, jamais les
/// documents d'identite.
export const getUserStatus = asyncHandler(async (req, res) => {
  const { userId } = req.params;
  if (!mongoose.isValidObjectId(userId)) throw ApiError.notFound('Profil introuvable');

  const user = await User.findById(userId).select('verificationStatus');
  if (!user) throw ApiError.notFound('Profil introuvable');

  res.json({ status: user.verificationStatus });
});

/// Moderation (role admin) : approuve ou rejette une demande et synchronise
/// le badge affiche sur le profil.
export const reviewVerification = asyncHandler(async (req, res) => {
  const { id } = req.params;
  if (!mongoose.isValidObjectId(id)) throw ApiError.notFound('Demande introuvable');

  const request = await VerificationRequest.findById(id);
  if (!request) throw ApiError.notFound('Demande introuvable');
  if (request.status !== 'pending') throw ApiError.badRequest('Cette demande est deja traitee');

  request.status = req.body.status;
  request.reviewNote = req.body.reviewNote ?? null;
  request.reviewedAt = new Date();
  await request.save();

  await User.updateOne({ _id: request.userId }, { verificationStatus: request.status });

  const approved = request.status === 'approved';
  notify(request.userId, {
    type: approved ? 'verification_approved' : 'verification_rejected',
    title: approved ? 'Identite verifiee' : 'Verification refusee',
    body: approved
      ? 'Votre badge « identite verifiee » est desormais visible sur votre profil.'
      : `Vos documents n'ont pas pu etre valides${request.reviewNote ? ` : ${request.reviewNote}` : '.'}`,
  });

  res.json({ request: request.toPublicJSON() });
});

/// File d'attente de moderation (role admin), plus anciennes d'abord.
export const listPendingVerifications = asyncHandler(async (_req, res) => {
  const requests = await VerificationRequest.find({ status: 'pending' })
    .sort({ submittedAt: 1 })
    .limit(100)
    .lean();
  await hydrateAuthors(requests, 'userId');

  res.json({
    requests: requests.map((r) => ({
      id: r._id.toString(),
      userId: r.userId.toString(),
      user: userSummary(r.author),
      documentType: r.documentType,
      documentCount: r.documentUrls.length,
      status: r.status,
      submittedAt: r.submittedAt.toISOString(),
    })),
  });
});

/// Sert un document d'identite a un moderateur, sans jamais rendre le
/// fichier public. `no-store` : il ne doit rester dans aucun cache.
export const getVerificationDocument = asyncHandler(async (req, res) => {
  const { id, index } = req.params;
  if (!mongoose.isValidObjectId(id)) throw ApiError.notFound('Demande introuvable');

  const request = await VerificationRequest.findById(id).lean();
  const url = request?.documentUrls?.[Number(index)];
  const fileId = fileIdFromUrl(url);
  if (!fileId) throw ApiError.notFound('Document introuvable');

  const { mimeType, buffer } = await readFile(buckets.verification, fileId);
  res.set({
    'Content-Type': mimeType,
    'Cache-Control': 'no-store',
    'X-Content-Type-Options': 'nosniff',
  });
  res.send(buffer);
});
