import 'package:appwrite/appwrite.dart';
import 'package:appwrite/models.dart' as models;
import '../../../../core/errors/exceptions.dart';
import '../../../../core/network/appwrite_client.dart';
import '../../domain/entities/sign_in_result.dart';
import '../models/user_model.dart';

abstract class AuthRemoteDatasource {
  Future<String> signUp({
    required String fullName,
    required String email,
    required String password,
  });

  Future<UserModel> verifyOtp({required String userId, required String secret});

  Future<String> resendOtp({required String email});

  Future<SignInResult> signIn({required String email, required String password});

  Future<void> signOut();

  Future<UserModel?> getCurrentUser();
}

class AuthRemoteDatasourceImpl implements AuthRemoteDatasource {
  final Account account;
  final Databases databases;

  const AuthRemoteDatasourceImpl(this.account, this.databases);

  @override
  Future<String> signUp({
    required String fullName,
    required String email,
    required String password,
  }) async {
    try {
      final user = await account.create(
        userId: ID.unique(),
        email: email,
        password: password,
        name: fullName,
      );

      await account.createEmailToken(userId: user.$id, email: email);

      return user.$id;
    } on AppwriteException catch (e) {
      throw ServerException(e.message ?? "Erreur lors de l'inscription");
    }
  }

  @override
  Future<UserModel> verifyOtp({required String userId, required String secret}) async {
    try {
      await account.createSession(userId: userId, secret: secret);
      final models.User current = await account.get();

      final basePublicId = current.name
          .toLowerCase()
          .replaceAll(RegExp(r'[^a-z0-9]'), '.')
          .replaceAll(RegExp(r'\.+'), '.');

      try {
        await databases.createDocument(
          databaseId: AppwriteConstants.databaseId,
          collectionId: AppwriteConstants.usersCollection,
          documentId: current.$id,
          data: {
            'userId': current.$id,
            'publicId': '$basePublicId.${current.$id.substring(0, 5)}',
            'fullName': current.name,
            'email': current.email,
            'phone': current.phone,
            'role': 'user',
            'isVerified': true,
            'avatarUrl': null,
            'country': null,
            'city': null,
            'ratingAvg': 0,
            'ratingCount': 0,
            'createdAt': DateTime.now().toIso8601String(),
            'verificationStatus': 'none',
          },
          permissions: [
            Permission.read(Role.any()),
            Permission.update(Role.user(current.$id)),
            Permission.delete(Role.user(current.$id)),
          ],
        );
      } on AppwriteException catch (e) {
        if (e.code == 409) {
          await databases.updateDocument(
            databaseId: AppwriteConstants.databaseId,
            collectionId: AppwriteConstants.usersCollection,
            documentId: current.$id,
            data: {'isVerified': true},
          );
        } else {
          rethrow;
        }
      }

      return UserModel.fromAppwrite(current);
    } on AppwriteException catch (e) {
      throw AuthException(e.message ?? "Code OTP invalide ou expiré");
    }
  }

  @override
  Future<String> resendOtp({required String email}) async {
    try {
      final token = await account.createEmailToken(userId: ID.unique(), email: email);
      return token.userId;
    } on AppwriteException catch (e) {
      throw ServerException(e.message ?? "Impossible de renvoyer le code");
    }
  }

  @override
  Future<SignInResult> signIn({required String email, required String password}) async {
    try {
      await account.createEmailPasswordSession(email: email, password: password);
      final models.User current = await account.get();

      bool isVerified = false;
      try {
        final doc = await databases.getDocument(
          databaseId: AppwriteConstants.databaseId,
          collectionId: AppwriteConstants.usersCollection,
          documentId: current.$id,
        );
        isVerified = doc.data['isVerified'] as bool? ?? false;
      } on AppwriteException catch (e) {
        if (e.code != 404) rethrow;
        isVerified = false;
      }

      if (!isVerified) {
        try {
          await account.deleteSession(sessionId: 'current');
        } catch (_) {}

        await account.createEmailToken(userId: current.$id, email: current.email);

        return SignInResult.requiresVerification(userId: current.$id, email: current.email);
      }

      return SignInResult.authenticated(UserModel.fromAppwrite(current));
    } on AppwriteException catch (e) {
      throw AuthException(e.message ?? "Email ou mot de passe incorrect");
    }
  }

  @override
  Future<void> signOut() async {
    try {
      await account.deleteSession(sessionId: 'current');
    } on AppwriteException catch (e) {
      throw ServerException(e.message ?? "Erreur lors de la déconnexion");
    }
  }

  @override
  Future<UserModel?> getCurrentUser() async {
    try {
      final models.User current = await account.get();

      // Une session Appwrite valide ne garantit pas que le profil métier
      // existe encore / est cohérent (ex: document supprimé manuellement,
      // compte jamais finalisé). On vérifie, et si ce n'est pas le cas,
      // on déconnecte proprement pour forcer un nouveau login propre
      // plutôt que de laisser l'app dans un état "connecté sans données".
      bool isValid = false;
      try {
        final doc = await databases.getDocument(
          databaseId: AppwriteConstants.databaseId,
          collectionId: AppwriteConstants.usersCollection,
          documentId: current.$id,
        );
        isValid = doc.data['isVerified'] as bool? ?? false;
      } on AppwriteException catch (e) {
        if (e.code != 404) rethrow;
        isValid = false; // pas de document = profil incohérent
      }

      if (!isValid) {
        try {
          await account.deleteSession(sessionId: 'current');
        } catch (_) {}
        return null;
      }

      return UserModel.fromAppwrite(current);
    } on AppwriteException {
      return null; // pas de session active
    }
  }
}