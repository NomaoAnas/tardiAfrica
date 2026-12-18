import dotenv from 'dotenv';

dotenv.config();

/** Lit une variable d'environnement obligatoire (leve une erreur si absente en production). */
function required(name, fallback) {
  const value = process.env[name] ?? fallback;
  if (value === undefined || value === '') {
    if (process.env.NODE_ENV === 'production') {
      throw new Error(`Variable d'environnement manquante : ${name}`);
    }
    return fallback;
  }
  return value;
}

function bool(name, fallback = false) {
  const value = process.env[name];
  if (value === undefined || value === '') return fallback;
  return ['1', 'true', 'yes', 'on'].includes(value.toLowerCase());
}

function int(name, fallback) {
  const value = Number.parseInt(process.env[name] ?? '', 10);
  return Number.isNaN(value) ? fallback : value;
}

export const env = {
  port: int('PORT', 4000),
  nodeEnv: process.env.NODE_ENV ?? 'development',
  get isProd() {
    return this.nodeEnv === 'production';
  },
  corsOrigins: (process.env.CORS_ORIGINS ?? '*')
      .split(',')
      .map((o) => o.trim())
      .filter(Boolean),

  /// Nombre de proxys de confiance devant l'API (repartiteur de charge,
  /// Nginx…) : conditionne l'IP vue par les limiteurs de debit.
  trustProxy: int('TRUST_PROXY', 1),

  mongoUri: required('MONGODB_URI', ''),
  /// Taille du pool de connexions par instance. Chaque requete concurrente
  /// en consomme une : a augmenter avec la charge, dans la limite du plan Atlas.
  mongoMaxPoolSize: int('MONGODB_MAX_POOL_SIZE', 20),

  /// Active l'adaptateur Redis de Socket.IO (plusieurs instances de l'API).
  redisUrl: process.env.REDIS_URL ?? '',
  // L'URI copiee depuis Atlas ne contient generalement pas de nom de base :
  // on le fournit separement plutot que de demander de bricoler l'URI.
  mongoDbName: process.env.MONGODB_DB_NAME || 'tardiafrica',

  jwtSecret: required('JWT_SECRET', 'dev-only-insecure-secret'),
  jwtExpiresIn: process.env.JWT_EXPIRES_IN ?? '30d',

  otpLength: int('OTP_LENGTH', 6),
  otpTtlMinutes: int('OTP_TTL_MINUTES', 10),
  otpDebugLog: bool('OTP_DEBUG_LOG', true),

  smtp: {
    host: process.env.SMTP_HOST ?? '',
    port: int('SMTP_PORT', 587),
    secure: bool('SMTP_SECURE', false),
    user: process.env.SMTP_USER ?? '',
    password: process.env.SMTP_PASSWORD ?? '',
    from: process.env.MAIL_FROM ?? 'TardiAfrica <no-reply@tardiafrica.com>',
    get enabled() {
      return Boolean(this.host);
    },
  },

  appwrite: {
    endpoint: process.env.APPWRITE_ENDPOINT ?? 'https://nyc.cloud.appwrite.io/v1',
    projectId: process.env.APPWRITE_PROJECT_ID ?? '',
    apiKey: process.env.APPWRITE_API_KEY ?? '',
    buckets: {
      avatars: process.env.APPWRITE_BUCKET_AVATARS ?? '',
      packages: process.env.APPWRITE_BUCKET_PACKAGES ?? '',
      verification: process.env.APPWRITE_BUCKET_VERIFICATION ?? '',
    },
    get enabled() {
      return Boolean(this.projectId && this.apiKey);
    },
  },
};
