// lib/features/profile/data/repositories/profile_repository_impl.dart
import 'package:fpdart/fpdart.dart';

import '../../../../core/errors/failures.dart';
import '../../domain/entities/user_profile_entity.dart';
import '../../domain/repositories/profile_repository.dart';
import '../datasources/profile_remote_datasource.dart';

class ProfileRepositoryImpl implements ProfileRepository {
  final ProfileRemoteDatasource remoteDatasource;

  const ProfileRepositoryImpl(this.remoteDatasource);

  Future<Either<Failure, T>> _guard<T>(Future<T> Function() run) async {
    try {
      return Right(await run());
    } catch (error) {
      return Left(Failure.from(error));
    }
  }

  @override
  Future<Either<Failure, UserProfileEntity>> getProfile(String userId) {
    return _guard(() => remoteDatasource.getProfile(userId));
  }

  @override
  Future<Either<Failure, UserProfileEntity>> getProfileByPublicId(String publicId) {
    return _guard(() => remoteDatasource.getProfileByPublicId(publicId));
  }

  @override
  Future<Either<Failure, UserProfileEntity>> updateProfile({
    required String userId,
    String? fullName,
    String? publicId,
    String? phone,
    String? country,
    String? city,
  }) {
    // On ne peut modifier que son propre profil : le serveur applique la
    // modification a l'utilisateur du token.
    return _guard(() => remoteDatasource.updateProfile(
          fullName: fullName,
          publicId: publicId,
          phone: phone,
          country: country,
          city: city,
        ));
  }

  @override
  Future<Either<Failure, bool>> isPublicIdAvailable(
    String publicId, {
    required String currentUserId,
  }) {
    return _guard(() => remoteDatasource.isPublicIdAvailable(publicId));
  }

  @override
  Future<Either<Failure, String>> uploadAvatar({
    required String userId,
    required String filePath,
  }) {
    return _guard(() => remoteDatasource.uploadAvatar(filePath: filePath));
  }
}
