// lib/features/safety/domain/repositories/safety_repository.dart
import 'package:fpdart/fpdart.dart';
import '../../../../core/constants/app_enums.dart';
import '../../../../core/entities/user_summary.dart';
import '../../../../core/errors/failures.dart';
import '../entities/relationship.dart';

abstract class SafetyRepository {
  Future<Either<Failure, void>> report({
    required ReportTargetType targetType,
    required String targetId,
    required ReportReason reason,
    String? details,
  });

  Future<Either<Failure, void>> setBlocked(String userId, {required bool blocked});

  Future<Either<Failure, List<UserSummary>>> getBlockedUsers();

  Future<Either<Failure, Relationship>> getRelationship(String userId);
}
