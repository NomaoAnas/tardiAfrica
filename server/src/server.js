import http from 'node:http';
import mongoose from 'mongoose';
import { createApp } from './app.js';
import { connectDatabase } from './config/db.js';
import { initSocket, closeSocket } from './socket.js';
import { env } from './config/env.js';
import { logger } from './utils/logger.js';
import { runStartupMigrations, scheduleMaintenance } from './services/maintenance.service.js';

async function bootstrap() {
  await connectDatabase();
  await runStartupMigrations();

  const app = createApp();
  const server = http.createServer(app);

  // Derriere un repartiteur de charge (ALB, Nginx), le delai keep-alive du
  // serveur doit depasser celui du proxy, sinon des requetes echouent
  // aleatoirement en 502 quand Node ferme une connexion reutilisee.
  server.keepAliveTimeout = 65_000;
  server.headersTimeout = 66_000;
  server.requestTimeout = 30_000;

  await initSocket(server);
  const maintenance = scheduleMaintenance();

  server.listen(env.port, () => {
    logger.info(
      `API TardiAfrica sur http://localhost:${env.port} (${env.nodeEnv}, pid ${process.pid})`,
    );
    if (!env.appwrite.enabled) {
      logger.warn('Appwrite Storage non configure : les uploads echoueront (voir .env)');
    }
    if (!env.smtp.enabled) {
      logger.warn('SMTP non configure : les codes OTP sont ecrits dans les logs');
    }
  });

  let stopping = false;
  const shutdown = async (signal) => {
    if (stopping) return;
    stopping = true;
    logger.info(`${signal} recu, arret du serveur...`);
    // Filet de securite si des connexions restent ouvertes.
    setTimeout(() => process.exit(1), 10_000).unref();

    clearInterval(maintenance);
    // Ordre : plus de nouvelles connexions, fermeture du temps reel, fin des
    // requetes en cours, puis seulement la base.
    server.close();
    await closeSocket();
    server.closeIdleConnections();
    await mongoose.disconnect();
    process.exit(0);
  };

  process.on('SIGTERM', () => shutdown('SIGTERM'));
  process.on('SIGINT', () => shutdown('SIGINT'));
  process.on('unhandledRejection', (reason) => logger.error('Promesse rejetee non geree', reason));
}

bootstrap().catch((error) => {
  logger.error('Demarrage impossible', error);
  process.exit(1);
});
