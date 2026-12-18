// lib/features/moderation/presentation/providers/moderation_providers.dart
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_enums.dart';
import '../../../../core/network/network_providers.dart';
import '../../data/datasources/moderation_remote_datasource.dart';
import '../../data/repositories/moderation_repository_impl.dart';
import '../../domain/entities/moderation_items.dart';
import '../../domain/repositories/moderation_repository.dart';
import '../../domain/usecases/moderation_usecases.dart';

final moderationRepositoryProvider = Provider<ModerationRepository>((ref) {
  return ModerationRepositoryImpl(ModerationRemoteDatasourceImpl(ref.watch(apiClientProvider)));
});

final getPendingVerificationsUsecaseProvider =
    Provider((ref) => GetPendingVerificationsUsecase(ref.watch(moderationRepositoryProvider)));
final reviewVerificationUsecaseProvider =
    Provider((ref) => ReviewVerificationUsecase(ref.watch(moderationRepositoryProvider)));
final getVerificationDocumentUsecaseProvider =
    Provider((ref) => GetVerificationDocumentUsecase(ref.watch(moderationRepositoryProvider)));
final getReportsUsecaseProvider =
    Provider((ref) => GetReportsUsecase(ref.watch(moderationRepositoryProvider)));
final resolveReportUsecaseProvider =
    Provider((ref) => ResolveReportUsecase(ref.watch(moderationRepositoryProvider)));

final pendingVerificationsProvider =
    FutureProvider.autoDispose<List<PendingVerification>>((ref) async {
  final result = await ref.watch(getPendingVerificationsUsecaseProvider)();
  return result.fold((failure) => throw Exception(failure.message), (items) => items);
});

final reportsProvider =
    FutureProvider.autoDispose.family<List<ModerationReport>, ReportStatus>((ref, status) async {
  final result = await ref.watch(getReportsUsecaseProvider)(status);
  return result.fold((failure) => throw Exception(failure.message), (items) => items);
});

/// Pièce d'identité téléchargée à la demande. `autoDispose` : elle ne reste
/// en mémoire que le temps de l'affichage.
final verificationDocumentProvider = FutureProvider.autoDispose
    .family<Uint8List, ({String requestId, int index})>((ref, key) async {
  final result = await ref.watch(getVerificationDocumentUsecaseProvider)(key.requestId, key.index);
  return result.fold((failure) => throw Exception(failure.message), (bytes) => bytes);
});
