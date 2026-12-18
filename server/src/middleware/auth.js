import { verifyAccessToken } from '../services/token.service.js';
import { User } from '../models/User.js';
import { ApiError } from '../utils/ApiError.js';
import { asyncHandler } from '../utils/asyncHandler.js';

function extractToken(req) {
  const header = req.headers.authorization ?? '';
  if (header.startsWith('Bearer ')) return header.slice(7).trim();
  return null;
}

/// Resout le membre porte par un JWT, ou null si le token est invalide,
/// revoque (tokenVersion depassee) ou si le compte n'existe plus.
/// Partage par les routes HTTP et la poignee de main Socket.IO.
export async function resolveUserFromToken(token) {
  let payload;
  try {
    payload = verifyAccessToken(token);
  } catch {
    return { user: null, reason: 'Session expiree, reconnectez-vous' };
  }

  const user = await User.findById(payload.sub);
  if (!user) return { user: null, reason: 'Compte introuvable' };

  // Les tokens emis avant l'ajout de `tv` valent la version 0.
  if ((payload.tv ?? 0) !== (user.tokenVersion ?? 0)) {
    return { user: null, reason: 'Session revoquee, reconnectez-vous' };
  }

  return { user, reason: null };
}

/// Exige un JWT valide et attache `req.user` (document Mongoose).
export const requireAuth = asyncHandler(async (req, _res, next) => {
  const token = extractToken(req);
  if (!token) throw ApiError.unauthorized();

  const { user, reason } = await resolveUserFromToken(token);
  if (!user) throw ApiError.unauthorized(reason);

  // Un compte non verifie ne doit jamais pouvoir utiliser l'API metier, meme
  // avec un token techniquement valide.
  if (!user.isVerified) throw ApiError.unauthorized('Compte non verifie');

  req.user = user;
  next();
});

/// Comme requireAuth, mais laisse passer les requetes anonymes.
export const optionalAuth = asyncHandler(async (req, _res, next) => {
  const token = extractToken(req);
  if (!token) return next();
  const { user } = await resolveUserFromToken(token);
  req.user = user;
  next();
});

export const requireAdmin = (req, _res, next) => {
  if (req.user?.role !== 'admin') return next(ApiError.forbidden());
  next();
};
