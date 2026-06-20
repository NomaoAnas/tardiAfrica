// lib/features/profile/domain/usecases/check_public_id_availability_usecase.dart
import 'package:fpdart/fpdart.dart';
import '../../../../core/errors/failures.dart';
import '../repositories/profile_repository.dart';

class CheckPublicIdAvailabilityUsecase {
  final ProfileRepository repository;
  const CheckPublicIdAvailabilityUsecase(this.repository);

  Future<Either<Failure, bool>> call(String publicId, {required String currentUserId}) {
    return repository.isPublicIdAvailable(publicId, currentUserId: currentUserId);
  }
}