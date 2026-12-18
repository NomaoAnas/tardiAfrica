import { ApiError } from '../utils/ApiError.js';
import { logger } from '../utils/logger.js';
import { env } from '../config/env.js';

export function notFoundHandler(req, _res, next) {
  next(ApiError.notFound(`Route inconnue : ${req.method} ${req.originalUrl}`));
}

// eslint-disable-next-line no-unused-vars
export function errorHandler(err, _req, res, _next) {
  let error = err;

  // Traduit les erreurs Mongoose en erreurs applicatives lisibles cote client.
  if (error?.name === 'ValidationError') {
    error = ApiError.badRequest(Object.values(error.errors)[0]?.message ?? 'Donnees invalides');
  } else if (error?.name === 'CastError') {
    error = ApiError.badRequest('Identifiant invalide');
  } else if (error?.code === 11000) {
    const field = Object.keys(error.keyPattern ?? {})[0];
    error = ApiError.conflict(
      field === 'publicId'
        ? 'Cet identifiant public est deja utilise'
        : field === 'email'
          ? 'Un compte existe deja avec cet email'
          : 'Cette ressource existe deja',
    );
  } else if (error?.type === 'entity.too.large') {
    error = new ApiError(413, 'Requete trop volumineuse');
  } else if (error?.type === 'entity.parse.failed') {
    error = ApiError.badRequest('Corps de requete JSON invalide');
  } else if (error?.code === 'LIMIT_FILE_SIZE') {
    error = ApiError.badRequest('Fichier trop volumineux (10 Mo maximum)');
  }

  if (!(error instanceof ApiError)) {
    logger.error(error?.stack ?? error);
    error = ApiError.internal();
  }

  if (error.statusCode >= 500) logger.error(error.message);

  res.status(error.statusCode).json({
    error: {
      message: error.message,
      ...(error.details ? { details: error.details } : {}),
      ...(env.isProd ? {} : { status: error.statusCode }),
    },
  });
}
