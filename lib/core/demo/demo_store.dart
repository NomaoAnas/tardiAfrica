// lib/core/demo/demo_store.dart
//
// Données fictives en mémoire pour le mode démo. Rien n'est envoyé à un
// serveur : tout disparaît quand on recharge la page.

import 'dart:async';

import '../../features/auth/domain/entities/user_entity.dart';
import '../../features/chat/domain/entities/conversation_entity.dart';
import '../../features/chat/domain/entities/message_entity.dart';
import '../../features/profile/domain/entities/user_profile_entity.dart';
import '../../features/requests/domain/entities/package_request_entity.dart';
import '../../features/trips/domain/entities/trip_entity.dart';
import '../../features/verification/domain/entities/verification_request_entity.dart';
import '../constants/app_enums.dart';
import 'demo_mode.dart';

class DemoAccount {
  final UserEntity user;
  final String password;
  bool verified;
  DemoAccount(this.user, this.password, {this.verified = true});
}

class DemoStore {
  DemoStore._() {
    _seed();
  }

  static final DemoStore instance = DemoStore._();

  final Map<String, DemoAccount> accounts = {};
  final Map<String, UserProfileEntity> profiles = {};
  final Map<String, TripEntity> trips = {};
  final Map<String, PackageRequestEntity> requests = {};
  final Map<String, ConversationEntity> conversations = {};
  final Map<String, List<MessageEntity>> messages = {};
  final Map<String, VerificationRequestEntity> verifications = {};
  final Map<String, StreamController<MessageEntity>> _streams = {};

  String? currentUserId;
  int _seq = 0;

  String newId(String prefix) => '$prefix-${DateTime.now().millisecondsSinceEpoch}-${_seq++}';

  StreamController<MessageEntity> streamFor(String conversationId) =>
      _streams.putIfAbsent(conversationId, () => StreamController<MessageEntity>.broadcast());

  // ---------------------------------------------------------------------------

  void _addUser({
    required String id,
    required String name,
    required String email,
    required String phone,
    required String publicId,
    required String country,
    required String city,
    double rating = 0,
    int ratingCount = 0,
    VerificationStatus identity = VerificationStatus.none,
    String password = 'tardi2026',
  }) {
    final user = UserEntity(id: id, fullName: name, email: email, phone: phone);
    accounts[email.toLowerCase()] = DemoAccount(user, password);
    profiles[id] = UserProfileEntity(
      userId: id,
      publicId: publicId,
      fullName: name,
      email: email,
      phone: phone,
      country: country,
      city: city,
      ratingAvg: rating,
      ratingCount: ratingCount,
      isVerified: true,
      verificationStatus: identity,
    );
  }

  void _addTrip(
    String id,
    String owner,
    String fromCountry,
    String fromCity,
    String toCountry,
    String toCity, {
    required int inDays,
    required String time,
    required double kg,
    required double price,
    required String currency,
    String? description,
    String? dropZone,
    List<String> types = const [],
    TripStatus status = TripStatus.active,
  }) {
    final now = DateTime.now();
    final day = DateTime(now.year, now.month, now.day).add(Duration(days: inDays));
    trips[id] = TripEntity(
      id: id,
      ownerId: owner,
      departureCountry: fromCountry,
      departureCity: fromCity,
      arrivalCountry: toCountry,
      arrivalCity: toCity,
      departureDate: day,
      departureTime: time,
      availableWeight: kg,
      pricePerKg: price,
      currency: currency,
      description: description,
      requestDeadline: day.subtract(const Duration(days: 2)),
      dropZone: dropZone,
      acceptedPackageTypes: types,
      status: status,
      createdAt: now.subtract(Duration(days: (inDays % 6) + 1)),
    );
  }

  void _addRequest(
    String id,
    String tripId,
    String sender,
    double kg,
    String description,
    String country,
    String city, {
    String? neighborhood,
    RequestStatus status = RequestStatus.pending,
    int hoursAgo = 5,
  }) {
    requests[id] = PackageRequestEntity(
      id: id,
      tripId: tripId,
      tripOwnerId: trips[tripId]!.ownerId,
      senderId: sender,
      weight: kg,
      description: description,
      country: country,
      city: city,
      neighborhood: neighborhood,
      status: status,
      createdAt: DateTime.now().subtract(Duration(hours: hoursAgo)),
    );
  }

  void _addConversation(String id, List<String> users, String? tripId, List<(String, String, int)> lines) {
    final now = DateTime.now();
    final list = <MessageEntity>[];
    for (var i = 0; i < lines.length; i++) {
      final (sender, text, minutesAgo) = lines[i];
      list.add(MessageEntity(
        id: '$id-m$i',
        conversationId: id,
        senderId: sender,
        content: text,
        isRead: true,
        createdAt: now.subtract(Duration(minutes: minutesAgo)),
      ));
    }
    messages[id] = list;
    conversations[id] = ConversationEntity(
      id: id,
      participantIds: users,
      tripId: tripId,
      lastMessage: list.isEmpty ? null : list.last.content,
      lastMessageAt: list.isEmpty ? null : list.last.createdAt,
      createdAt: now.subtract(const Duration(days: 2)),
    );
  }

  void _seed() {
    const me = 'demo-aminata';

    _addUser(
      id: me,
      name: 'Aminata Diallo',
      email: kDemoEmail,
      phone: '+33 6 12 34 56 78',
      publicId: 'aminata.d',
      country: 'France',
      city: 'Paris',
      rating: 4.8,
      ratingCount: 23,
      identity: VerificationStatus.approved,
      password: kDemoPassword,
    );
    _addUser(id: 'demo-moussa', name: 'Moussa Traoré', email: 'moussa@demo.tardiafrica.app', phone: '+33 7 45 11 20 98', publicId: 'moussa.t', country: 'France', city: 'Paris', rating: 4.9, ratingCount: 41, identity: VerificationStatus.approved);
    _addUser(id: 'demo-fatou', name: 'Fatou Ndiaye', email: 'fatou@demo.tardiafrica.app', phone: '+221 77 640 12 33', publicId: 'fatou.nd', country: 'Sénégal', city: 'Dakar', rating: 4.6, ratingCount: 12, identity: VerificationStatus.approved);
    _addUser(id: 'demo-kofi', name: 'Kofi Mensah', email: 'kofi@demo.tardiafrica.app', phone: '+44 7700 900 412', publicId: 'kofi.m', country: 'Royaume-Uni', city: 'Londres', rating: 4.7, ratingCount: 18, identity: VerificationStatus.pending);
    _addUser(id: 'demo-yasmine', name: 'Yasmine Ben Ali', email: 'yasmine@demo.tardiafrica.app', phone: '+216 22 418 703', publicId: 'yasmine.ba', country: 'Tunisie', city: 'Tunis', rating: 5.0, ratingCount: 7, identity: VerificationStatus.approved);
    _addUser(id: 'demo-ibrahim', name: 'Ibrahim Keïta', email: 'ibrahim@demo.tardiafrica.app', phone: '+223 76 22 90 14', publicId: 'ibrahim.k', country: 'Mali', city: 'Bamako', rating: 4.4, ratingCount: 9);
    _addUser(id: 'demo-chloe', name: 'Chloé Kouassi', email: 'chloe@demo.tardiafrica.app', phone: '+1 514 555 0182', publicId: 'chloe.k', country: 'Canada', city: 'Montréal', rating: 4.8, ratingCount: 15, identity: VerificationStatus.approved);
    _addUser(id: 'demo-hamid', name: 'Hamid Ousmane', email: 'hamid@demo.tardiafrica.app', phone: '+227 90 41 22 08', publicId: 'hamid.o', country: 'Niger', city: 'Niamey', rating: 4.5, ratingCount: 6);

    // Voyages des autres membres
    _addTrip('trip-paris-dakar', 'demo-moussa', 'France', 'Paris', 'Sénégal', 'Dakar',
        inDays: 4, time: '10:35', kg: 18, price: 8, currency: 'eur',
        description: 'Vol direct Air Sénégal. Je récupère les colis à Château-Rouge jusqu\'à la veille du départ.',
        dropZone: 'Paris 18e, métro Château-Rouge', types: ['Documents', 'Vêtements', 'Électronique']);
    _addTrip('trip-london-accra', 'demo-kofi', 'Royaume-Uni', 'Londres', 'Ghana', 'Accra',
        inDays: 6, time: '21:10', kg: 12, price: 7, currency: 'gbp',
        description: 'Heathrow → Kotoka. Pas de liquides ni de nourriture périssable.',
        dropZone: 'Peckham, Londres', types: ['Documents', 'Vêtements']);
    _addTrip('trip-dakar-paris', 'demo-fatou', 'Sénégal', 'Dakar', 'France', 'Paris',
        inDays: 9, time: '23:55', kg: 10, price: 5000, currency: 'fcfa',
        description: 'Je peux prendre des produits secs bien emballés (thiakry, bissap séché).',
        dropZone: 'Dakar, Sacré-Cœur 3', types: ['Alimentation sèche', 'Vêtements']);
    _addTrip('trip-tunis-niamey', 'demo-yasmine', 'Tunisie', 'Tunis', 'Niger', 'Niamey',
        inDays: 11, time: '06:40', kg: 8, price: 25, currency: 'tnd',
        description: 'Escale à Ouagadougou. Livraison au centre-ville de Niamey.',
        dropZone: 'Tunis, Lac 2', types: ['Documents', 'Médicaments (avec ordonnance)']);
    _addTrip('trip-montreal-abidjan', 'demo-chloe', 'Canada', 'Montréal', "Côte d'Ivoire", 'Abidjan',
        inDays: 14, time: '18:20', kg: 23, price: 12, currency: 'cad',
        description: 'Une valise entière disponible. Idéal pour vêtements et chaussures.',
        dropZone: 'Montréal, Côte-des-Neiges', types: ['Vêtements', 'Chaussures', 'Livres']);
    _addTrip('trip-bamako-paris', 'demo-ibrahim', 'Mali', 'Bamako', 'France', 'Paris',
        inDays: 3, time: '01:15', kg: 6, price: 6000, currency: 'xof',
        dropZone: 'Bamako, ACI 2000', types: ['Documents']);
    _addTrip('trip-niamey-tunis', 'demo-hamid', 'Niger', 'Niamey', 'Tunisie', 'Tunis',
        inDays: 17, time: '14:00', kg: 15, price: 4000, currency: 'xof',
        description: 'Étudiant, je rentre à Tunis pour le semestre. Colis légers de préférence.',
        dropZone: 'Niamey, Plateau', types: ['Vêtements', 'Documents', 'Alimentation sèche']);
    _addTrip('trip-lyon-casa', 'demo-moussa', 'France', 'Lyon', 'Maroc', 'Casablanca',
        inDays: 21, time: '07:50', kg: 9, price: 6, currency: 'eur',
        dropZone: 'Lyon, Part-Dieu', types: ['Documents', 'Électronique']);

    // Voyages de la démo (Aminata)
    _addTrip('trip-me-paris-abidjan', me, 'France', 'Paris', "Côte d'Ivoire", 'Abidjan',
        inDays: 8, time: '11:05', kg: 14, price: 9, currency: 'eur',
        description: 'Je rentre pour les fêtes. Dépôt possible le soir après 19h.',
        dropZone: 'Saint-Denis, Basilique', types: ['Vêtements', 'Documents', 'Cosmétiques']);
    _addTrip('trip-me-abidjan-paris', me, "Côte d'Ivoire", 'Abidjan', 'France', 'Paris',
        inDays: 24, time: '22:40', kg: 10, price: 6500, currency: 'fcfa',
        dropZone: 'Abidjan, Cocody Riviera', types: ['Alimentation sèche', 'Vêtements']);
    _addTrip('trip-me-past', me, 'France', 'Paris', 'Sénégal', 'Dakar',
        inDays: -30, time: '09:00', kg: 0, price: 8, currency: 'eur',
        status: TripStatus.completed, types: ['Documents']);

    // Demandes envoyées par la démo
    _addRequest('req-me-1', 'trip-london-accra', me, 2.5, 'Deux robes en wax et un sac à main pour ma tante.', 'Ghana', 'Accra',
        neighborhood: 'Osu', status: RequestStatus.accepted, hoursAgo: 30);
    _addRequest('req-me-2', 'trip-tunis-niamey', me, 1, 'Dossier d\'inscription universitaire (documents originaux).', 'Niger', 'Niamey',
        neighborhood: 'Plateau', hoursAgo: 4);
    _addRequest('req-me-3', 'trip-montreal-abidjan', me, 4, 'Paire de baskets et livres scolaires.', "Côte d'Ivoire", 'Abidjan',
        neighborhood: 'Yopougon', status: RequestStatus.rejected, hoursAgo: 52);

    // Demandes reçues sur le voyage de la démo
    _addRequest('req-in-1', 'trip-me-paris-abidjan', 'demo-moussa', 3, 'Téléphone neuf dans sa boîte + chargeur.', "Côte d'Ivoire", 'Abidjan',
        neighborhood: 'Marcory', hoursAgo: 2);
    _addRequest('req-in-2', 'trip-me-paris-abidjan', 'demo-chloe', 5, 'Vêtements pour enfants, sac fermé.', "Côte d'Ivoire", 'Abidjan',
        neighborhood: 'Cocody', status: RequestStatus.accepted, hoursAgo: 20);
    _addRequest('req-in-3', 'trip-me-paris-abidjan', 'demo-ibrahim', 1.5, 'Médicaments avec ordonnance.', "Côte d'Ivoire", 'Bouaké',
        hoursAgo: 1);
    _addRequest('req-in-4', 'trip-me-past', 'demo-fatou', 2, 'Papiers administratifs.', 'Sénégal', 'Dakar',
        status: RequestStatus.completed, hoursAgo: 800);

    // Conversations
    _addConversation('conv-kofi', [me, 'demo-kofi'], 'trip-london-accra', [
      (me, 'Bonjour Kofi, j\'ai envoyé une demande pour 2,5 kg vers Accra.', 1500),
      ('demo-kofi', 'Hello Aminata ! Oui je l\'ai acceptée. Tu peux déposer samedi à Peckham ?', 1420),
      (me, 'Parfait, samedi vers 15h ça te va ?', 1400),
      ('demo-kofi', 'Ça marche, je t\'envoie l\'adresse exacte vendredi.', 95),
    ]);
    _addConversation('conv-moussa', [me, 'demo-moussa'], 'trip-me-paris-abidjan', [
      ('demo-moussa', 'Salut ! Le téléphone est bien emballé, facture dans la boîte.', 130),
      ('demo-moussa', 'Tu le remets à mon cousin à Marcory ?', 128),
    ]);
    _addConversation('conv-yasmine', [me, 'demo-yasmine'], 'trip-tunis-niamey', [
      (me, 'Bonsoir Yasmine, les documents tiennent dans une enveloppe A4.', 300),
      ('demo-yasmine', 'Aucun souci, je regarde ta demande ce soir.', 240),
    ]);

    verifications['ver-me'] = VerificationRequestEntity(
      id: 'ver-me',
      userId: me,
      documentUrls: const [],
      documentType: VerificationDocumentType.passport,
      status: VerificationStatus.approved,
      submittedAt: DateTime.now().subtract(const Duration(days: 40)),
      reviewedAt: DateTime.now().subtract(const Duration(days: 39)),
    );
  }
}
