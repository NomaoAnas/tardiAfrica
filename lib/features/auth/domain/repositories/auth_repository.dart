import 'package:fpdart/fpdart.dart';
import '../../../../core/errors/failures.dart';
import '../entities/sign_in_result.dart';
import '../entities/user_entity.dart';

abstract class AuthRepository {
  /// Crée le compte ET envoie le code OTP par email. Retourne le userId créé.
  Future<Either<Failure, String>> signUp({
    required String fullName,
    required String email,
    required String password,
  });

  Future<Either<Failure, UserEntity>> verifyOtp({
    required String userId,
    required String secret,
  });

  Future<Either<Failure, String>> resendOtp({required String email});

  /// Si le compte n'est pas encore vérifié, renvoie un SignInResult avec
  /// requiresVerification = true et envoie automatiquement un nouveau code OTP.
  Future<Either<Failure, SignInResult>> signIn({
    required String email,
    required String password,
  });

  Future<Either<Failure, void>> signOut();

  Future<Either<Failure, UserEntity?>> getCurrentUser();

  Future<Either<Failure, void>> changePassword({
    required String currentPassword,
    required String newPassword,
  });

  Future<Either<Failure, void>> signOutEverywhere();
}