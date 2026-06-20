import 'package:fpdart/fpdart.dart';
import '../../../../core/errors/failures.dart';
import '../entities/sign_in_result.dart';
import '../repositories/auth_repository.dart';

class SignInUsecase {
  final AuthRepository repository;
  const SignInUsecase(this.repository);

  Future<Either<Failure, SignInResult>> call({
    required String email,
    required String password,
  }) {
    return repository.signIn(email: email, password: password);
  }
}