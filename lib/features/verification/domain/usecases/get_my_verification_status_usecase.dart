// lib/features/verification/domain/usecases/get_my_verification_status_usecase.dart
import 'package:fpdart/fpdart.dart';
import '../../../../core/errors/failures.dart';
import '../entities/verification_request_entity.dart';
import '../repositories/verification_repository.dart';

class GetMyVerificationStatusUsecase {
  final VerificationRepository repository;
  const GetMyVerificationStatusUsecase(this.repository);

  Future<Either<Failure, VerificationRequestEntity?>> call(String userId) {
    return repository.getMyLatestRequest(userId);
  }
}