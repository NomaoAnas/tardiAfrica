/**
 * Verifie la connexion a MongoDB Atlas et prepare la base.
 *
 *   npm run db:check
 *
 * Le script se connecte, cree les collections et leurs index (dont les
 * contraintes d'unicite sur l'email et l'identifiant public), puis affiche
 * ce qui existe dans la base. A lancer une fois apres avoir renseigne
 * MONGODB_URI, et a chaque fois qu'un doute apparait sur la configuration.
 */
import mongoose from 'mongoose';

import { connectDatabase } from '../config/db.js';
import { env } from '../config/env.js';

// L'import des modeles suffit a les enregistrer aupres de Mongoose.
import { User } from '../models/User.js';
import { OtpToken } from '../models/OtpToken.js';
import { Trip } from '../models/Trip.js';
import { PackageRequest } from '../models/PackageRequest.js';
import { Conversation } from '../models/Conversation.js';
import { Message } from '../models/Message.js';
import { VerificationRequest } from '../models/VerificationRequest.js';

const models = [User, OtpToken, Trip, PackageRequest, Conversation, Message, VerificationRequest];

async function main() {
  console.log('Connexion a MongoDB...\n');
  await connectDatabase();

  const { host, name } = mongoose.connection;
  console.log(`  Cluster : ${host}`);
  console.log(`  Base    : ${name}\n`);

  console.log('Creation des collections et des index...\n');

  for (const model of models) {
    // syncIndexes cree les index manquants et supprime ceux qui ne sont plus
    // declares dans le schema : la base reste alignee sur le code.
    await model.createCollection().catch(() => {});
    await model.syncIndexes();

    const indexes = await model.collection.indexes();
    const names = indexes.map((i) => i.name).filter((n) => n !== '_id_');
    const count = await model.estimatedDocumentCount();

    console.log(`  ${model.collection.collectionName.padEnd(22)} ${count} document(s)`);
    if (names.length > 0) console.log(`  ${''.padEnd(22)} index : ${names.join(', ')}`);
  }

  console.log('\nBase prete.');
}

main()
  .then(() => mongoose.disconnect())
  .then(() => process.exit(0))
  .catch(async (error) => {
    console.error('\nEchec :\n');
    console.error(`  ${error.message}\n`);

    if (!env.mongoUri) {
      console.error('  MONGODB_URI est vide. Copiez server/.env.example vers server/.env');
      console.error('  et renseignez votre URI Atlas.\n');
    }

    await mongoose.disconnect().catch(() => {});
    process.exit(1);
  });
