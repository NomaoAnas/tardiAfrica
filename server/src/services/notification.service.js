import { Notification, notificationJSON } from '../models/Notification.js';
import { emitToUser } from '../socket.js';
import { logger } from '../utils/logger.js';

/// Cree une notification et la pousse en temps reel au destinataire.
///
/// Une notification est un confort : son echec ne doit jamais annuler
/// l'action metier qui l'a declenchee (acceptation, livraison…). L'erreur est
/// donc journalisee et avalee.
export async function notify(userId, { type, title, body, data = {} }) {
  try {
    const notification = await Notification.create({ userId, type, title, body, data });
    emitToUser(userId, 'notification:new', notificationJSON(notification));
    return notification;
  } catch (error) {
    logger.error('Notification non creee', error?.message ?? error);
    return null;
  }
}

const fmtKg = (kg) => `${Number(kg).toLocaleString('fr-FR')} kg`;

/// Textes des notifications liees aux colis, centralises pour garder le meme
/// ton partout.
export const requestNotifications = {
  created: (request, senderName) => ({
    type: 'request_new',
    title: 'Nouvelle demande de colis',
    body: `${senderName} souhaite vous confier ${fmtKg(request.weight)} (${request.reference}).`,
    data: { requestId: request._id.toString(), tripId: request.tripId.toString() },
  }),
  accepted: (request) => ({
    type: 'request_accepted',
    title: 'Demande acceptee',
    body: `Votre colis ${request.reference} est accepte. Retrouvez le code de remise dans le suivi.`,
    data: { requestId: request._id.toString() },
  }),
  rejected: (request) => ({
    type: 'request_rejected',
    title: 'Demande refusee',
    body: `Le voyageur n'a pas pu accepter votre colis ${request.reference}.`,
    data: { requestId: request._id.toString() },
  }),
  cancelled: (request) => ({
    type: 'request_cancelled',
    title: 'Demande annulee',
    body: `L'expediteur a annule le colis ${request.reference}.`,
    data: { requestId: request._id.toString(), tripId: request.tripId.toString() },
  }),
  inTransit: (request) => ({
    type: 'request_in_transit',
    title: 'Colis pris en charge',
    body: `Le voyageur a recupere votre colis ${request.reference}. Il est en route.`,
    data: { requestId: request._id.toString() },
  }),
  delivered: (request) => ({
    type: 'request_delivered',
    title: 'Colis livre',
    body: `Le colis ${request.reference} a ete remis au destinataire. Pensez a laisser un avis.`,
    data: { requestId: request._id.toString() },
  }),
};
