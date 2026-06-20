// lib/features/auth/domain/usecases/sign_up_usecase.dart
import 'package:fpdart/fpdart.dart';
import '../../../../core/errors/failures.dart';
import '../repositories/auth_repository.dart';

class SignUpUsecase {
  final AuthRepository repository;
  const SignUpUsecase(this.repository);

  Future<Either<Failure, String>> call({
    required String fullName,
    required String email,
    required String password,
  }) {
    return repository.signUp(fullName: fullName, email: email, password: password);
  }
}