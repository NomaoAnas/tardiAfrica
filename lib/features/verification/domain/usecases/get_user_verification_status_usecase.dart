import 'package:fpdart/fpdart.dart';
import '../../../../core/errors/failures.dart';
import '../entities/verification_request_entity.dart';
import '../repositories/verification_repository.dart';

class GetUserVerificationStatusUsecase {
  final VerificationRepository repository;
  const GetUserVerificationStatusUsecase(this.repository);

  Future<Either<Failure, VerificationRequestEntity?>> call(String userId) {
    return repository.getMyLatestRequest(userId);
  }
}