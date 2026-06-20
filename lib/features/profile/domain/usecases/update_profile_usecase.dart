// lib/features/profile/domain/usecases/update_profile_usecase.dart
import 'package:fpdart/fpdart.dart';
import '../../../../core/errors/failures.dart';
import '../entities/user_profile_entity.dart';
import '../repositories/profile_repository.dart';

class UpdateProfileUsecase {
  final ProfileRepository repository;
  const UpdateProfileUsecase(this.repository);

  Future<Either<Failure, UserProfileEntity>> call({
    required String userId,
    String? fullName,
    String? publicId,
    String? phone,
    String? country,
    String? city,
  }) {
    return repository.updateProfile(
      userId: userId,
      fullName: fullName,
      publicId: publicId,
      phone: phone,
      country: country,
      city: city,
    );
  }
}