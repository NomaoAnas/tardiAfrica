import 'package:fpdart/fpdart.dart';

import '../../../../core/errors/failures.dart';
import '../../domain/entities/sign_in_result.dart';
import '../../domain/entities/user_entity.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/auth_remote_datasource.dart';

class AuthRepositoryImpl implements AuthRepository {
  final AuthRemoteDatasource remoteDatasource;

  const AuthRepositoryImpl(this.remoteDatasource);

  /// Toutes les méthodes partagent la même conversion exception -> Failure,
  /// assurée par [Failure.from].
  Future<Either<Failure, T>> _guard<T>(Future<T> Function() run) async {
    try {
      return Right(await run());
    } catch (error) {
      return Left(Failure.from(error));
    }
  }

  @override
  Future<Either<Failure, String>> signUp({
    required String fullName,
    required String email,
    required String password,
  }) {
    return _guard(() => remoteDatasource.signUp(
          fullName: fullName,
          email: email,
          password: password,
        ));
  }

  @override
  Future<Either<Failure, UserEntity>> verifyOtp({
    required String userId,
    required String secret,
  }) {
    return _guard(() => remoteDatasource.verifyOtp(userId: userId, secret: secret));
  }

  @override
  Future<Either<Failure, String>> resendOtp({required String email}) {
    return _guard(() => remoteDatasource.resendOtp(email: email));
  }

  @override
  Future<Either<Failure, SignInResult>> signIn({
    required String email,
    required String password,
  }) {
    return _guard(() => remoteDatasource.signIn(email: email, password: password));
  }

  @override
  Future<Either<Failure, void>> signOut() {
    return _guard(() => remoteDatasource.signOut());
  }

  @override
  Future<Either<Failure, UserEntity?>> getCurrentUser() {
    return _guard(() => remoteDatasource.getCurrentUser());
  }

  @override
  Future<Either<Failure, void>> changePassword({
    required String currentPassword,
    required String newPassword,
  }) {
    return _guard(() => remoteDatasource.changePassword(
          currentPassword: currentPassword,
          newPassword: newPassword,
        ));
  }

  @override
  Future<Either<Failure, void>> signOutEverywhere() {
    return _guard(remoteDatasource.signOutEverywhere);
  }
}
