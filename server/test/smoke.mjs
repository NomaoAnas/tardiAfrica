/**
 * Test de bout en bout de l'API : inscription, OTP, connexion, voyage,
 * demande et suivi de colis (code de remise), avis, notifications,
 * tableau de bord, concurrence, blocage, moderation, securite du compte et
 * messagerie.
 *
 * Se lance sur une base MongoDB ephemere, sans rien installer :
 *   npm run test:smoke
 *
 * Les uploads (avatar, documents) ne sont pas couverts : ils exigent une
 * cle API Appwrite reelle.
 */
import assert from 'node:assert/strict';
import http from 'node:http';
import { MongoMemoryServer } from 'mongodb-memory-server';

let mongo;
let server;
let baseUrl;

const results = [];

async function step(name, fn) {
  try {
    await fn();
    results.push({ name, ok: true });
    console.log(`  OK   ${name}`);
  } catch (error) {
    results.push({ name, ok: false, error });
    console.log(`  FAIL ${name}`);
    console.log(`       ${error.message.split('\n').join(' | ')}`);
  }
}

async function api(path, { method = 'GET', body, token } = {}) {
  const response = await fetch(`${baseUrl}/api${path}`, {
    method,
    headers: {
      'Content-Type': 'application/json',
      ...(token ? { Authorization: `Bearer ${token}` } : {}),
    },
    body: body ? JSON.stringify(body) : undefined,
  });

  const text = await response.text();
  const json = text ? JSON.parse(text) : {};
  return { status: response.status, json };
}

async function main() {
  console.log('Demarrage de MongoDB en memoire...');
  mongo = await MongoMemoryServer.create();

  process.env.MONGODB_URI = mongo.getUri('tardiafrica_test');
  process.env.JWT_SECRET = 'smoke-test-secret';
  process.env.NODE_ENV = 'test';
  process.env.OTP_DEBUG_LOG = 'false';
  process.env.CORS_ORIGINS = '*';

  const { connectDatabase } = await import('../src/config/db.js');
  const { createApp } = await import('../src/app.js');
  const { initSocket } = await import('../src/socket.js');
  const { runStartupMigrations } = await import('../src/services/maintenance.service.js');
  const { issueOtp } = await import('../src/services/otp.service.js');
  const { User } = await import('../src/models/User.js');

  await connectDatabase();
  await runStartupMigrations();

  server = http.createServer(createApp());
  await initSocket(server);
  await new Promise((resolve) => server.listen(0, resolve));
  baseUrl = `http://127.0.0.1:${server.address().port}`;
  console.log(`API de test sur ${baseUrl}\n`);

  const voyageur = { fullName: 'Awa Diop', email: 'awa@example.com', password: 'motdepasse123' };
  const expediteur = { fullName: 'Kofi Mensah', email: 'kofi@example.com', password: 'motdepasse123' };

  let awaId;
  let awaToken;
  let kofiToken;
  let kofiId;
  let tripId;
  let requestId;
  let conversationId;

  console.log('AUTHENTIFICATION');

  await step('inscription -> renvoie un userId', async () => {
    const { status, json } = await api('/auth/signup', { method: 'POST', body: voyageur });
    assert.equal(status, 201);
    assert.ok(json.userId);
    awaId = json.userId;
  });

  await step('mot de passe trop court -> 400', async () => {
    const { status } = await api('/auth/signup', {
      method: 'POST',
      body: { fullName: 'Test', email: 'court@example.com', password: 'abc' },
    });
    assert.equal(status, 400);
  });

  await step('connexion avant verification -> requiresVerification', async () => {
    const { status, json } = await api('/auth/signin', {
      method: 'POST',
      body: { email: voyageur.email, password: voyageur.password },
    });
    assert.equal(status, 200);
    assert.equal(json.requiresVerification, true);
    assert.equal(json.token, undefined);
  });

  await step('mauvais code OTP -> 400', async () => {
    const { status } = await api('/auth/verify-otp', {
      method: 'POST',
      body: { userId: awaId, code: '000000' },
    });
    assert.equal(status, 400);
  });

  await step('bon code OTP -> token', async () => {
    const user = await User.findById(awaId);
    const code = await issueOtp(user);

    const { status, json } = await api('/auth/verify-otp', {
      method: 'POST',
      body: { userId: awaId, code },
    });
    assert.equal(status, 200);
    assert.ok(json.token);
    assert.equal(json.user.email, voyageur.email);
    awaToken = json.token;
  });

  await step('le code OTP ne peut pas resservir', async () => {
    const user = await User.findById(awaId);
    const code = await issueOtp(user);
    await api('/auth/verify-otp', { method: 'POST', body: { userId: awaId, code } });

    const { status } = await api('/auth/verify-otp', {
      method: 'POST',
      body: { userId: awaId, code },
    });
    assert.equal(status, 400);
  });

  await step('/auth/me sans token -> 401', async () => {
    const { status } = await api('/auth/me');
    assert.equal(status, 401);
  });

  await step('/auth/me avec token -> profil', async () => {
    const { status, json } = await api('/auth/me', { token: awaToken });
    assert.equal(status, 200);
    assert.equal(json.user.fullName, voyageur.fullName);
    assert.ok(json.profile.publicId);
  });

  await step('mauvais mot de passe -> 401', async () => {
    const { status } = await api('/auth/signin', {
      method: 'POST',
      body: { email: voyageur.email, password: 'mauvais-mot-de-passe' },
    });
    assert.equal(status, 401);
  });

  await step('second compte verifie (expediteur)', async () => {
    const signup = await api('/auth/signup', { method: 'POST', body: expediteur });
    kofiId = signup.json.userId;

    const user = await User.findById(kofiId);
    const code = await issueOtp(user);

    const { json } = await api('/auth/verify-otp', {
      method: 'POST',
      body: { userId: kofiId, code },
    });
    kofiToken = json.token;
    assert.ok(kofiToken);
  });

  console.log('\nPROFIL');

  await step('identifiant public genere depuis le nom', async () => {
    const { json } = await api('/profiles/me', { token: awaToken });
    assert.equal(json.profile.publicId, 'awa.diop');
  });

  await step('mise a jour du profil', async () => {
    const { status, json } = await api('/profiles/me', {
      method: 'PATCH',
      token: awaToken,
      body: { city: 'Dakar', country: 'Senegal', phone: '+221770000000' },
    });
    assert.equal(status, 200);
    assert.equal(json.profile.city, 'Dakar');
  });

  await step('identifiant public deja pris -> 409', async () => {
    const { status } = await api('/profiles/me', {
      method: 'PATCH',
      token: kofiToken,
      body: { publicId: 'awa.diop' },
    });
    assert.equal(status, 409);
  });

  await step('disponibilite d un identifiant public', async () => {
    const pris = await api('/profiles/check-public-id?publicId=awa.diop', { token: kofiToken });
    assert.equal(pris.json.available, false);

    const libre = await api('/profiles/check-public-id?publicId=libre.ici', { token: kofiToken });
    assert.equal(libre.json.available, true);
  });

  await step('recherche par identifiant public', async () => {
    const { status, json } = await api('/profiles/public-id/awa.diop', { token: kofiToken });
    assert.equal(status, 200);
    assert.equal(json.profile.fullName, voyageur.fullName);
  });

  console.log('\nVOYAGES');

  await step('creation d un voyage', async () => {
    const { status, json } = await api('/trips', {
      method: 'POST',
      token: awaToken,
      body: {
        departureCountry: 'Senegal',
        departureCity: 'Dakar',
        arrivalCountry: 'France',
        arrivalCity: 'Paris',
        departureDate: '2027-03-15T00:00:00.000Z',
        departureTime: '14:30',
        availableWeight: 20,
        pricePerKg: 3000,
        currency: 'FCFA',
        acceptedPackageTypes: ['vetements', 'documents'],
      },
    });
    assert.equal(status, 201);
    assert.equal(json.trip.ownerId, awaId, 'le proprietaire vient du token');
    tripId = json.trip.id;
  });

  await step('poids negatif refuse -> 400', async () => {
    const { status } = await api('/trips', {
      method: 'POST',
      token: awaToken,
      body: {
        departureCountry: 'Senegal',
        departureCity: 'Dakar',
        arrivalCountry: 'France',
        arrivalCity: 'Paris',
        departureDate: '2027-03-15T00:00:00.000Z',
        departureTime: '14:30',
        availableWeight: -5,
        pricePerKg: 3000,
      },
    });
    assert.equal(status, 400);
  });

  await step('recherche insensible a la casse', async () => {
    const { json } = await api('/trips/search?departureCity=dakar&arrivalCity=PARIS', {
      token: kofiToken,
    });
    assert.equal(json.trips.length, 1);
    assert.equal(json.trips[0].id, tripId);
  });

  await step('recherche sans resultat', async () => {
    const { json } = await api('/trips/search?departureCity=Abidjan', { token: kofiToken });
    assert.equal(json.trips.length, 0);
  });

  await step('mes voyages ne contiennent que les miens', async () => {
    const awa = await api('/trips/mine', { token: awaToken });
    const kofi = await api('/trips/mine', { token: kofiToken });
    assert.equal(awa.json.trips.length, 1);
    assert.equal(kofi.json.trips.length, 0);
  });

  await step('voyages publics d un membre (profil public)', async () => {
    const { status, json } = await api(`/trips/user/${awaId}`, { token: kofiToken });
    assert.equal(status, 200);
    assert.equal(json.trips.length, 1);
    assert.equal(json.trips[0].ownerId, awaId);

    const vide = await api(`/trips/user/${kofiId}`, { token: awaToken });
    assert.equal(vide.json.trips.length, 0, 'ce membre n a publie aucun voyage');
  });

  await step('un tiers ne peut pas modifier un voyage -> 403', async () => {
    const { status } = await api(`/trips/${tripId}`, {
      method: 'PATCH',
      token: kofiToken,
      body: { pricePerKg: 1 },
    });
    assert.equal(status, 403);
  });

  await step('le proprietaire peut modifier son voyage', async () => {
    const { status, json } = await api(`/trips/${tripId}`, {
      method: 'PATCH',
      token: awaToken,
      body: { pricePerKg: 3500 },
    });
    assert.equal(status, 200);
    assert.equal(json.trip.pricePerKg, 3500);
  });

  console.log('\nDEMANDES DE COLIS');

  await step('impossible de postuler sur son propre voyage -> 400', async () => {
    const { status } = await api('/requests', {
      method: 'POST',
      token: awaToken,
      body: { tripId, weight: 2, country: 'Senegal', city: 'Dakar' },
    });
    assert.equal(status, 400);
  });

  await step('creation d une demande', async () => {
    const { status, json } = await api('/requests', {
      method: 'POST',
      token: kofiToken,
      body: { tripId, weight: 5, country: 'Senegal', city: 'Dakar', neighborhood: 'Medina' },
    });
    assert.equal(status, 201);
    assert.equal(json.request.senderId, kofiId);
    assert.equal(json.request.status, 'pending');
    requestId = json.request.id;
  });

  await step('doublon de demande -> 409', async () => {
    const { status } = await api('/requests', {
      method: 'POST',
      token: kofiToken,
      body: { tripId, weight: 1, country: 'Senegal', city: 'Dakar' },
    });
    assert.equal(status, 409);
  });

  await step('poids superieur au disponible -> 400', async () => {
    const autre = await api('/auth/signup', {
      method: 'POST',
      body: { fullName: 'Ama Test', email: 'ama@example.com', password: 'motdepasse123' },
    });
    const user = await User.findById(autre.json.userId);
    const code = await issueOtp(user);
    const { json } = await api('/auth/verify-otp', {
      method: 'POST',
      body: { userId: autre.json.userId, code },
    });

    const { status } = await api('/requests', {
      method: 'POST',
      token: json.token,
      body: { tripId, weight: 999, country: 'Senegal', city: 'Dakar' },
    });
    assert.equal(status, 400);
  });

  await step('seul le proprietaire voit les demandes recues', async () => {
    const proprietaire = await api(`/requests/trip/${tripId}`, { token: awaToken });
    assert.equal(proprietaire.status, 200);
    assert.equal(proprietaire.json.requests.length, 1);

    const tiers = await api(`/requests/trip/${tripId}`, { token: kofiToken });
    assert.equal(tiers.status, 403);
  });

  await step('l expediteur ne peut pas accepter sa propre demande -> 403', async () => {
    const { status } = await api(`/requests/${requestId}/status`, {
      method: 'PATCH',
      token: kofiToken,
      body: { status: 'accepted' },
    });
    assert.equal(status, 403);
  });

  await step('acceptation par le proprietaire et reservation du poids', async () => {
    const { status } = await api(`/requests/${requestId}/status`, {
      method: 'PATCH',
      token: awaToken,
      body: { status: 'accepted' },
    });
    assert.equal(status, 200);

    const { json } = await api(`/trips/${tripId}`, { token: awaToken });
    assert.equal(json.trip.availableWeight, 15, '20 kg - 5 kg reserves');
  });

  await step('annulation par l expediteur et restitution du poids', async () => {
    const { status } = await api(`/requests/${requestId}/status`, {
      method: 'PATCH',
      token: kofiToken,
      body: { status: 'cancelled' },
    });
    assert.equal(status, 200);

    const { json } = await api(`/trips/${tripId}`, { token: awaToken });
    assert.equal(json.trip.availableWeight, 20);
  });

  console.log('\nMESSAGERIE');

  await step('ouverture d une conversation', async () => {
    const { status, json } = await api('/chat/conversations', {
      method: 'POST',
      token: kofiToken,
      body: { otherUserId: awaId, tripId },
    });
    assert.equal(status, 200);
    conversationId = json.conversation.id;
  });

  await step('reouverture -> meme conversation, pas de doublon', async () => {
    const { json } = await api('/chat/conversations', {
      method: 'POST',
      token: awaToken,
      body: { otherUserId: kofiId, tripId },
    });
    assert.equal(json.conversation.id, conversationId);
  });

  await step('envoi de message et mise a jour du dernier message', async () => {
    const { status, json } = await api(`/chat/conversations/${conversationId}/messages`, {
      method: 'POST',
      token: kofiToken,
      body: { content: 'Bonjour, votre voyage m interesse.' },
    });
    assert.equal(status, 201);
    assert.equal(json.message.senderId, kofiId);

    const { json: liste } = await api('/chat/conversations', { token: awaToken });
    assert.equal(liste.conversations[0].lastMessage, 'Bonjour, votre voyage m interesse.');
  });

  await step('message vide refuse -> 400', async () => {
    const { status } = await api(`/chat/conversations/${conversationId}/messages`, {
      method: 'POST',
      token: kofiToken,
      body: { content: '   ' },
    });
    assert.equal(status, 400);
  });

  await step('un tiers ne peut pas lire la conversation -> 403', async () => {
    const autre = await User.findOne({ email: 'ama@example.com' });
    const code = await issueOtp(autre);
    const { json } = await api('/auth/verify-otp', {
      method: 'POST',
      body: { userId: autre._id.toString(), code },
    });

    const { status } = await api(`/chat/conversations/${conversationId}/messages`, {
      token: json.token,
    });
    assert.equal(status, 403);
  });

  // Compte verifie supplementaire, sans repasser par les assertions d'inscription.
  async function verifiedUser(fullName, email) {
    const signup = await api('/auth/signup', {
      method: 'POST',
      body: { fullName, email, password: 'motdepasse123' },
    });
    const user = await User.findById(signup.json.userId);
    const code = await issueOtp(user);
    const { json } = await api('/auth/verify-otp', {
      method: 'POST',
      body: { userId: signup.json.userId, code },
    });
    return { id: signup.json.userId, token: json.token };
  }

  console.log('\nSUIVI DE COLIS ET CODE DE REMISE');

  let deliveryCode;
  let trackedId;

  await step('nouvelle demande : reference, prix fige, historique', async () => {
    const { status, json } = await api('/requests', {
      method: 'POST',
      token: kofiToken,
      body: {
        tripId,
        weight: 4,
        country: 'France',
        city: 'Paris',
        recipientName: 'Fatou Sow',
        recipientPhone: '+33 6 12 34 56 78',
      },
    });
    assert.equal(status, 201);
    const r = json.request;
    assert.match(r.reference, /^TA-[A-Z2-9]{8}$/);
    assert.equal(r.pricePerKg, 3500, 'prix du voyage au moment de la demande');
    assert.equal(r.totalPrice, 14000);
    assert.equal(r.events.length, 1);
    assert.equal(r.events[0].status, 'pending');
    assert.equal(r.trip.departureCity, 'Dakar', 'resume du voyage embarque');
    assert.equal(r.traveler.id, awaId, 'resume du voyageur embarque');
    trackedId = r.id;
  });

  await step('changer le prix du voyage ne modifie pas la demande', async () => {
    await api(`/trips/${tripId}`, { method: 'PATCH', token: awaToken, body: { pricePerKg: 9000 } });
    const { json } = await api(`/requests/${trackedId}`, { token: kofiToken });
    assert.equal(json.request.totalPrice, 14000);
  });

  await step('le voyageur est notifie de la nouvelle demande', async () => {
    const { json } = await api('/notifications', { token: awaToken });
    assert.ok(
      json.notifications.some((n) => n.type === 'request_new' && n.data.requestId === trackedId),
    );
    const count = await api('/notifications/unread-count', { token: awaToken });
    assert.ok(count.json.count >= 1);
  });

  await step('demandes recues : liste paginee avec expediteur embarque', async () => {
    const { status, json } = await api('/requests/received?limit=1', { token: awaToken });
    assert.equal(status, 200);
    assert.equal(json.requests.length, 1);
    assert.equal(json.requests[0].sender.id, kofiId);
    assert.ok(json.nextCursor, 'une seconde page existe');

    const page2 = await api(`/requests/received?limit=1&cursor=${json.nextCursor}`, {
      token: awaToken,
    });
    assert.equal(page2.json.requests.length, 1);
    assert.notEqual(page2.json.requests[0].id, json.requests[0].id);
  });

  await step('un tiers ne peut pas consulter le suivi -> 403', async () => {
    const ama = await User.findOne({ email: 'ama@example.com' });
    const code = await issueOtp(ama);
    const { json } = await api('/auth/verify-otp', {
      method: 'POST',
      body: { userId: ama._id.toString(), code },
    });
    const { status } = await api(`/requests/${trackedId}`, { token: json.token });
    assert.equal(status, 403);
  });

  await step('livraison impossible avant acceptation', async () => {
    const { status } = await api(`/requests/${trackedId}/deliver`, {
      method: 'POST',
      token: awaToken,
      body: { code: '000000' },
    });
    assert.equal(status, 400);
  });

  await step('acceptation : code de remise visible par l expediteur seulement', async () => {
    const accept = await api(`/requests/${trackedId}/status`, {
      method: 'PATCH',
      token: awaToken,
      body: { status: 'accepted' },
    });
    assert.equal(accept.status, 200);
    assert.equal(accept.json.request.deliveryCode, null, 'jamais renvoye au voyageur');

    const sender = await api(`/requests/${trackedId}`, { token: kofiToken });
    assert.match(sender.json.request.deliveryCode, /^\d{6}$/);
    deliveryCode = sender.json.request.deliveryCode;

    const owner = await api(`/requests/${trackedId}`, { token: awaToken });
    assert.equal(owner.json.request.deliveryCode, null);
  });

  await step('la livraison ne se declare plus par simple changement de statut', async () => {
    const { status } = await api(`/requests/${trackedId}/status`, {
      method: 'PATCH',
      token: awaToken,
      body: { status: 'completed' },
    });
    assert.equal(status, 400);
  });

  await step('prise en charge par le voyageur -> en transit', async () => {
    const { status, json } = await api(`/requests/${trackedId}/status`, {
      method: 'PATCH',
      token: awaToken,
      body: { status: 'in_transit' },
    });
    assert.equal(status, 200);
    assert.equal(json.request.status, 'in_transit');
    assert.deepEqual(
      json.request.events.map((e) => e.status),
      ['pending', 'accepted', 'in_transit'],
    );
  });

  await step('l expediteur ne peut plus annuler un colis en transit', async () => {
    const { status } = await api(`/requests/${trackedId}/status`, {
      method: 'PATCH',
      token: kofiToken,
      body: { status: 'cancelled' },
    });
    assert.equal(status, 400);
  });

  await step('seul le voyageur peut confirmer la remise -> 403', async () => {
    const { status } = await api(`/requests/${trackedId}/deliver`, {
      method: 'POST',
      token: kofiToken,
      body: { code: deliveryCode },
    });
    assert.equal(status, 403);
  });

  await step('mauvais code -> 400 avec essais restants', async () => {
    const wrong = deliveryCode === '111111' ? '222222' : '111111';
    const { status, json } = await api(`/requests/${trackedId}/deliver`, {
      method: 'POST',
      token: awaToken,
      body: { code: wrong },
    });
    assert.equal(status, 400);
    assert.match(json.error.message, /4 essais restants/);
  });

  await step('bon code -> livree, historique complet', async () => {
    const { status, json } = await api(`/requests/${trackedId}/deliver`, {
      method: 'POST',
      token: awaToken,
      body: { code: deliveryCode },
    });
    assert.equal(status, 200);
    assert.equal(json.request.status, 'completed');
    assert.equal(json.request.events.at(-1).status, 'completed');
  });

  await step('l expediteur est notifie de chaque etape', async () => {
    const { json } = await api('/notifications', { token: kofiToken });
    const types = json.notifications.map((n) => n.type);
    assert.ok(types.includes('request_delivered'));
    assert.ok(types.includes('request_in_transit'));
    assert.ok(types.includes('request_accepted'));
  });

  await step('tout marquer comme lu', async () => {
    const { status } = await api('/notifications/read-all', { method: 'POST', token: kofiToken });
    assert.equal(status, 204);
    const { json } = await api('/notifications/unread-count', { token: kofiToken });
    assert.equal(json.count, 0);
  });

  console.log('\nAVIS');

  await step('avis impossible sur une demande non livree', async () => {
    const { status } = await api('/reviews', {
      method: 'POST',
      token: kofiToken,
      body: { requestId, rating: 5 },
    });
    assert.equal(status, 400);
  });

  await step('avis de l expediteur et moyenne recalculee', async () => {
    const before = await api(`/requests/${trackedId}`, { token: kofiToken });
    assert.equal(before.json.canReview, true);

    const { status, json } = await api('/reviews', {
      method: 'POST',
      token: kofiToken,
      body: { requestId: trackedId, rating: 4, comment: 'Colis bien arrive, merci !' },
    });
    assert.equal(status, 201);
    assert.equal(json.review.targetId, awaId);

    const profile = await api(`/profiles/${awaId}`, { token: kofiToken });
    assert.equal(profile.json.profile.ratingAvg, 4);
    assert.equal(profile.json.profile.ratingCount, 1);

    const after = await api(`/requests/${trackedId}`, { token: kofiToken });
    assert.equal(after.json.canReview, false);
  });

  await step('un seul avis par livraison -> 409', async () => {
    const { status } = await api('/reviews', {
      method: 'POST',
      token: kofiToken,
      body: { requestId: trackedId, rating: 1 },
    });
    assert.equal(status, 409);
  });

  await step('avis publics d un membre, auteur embarque', async () => {
    const { json } = await api(`/reviews/user/${awaId}`, { token: kofiToken });
    assert.equal(json.reviews.length, 1);
    assert.equal(json.reviews[0].author.fullName, expediteur.fullName);
  });

  console.log('\nTABLEAU DE BORD');

  await step('compteurs et gains du voyageur', async () => {
    const { status, json } = await api('/dashboard', { token: awaToken });
    assert.equal(status, 200);
    assert.equal(json.traveler.counts.completed, 1);
    assert.equal(json.traveler.counts.cancelled, 1);
    assert.equal(json.traveler.kgTransported, 4);
    assert.deepEqual(json.traveler.earned, [{ currency: 'FCFA', amount: 14000 }]);
    assert.equal(json.upcomingTrips.length, 1);
  });

  await step('compteurs de l expediteur', async () => {
    const { json } = await api('/dashboard', { token: kofiToken });
    assert.equal(json.sender.counts.completed, 1);
    assert.equal(json.sender.counts.cancelled, 1);
    assert.equal(json.traveler.kgTransported, 0);
  });

  console.log('\nCONCURRENCE ET RECHERCHE');

  let smallTripId;

  await step('deux acceptations simultanees ne surreservent pas le voyage', async () => {
    const created = await api('/trips', {
      method: 'POST',
      token: awaToken,
      body: {
        departureCountry: 'Côte d’Ivoire',
        departureCity: 'Abidjan',
        arrivalCountry: 'Belgique',
        arrivalCity: 'Bruxelles',
        departureDate: '2027-05-01T00:00:00.000Z',
        departureTime: '08:00',
        availableWeight: 5,
        pricePerKg: 1000,
      },
    });
    smallTripId = created.json.trip.id;

    const a = await verifiedUser('Expediteur Un', 'un@example.com');
    const b = await verifiedUser('Expediteur Deux', 'deux@example.com');
    const body = { tripId: smallTripId, weight: 4, country: 'Belgique', city: 'Bruxelles' };
    const ra = await api('/requests', { method: 'POST', token: a.token, body });
    const rb = await api('/requests', { method: 'POST', token: b.token, body });

    const responses = await Promise.all(
      [ra, rb].map((r) =>
        api(`/requests/${r.json.request.id}/status`, {
          method: 'PATCH',
          token: awaToken,
          body: { status: 'accepted' },
        })),
    );
    const accepted = responses.filter((r) => r.status === 200).length;
    assert.equal(accepted, 1, `statuts obtenus : ${responses.map((r) => r.status)}`);

    const { json } = await api(`/trips/${smallTripId}`, { token: awaToken });
    assert.equal(json.trip.availableWeight, 1);
  });

  await step('recherche insensible aux accents et a la ponctuation', async () => {
    const query = `departureCountry=${encodeURIComponent("cote d'ivoire")}&arrivalCity=BRUXELLES`;
    const { json } = await api(`/trips/search?${query}`, { token: kofiToken });
    assert.equal(json.trips.length, 1);
  });

  await step('un voyage avec un colis accepte ne se supprime pas -> 409', async () => {
    const { status } = await api(`/trips/${smallTripId}`, { method: 'DELETE', token: awaToken });
    assert.equal(status, 409);
  });

  await step('annuler un voyage refuse les demandes ouvertes', async () => {
    const { status } = await api(`/trips/${smallTripId}/status`, {
      method: 'PATCH',
      token: awaToken,
      body: { status: 'cancelled' },
    });
    assert.equal(status, 200);
    const { json } = await api(`/requests/trip/${smallTripId}`, { token: awaToken });
    assert.equal(json.requests.length, 2);
    assert.ok(json.requests.every((r) => r.status === 'rejected'));
  });

  await step('pagination des prochains departs', async () => {
    const first = await api('/trips?limit=1', { token: kofiToken });
    assert.equal(first.json.trips.length, 1);
    assert.equal(first.json.nextCursor, null, 'le voyage annule n est plus liste');
  });

  console.log('\nMESSAGERIE : NON-LUS ET BLOCAGE');

  await step('compteur de non-lus puis lecture', async () => {
    const before = await api('/chat/unread-count', { token: awaToken });
    assert.equal(before.json.count, 1);

    const list = await api('/chat/conversations', { token: awaToken });
    const conversation = list.json.conversations.find((c) => c.id === conversationId);
    assert.equal(conversation.unreadCount, 1);
    assert.equal(conversation.participants.length, 2, 'participants embarques');

    await api(`/chat/conversations/${conversationId}/read`, { method: 'PATCH', token: awaToken });
    const after = await api('/chat/unread-count', { token: awaToken });
    assert.equal(after.json.count, 0);

    const { json } = await api(`/chat/conversations/${conversationId}/messages`, {
      token: kofiToken,
    });
    assert.equal(json.messages[0].isRead, true, 'accuse de lecture cote expediteur');
    assert.equal(json.hasMore, false);
  });

  await step('profil d un autre membre sans email', async () => {
    const other = await api(`/profiles/${awaId}`, { token: kofiToken });
    assert.equal(other.json.profile.email, null);
    const mine = await api(`/profiles/${awaId}`, { token: awaToken });
    assert.equal(mine.json.profile.email, voyageur.email);
  });

  await step('un membre bloque ne peut plus ecrire', async () => {
    const block = await api(`/profiles/${kofiId}/block`, { method: 'POST', token: awaToken });
    assert.equal(block.status, 204);

    const { status } = await api(`/chat/conversations/${conversationId}/messages`, {
      method: 'POST',
      token: kofiToken,
      body: { content: 'Encore moi' },
    });
    assert.equal(status, 403);

    const relation = await api(`/profiles/${awaId}/relationship`, { token: kofiToken });
    assert.equal(relation.json.blockedMe, true);

    const blocked = await api('/profiles/me/blocked', { token: awaToken });
    assert.equal(blocked.json.users[0].id, kofiId);
  });

  await step('deblocage', async () => {
    await api(`/profiles/${kofiId}/block`, { method: 'DELETE', token: awaToken });
    const { status } = await api(`/chat/conversations/${conversationId}/messages`, {
      method: 'POST',
      token: kofiToken,
      body: { content: 'Merci pour le transport' },
    });
    assert.equal(status, 201);
  });

  console.log('\nSIGNALEMENTS ET MODERATION');

  await step('signalement d un membre', async () => {
    const { status, json } = await api('/reports', {
      method: 'POST',
      token: kofiToken,
      body: { targetType: 'user', targetId: awaId, reason: 'no_show', details: 'Test' },
    });
    assert.equal(status, 201);
    assert.equal(json.report.status, 'pending');
  });

  await step('signalement en double -> 409', async () => {
    const { status } = await api('/reports', {
      method: 'POST',
      token: kofiToken,
      body: { targetType: 'user', targetId: awaId, reason: 'fraud' },
    });
    assert.equal(status, 409);
  });

  await step('la file de moderation est reservee aux admins', async () => {
    const denied = await api('/reports', { token: kofiToken });
    assert.equal(denied.status, 403);

    await User.updateOne({ _id: kofiId }, { role: 'admin' });
    const { status, json } = await api('/reports', { token: kofiToken });
    assert.equal(status, 200);
    assert.equal(json.reports[0].reporter.id, kofiId);

    const resolved = await api(`/reports/${json.reports[0].id}`, {
      method: 'PATCH',
      token: kofiToken,
      body: { status: 'closed', resolutionNote: 'RAS' },
    });
    assert.equal(resolved.json.report.status, 'closed');

    const pending = await api('/verification/pending', { token: kofiToken });
    assert.equal(pending.status, 200);
    await User.updateOne({ _id: kofiId }, { role: 'user' });
  });

  console.log('\nSECURITE DU COMPTE');

  await step('mot de passe actuel incorrect -> 400', async () => {
    const { status } = await api('/auth/change-password', {
      method: 'POST',
      token: awaToken,
      body: { currentPassword: 'faux-mot-de-passe', newPassword: 'nouveaumotdepasse' },
    });
    assert.equal(status, 400);
  });

  await step('changer le mot de passe revoque les anciennes sessions', async () => {
    const { status, json } = await api('/auth/change-password', {
      method: 'POST',
      token: awaToken,
      body: { currentPassword: voyageur.password, newPassword: 'nouveaumotdepasse' },
    });
    assert.equal(status, 200);

    const old = await api('/auth/me', { token: awaToken });
    assert.equal(old.status, 401, 'l ancien token est revoque');

    awaToken = json.token;
    const fresh = await api('/auth/me', { token: awaToken });
    assert.equal(fresh.status, 200);
  });

  await step('deconnexion de tous les appareils', async () => {
    const { status } = await api('/auth/signout-all', { method: 'POST', token: kofiToken });
    assert.equal(status, 204);
    const after = await api('/auth/me', { token: kofiToken });
    assert.equal(after.status, 401);

    const signin = await api('/auth/signin', {
      method: 'POST',
      body: { email: expediteur.email, password: expediteur.password },
    });
    kofiToken = signin.json.token;
  });

  console.log('\nVERIFICATION D IDENTITE');

  await step('aucune demande au depart', async () => {
    const { status, json } = await api('/verification/me', { token: awaToken });
    assert.equal(status, 200);
    assert.equal(json.request, null);
  });

  await step('statut public d un membre', async () => {
    const { json } = await api(`/verification/status/${awaId}`, { token: kofiToken });
    assert.equal(json.status, 'none');
  });

  console.log('\nDIVERS');

  await step('route inconnue -> 404', async () => {
    const { status } = await api('/nexistepas');
    assert.equal(status, 404);
  });

  await step('identifiant malforme -> 404 et non 500', async () => {
    const { status } = await api('/trips/pas-un-objectid', { token: awaToken });
    assert.equal(status, 404);
  });

  await step('/health repond', async () => {
    const response = await fetch(`${baseUrl}/health`);
    assert.equal(response.status, 200);
  });
}

main()
  .catch((error) => {
    console.error('\nErreur fatale du harnais de test :', error);
    results.push({ name: 'harnais', ok: false, error });
  })
  .finally(async () => {
    server?.close();
    const mongoose = (await import('mongoose')).default;
    await mongoose.disconnect().catch(() => {});
    await mongo?.stop();

    const failed = results.filter((r) => !r.ok);
    console.log(`\n${results.length - failed.length}/${results.length} tests reussis`);
    process.exit(failed.length === 0 ? 0 : 1);
  });
