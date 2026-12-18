import mongoose from 'mongoose';
import { Server } from 'socket.io';
import { resolveUserFromToken } from './middleware/auth.js';
import { Conversation } from './models/Conversation.js';
import { env } from './config/env.js';
import { logger } from './utils/logger.js';

let io = null;

const conversationRoom = (conversationId) => `conversation:${conversationId}`;
const userRoom = (userId) => `user:${userId}`;

/// Remplace le service Realtime d'Appwrite. Un client s'authentifie avec son
/// JWT, rejoint automatiquement sa room personnelle (notifications, badges)
/// puis rejoint explicitement les conversations dont il est participant : il
/// ne peut donc pas ecouter les messages des autres.
export async function initSocket(httpServer) {
  io = new Server(httpServer, {
    cors: {
      origin: env.corsOrigins.includes('*') ? true : env.corsOrigins,
      credentials: true,
    },
    path: '/socket.io',
    // Les messages sont du texte court : inutile d'accepter des trames de 1 Mo.
    maxHttpBufferSize: 64 * 1024,
    pingInterval: 25_000,
    pingTimeout: 20_000,
  });

  await attachRedisAdapter(io);

  io.use(async (socket, next) => {
    const token = socket.handshake.auth?.token ?? socket.handshake.query?.token;
    if (!token) return next(new Error('Authentification requise'));
    try {
      const { user } = await resolveUserFromToken(token);
      if (!user?.isVerified) return next(new Error('Token invalide'));
      socket.userId = user._id.toString();
      next();
    } catch {
      next(new Error('Token invalide'));
    }
  });

  io.on('connection', (socket) => {
    logger.debug(`Socket connecte : ${socket.userId}`);
    socket.join(userRoom(socket.userId));

    // Conversations deja verifiees pour cette socket : evite une requete
    // MongoDB a chaque evenement de frappe.
    const joined = new Set();

    socket.on('conversation:join', async (conversationId, ack) => {
      try {
        if (!mongoose.isValidObjectId(conversationId)) {
          ack?.({ ok: false, error: 'Conversation inaccessible' });
          return;
        }
        const isParticipant = await Conversation.exists({
          _id: conversationId,
          $or: [{ participant1Id: socket.userId }, { participant2Id: socket.userId }],
        });

        if (!isParticipant) {
          ack?.({ ok: false, error: 'Conversation inaccessible' });
          return;
        }

        joined.add(conversationId);
        socket.join(conversationRoom(conversationId));
        ack?.({ ok: true });
      } catch (error) {
        logger.error('conversation:join', error?.message ?? error);
        ack?.({ ok: false, error: 'Erreur serveur' });
      }
    });

    socket.on('conversation:leave', (conversationId) => {
      joined.delete(conversationId);
      socket.leave(conversationRoom(conversationId));
    });

    // Indicateur « est en train d'ecrire » : purement ephemere, rien n'est
    // stocke. Relaye uniquement dans une conversation deja rejointe.
    socket.on('typing', (payload) => {
      const conversationId = payload?.conversationId;
      if (!joined.has(conversationId)) return;
      socket.to(conversationRoom(conversationId)).emit('typing', {
        conversationId,
        userId: socket.userId,
        isTyping: Boolean(payload?.isTyping),
      });
    });

    socket.on('disconnect', () => logger.debug(`Socket deconnecte : ${socket.userId}`));
  });

  return io;
}

/// Avec plusieurs instances de l'API (conteneurs, PM2 en cluster), un message
/// emis par l'instance A doit atteindre un client connecte a l'instance B :
/// l'adaptateur Redis synchronise les rooms entre instances. Sans REDIS_URL,
/// on reste sur l'adaptateur memoire, suffisant pour une instance unique.
async function attachRedisAdapter(server) {
  if (!env.redisUrl) return;
  try {
    const [{ createAdapter }, { createClient }] = await Promise.all([
      import('@socket.io/redis-adapter'),
      import('redis'),
    ]);
    const pub = createClient({ url: env.redisUrl });
    const sub = pub.duplicate();
    await Promise.all([pub.connect(), sub.connect()]);
    server.adapter(createAdapter(pub, sub));
    logger.info('Socket.IO : adaptateur Redis actif');
  } catch (error) {
    logger.error(
      'REDIS_URL est defini mais l\'adaptateur Redis est indisponible '
        + '(npm install @socket.io/redis-adapter redis) :',
      error?.message ?? error,
    );
  }
}

export function emitNewMessage(conversationId, messageJson) {
  io?.to(conversationRoom(conversationId)).emit('message:new', messageJson);
}

export function emitMessagesRead(conversationId, readerId) {
  io?.to(conversationRoom(conversationId)).emit('message:read', {
    conversationId,
    readerId,
    at: new Date().toISOString(),
  });
}

/// Evenement adresse a un membre, sur tous ses appareils connectes.
export function emitToUser(userId, event, payload) {
  io?.to(userRoom(userId.toString())).emit(event, payload);
}

/// Deconnecte toutes les sockets d'un membre (mot de passe change, sessions
/// revoquees) : elles portaient un token desormais invalide.
export function disconnectUser(userId) {
  io?.in(userRoom(userId.toString())).disconnectSockets(true);
}

export async function closeSocket() {
  if (!io) return;
  await new Promise((resolve) => io.close(() => resolve()));
  io = null;
}
