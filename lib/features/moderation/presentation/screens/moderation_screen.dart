// lib/features/moderation/presentation/screens/moderation_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_enums.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_avatar.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_feedback.dart';
import '../../../../core/widgets/app_skeleton.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/state_views.dart';
import '../../domain/entities/moderation_items.dart';
import '../providers/moderation_providers.dart';

/// Espace de modération : vérifications d'identité et signalements.
class ModerationScreen extends StatelessWidget {
  const ModerationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Modération'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Identités'),
              Tab(text: 'Signalements'),
            ],
          ),
        ),
        body: const TabBarView(children: [_VerificationsTab(), _ReportsTab()]),
      ),
    );
  }
}

/// Demande une note facultative. Retourne `null` si l'utilisateur annule.
Future<String?> _askNote(BuildContext context, {required String title, required String label}) {
  final controller = TextEditingController();
  return showDialog<String>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(title),
      content: AppTextField(label: label, controller: controller, maxLines: 3, maxLength: 500),
      actions: [
        TextButton(onPressed: () => Navigator.of(dialogContext).pop(), child: const Text('Annuler')),
        FilledButton(
          onPressed: () => Navigator.of(dialogContext).pop(controller.text.trim()),
          child: const Text('Valider'),
        ),
      ],
    ),
  ).whenComplete(controller.dispose);
}

class _VerificationsTab extends ConsumerWidget {
  const _VerificationsTab();

  Future<void> _review(
    BuildContext context,
    WidgetRef ref,
    PendingVerification item, {
    required bool approve,
  }) async {
    String? note;
    if (!approve) {
      note = await _askNote(context, title: 'Motif du refus', label: 'Message au membre');
      if (note == null) return;
    }
    final result = await ref.read(reviewVerificationUsecaseProvider)(
      item.id,
      approve: approve,
      note: note == null || note.isEmpty ? null : note,
    );
    if (!context.mounted) return;
    result.fold(
      (failure) => AppFeedback.error(context, failure.message),
      (_) {
        ref.invalidate(pendingVerificationsProvider);
        AppFeedback.success(context, approve ? 'Identité validée.' : 'Demande refusée.');
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ref.watch(pendingVerificationsProvider).when(
          loading: () => const ListRowSkeleton(),
          error: (error, _) => ErrorStateView(
            message: 'File d\'attente indisponible.',
            onRetry: () => ref.invalidate(pendingVerificationsProvider),
          ),
          data: (items) {
            if (items.isEmpty) {
              return const EmptyStateView(
                icon: Icons.verified_user_outlined,
                title: 'Aucune vérification en attente',
                message: 'Les nouvelles demandes apparaîtront ici, les plus anciennes en premier.',
              );
            }
            return RefreshIndicator(
              onRefresh: () => ref.refresh(pendingVerificationsProvider.future),
              child: ListView.separated(
                padding: AppSpacing.list,
                itemCount: items.length,
                separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.md),
                itemBuilder: (context, index) {
                  final item = items[index];
                  final name = item.user?.fullName ?? 'Membre';
                  return AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            AppAvatar(name: name, imageUrl: item.user?.avatarUrl, size: 40),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(name, style: context.texts.titleSmall),
                                  Text(
                                    '${item.documentType.label} · ${Formatters.dateTime(item.submittedAt)}',
                                    style: context.texts.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Wrap(
                          spacing: AppSpacing.sm,
                          children: [
                            for (var i = 0; i < item.documentCount; i++)
                              ActionChip(
                                avatar: const Icon(Icons.description_outlined, size: 18),
                                label: Text('Document ${i + 1}'),
                                onPressed: () => showDialog<void>(
                                  context: context,
                                  builder: (_) => _DocumentViewer(requestId: item.id, index: i),
                                ),
                              ),
                            ActionChip(
                              avatar: const Icon(Icons.person_outline_rounded, size: 18),
                              label: const Text('Profil'),
                              onPressed: () => context.push('/public-profile/${item.userId}'),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Row(
                          children: [
                            Expanded(
                              child: AppButton.danger(
                                label: 'Refuser',
                                size: AppButtonSize.small,
                                onPressed: () => _review(context, ref, item, approve: false),
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: AppButton(
                                label: 'Valider',
                                size: AppButtonSize.small,
                                onPressed: () => _review(context, ref, item, approve: true),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              ),
            );
          },
        );
  }
}

/// Affiche une pièce d'identité récupérée via l'API (jamais par URL publique).
class _DocumentViewer extends ConsumerWidget {
  const _DocumentViewer({required this.requestId, required this.index});

  final String requestId;
  final int index;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final documentAsync =
        ref.watch(verificationDocumentProvider((requestId: requestId, index: index)));

    return Dialog(
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 200, maxHeight: 600),
        child: documentAsync.when(
          loading: () => const LoadingView(message: 'Chargement du document…'),
          error: (_, __) => const ErrorStateView(
            compact: true,
            message: 'Document indisponible.',
          ),
          data: (bytes) => InteractiveViewer(
            child: Image.memory(
              bytes,
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) => const EmptyStateView(
                compact: true,
                icon: Icons.picture_as_pdf_outlined,
                title: 'Aperçu impossible',
                message: 'Ce document n\'est pas une image (PDF).',
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ReportsTab extends ConsumerWidget {
  const _ReportsTab();

  Future<void> _resolve(
    BuildContext context,
    WidgetRef ref,
    ModerationReport report,
    ReportStatus status,
  ) async {
    final note = await _askNote(context, title: 'Clôturer le signalement', label: 'Note interne');
    if (note == null) return;
    final result = await ref.read(resolveReportUsecaseProvider)(
      report.id,
      status: status,
      note: note.isEmpty ? null : note,
    );
    if (!context.mounted) return;
    result.fold(
      (failure) => AppFeedback.error(context, failure.message),
      (_) {
        ref.invalidate(reportsProvider(ReportStatus.pending));
        AppFeedback.success(context, 'Signalement traité.');
      },
    );
  }

  String? _targetRoute(ModerationReport report) => switch (report.targetType) {
        ReportTargetType.user => '/public-profile/${report.targetId}',
        ReportTargetType.trip => '/trip/${report.targetId}',
        _ => null,
      };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ref.watch(reportsProvider(ReportStatus.pending)).when(
          loading: () => const ListRowSkeleton(),
          error: (error, _) => ErrorStateView(
            message: 'Signalements indisponibles.',
            onRetry: () => ref.invalidate(reportsProvider(ReportStatus.pending)),
          ),
          data: (reports) {
            if (reports.isEmpty) {
              return const EmptyStateView(
                icon: Icons.flag_outlined,
                title: 'Aucun signalement ouvert',
                message: 'La communauté se porte bien.',
              );
            }
            return RefreshIndicator(
              onRefresh: () => ref.refresh(reportsProvider(ReportStatus.pending).future),
              child: ListView.separated(
                padding: AppSpacing.list,
                itemCount: reports.length,
                separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.md),
                itemBuilder: (context, index) {
                  final report = reports[index];
                  final route = _targetRoute(report);
                  return AppCard(
                    onTap: route == null ? null : () => context.push(route),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.flag_rounded, size: 18, color: context.tokens.danger),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: Text(report.reason.label, style: context.texts.titleSmall),
                            ),
                            Text(
                              Formatters.relative(report.createdAt),
                              style: context.texts.labelSmall,
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          'Cible : ${report.targetType.name} · par '
                          '${report.reporter?.fullName ?? 'un membre'}',
                          style: context.texts.bodySmall,
                        ),
                        if (report.details?.isNotEmpty ?? false) ...[
                          const SizedBox(height: AppSpacing.sm),
                          Text(report.details!, style: context.texts.bodyMedium),
                        ],
                        const SizedBox(height: AppSpacing.md),
                        Row(
                          children: [
                            Expanded(
                              child: AppButton.outline(
                                label: 'Sans suite',
                                size: AppButtonSize.small,
                                onPressed: () =>
                                    _resolve(context, ref, report, ReportStatus.closed),
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: AppButton(
                                label: 'Traité',
                                size: AppButtonSize.small,
                                onPressed: () =>
                                    _resolve(context, ref, report, ReportStatus.reviewed),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              ),
            );
          },
        );
  }
}
