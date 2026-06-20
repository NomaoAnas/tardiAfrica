// lib/features/profile/domain/usecases/get_profile_by_public_id_usecase.dart
import 'package:fpdart/fpdart.dart';
import '../../../../core/errors/failures.dart';
import '../entities/user_profile_entity.dart';
import '../repositories/profile_repository.dart';

class GetProfileByPublicIdUsecase {
  final ProfileRepository repository;
  const GetProfileByPublicIdUsecase(this.repository);

  Future<Either<Failure, UserProfileEntity>> call(String publicId) {
    return repository.getProfileByPublicId(publicId);
  }
}