/**
 * Aligne les index MongoDB sur ceux declares dans les modeles : cree les
 * manquants et supprime ceux qui ne servent plus (anciens index a champ
 * unique, contrainte d'unicite remplacee…).
 *
 * En production, `autoIndex` est desactive : lancez ce script a chaque
 * deploiement qui modifie un modele, de preference hors heure de pointe.
 *   npm run db:indexes
 */
import mongoose from 'mongoose';
import { connectDatabase } from '../config/db.js';
import '../models/User.js';
import '../models/Trip.js';
import '../models/PackageRequest.js';
import '../models/Conversation.js';
import '../models/Message.js';
import '../models/OtpToken.js';
import '../models/VerificationRequest.js';
import '../models/Notification.js';
import '../models/Review.js';
import '../models/Report.js';
import { runStartupMigrations } from '../services/maintenance.service.js';

await connectDatabase();
// Les references de colis doivent exister avant de construire leur index unique.
await runStartupMigrations();

for (const model of Object.values(mongoose.models)) {
  const dropped = await model.syncIndexes();
  const note = dropped.length ? ` (supprimes : ${dropped.join(', ')})` : '';
  console.log(`${model.modelName.padEnd(20)} ok${note}`);
}

await mongoose.disconnect();
