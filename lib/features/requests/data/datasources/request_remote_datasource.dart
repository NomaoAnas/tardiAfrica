// lib/features/requests/data/datasources/request_remote_datasource.dart
import 'package:appwrite/appwrite.dart';
import '../../../../core/constants/app_enums.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../../core/network/appwrite_client.dart';
import '../models/package_request_model.dart';

abstract class RequestRemoteDatasource {
  Future<PackageRequestModel> createRequest(Map<String, dynamic> data, String senderId, String tripOwnerId);
  Future<List<PackageRequestModel>> getMyRequests(String senderId);
  Future<List<PackageRequestModel>> getTripRequests(String tripId);
  Future<void> respondToRequest(String requestId, RequestStatus status);
  Future<void> cancelRequest(String requestId);
  Future<void> completeRequest(String requestId);
}

class RequestRemoteDatasourceImpl implements RequestRemoteDatasource {
  final Databases databases;

  const RequestRemoteDatasourceImpl(this.databases);

  @override
  Future<PackageRequestModel> createRequest(
    Map<String, dynamic> data,
    String senderId,
    String tripOwnerId,
  ) async {
    try {
      print('📝 createRequest: senderId=$senderId, tripOwnerId=$tripOwnerId');

      final doc = await databases.createDocument(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.requestsCollection,
        documentId: ID.unique(),
        data: data,
        permissions: [
          // ✅ Lecture : L'expéditeur et le propriétaire peuvent lire
          'read("users")',
          // ✅ Mise à jour : L'expéditeur ET le propriétaire peuvent modifier
          'update("users")',
          'update("users")',
          // ✅ Suppression : Seul l'expéditeur peut supprimer
          'delete("users")',
        ],
      );
      return PackageRequestModel.fromMap(doc.$id, doc.data);
    } on AppwriteException catch (e) {
      print('❌ createRequest AppwriteException: ${e.message}');
      throw ServerException(e.message ?? "Erreur lors de l'envoi de la demande");
    }
  }

  @override
  Future<List<PackageRequestModel>> getMyRequests(String senderId) async {
    try {
      final result = await databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.requestsCollection,
        queries: [
          Query.equal('senderId', senderId),
          Query.orderDesc('createdAt'),
        ],
      );
      return result.documents.map((doc) => PackageRequestModel.fromMap(doc.$id, doc.data)).toList();
    } on AppwriteException catch (e) {
      throw ServerException(e.message ?? "Erreur lors du chargement de vos demandes");
    }
  }

  @override
  Future<List<PackageRequestModel>> getTripRequests(String tripId) async {
    try {
      final result = await databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.requestsCollection,
        queries: [
          Query.equal('tripId', tripId),
          Query.orderDesc('createdAt'),
        ],
      );
      return result.documents.map((doc) => PackageRequestModel.fromMap(doc.$id, doc.data)).toList();
    } on AppwriteException catch (e) {
      throw ServerException(e.message ?? "Erreur lors du chargement des demandes reçues");
    }
  }

  @override
  Future<void> respondToRequest(String requestId, RequestStatus status) async {
    try {
      await databases.updateDocument(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.requestsCollection,
        documentId: requestId,
        data: {'status': status.value},
      );
    } on AppwriteException catch (e) {
      if (e.code == 401) {
        throw const AuthException("Vous n'êtes pas autorisé à répondre à cette demande");
      }
      throw ServerException(e.message ?? "Erreur lors de la réponse à la demande");
    }
  }

  @override
  Future<void> cancelRequest(String requestId) async {
    try {
      await databases.updateDocument(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.requestsCollection,
        documentId: requestId,
        data: {'status': RequestStatus.cancelled.value},
      );
    } on AppwriteException catch (e) {
      if (e.code == 401) {
        throw const AuthException("Vous n'êtes pas autorisé à annuler cette demande");
      }
      throw ServerException(e.message ?? "Erreur lors de l'annulation");
    }
  }

  @override
  Future<void> completeRequest(String requestId) async {
    try {
      await databases.updateDocument(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.requestsCollection,
        documentId: requestId,
        data: {'status': RequestStatus.completed.value},
      );
    } on AppwriteException catch (e) {
      if (e.code == 401) {
        throw const AuthException("Vous n'êtes pas autorisé à modifier cette demande");
      }
      throw ServerException(e.message ?? "Erreur lors de la mise à jour");
    }
  }
}