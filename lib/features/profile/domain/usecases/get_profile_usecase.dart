// lib/features/profile/domain/usecases/get_profile_usecase.dart
import 'package:fpdart/fpdart.dart';
import '../../../../core/errors/failures.dart';
import '../entities/user_profile_entity.dart';
import '../repositories/profile_repository.dart';

class GetProfileUsecase {
  final ProfileRepository repository;
  const GetProfileUsecase(this.repository);

  Future<Either<Failure, UserProfileEntity>> call(String userId) {
    return repository.getProfile(userId);
  }
}