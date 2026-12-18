// lib/features/safety/domain/usecases/safety_usecases.dart
import 'package:fpdart/fpdart.dart';
import '../../../../core/constants/app_enums.dart';
import '../../../../core/entities/user_summary.dart';
import '../../../../core/errors/failures.dart';
import '../entities/relationship.dart';
import '../repositories/safety_repository.dart';

class ReportContentUsecase {
  final SafetyRepository repository;
  const ReportContentUsecase(this.repository);

  Future<Either<Failure, void>> call({
    required ReportTargetType targetType,
    required String targetId,
    required ReportReason reason,
    String? details,
  }) {
    return repository.report(
      targetType: targetType,
      targetId: targetId,
      reason: reason,
      details: details,
    );
  }
}

class SetUserBlockedUsecase {
  final SafetyRepository repository;
  const SetUserBlockedUsecase(this.repository);

  Future<Either<Failure, void>> call(String userId, {required bool blocked}) {
    return repository.setBlocked(userId, blocked: blocked);
  }
}

class GetBlockedUsersUsecase {
  final SafetyRepository repository;
  const GetBlockedUsersUsecase(this.repository);

  Future<Either<Failure, List<UserSummary>>> call() => repository.getBlockedUsers();
}

class GetRelationshipUsecase {
  final SafetyRepository repository;
  const GetRelationshipUsecase(this.repository);

  Future<Either<Failure, Relationship>> call(String userId) => repository.getRelationship(userId);
}
