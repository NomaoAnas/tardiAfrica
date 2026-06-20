// lib/features/profile/domain/usecases/upload_avatar_usecase.dart
import 'package:fpdart/fpdart.dart';
import '../../../../core/errors/failures.dart';
import '../repositories/profile_repository.dart';

class UploadAvatarUsecase {
  final ProfileRepository repository;
  const UploadAvatarUsecase(this.repository);

  Future<Either<Failure, String>> call({required String userId, required String filePath}) {
    return repository.uploadAvatar(userId: userId, filePath: filePath);
  }
}