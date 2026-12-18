import mongoose from 'mongoose';
import { env } from './env.js';
import { logger } from '../utils/logger.js';

/// Connexion a MongoDB Atlas.
///
/// Atlas echoue presque toujours pour l'une de trois raisons (mot de passe,
/// adresse IP non autorisee, URI mal recopiee) et le message brut du driver
/// ne le dit pas clairement. On les traduit ici pour eviter une demi-heure
/// de tatonnement au demarrage.
export async function connectDatabase() {
  mongoose.set('strictQuery', true);

  assertUsableUri(env.mongoUri);

  try {
    await mongoose.connect(env.mongoUri, {
      // L'URI copiee depuis Atlas ne nomme generalement aucune base (elle se
      // termine par "/?retryWrites=..."). On complete alors avec
      // MONGODB_DB_NAME, sans jamais ecraser une base deja precisee dans l'URI.
      ...(databaseInUri(env.mongoUri) ? {} : { dbName: env.mongoDbName }),
      serverSelectionTimeoutMS: 15000,
      // Atlas ferme les connexions inactives : un pool modeste avec expiration
      // evite de garder des sockets mortes sur un dyno qui dort.
      maxPoolSize: env.mongoMaxPoolSize,
      minPoolSize: 1,
      maxIdleTimeMS: 60000,
      retryWrites: true,
      // Echoue vite plutot que d'empiler les requetes quand la base sature.
      waitQueueTimeoutMS: 10000,
      socketTimeoutMS: 45000,
      // Les index sont crees au demarrage en developpement ; en production on
      // les synchronise explicitement (npm run db:indexes) pour ne pas bloquer
      // une grosse collection au deploiement.
      autoIndex: !env.isProd,
    });
  } catch (error) {
    throw new Error(explainConnectionError(error), { cause: error });
  }

  logger.info(`MongoDB connecte : base "${mongoose.connection.name}" sur ${describeHost()}`);

  mongoose.connection.on('disconnected', () => logger.warn('MongoDB deconnecte'));
  mongoose.connection.on('reconnected', () => logger.info('MongoDB reconnecte'));
  mongoose.connection.on('error', (err) => logger.error('Erreur MongoDB', err?.message ?? err));
}

/// Nom de base present dans l'URI, ou null. Le segment se situe entre le
/// dernier "/" et l'eventuel "?" de la chaine de requete.
function databaseInUri(uri) {
  const withoutScheme = uri.slice(uri.indexOf('://') + 3);
  const afterHost = withoutScheme.slice(withoutScheme.indexOf('/') + 1);
  if (!withoutScheme.includes('/')) return null;

  const name = afterHost.split('?')[0];
  return name.length > 0 ? name : null;
}

function describeHost() {
  const [host] = mongoose.connection.host?.split(',') ?? [];
  return host ?? 'hote inconnu';
}

/// Verifie les erreurs de recopie les plus courantes avant meme de tenter
/// la connexion : le message est plus utile qu'un timeout de 15 secondes.
function assertUsableUri(uri) {
  if (!uri || !/^mongodb(\+srv)?:\/\//.test(uri)) {
    throw new Error(
      'MONGODB_URI invalide : elle doit commencer par "mongodb+srv://" (Atlas) ou "mongodb://".',
    );
  }

  // Les URI copiees depuis Atlas gardent des marqueurs a remplacer ; un oubli
  // produit sinon une erreur d'authentification difficile a interpreter.
  const placeholder = uri.match(/<[^>]+>/);
  if (placeholder) {
    throw new Error(
      `MONGODB_URI contient encore le marqueur "${placeholder[0]}" : remplacez-le par la valeur `
        + 'correspondante de votre utilisateur Atlas (Database Access).',
    );
  }

  // Un mot de passe contenant @ / : ? # doit etre encode, sinon le driver
  // decoupe l'URI au mauvais endroit et renvoie une erreur incomprehensible.
  const credentials = uri.slice(uri.indexOf('://') + 3, uri.indexOf('@'));
  if (uri.includes('@') && credentials.split(':').length > 2) {
    throw new Error(
      'Le mot de passe dans MONGODB_URI contient un caractere special non encode (@ : / ? #). '
        + 'Encodez-le en pourcentage, ou choisissez un mot de passe alphanumerique dans Atlas.',
    );
  }
}

function explainConnectionError(error) {
  const message = error?.message ?? String(error);

  if (/bad auth|Authentication failed/i.test(message)) {
    return 'Atlas a refuse les identifiants : verifiez le nom d\'utilisateur et le mot de passe '
      + 'dans MONGODB_URI (Database Access > Edit > Edit Password).';
  }

  if (/IP that isn't whitelisted|not allowed to access|ETIMEDOUT|ECONNREFUSED/i.test(message)) {
    return 'Atlas n\'accepte pas votre adresse IP. Ajoutez-la dans Network Access > Add IP Address '
      + '(ou 0.0.0.0/0 pour autoriser tout le monde en developpement).';
  }

  if (/querySrv|ENOTFOUND|getaddrinfo/i.test(message)) {
    return 'Le nom d\'hote Atlas est introuvable : verifiez que MONGODB_URI a bien ete copiee en '
      + 'entier, et que vous avez une connexion internet.';
  }

  return `Connexion a MongoDB impossible : ${message}`;
}
