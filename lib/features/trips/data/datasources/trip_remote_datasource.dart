import 'package:appwrite/appwrite.dart';
import '../../../../core/constants/app_enums.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../../core/network/appwrite_client.dart';
import '../models/trip_model.dart';

abstract class TripRemoteDatasource {
  Future<TripModel> createTrip(Map<String, dynamic> data, String ownerId);
  Future<TripModel> updateTrip(String tripId, Map<String, dynamic> data);
  Future<void> updateTripStatus(String tripId, TripStatus status);
  Future<void> deleteTrip(String tripId);
  Future<TripModel> getTripById(String tripId);
  Future<List<TripModel>> getMyTrips(String ownerId);
  Future<List<TripModel>> getAvailableTrips({int limit = 20});
  Future<List<TripModel>> searchTrips({
    String? departureCountry,
    String? departureCity,
    String? arrivalCountry,
    String? arrivalCity,
    DateTime? date,
  });
}

class TripRemoteDatasourceImpl implements TripRemoteDatasource {
  final Databases databases;

  const TripRemoteDatasourceImpl(this.databases);

  /// Convertit une liste de documents Appwrite en TripModel, en ignorant
  /// silencieusement les documents corrompus/incomplets au lieu de faire
  /// planter tout le feed. Les erreurs sont loguées en debug uniquement.
  List<TripModel> _parseDocuments(List<dynamic> documents) {
    final List<TripModel> trips = [];
    for (final doc in documents) {
      try {
        trips.add(TripModel.fromMap(doc.$id, doc.data));
      } catch (e) {
        // Document mal formé (champs manquants/corrompus) : on l'ignore
        // plutôt que de faire échouer toute la liste.
        // ignore: avoid_print
        print('⚠️ Document trip ignoré (${doc.$id}) : $e');
      }
    }
    return trips;
  }

  @override
  Future<TripModel> createTrip(Map<String, dynamic> data, String ownerId) async {
    try {
      // ✅ S'assurer que currency est présent avec une valeur par défaut
      if (!data.containsKey('currency') || data['currency'] == null) {
        data['currency'] = 'FCFA';
      }

      final doc = await databases.createDocument(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.tripsCollection,
        documentId: ID.unique(),
        data: data,
        permissions: [
          Permission.read(Role.any()),
          Permission.update(Role.user(ownerId)),
          Permission.delete(Role.user(ownerId)),
        ],
      );
      return TripModel.fromMap(doc.$id, doc.data);
    } on AppwriteException catch (e) {
      throw ServerException(e.message ?? "Erreur lors de la création du voyage");
    }
  }

  @override
  Future<TripModel> updateTrip(String tripId, Map<String, dynamic> data) async {
    try {
      final doc = await databases.updateDocument(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.tripsCollection,
        documentId: tripId,
        data: data,
      );
      return TripModel.fromMap(doc.$id, doc.data);
    } on AppwriteException catch (e) {
      if (e.code == 401) {
        throw const AuthException("Vous n'êtes pas autorisé à modifier ce voyage");
      }
      throw ServerException(e.message ?? "Erreur lors de la mise à jour du voyage");
    }
  }

  @override
  Future<void> updateTripStatus(String tripId, TripStatus status) async {
    try {
      await databases.updateDocument(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.tripsCollection,
        documentId: tripId,
        data: {'status': status.value},
      );
    } on AppwriteException catch (e) {
      if (e.code == 401) {
        throw const AuthException("Vous n'êtes pas autorisé à modifier ce voyage");
      }
      throw ServerException(e.message ?? "Erreur lors du changement de statut");
    }
  }

  @override
  Future<void> deleteTrip(String tripId) async {
    try {
      await databases.deleteDocument(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.tripsCollection,
        documentId: tripId,
      );
    } on AppwriteException catch (e) {
      if (e.code == 401) {
        throw const AuthException("Vous n'êtes pas autorisé à supprimer ce voyage");
      }
      throw ServerException(e.message ?? "Erreur lors de la suppression du voyage");
    }
  }

  @override
  Future<TripModel> getTripById(String tripId) async {
    try {
      final doc = await databases.getDocument(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.tripsCollection,
        documentId: tripId,
      );
      return TripModel.fromMap(doc.$id, doc.data);
    } on AppwriteException catch (e) {
      if (e.code == 404) throw const NotFoundException("Voyage introuvable");
      throw ServerException(e.message ?? "Erreur lors du chargement du voyage");
    } catch (e) {
      // Document trouvé mais corrompu (champs manquants)
      throw const NotFoundException("Ce voyage contient des données invalides");
    }
  }

  @override
  Future<List<TripModel>> getMyTrips(String ownerId) async {
    try {
      final result = await databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.tripsCollection,
        queries: [
          Query.equal('ownerId', ownerId),
          Query.orderDesc('createdAt'),
        ],
      );
      return _parseDocuments(result.documents);
    } on AppwriteException catch (e) {
      throw ServerException(e.message ?? "Erreur lors du chargement de vos voyages");
    }
  }

  @override
  Future<List<TripModel>> getAvailableTrips({int limit = 20}) async {
    try {
      final result = await databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.tripsCollection,
        queries: [
          Query.equal('status', TripStatus.active.value),
          Query.orderAsc('departureDate'),
          Query.limit(limit),
        ],
      );
      return _parseDocuments(result.documents);
    } on AppwriteException catch (e) {
      throw ServerException(e.message ?? "Erreur lors du chargement des voyages disponibles");
    }
  }

  @override
  Future<List<TripModel>> searchTrips({
    String? departureCountry,
    String? departureCity,
    String? arrivalCountry,
    String? arrivalCity,
    DateTime? date,
  }) async {
    try {
      final queries = <String>[
        Query.equal('status', TripStatus.active.value),
        Query.orderAsc('departureDate'),
        Query.limit(50),
      ];

      if (departureCountry != null && departureCountry.trim().isNotEmpty) {
        queries.add(Query.equal('departureCountry', departureCountry.trim()));
      }
      if (departureCity != null && departureCity.trim().isNotEmpty) {
        queries.add(Query.equal('departureCity', departureCity.trim()));
      }
      if (arrivalCountry != null && arrivalCountry.trim().isNotEmpty) {
        queries.add(Query.equal('arrivalCountry', arrivalCountry.trim()));
      }
      if (arrivalCity != null && arrivalCity.trim().isNotEmpty) {
        queries.add(Query.equal('arrivalCity', arrivalCity.trim()));
      }
      if (date != null) {
        final startOfDay = DateTime(date.year, date.month, date.day);
        final endOfDay = startOfDay.add(const Duration(days: 1));
        queries.add(Query.greaterThanEqual('departureDate', startOfDay.toIso8601String()));
        queries.add(Query.lessThan('departureDate', endOfDay.toIso8601String()));
      }

      final result = await databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.tripsCollection,
        queries: queries,
      );
      return _parseDocuments(result.documents);
    } on AppwriteException catch (e) {
      throw ServerException(e.message ?? "Erreur lors de la recherche");
    }
  }
}