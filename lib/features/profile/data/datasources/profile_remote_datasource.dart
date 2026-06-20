// lib/features/profile/data/datasources/profile_remote_datasource.dart
import 'dart:io';
import 'package:appwrite/appwrite.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../../core/network/appwrite_client.dart';
import '../models/user_profile_model.dart';

abstract class ProfileRemoteDatasource {
  Future<UserProfileModel> getProfile(String userId);
  Future<UserProfileModel> getProfileByPublicId(String publicId);
  Future<UserProfileModel> updateProfile({
    required String userId,
    String? fullName,
    String? publicId,
    String? phone,
    String? country,
    String? city,
  });
  Future<bool> isPublicIdAvailable(String publicId, {required String currentUserId});
  Future<String> uploadAvatar({required String userId, required String filePath});
}

class ProfileRemoteDatasourceImpl implements ProfileRemoteDatasource {
  final Databases databases;
  final Storage storage;

  const ProfileRemoteDatasourceImpl(this.databases, this.storage);

  @override
  Future<UserProfileModel> getProfile(String userId) async {
    try {
      final doc = await databases.getDocument(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.usersCollection,
        documentId: userId,
      );
      return UserProfileModel.fromMap(doc.data);
    } on AppwriteException catch (e) {
      if (e.code == 404) throw const NotFoundException("Profil introuvable");
      throw ServerException(e.message ?? "Erreur lors du chargement du profil");
    }
  }

  @override
  Future<UserProfileModel> getProfileByPublicId(String publicId) async {
    try {
      final result = await databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.usersCollection,
        queries: [Query.equal('publicId', publicId), Query.limit(1)],
      );
      if (result.documents.isEmpty) {
        throw const NotFoundException("Aucun utilisateur avec cet identifiant");
      }
      return UserProfileModel.fromMap(result.documents.first.data);
    } on AppwriteException catch (e) {
      throw ServerException(e.message ?? "Erreur lors de la recherche");
    }
  }

  @override
  Future<UserProfileModel> updateProfile({
    required String userId,
    String? fullName,
    String? publicId,
    String? phone,
    String? country,
    String? city,
  }) async {
    try {
      final data = <String, dynamic>{};
      if (fullName != null) data['fullName'] = fullName;
      if (publicId != null) data['publicId'] = publicId;
      if (phone != null) data['phone'] = phone;
      if (country != null) data['country'] = country;
      if (city != null) data['city'] = city;

      final doc = await databases.updateDocument(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.usersCollection,
        documentId: userId,
        data: data,
      );
      return UserProfileModel.fromMap(doc.data);
    } on AppwriteException catch (e) {
      if (e.code == 409) {
        throw const ServerException("Cet identifiant public est déjà utilisé");
      }
      throw ServerException(e.message ?? "Erreur lors de la mise à jour du profil");
    }
  }

  @override
  Future<bool> isPublicIdAvailable(String publicId, {required String currentUserId}) async {
    try {
      final result = await databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.usersCollection,
        queries: [Query.equal('publicId', publicId), Query.limit(1)],
      );
      if (result.documents.isEmpty) return true;
      // disponible si c'est le document de l'utilisateur courant (pas de changement réel)
      return result.documents.first.$id == currentUserId;
    } on AppwriteException catch (e) {
      throw ServerException(e.message ?? "Erreur lors de la vérification");
    }
  }

  @override
  Future<String> uploadAvatar({required String userId, required String filePath}) async {
    try {
      // On utilise toujours le même fileId = userId pour pouvoir le remplacer facilement
      try {
        await storage.deleteFile(
          bucketId: AppwriteConstants.avatarsBucket,
          fileId: userId,
        );
      } catch (_) {
        // pas de fichier précédent, on ignore
      }

      final file = await storage.createFile(
        bucketId: AppwriteConstants.avatarsBucket,
        fileId: userId,
        file: InputFile.fromPath(path: filePath),
      );

      final avatarUrl =
          '${AppwriteConstants.endpoint}/storage/buckets/${AppwriteConstants.avatarsBucket}/files/${file.$id}/view?project=${AppwriteConstants.projectId}';

      await databases.updateDocument(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.usersCollection,
        documentId: userId,
        data: {'avatarUrl': avatarUrl},
      );

      return avatarUrl;
    } on AppwriteException catch (e) {
      throw ServerException(e.message ?? "Erreur lors de l'upload de l'avatar");
    }
  }
}