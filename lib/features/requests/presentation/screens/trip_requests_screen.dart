// lib/features/requests/presentation/screens/trip_requests_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_enums.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_feedback.dart';
import '../../../../core/widgets/app_skeleton.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../trips/presentation/providers/trip_providers.dart';
import '../../domain/entities/package_request_entity.dart';
import '../providers/request_providers.dart';
import '../widgets/request_card.dart';

class TripRequestsScreen extends ConsumerStatefulWidget {
  const TripRequestsScreen({super.key, required this.tripId});

  final String tripId;

  @override
  ConsumerState<TripRequestsScreen> createState() => _TripRequestsScreenState();
}

class _TripRequestsScreenState extends ConsumerState<TripRequestsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() =>
      ref.read(tripRequestsNotifierProvider.notifier).loadTripRequests(widget.tripId);

  Future<void> _respond(PackageRequestEntity request, RequestStatus status) async {
    if (status == RequestStatus.rejected) {
      final confirmed = await AppFeedback.confirm(
        context,
        isDestructive: true,
        title: 'Refuser cette demande ?',
        message: 'L\'expéditeur sera informé. Vous pourrez toujours '
            'lui écrire pour expliquer.',
        confirmLabel: 'Refuser',
      );
      if (!confirmed || !mounted) return;
    }

    final success =
        await ref.read(tripRequestsNotifierProvider.notifier).respond(request.id, status);
    if (!mounted) return;

    if (!success) {
      AppFeedback.error(
        context,
        ref.read(tripRequestsNotifierProvider).errorMessage ?? 'Action impossible',
      );
      return;
    }

    // Accepter réserve du poids sur le voyage : le détail doit se recharger.
    ref.invalidate(tripDetailProvider(widget.tripId));
    final updated = ref
        .read(tripRequestsNotifierProvider)
        .requests
        .where((r) => r.id == request.id)
        .firstOrNull;
    if (updated != null) ref.read(requestActionsProvider).propagate(updated);

    AppFeedback.success(
      context,
      status == RequestStatus.accepted ? 'Demande acceptée.' : 'Demande refusée.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(tripRequestsNotifierProvider);
    final tripAsync = ref.watch(tripDetailProvider(widget.tripId));

    final pending = state.requests.where((r) => r.status == RequestStatus.pending).toList();
    final handled = state.requests.where((r) => r.status != RequestStatus.pending).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Demandes reçues'),
        bottom: tripAsync.maybeWhen(
          data: (trip) => PreferredSize(
            preferredSize: const Size.fromHeight(28),
            child: Padding(
              padding: const EdgeInsets.only(
                left: AppSpacing.lg,
                bottom: AppSpacing.md,
              ),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  '${trip.departureCity} → ${trip.arrivalCity}',
                  style: context.texts.bodySmall,
                ),
              ),
            ),
          ),
          orElse: () => null,
        ),
      ),
      body: Builder(
        builder: (context) {
          if (state.isLoading && state.requests.isEmpty) {
            return const ListRowSkeleton();
          }

          if (state.errorMessage != null && state.requests.isEmpty) {
            return ErrorStateView(message: state.errorMessage!, onRetry: _load);
          }

          if (state.requests.isEmpty) {
            return const EmptyStateView(
              icon: Icons.inbox_outlined,
              title: 'Pas encore de demande',
              message: 'Dès qu\'un expéditeur souhaitera vous confier un colis, '
                  'sa demande apparaîtra ici.',
            );
          }

          return RefreshIndicator(
            onRefresh: _load,
            child: ListView(
              padding: AppSpacing.list,
              children: [
                if (pending.isNotEmpty) ...[
                  AppNoticeCard(
                    tone: AppNoticeTone.warning,
                    icon: Icons.notifications_active_rounded,
                    title: '${pending.length} demande${pending.length > 1 ? 's' : ''} '
                        'en attente de réponse',
                    message: 'Accepter une demande réserve le poids correspondant '
                        'sur votre voyage.',
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  for (final request in pending) ...[
                    RequestCard(
                      request: request,
                      counterpartId: request.senderId,
                      onTap: () => context.push('/request/${request.id}'),
                      actions: _pendingActions(request),
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],
                ],
                if (handled.isNotEmpty) ...[
                  SectionHeader(
                    title: 'Traitées',
                    subtitle: '${handled.length} demande${handled.length > 1 ? 's' : ''}',
                    padding: EdgeInsets.only(
                      top: pending.isEmpty ? 0 : AppSpacing.md,
                      bottom: AppSpacing.md,
                    ),
                  ),
                  for (final request in handled) ...[
                    RequestCard(
                      request: request,
                      counterpartId: request.senderId,
                      onTap: () => context.push('/request/${request.id}'),
                      actions: request.status == RequestStatus.accepted ||
                              request.status == RequestStatus.inTransit
                          ? _acceptedActions(request)
                          : null,
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _pendingActions(PackageRequestEntity request) {
    return Row(
      children: [
        Expanded(
          child: AppButton.danger(
            label: 'Refuser',
            size: AppButtonSize.small,
            onPressed: () => _respond(request, RequestStatus.rejected),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: AppButton(
            label: 'Accepter',
            size: AppButtonSize.small,
            onPressed: () => _respond(request, RequestStatus.accepted),
          ),
        ),
      ],
    );
  }

  Widget _acceptedActions(PackageRequestEntity request) {
    return Row(
      children: [
        Expanded(
          child: AppButton.outline(
            label: 'Contacter',
            icon: Icons.forum_outlined,
            size: AppButtonSize.small,
            onPressed: () => context.push(
              '/start-conversation/${request.senderId}',
              extra: {'tripId': request.tripId},
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          // La livraison se confirme avec le code du destinataire, depuis le
          // suivi détaillé.
          child: AppButton.secondary(
            label: 'Suivi et remise',
            size: AppButtonSize.small,
            onPressed: () => context.push('/request/${request.id}'),
          ),
        ),
      ],
    );
  }
}
