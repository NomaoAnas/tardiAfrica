// lib/features/auth/domain/usecases/verify_otp_usecase.dart
import 'package:fpdart/fpdart.dart';
import '../../../../core/errors/failures.dart';
import '../entities/user_entity.dart';
import '../repositories/auth_repository.dart';

class VerifyOtpUsecase {
  final AuthRepository repository;
  const VerifyOtpUsecase(this.repository);

  Future<Either<Failure, UserEntity>> call({
    required String userId,
    required String secret,
  }) {
    return repository.verifyOtp(userId: userId, secret: secret);
  }
}