// lib/features/safety/presentation/providers/safety_providers.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_enums.dart';
import '../../../../core/entities/user_summary.dart';
import '../../../../core/network/network_providers.dart';
import '../../data/datasources/safety_remote_datasource.dart';
import '../../data/repositories/safety_repository_impl.dart';
import '../../domain/entities/relationship.dart';
import '../../domain/repositories/safety_repository.dart';
import '../../domain/usecases/safety_usecases.dart';

// --- Infrastructure ---
final safetyRepositoryProvider = Provider<SafetyRepository>((ref) {
  return SafetyRepositoryImpl(SafetyRemoteDatasourceImpl(ref.watch(apiClientProvider)));
});

// --- Usecases ---
final reportContentUsecaseProvider =
    Provider((ref) => ReportContentUsecase(ref.watch(safetyRepositoryProvider)));
final setUserBlockedUsecaseProvider =
    Provider((ref) => SetUserBlockedUsecase(ref.watch(safetyRepositoryProvider)));
final getBlockedUsersUsecaseProvider =
    Provider((ref) => GetBlockedUsersUsecase(ref.watch(safetyRepositoryProvider)));
final getRelationshipUsecaseProvider =
    Provider((ref) => GetRelationshipUsecase(ref.watch(safetyRepositoryProvider)));

// --- Lectures ---
final blockedUsersProvider = FutureProvider.autoDispose<List<UserSummary>>((ref) async {
  final result = await ref.watch(getBlockedUsersUsecaseProvider)();
  return result.fold((failure) => throw Exception(failure.message), (users) => users);
});

final relationshipProvider =
    FutureProvider.autoDispose.family<Relationship, String>((ref, userId) async {
  final result = await ref.watch(getRelationshipUsecaseProvider)(userId);
  // Un échec de lecture ne doit pas masquer le profil : on suppose l'absence
  // de blocage, le serveur refusera de toute façon un échange interdit.
  return result.getOrElse((_) => const Relationship());
});

/// Actions de sécurité. Renvoient `null` en cas de succès, sinon le message
/// d'erreur à afficher.
class SafetyActions {
  SafetyActions(this._ref);

  final Ref _ref;

  Future<String?> report({
    required ReportTargetType targetType,
    required String targetId,
    required ReportReason reason,
    String? details,
  }) async {
    final result = await _ref.read(reportContentUsecaseProvider)(
      targetType: targetType,
      targetId: targetId,
      reason: reason,
      details: details,
    );
    return result.fold((failure) => failure.message, (_) => null);
  }

  Future<String?> setBlocked(String userId, {required bool blocked}) async {
    final result = await _ref.read(setUserBlockedUsecaseProvider)(userId, blocked: blocked);
    return result.fold((failure) => failure.message, (_) {
      _ref.invalidate(relationshipProvider(userId));
      _ref.invalidate(blockedUsersProvider);
      return null;
    });
  }
}

final safetyActionsProvider = Provider<SafetyActions>((ref) => SafetyActions(ref));
