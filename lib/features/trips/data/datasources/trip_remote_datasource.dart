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
}

class TripRemoteDatasourceImpl implements TripRemoteDatasource {
  final Databases databases;

  const TripRemoteDatasourceImpl(this.databases);

  @override
  Future<TripModel> createTrip(Map<String, dynamic> data, String ownerId) async {
    try {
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
      return result.documents.map((doc) => TripModel.fromMap(doc.$id, doc.data)).toList();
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
      return result.documents.map((doc) => TripModel.fromMap(doc.$id, doc.data)).toList();
    } on AppwriteException catch (e) {
      throw ServerException(e.message ?? "Erreur lors du chargement des voyages disponibles");
    }
  }
}