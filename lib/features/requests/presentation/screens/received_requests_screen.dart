// lib/features/requests/presentation/screens/received_requests_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_enums.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/widgets/app_skeleton.dart';
import '../../../../core/widgets/state_views.dart';
import '../providers/request_providers.dart';
import '../widgets/request_card.dart';

/// Boîte de réception du voyageur : les colis reçus sur l'ensemble de ses
/// voyages, sans avoir à ouvrir chaque trajet un par un.
class ReceivedRequestsScreen extends ConsumerStatefulWidget {
  const ReceivedRequestsScreen({super.key, this.initialFilter});

  final RequestStatus? initialFilter;

  @override
  ConsumerState<ReceivedRequestsScreen> createState() => _ReceivedRequestsScreenState();
}

class _ReceivedRequestsScreenState extends ConsumerState<ReceivedRequestsScreen> {
  late RequestStatus? _filter = widget.initialFilter;

  static const _filters = [
    RequestStatus.pending,
    RequestStatus.accepted,
    RequestStatus.inTransit,
    RequestStatus.completed,
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() =>
      ref.read(receivedRequestsNotifierProvider.notifier).load(status: _filter);

  void _select(RequestStatus? status) {
    setState(() => _filter = status);
    _load();
  }

  bool _onScroll(ScrollNotification notification) {
    if (notification.metrics.extentAfter < 400) {
      ref.read(receivedRequestsNotifierProvider.notifier).loadMore();
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(receivedRequestsNotifierProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Colis reçus')),
      body: Column(
        children: [
          Container(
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
                    label: const Text('Tous'),
                    selected: _filter == null,
                    onSelected: (_) => _select(null),
                  ),
                  for (final status in _filters) ...[
                    const SizedBox(width: AppSpacing.sm),
                    FilterChip(
                      label: Text(requestStatusFilterLabel(status)),
                      selected: _filter == status,
                      onSelected: (_) => _select(status),
                    ),
                  ],
                ],
              ),
            ),
          ),
          Expanded(
            child: Builder(
              builder: (context) {
                if (state.isLoading && !state.hasLoaded) return const ListRowSkeleton();

                if (state.errorMessage != null && state.requests.isEmpty) {
                  return ErrorStateView(message: state.errorMessage!, onRetry: _load);
                }

                if (state.requests.isEmpty) {
                  return EmptyStateView(
                    icon: Icons.inbox_outlined,
                    title: _filter == null ? 'Aucun colis reçu' : 'Rien dans ce filtre',
                    message: _filter == null
                        ? 'Publiez un voyage : les demandes des expéditeurs '
                            'arriveront ici.'
                        : 'Aucun colis n\'a ce statut pour le moment.',
                    actionLabel: _filter == null ? 'Publier un voyage' : null,
                    onAction: _filter == null ? () => context.push('/create-trip') : null,
                  );
                }

                return RefreshIndicator(
                  onRefresh: _load,
                  child: NotificationListener<ScrollNotification>(
                    onNotification: _onScroll,
                    child: ListView.separated(
                      padding: AppSpacing.list,
                      itemCount: state.requests.length + (state.isLoadingMore ? 1 : 0),
                      separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.md),
                      itemBuilder: (context, index) {
                        if (index >= state.requests.length) {
                          return const Padding(
                            padding: EdgeInsets.all(AppSpacing.lg),
                            child: Center(child: CircularProgressIndicator.adaptive()),
                          );
                        }
                        final request = state.requests[index];
                        return RequestCard(
                          request: request,
                          counterpartId: request.senderId,
                          onTap: () => context.push('/request/${request.id}'),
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
}
