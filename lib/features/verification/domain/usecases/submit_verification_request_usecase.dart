// lib/features/verification/domain/usecases/submit_verification_request_usecase.dart
import 'package:fpdart/fpdart.dart';
import '../../../../core/constants/app_enums.dart';
import '../../../../core/errors/failures.dart';
import '../entities/verification_request_entity.dart';
import '../repositories/verification_repository.dart';

class SubmitVerificationRequestUsecase {
  final VerificationRepository repository;
  const SubmitVerificationRequestUsecase(this.repository);

  Future<Either<Failure, VerificationRequestEntity>> call({
    required String userId,
    required List<String> documentFilePaths,
    required VerificationDocumentType documentType,
  }) {
    return repository.submitRequest(
      userId: userId,
      documentFilePaths: documentFilePaths,
      documentType: documentType,
    );
  }
}