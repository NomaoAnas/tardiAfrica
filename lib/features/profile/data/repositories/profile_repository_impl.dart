// lib/features/profile/data/repositories/profile_repository_impl.dart
import 'package:fpdart/fpdart.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../../core/errors/failures.dart';
import '../../domain/entities/user_profile_entity.dart';
import '../../domain/repositories/profile_repository.dart';
import '../datasources/profile_remote_datasource.dart';

class ProfileRepositoryImpl implements ProfileRepository {
  final ProfileRemoteDatasource remoteDatasource;

  const ProfileRepositoryImpl(this.remoteDatasource);

  @override
  Future<Either<Failure, UserProfileEntity>> getProfile(String userId) async {
    try {
      final profile = await remoteDatasource.getProfile(userId);
      return Right(profile);
    } on NotFoundException catch (e) {
      return Left(NotFoundFailure(e.message));
    } on ServerException catch (e) {
      return Left(ServerFailure(e.message));
    } catch (_) {
      return const Left(UnknownFailure());
    }
  }

  @override
  Future<Either<Failure, UserProfileEntity>> getProfileByPublicId(String publicId) async {
    try {
      final profile = await remoteDatasource.getProfileByPublicId(publicId);
      return Right(profile);
    } on NotFoundException catch (e) {
      return Left(NotFoundFailure(e.message));
    } on ServerException catch (e) {
      return Left(ServerFailure(e.message));
    } catch (_) {
      return const Left(UnknownFailure());
    }
  }

  @override
  Future<Either<Failure, UserProfileEntity>> updateProfile({
    required String userId,
    String? fullName,
    String? publicId,
    String? phone,
    String? country,
    String? city,
  }) async {
    try {
      final profile = await remoteDatasource.updateProfile(
        userId: userId,
        fullName: fullName,
        publicId: publicId,
        phone: phone,
        country: country,
        city: city,
      );
      return Right(profile);
    } on ServerException catch (e) {
      return Left(ServerFailure(e.message));
    } catch (_) {
      return const Left(UnknownFailure());
    }
  }

  @override
  Future<Either<Failure, bool>> isPublicIdAvailable(String publicId, {required String currentUserId}) async {
    try {
      final available = await remoteDatasource.isPublicIdAvailable(publicId, currentUserId: currentUserId);
      return Right(available);
    } on ServerException catch (e) {
      return Left(ServerFailure(e.message));
    } catch (_) {
      return const Left(UnknownFailure());
    }
  }

  @override
  Future<Either<Failure, String>> uploadAvatar({required String userId, required String filePath}) async {
    try {
      final url = await remoteDatasource.uploadAvatar(userId: userId, filePath: filePath);
      return Right(url);
    } on ServerException catch (e) {
      return Left(ServerFailure(e.message));
    } catch (_) {
      return const Left(UnknownFailure());
    }
  }
}