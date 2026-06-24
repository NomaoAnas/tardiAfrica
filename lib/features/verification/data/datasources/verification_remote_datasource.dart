// lib/features/verification/data/datasources/verification_remote_datasource.dart
import 'package:appwrite/appwrite.dart';
import '../../../../core/constants/app_enums.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../../core/network/appwrite_client.dart';
import '../models/verification_request_model.dart';

abstract class VerificationRemoteDatasource {
  Future<VerificationRequestModel> submitRequest({
    required String userId,
    required List<String> documentFilePaths,
    required VerificationDocumentType documentType,
  });

  Future<VerificationRequestModel?> getMyLatestRequest(String userId);
}

class VerificationRemoteDatasourceImpl implements VerificationRemoteDatasource {
  final Databases databases;
  final Storage storage;

  const VerificationRemoteDatasourceImpl(this.databases, this.storage);

  @override
  Future<VerificationRequestModel> submitRequest({
    required String userId,
    required List<String> documentFilePaths,
    required VerificationDocumentType documentType,
  }) async {
    try {
      final List<String> uploadedUrls = [];
      for (final path in documentFilePaths) {
        final file = await storage.createFile(
          bucketId: AppwriteConstants.verificationDocsBucket,
          fileId: ID.unique(),
          file: InputFile.fromPath(path: path),
          permissions: [Permission.read(Role.user(userId))],
        );
        final url =
            '${AppwriteConstants.endpoint}/storage/buckets/${AppwriteConstants.verificationDocsBucket}/files/${file.$id}/view?project=${AppwriteConstants.projectId}';
        uploadedUrls.add(url);
      }

      final doc = await databases.createDocument(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.verificationRequestsCollection,
        documentId: ID.unique(),
        data: {
          'userId': userId,
          'documentUrls': uploadedUrls,
          'documentType': documentType.value,
          'status': 'pending',
          'submittedAt': DateTime.now().toIso8601String(),
          'reviewedAt': null,
          'reviewNote': null,
        },
        permissions: [Permission.read(Role.user(userId))],
      );

      // Synchronise le statut public sur le profil utilisateur
      await databases.updateDocument(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.usersCollection,
        documentId: userId,
        data: {'verificationStatus': 'pending'},
      );

      return VerificationRequestModel.fromMap(doc.$id, doc.data);
    } on AppwriteException catch (e) {
      throw ServerException(e.message ?? "Erreur lors de l'envoi de la demande de vérification");
    }
  }

  @override
  Future<VerificationRequestModel?> getMyLatestRequest(String userId) async {
    try {
      final result = await databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.verificationRequestsCollection,
        queries: [
          Query.equal('userId', userId),
          Query.orderDesc('submittedAt'),
          Query.limit(1),
        ],
      );
      if (result.documents.isEmpty) return null;
      final doc = result.documents.first;
      return VerificationRequestModel.fromMap(doc.$id, doc.data);
    } on AppwriteException catch (e) {
      throw ServerException(e.message ?? "Erreur lors du chargement du statut de vérification");
    }
  }
}