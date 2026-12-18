import rateLimit from 'express-rate-limit';
import { env } from '../config/env.js';

/// Limiteur applique par membre plutot que par IP : derriere un operateur
/// mobile, des centaines d'utilisateurs partagent parfois la meme adresse
/// publique (CGNAT) et une limite par IP les penaliserait tous ensemble.
/// A placer apres `requireAuth`.
export function perUserLimiter({ windowMs, limit, message }) {
  return rateLimit({
    windowMs,
    limit,
    standardHeaders: 'draft-7',
    legacyHeaders: false,
    // Les tests de bout en bout enchainent les appels bien plus vite qu'un humain.
    skip: () => env.nodeEnv === 'test',
    keyGenerator: (req) => `user:${req.user?._id ?? req.ip}`,
    message: { error: { message } },
  });
}

/// Ecritures metier (voyages, demandes, avis, signalements).
export const writeLimiter = perUserLimiter({
  windowMs: 60 * 1000,
  limit: 30,
  message: 'Trop d\'actions en peu de temps, patientez une minute',
});

/// Envoi de messages : genereux pour une vraie conversation, bloquant pour
/// un script d'envoi en masse.
export const messageLimiter = perUserLimiter({
  windowMs: 60 * 1000,
  limit: 40,
  message: 'Vous envoyez trop de messages, patientez quelques instants',
});

/// Saisie du code de remise : petit espace de codes, on borne donc aussi le
/// debit en plus du compteur d'essais par demande.
export const codeLimiter = perUserLimiter({
  windowMs: 15 * 60 * 1000,
  limit: 20,
  message: 'Trop de tentatives de code, reessayez plus tard',
});
