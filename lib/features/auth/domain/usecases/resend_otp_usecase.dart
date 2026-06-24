// lib/features/auth/domain/usecases/resend_otp_usecase.dart
import 'package:fpdart/fpdart.dart';
import '../../../../core/errors/failures.dart';
import '../repositories/auth_repository.dart';

class ResendOtpUsecase {
  final AuthRepository repository;
  const ResendOtpUsecase(this.repository);

  Future<Either<Failure, String>> call({required String email}) {
    return repository.resendOtp(email: email);
  }
}
