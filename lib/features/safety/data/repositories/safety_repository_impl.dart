// lib/features/safety/data/repositories/safety_repository_impl.dart
import 'package:fpdart/fpdart.dart';

import '../../../../core/constants/app_enums.dart';
import '../../../../core/entities/user_summary.dart';
import '../../../../core/errors/failures.dart';
import '../../domain/entities/relationship.dart';
import '../../domain/repositories/safety_repository.dart';
import '../datasources/safety_remote_datasource.dart';

class SafetyRepositoryImpl implements SafetyRepository {
  final SafetyRemoteDatasource remoteDatasource;

  const SafetyRepositoryImpl(this.remoteDatasource);

  Future<Either<Failure, T>> _guard<T>(Future<T> Function() run) async {
    try {
      return Right(await run());
    } catch (error) {
      return Left(Failure.from(error));
    }
  }

  @override
  Future<Either<Failure, void>> report({
    required ReportTargetType targetType,
    required String targetId,
    required ReportReason reason,
    String? details,
  }) {
    return _guard(() => remoteDatasource.report(
          targetType: targetType,
          targetId: targetId,
          reason: reason,
          details: details,
        ));
  }

  @override
  Future<Either<Failure, void>> setBlocked(String userId, {required bool blocked}) {
    return _guard(() => blocked
        ? remoteDatasource.blockUser(userId)
        : remoteDatasource.unblockUser(userId));
  }

  @override
  Future<Either<Failure, List<UserSummary>>> getBlockedUsers() {
    return _guard(remoteDatasource.getBlockedUsers);
  }

  @override
  Future<Either<Failure, Relationship>> getRelationship(String userId) {
    return _guard(() => remoteDatasource.getRelationship(userId));
  }
}
