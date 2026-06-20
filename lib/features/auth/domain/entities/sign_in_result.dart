import 'package:equatable/equatable.dart';
import 'user_entity.dart';

/// Résultat d'une tentative de connexion : soit l'utilisateur est authentifié,
/// soit son compte nécessite une vérification OTP avant de continuer.
class SignInResult extends Equatable {
  final UserEntity? user;
  final String? pendingUserId;
  final String? pendingEmail;

  const SignInResult.authenticated(UserEntity authenticatedUser)
      : user = authenticatedUser,
        pendingUserId = null,
        pendingEmail = null;

  const SignInResult.requiresVerification({
    required String userId,
    required String email,
  })  : user = null,
        pendingUserId = userId,
        pendingEmail = email;

  bool get requiresVerification => pendingUserId != null;

  @override
  List<Object?> get props => [user, pendingUserId, pendingEmail];
}