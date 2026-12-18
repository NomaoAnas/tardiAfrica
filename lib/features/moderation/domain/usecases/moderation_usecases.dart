// lib/features/moderation/domain/usecases/moderation_usecases.dart
import 'dart:typed_data';

import 'package:fpdart/fpdart.dart';
import '../../../../core/constants/app_enums.dart';
import '../../../../core/errors/failures.dart';
import '../entities/moderation_items.dart';
import '../repositories/moderation_repository.dart';

class GetPendingVerificationsUsecase {
  final ModerationRepository repository;
  const GetPendingVerificationsUsecase(this.repository);

  Future<Either<Failure, List<PendingVerification>>> call() => repository.getPendingVerifications();
}

class ReviewVerificationUsecase {
  final ModerationRepository repository;
  const ReviewVerificationUsecase(this.repository);

  Future<Either<Failure, void>> call(String id, {required bool approve, String? note}) {
    return repository.reviewVerification(id, approve: approve, note: note);
  }
}

class GetVerificationDocumentUsecase {
  final ModerationRepository repository;
  const GetVerificationDocumentUsecase(this.repository);

  Future<Either<Failure, Uint8List>> call(String id, int index) {
    return repository.getVerificationDocument(id, index);
  }
}

class GetReportsUsecase {
  final ModerationRepository repository;
  const GetReportsUsecase(this.repository);

  Future<Either<Failure, List<ModerationReport>>> call(ReportStatus status) {
    return repository.getReports(status);
  }
}

class ResolveReportUsecase {
  final ModerationRepository repository;
  const ResolveReportUsecase(this.repository);

  Future<Either<Failure, void>> call(String id, {required ReportStatus status, String? note}) {
    return repository.resolveReport(id, status: status, note: note);
  }
}
