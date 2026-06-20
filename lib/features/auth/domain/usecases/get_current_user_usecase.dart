// lib/features/auth/domain/usecases/get_current_user_usecase.dart
import 'package:fpdart/fpdart.dart';
import '../../../../core/errors/failures.dart';
import '../entities/user_entity.dart';
import '../repositories/auth_repository.dart';

class GetCurrentUserUsecase {
  final AuthRepository repository;
  const GetCurrentUserUsecase(this.repository);

  Future<Either<Failure, UserEntity?>> call() => repository.getCurrentUser();
}