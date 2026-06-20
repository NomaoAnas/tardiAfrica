// lib/features/profile/domain/repositories/profile_repository.dart
import 'package:fpdart/fpdart.dart';
import '../../../../core/errors/failures.dart';
import '../entities/user_profile_entity.dart';

abstract class ProfileRepository {
  Future<Either<Failure, UserProfileEntity>> getProfile(String userId);

  Future<Either<Failure, UserProfileEntity>> getProfileByPublicId(String publicId);

  Future<Either<Failure, UserProfileEntity>> updateProfile({
    required String userId,
    String? fullName,
    String? publicId,
    String? phone,
    String? country,
    String? city,
  });

  /// Vérifie si un publicId est déjà pris par un autre utilisateur
  Future<Either<Failure, bool>> isPublicIdAvailable(String publicId, {required String currentUserId});

  /// Upload l'avatar et met à jour le profil, retourne l'URL
  Future<Either<Failure, String>> uploadAvatar({
    required String userId,
    required String filePath,
  });
}