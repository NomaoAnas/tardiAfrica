// lib/core/demo/demo_repositories.dart
//
// Implémentations en mémoire des dépôts, utilisées seulement en mode démo.

import 'dart:async';

import 'package:fpdart/fpdart.dart';

import '../../features/auth/domain/entities/sign_in_result.dart';
import '../../features/auth/domain/entities/user_entity.dart';
import '../../features/auth/domain/repositories/auth_repository.dart';
import '../../features/chat/domain/entities/conversation_entity.dart';
import '../../features/chat/domain/entities/message_entity.dart';
import '../../features/chat/domain/repositories/chat_repository.dart';
import '../../features/profile/domain/entities/user_profile_entity.dart';
import '../../features/profile/domain/repositories/profile_repository.dart';
import '../../features/requests/domain/entities/package_request_entity.dart';
import '../../features/requests/domain/repositories/package_request_repository.dart';
import '../../features/trips/domain/entities/trip_entity.dart';
import '../../features/trips/domain/repositories/trip_repository.dart';
import '../../features/verification/domain/entities/verification_request_entity.dart';
import '../../features/verification/domain/repositories/verification_repository.dart';
import '../constants/app_enums.dart';
import '../errors/failures.dart';
import 'demo_mode.dart';
import 'demo_store.dart';

DemoStore get _db => DemoStore.instance;

/// Petit délai pour que les écrans de chargement restent visibles.
Future<void> _latency([int ms = 250]) => Future.delayed(Duration(milliseconds: ms));

// -----------------------------------------------------------------------------
// Auth
// -----------------------------------------------------------------------------

class DemoAuthRepository implements AuthRepository {
  @override
  Future<Either<Failure, String>> signUp({
    required String fullName,
    required String email,
    required String password,
  }) async {
    await _latency(400);
    final key = email.trim().toLowerCase();
    if (_db.accounts.containsKey(key)) {
      return const Left(AuthFailure('Un compte existe déjà avec cet email.'));
    }
    final id = _db.newId('user');
    final user = UserEntity(id: id, fullName: fullName.trim(), email: key, phone: '');
    _db.accounts[key] = DemoAccount(user, password, verified: false);
    _db.profiles[id] = UserProfileEntity(
      userId: id,
      publicId: key.split('@').first,
      fullName: fullName.trim(),
      email: key,
    );
    return Right(id);
  }

  @override
  Future<Either<Failure, UserEntity>> verifyOtp({required String userId, required String secret}) async {
    await _latency(400);
    if (secret.trim() != kDemoOtp) {
      return const Left(AuthFailure('Code incorrect. En démo, le code est $kDemoOtp.'));
    }
    final account = _db.accounts.values.where((a) => a.user.id == userId).firstOrNull;
    if (account == null) return const Left(AuthFailure('Compte introuvable.'));
    account.verified = true;
    final p = _db.profiles[userId];
    if (p != null) {
      _db.profiles[userId] = UserProfileEntity(
        userId: p.userId,
        publicId: p.publicId,
        fullName: p.fullName,
        email: p.email,
        isVerified: true,
      );
    }
    _db.currentUserId = userId;
    return Right(account.user);
  }

  @override
  Future<Either<Failure, String>> resendOtp({required String email}) async {
    await _latency();
    final account = _db.accounts[email.trim().toLowerCase()];
    if (account == null) return const Left(AuthFailure('Compte introuvable.'));
    return Right(account.user.id);
  }

  @override
  Future<Either<Failure, SignInResult>> signIn({required String email, required String password}) async {
    await _latency(500);
    final key = email.trim().toLowerCase();
    final account = _db.accounts[key];
    if (account == null || account.password != password) {
      return const Left(AuthFailure('Email ou mot de passe incorrect.'));
    }
    if (!account.verified) {
      return Right(SignInResult.requiresVerification(userId: account.user.id, email: key));
    }
    _db.currentUserId = account.user.id;
    return Right(SignInResult.authenticated(account.user));
  }

  @override
  Future<Either<Failure, void>> signOut() async {
    await _latency();
    _db.currentUserId = null;
    return const Right(null);
  }

  @override
  Future<Either<Failure, UserEntity?>> getCurrentUser() async {
    await _latency(600);
    final id = _db.currentUserId;
    if (id == null) return const Right(null);
    return Right(_db.accounts.values.firstWhere((a) => a.user.id == id).user);
  }
}

// -----------------------------------------------------------------------------
// Voyages
// -----------------------------------------------------------------------------

class DemoTripRepository implements TripRepository {
  List<TripEntity> _sorted(Iterable<TripEntity> trips) =>
      trips.toList()..sort((a, b) => a.departureDate.compareTo(b.departureDate));

  bool _isOpen(TripEntity t) {
    final today = DateTime.now();
    return t.status == TripStatus.active &&
        !t.departureDate.isBefore(DateTime(today.year, today.month, today.day));
  }

  @override
  Future<Either<Failure, TripEntity>> createTrip({
    required String ownerId,
    required String departureCountry,
    required String departureCity,
    required String arrivalCountry,
    required String arrivalCity,
    required DateTime departureDate,
    required String departureTime,
    required double availableWeight,
    required double pricePerKg,
    required String currency,
    String? description,
    DateTime? requestDeadline,
    String? dropZone,
    List<String>? acceptedPackageTypes,
  }) async {
    await _latency(400);
    final trip = TripEntity(
      id: _db.newId('trip'),
      ownerId: ownerId,
      departureCountry: departureCountry,
      departureCity: departureCity,
      arrivalCountry: arrivalCountry,
      arrivalCity: arrivalCity,
      departureDate: departureDate,
      departureTime: departureTime,
      availableWeight: availableWeight,
      pricePerKg: pricePerKg,
      currency: currency,
      description: description,
      requestDeadline: requestDeadline,
      dropZone: dropZone,
      acceptedPackageTypes: acceptedPackageTypes ?? const [],
      createdAt: DateTime.now(),
    );
    _db.trips[trip.id] = trip;
    return Right(trip);
  }

  @override
  Future<Either<Failure, TripEntity>> updateTrip({
    required String tripId,
    String? departureCountry,
    String? departureCity,
    String? arrivalCountry,
    String? arrivalCity,
    DateTime? departureDate,
    String? departureTime,
    double? availableWeight,
    double? pricePerKg,
    String? currency,
    String? description,
    DateTime? requestDeadline,
    String? dropZone,
    List<String>? acceptedPackageTypes,
  }) async {
    await _latency();
    final trip = _db.trips[tripId];
    if (trip == null) return const Left(ServerFailure('Voyage introuvable.'));
    final updated = trip.copyWith(
      departureCountry: departureCountry,
      departureCity: departureCity,
      arrivalCountry: arrivalCountry,
      arrivalCity: arrivalCity,
      departureDate: departureDate,
      departureTime: departureTime,
      availableWeight: availableWeight,
      pricePerKg: pricePerKg,
      currency: currency,
      description: description,
      requestDeadline: requestDeadline,
      dropZone: dropZone,
      acceptedPackageTypes: acceptedPackageTypes,
    );
    _db.trips[tripId] = updated;
    return Right(updated);
  }

  @override
  Future<Either<Failure, void>> updateTripStatus({required String tripId, required TripStatus status}) async {
    await _latency();
    final trip = _db.trips[tripId];
    if (trip == null) return const Left(ServerFailure('Voyage introuvable.'));
    _db.trips[tripId] = trip.copyWith(status: status);
    return const Right(null);
  }

  @override
  Future<Either<Failure, void>> deleteTrip(String tripId) async {
    await _latency();
    _db.trips.remove(tripId);
    _db.requests.removeWhere((_, r) => r.tripId == tripId);
    return const Right(null);
  }

  @override
  Future<Either<Failure, TripEntity>> getTripById(String tripId) async {
    await _latency(200);
    final trip = _db.trips[tripId];
    if (trip == null) return const Left(ServerFailure('Voyage introuvable.'));
    return Right(trip);
  }

  @override
  Future<Either<Failure, List<TripEntity>>> getMyTrips(String ownerId) async {
    await _latency();
    final mine = _db.trips.values.where((t) => t.ownerId == ownerId).toList()
      ..sort((a, b) => b.departureDate.compareTo(a.departureDate));
    return Right(mine);
  }

  @override
  Future<Either<Failure, List<TripEntity>>> getAvailableTrips({int limit = 20}) async {
    await _latency(450);
    final me = _db.currentUserId;
    return Right(_sorted(_db.trips.values.where((t) => _isOpen(t) && t.ownerId != me)).take(limit).toList());
  }

  @override
  Future<Either<Failure, List<TripEntity>>> searchTrips({
    String? departureCountry,
    String? departureCity,
    String? arrivalCountry,
    String? arrivalCity,
    DateTime? date,
  }) async {
    await _latency(400);
    bool same(String? filter, String value) => filter == null || filter.isEmpty || filter == value;
    final results = _db.trips.values.where((t) {
      if (!_isOpen(t)) return false;
      if (!same(departureCountry, t.departureCountry)) return false;
      if (!same(departureCity, t.departureCity)) return false;
      if (!same(arrivalCountry, t.arrivalCountry)) return false;
      if (!same(arrivalCity, t.arrivalCity)) return false;
      if (date != null && !t.departureDate.isAfter(date.subtract(const Duration(days: 1)))) return false;
      return true;
    });
    return Right(_sorted(results));
  }
}

// -----------------------------------------------------------------------------
// Demandes de colis
// -----------------------------------------------------------------------------

class DemoRequestRepository implements PackageRequestRepository {
  PackageRequestEntity _withStatus(PackageRequestEntity r, RequestStatus status) => PackageRequestEntity(
        id: r.id,
        tripId: r.tripId,
        tripOwnerId: r.tripOwnerId,
        senderId: r.senderId,
        weight: r.weight,
        description: r.description,
        country: r.country,
        city: r.city,
        neighborhood: r.neighborhood,
        status: status,
        createdAt: r.createdAt,
      );

  @override
  Future<Either<Failure, PackageRequestEntity>> createRequest({
    required String tripId,
    required String tripOwnerId,
    required String senderId,
    required double weight,
    String? description,
    required String country,
    required String city,
    String? neighborhood,
  }) async {
    await _latency(400);
    final request = PackageRequestEntity(
      id: _db.newId('req'),
      tripId: tripId,
      tripOwnerId: tripOwnerId,
      senderId: senderId,
      weight: weight,
      description: description,
      country: country,
      city: city,
      neighborhood: neighborhood,
      createdAt: DateTime.now(),
    );
    _db.requests[request.id] = request;
    return Right(request);
  }

  @override
  Future<Either<Failure, List<PackageRequestEntity>>> getMyRequests(String senderId) async {
    await _latency();
    final list = _db.requests.values.where((r) => r.senderId == senderId).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return Right(list);
  }

  @override
  Future<Either<Failure, List<PackageRequestEntity>>> getTripRequests(String tripId) async {
    await _latency();
    final list = _db.requests.values.where((r) => r.tripId == tripId).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return Right(list);
  }

  Either<Failure, void> _set(String id, RequestStatus status) {
    final r = _db.requests[id];
    if (r == null) return const Left(ServerFailure('Demande introuvable.'));
    _db.requests[id] = _withStatus(r, status);
    return const Right(null);
  }

  @override
  Future<Either<Failure, void>> respondToRequest({required String requestId, required RequestStatus status}) async {
    await _latency();
    return _set(requestId, status);
  }

  @override
  Future<Either<Failure, void>> cancelRequest(String requestId) async {
    await _latency();
    return _set(requestId, RequestStatus.cancelled);
  }

  @override
  Future<Either<Failure, void>> completeRequest(String requestId) async {
    await _latency();
    return _set(requestId, RequestStatus.completed);
  }
}

// -----------------------------------------------------------------------------
// Messagerie
// -----------------------------------------------------------------------------

class DemoChatRepository implements ChatRepository {
  static const _autoReplies = [
    'Bien reçu, merci ! 👍',
    'D\'accord, je te confirme ça dans la journée.',
    'Pas de souci, on fait comme ça.',
    'Merci pour l\'info, à bientôt !',
  ];
  int _replyIndex = 0;

  @override
  Future<Either<Failure, ConversationEntity>> getOrCreateConversation({
    required String userId,
    required String otherUserId,
    String? tripId,
  }) async {
    await _latency();
    final existing = _db.conversations.values.where((c) =>
        c.participantIds.contains(userId) &&
        c.participantIds.contains(otherUserId) &&
        (tripId == null || c.tripId == tripId));
    if (existing.isNotEmpty) return Right(existing.first);
    final conv = ConversationEntity(
      id: _db.newId('conv'),
      participantIds: [userId, otherUserId],
      tripId: tripId,
      createdAt: DateTime.now(),
    );
    _db.conversations[conv.id] = conv;
    _db.messages[conv.id] = [];
    return Right(conv);
  }

  @override
  Future<Either<Failure, List<ConversationEntity>>> getMyConversations(String userId) async {
    await _latency();
    final list = _db.conversations.values.where((c) => c.participantIds.contains(userId)).toList()
      ..sort((a, b) => (b.lastMessageAt ?? b.createdAt).compareTo(a.lastMessageAt ?? a.createdAt));
    return Right(list);
  }

  void _store(MessageEntity m) {
    _db.messages.putIfAbsent(m.conversationId, () => []).add(m);
    final c = _db.conversations[m.conversationId];
    if (c != null) {
      _db.conversations[c.id] = ConversationEntity(
        id: c.id,
        participantIds: c.participantIds,
        tripId: c.tripId,
        lastMessage: m.content,
        lastMessageAt: m.createdAt,
        createdAt: c.createdAt,
      );
    }
  }

  @override
  Future<Either<Failure, MessageEntity>> sendMessage({
    required String conversationId,
    required String senderId,
    required String content,
  }) async {
    await _latency(150);
    final message = MessageEntity(
      id: _db.newId('msg'),
      conversationId: conversationId,
      senderId: senderId,
      content: content,
      createdAt: DateTime.now(),
    );
    _store(message);

    // Réponse automatique de l'autre membre, pour que la démo paraisse vivante.
    final other = _db.conversations[conversationId]?.otherParticipant(senderId);
    if (other != null && other.isNotEmpty) {
      final text = _autoReplies[_replyIndex++ % _autoReplies.length];
      Timer(const Duration(milliseconds: 1600), () {
        final reply = MessageEntity(
          id: _db.newId('msg'),
          conversationId: conversationId,
          senderId: other,
          content: text,
          createdAt: DateTime.now(),
        );
        _store(reply);
        _db.streamFor(conversationId).add(reply);
      });
    }
    return Right(message);
  }

  @override
  Future<Either<Failure, List<MessageEntity>>> getMessages(String conversationId) async {
    await _latency();
    return Right(List.of(_db.messages[conversationId] ?? const []));
  }

  @override
  Stream<MessageEntity> watchMessages(String conversationId) => _db.streamFor(conversationId).stream;
}

// -----------------------------------------------------------------------------
// Profils
// -----------------------------------------------------------------------------

class DemoProfileRepository implements ProfileRepository {
  @override
  Future<Either<Failure, UserProfileEntity>> getProfile(String userId) async {
    await _latency(200);
    final p = _db.profiles[userId];
    if (p == null) return const Left(ServerFailure('Profil introuvable.'));
    return Right(p);
  }

  @override
  Future<Either<Failure, UserProfileEntity>> getProfileByPublicId(String publicId) async {
    await _latency(200);
    final p = _db.profiles.values.where((p) => p.publicId == publicId).firstOrNull;
    if (p == null) return const Left(ServerFailure('Profil introuvable.'));
    return Right(p);
  }

  @override
  Future<Either<Failure, UserProfileEntity>> updateProfile({
    required String userId,
    String? fullName,
    String? publicId,
    String? phone,
    String? country,
    String? city,
  }) async {
    await _latency();
    final p = _db.profiles[userId];
    if (p == null) return const Left(ServerFailure('Profil introuvable.'));
    final updated = UserProfileEntity(
      userId: p.userId,
      publicId: publicId ?? p.publicId,
      fullName: fullName ?? p.fullName,
      email: p.email,
      phone: phone ?? p.phone,
      avatarUrl: p.avatarUrl,
      country: country ?? p.country,
      city: city ?? p.city,
      ratingAvg: p.ratingAvg,
      ratingCount: p.ratingCount,
      isVerified: p.isVerified,
      verificationStatus: p.verificationStatus,
    );
    _db.profiles[userId] = updated;
    return Right(updated);
  }

  @override
  Future<Either<Failure, bool>> isPublicIdAvailable(String publicId, {required String currentUserId}) async {
    await _latency(150);
    return Right(!_db.profiles.values.any((p) => p.publicId == publicId && p.userId != currentUserId));
  }

  @override
  Future<Either<Failure, String>> uploadAvatar({required String userId, required String filePath}) async {
    await _latency();
    return const Left(ServerFailure('La photo de profil n\'est pas disponible en démo.'));
  }
}

// -----------------------------------------------------------------------------
// Vérification d'identité
// -----------------------------------------------------------------------------

class DemoVerificationRepository implements VerificationRepository {
  @override
  Future<Either<Failure, VerificationRequestEntity>> submitRequest({
    required String userId,
    required List<String> documentFilePaths,
    required VerificationDocumentType documentType,
  }) async {
    await _latency(600);
    final request = VerificationRequestEntity(
      id: _db.newId('ver'),
      userId: userId,
      documentUrls: const [],
      documentType: documentType,
      submittedAt: DateTime.now(),
    );
    _db.verifications[request.id] = request;
    return Right(request);
  }

  @override
  Future<Either<Failure, VerificationRequestEntity?>> getMyLatestRequest(String userId) async {
    await _latency(200);
    final list = _db.verifications.values.where((v) => v.userId == userId).toList()
      ..sort((a, b) => b.submittedAt.compareTo(a.submittedAt));
    return Right(list.firstOrNull);
  }
}
