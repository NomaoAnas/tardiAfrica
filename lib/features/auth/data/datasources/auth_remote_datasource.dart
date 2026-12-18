import '../../../../core/errors/exceptions.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/socket_client.dart';
import '../../../../core/network/token_storage.dart';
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

  /// Change le mot de passe ; le serveur révoque les autres sessions et
  /// renvoie un nouveau token pour l'appareil courant.
  Future<void> changePassword({required String currentPassword, required String newPassword});

  /// Révoque toutes les sessions, y compris celle-ci.
  Future<void> signOutEverywhere();
}

/// Implémentation contre l'API Node.
///
/// La session n'est plus un cookie géré par le SDK Appwrite mais un JWT que
/// l'on stocke nous-mêmes : chaque point d'entrée qui ouvre ou ferme une
/// session met donc à jour [TokenStorage] et la socket temps réel.
class AuthRemoteDatasourceImpl implements AuthRemoteDatasource {
  final ApiClient _api;

  const AuthRemoteDatasourceImpl(this._api);

  @override
  Future<String> signUp({
    required String fullName,
    required String email,
    required String password,
  }) async {
    final json = await _api.post('/auth/signup', body: {
      'fullName': fullName,
      'email': email,
      'password': password,
    });
    return json['userId'] as String;
  }

  @override
  Future<UserModel> verifyOtp({required String userId, required String secret}) async {
    final json = await _api.post('/auth/verify-otp', body: {
      'userId': userId,
      'code': secret,
    });

    await TokenStorage.write(json['token'] as String);
    await SocketClient.instance.connect();

    return UserModel.fromJson(json['user'] as Map<String, dynamic>);
  }

  @override
  Future<String> resendOtp({required String email}) async {
    final json = await _api.post('/auth/resend-otp', body: {'email': email});
    return json['userId'] as String;
  }

  @override
  Future<SignInResult> signIn({required String email, required String password}) async {
    final json = await _api.post('/auth/signin', body: {
      'email': email,
      'password': password,
    });

    // Compte non vérifié : le serveur a déjà renvoyé un nouveau code OTP.
    if (json['requiresVerification'] == true) {
      return SignInResult.requiresVerification(
        userId: json['userId'] as String,
        email: json['email'] as String,
      );
    }

    await TokenStorage.write(json['token'] as String);
    await SocketClient.instance.connect();

    return SignInResult.authenticated(
      UserModel.fromJson(json['user'] as Map<String, dynamic>),
    );
  }

  @override
  Future<void> signOut() async {
    try {
      await _api.post('/auth/signout');
    } on AppException {
      // Le serveur ne conserve pas d'état de session : même si l'appel
      // échoue, jeter le token localement suffit à déconnecter.
    }
    SocketClient.instance.disconnect();
    await TokenStorage.clear();
  }

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final json = await _api.post('/auth/change-password', body: {
      'currentPassword': currentPassword,
      'newPassword': newPassword,
    });
    await TokenStorage.write(json['token'] as String);
    // L'ancienne socket a été coupée par le serveur : on la rouvre avec le
    // nouveau token.
    await SocketClient.instance.connect();
  }

  @override
  Future<void> signOutEverywhere() async {
    await _api.post('/auth/signout-all');
    SocketClient.instance.disconnect();
    await TokenStorage.clear();
  }

  @override
  Future<UserModel?> getCurrentUser() async {
    final token = await TokenStorage.read();
    if (token == null) return null;

    try {
      final json = await _api.get('/auth/me');
      await SocketClient.instance.connect();
      return UserModel.fromJson(json['user'] as Map<String, dynamic>);
    } on AuthException {
      // Token expiré, révoqué ou compte supprimé : on repart proprement d'un
      // état déconnecté plutôt que de laisser l'app dans un entre-deux.
      await TokenStorage.clear();
      return null;
    } on ForbiddenException {
      await TokenStorage.clear();
      return null;
    }
  }
}
