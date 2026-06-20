import 'package:appwrite/appwrite.dart';
import 'package:appwrite/models.dart' as models;
import '../../../../core/errors/exceptions.dart';
import '../../../../core/network/appwrite_client.dart';
import '../../domain/entities/sign_in_result.dart';
import '../models/user_model.dart';

abstract class AuthRemoteDatasource {
  /// Crée le compte ET envoie le code OTP par email. Retourne le userId créé.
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

      // Même userId que le compte créé, sinon verifyOtp échouera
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

      // Création du document users en base après vérification OTP réussie
      // (ou mise à jour si le document existe déjà mais isVerified = false)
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
          },
          permissions: [
            Permission.read(Role.any()),
            Permission.update(Role.user(current.$id)),
            Permission.delete(Role.user(current.$id)),
          ],
        );
      } on AppwriteException catch (e) {
        if (e.code == 409) {
          // Document déjà existant (ex: tentative de login avant vérification
          // qui a renvoyé un OTP) -> on le marque simplement comme vérifié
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
        isVerified = false; // pas de document = jamais vérifié
      }

      if (!isVerified) {
        // On ferme la session technique créée par createEmailPasswordSession
        // pour ne pas laisser une session "authentifiée" derrière nous
        try {
          await account.deleteSession(sessionId: 'current');
        } catch (_) {}

        // Renvoie un nouveau code OTP pour terminer la vérification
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
      return UserModel.fromAppwrite(current);
    } on AppwriteException {
      return null; // pas de session active
    }
  }
}