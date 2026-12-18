// lib/features/requests/presentation/screens/my_requests_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_enums.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_feedback.dart';
import '../../../../core/widgets/app_skeleton.dart';
import '../../../../core/widgets/state_views.dart';
import '../../domain/entities/package_request_entity.dart';
import '../providers/request_providers.dart';
import '../widgets/request_card.dart';

class MyRequestsScreen extends ConsumerStatefulWidget {
  const MyRequestsScreen({super.key});

  @override
  ConsumerState<MyRequestsScreen> createState() => _MyRequestsScreenState();
}

class _MyRequestsScreenState extends ConsumerState<MyRequestsScreen> {
  /// `null` = toutes les demandes.
  RequestStatus? _filter;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() => ref.read(myRequestsNotifierProvider.notifier).loadMyRequests();

  /// Charge la page suivante à l'approche du bas de la liste.
  bool _onScroll(ScrollNotification notification) {
    if (notification.metrics.extentAfter < 400) {
      ref.read(myRequestsNotifierProvider.notifier).loadMore();
    }
    return false;
  }

  Future<void> _cancel(PackageRequestEntity request) async {
    final confirmed = await AppFeedback.confirm(
      context,
      isDestructive: true,
      title: 'Annuler la demande ?',
      message: 'Le voyageur sera prévenu et le poids éventuellement réservé '
          'sera libéré. Vous pourrez envoyer une nouvelle demande plus tard.',
      confirmLabel: 'Annuler la demande',
      cancelLabel: 'Garder',
    );

    if (!confirmed || !mounted) return;

    final success = await ref.read(myRequestsNotifierProvider.notifier).cancelRequest(request.id);
    if (!mounted) return;

    if (success) {
      AppFeedback.success(context, 'Demande annulée.');
    } else {
      AppFeedback.error(
        context,
        ref.read(myRequestsNotifierProvider).errorMessage ?? 'Annulation impossible',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(myRequestsNotifierProvider);

    final visible = _filter == null
        ? state.requests
        : state.requests.where((r) => r.status == _filter).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Mes demandes')),
      body: Column(
        children: [
          if (state.requests.isNotEmpty)
            _StatusFilterBar(
              requests: state.requests,
              selected: _filter,
              onSelect: (status) => setState(() => _filter = status),
            ),
          Expanded(
            child: Builder(
              builder: (context) {
                if (state.isLoading && state.requests.isEmpty) {
                  return const ListRowSkeleton();
                }

                if (state.errorMessage != null && state.requests.isEmpty) {
                  return ErrorStateView(message: state.errorMessage!, onRetry: _load);
                }

                if (state.requests.isEmpty) {
                  return EmptyStateView(
                    icon: Icons.inventory_2_outlined,
                    title: 'Aucune demande envoyée',
                    message: 'Trouvez un voyageur sur votre trajet et '
                        'confiez-lui votre colis.',
                    actionLabel: 'Chercher un voyage',
                    onAction: () => context.go('/search'),
                  );
                }

                if (visible.isEmpty) {
                  return const EmptyStateView(
                    compact: true,
                    icon: Icons.filter_alt_off_outlined,
                    title: 'Rien dans ce filtre',
                    message: 'Aucune demande n\'a ce statut pour le moment.',
                  );
                }

                return RefreshIndicator(
                  onRefresh: _load,
                  child: NotificationListener<ScrollNotification>(
                    onNotification: _onScroll,
                    child: ListView.separated(
                      padding: AppSpacing.list,
                      itemCount: visible.length + (state.isLoadingMore ? 1 : 0),
                      separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.md),
                      itemBuilder: (context, index) {
                        if (index >= visible.length) {
                          return const Padding(
                            padding: EdgeInsets.all(AppSpacing.lg),
                            child: Center(child: CircularProgressIndicator.adaptive()),
                          );
                        }
                        final request = visible[index];

                        return RequestCard(
                          request: request,
                          counterpartId: request.tripOwnerId,
                          onTap: () => context.push('/request/${request.id}'),
                          actions: _actionsFor(request),
                        );
                      },
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  /// Une demande close n'offre plus d'action : seules celles encore en jeu
  /// affichent des boutons.
  Widget? _actionsFor(PackageRequestEntity request) {
    final canCancel =
        request.status == RequestStatus.pending || request.status == RequestStatus.accepted;

    if (!canCancel) return null;

    return Row(
      children: [
        Expanded(
          child: AppButton.outline(
            label: 'Suivre',
            icon: Icons.track_changes_rounded,
            size: AppButtonSize.small,
            onPressed: () => context.push('/request/${request.id}'),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: AppButton.danger(
            label: 'Annuler',
            size: AppButtonSize.small,
            onPressed: () => _cancel(request),
          ),
        ),
      ],
    );
  }
}

/// Filtres par statut, avec le nombre de demandes concernées.
class _StatusFilterBar extends StatelessWidget {
  const _StatusFilterBar({
    required this.requests,
    required this.selected,
    required this.onSelect,
  });

  final List<PackageRequestEntity> requests;
  final RequestStatus? selected;
  final ValueChanged<RequestStatus?> onSelect;

  @override
  Widget build(BuildContext context) {
    int countOf(RequestStatus status) => requests.where((r) => r.status == status).length;

    // On ne propose que les statuts réellement présents : un filtre toujours
    // vide n'apporte rien.
    final available = RequestStatus.values.where((s) => countOf(s) > 0).toList();

    return Container(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: context.tokens.border)),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        child: Row(
          children: [
            FilterChip(
              label: Text('Toutes (${requests.length})'),
              selected: selected == null,
              onSelected: (_) => onSelect(null),
            ),
            for (final status in available) ...[
              const SizedBox(width: AppSpacing.sm),
              FilterChip(
                label: Text('${requestStatusFilterLabel(status)} (${countOf(status)})'),
                selected: selected == status,
                onSelected: (_) => onSelect(status),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
