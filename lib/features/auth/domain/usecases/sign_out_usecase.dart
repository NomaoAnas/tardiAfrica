// lib/features/auth/domain/usecases/sign_out_usecase.dart
import 'package:fpdart/fpdart.dart';
import '../../../../core/errors/failures.dart';
import '../repositories/auth_repository.dart';

class SignOutUsecase {
  final AuthRepository repository;
  const SignOutUsecase(this.repository);

  Future<Either<Failure, void>> call() => repository.signOut();
}