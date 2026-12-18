// lib/features/auth/domain/usecases/account_security_usecases.dart
import 'package:fpdart/fpdart.dart';
import '../../../../core/errors/failures.dart';
import '../repositories/auth_repository.dart';

class ChangePasswordUsecase {
  final AuthRepository repository;
  const ChangePasswordUsecase(this.repository);

  Future<Either<Failure, void>> call({
    required String currentPassword,
    required String newPassword,
  }) {
    return repository.changePassword(currentPassword: currentPassword, newPassword: newPassword);
  }
}

class SignOutEverywhereUsecase {
  final AuthRepository repository;
  const SignOutEverywhereUsecase(this.repository);

  Future<Either<Failure, void>> call() => repository.signOutEverywhere();
}
