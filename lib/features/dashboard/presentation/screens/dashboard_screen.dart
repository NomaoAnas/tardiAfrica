// lib/features/dashboard/presentation/screens/dashboard_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_enums.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../requests/presentation/widgets/request_card.dart';
import '../../../trips/presentation/widgets/trip_card.dart';
import '../../domain/entities/dashboard_data.dart';
import '../providers/dashboard_providers.dart';

/// Vue d'ensemble : ce qui attend une action, l'activité d'expéditeur et de
/// voyageur, et les prochains départs.
class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dashboardAsync = ref.watch(dashboardProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Tableau de bord')),
      body: dashboardAsync.when(
        skipLoadingOnRefresh: true,
        loading: () => const LoadingView(),
        error: (_, __) => ErrorStateView(
          message: 'Le tableau de bord n\'a pas pu être chargé.',
          onRetry: () => ref.invalidate(dashboardProvider),
        ),
        data: (data) => RefreshIndicator(
          onRefresh: () => ref.refresh(dashboardProvider.future),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.sm,
              AppSpacing.lg,
              AppSpacing.huge,
            ),
            children: data.isEmpty ? _empty(context) : _content(context, data),
          ),
        ),
      ),
    );
  }

  List<Widget> _empty(BuildContext context) => [
        const SizedBox(height: AppSpacing.xxxl),
        EmptyStateView(
          icon: Icons.insights_rounded,
          title: 'Votre activité apparaîtra ici',
          message: 'Publiez un voyage ou envoyez un colis pour suivre vos '
              'échanges, vos gains et vos livraisons.',
          actionLabel: 'Chercher un voyage',
          onAction: () => context.go('/search'),
        ),
      ];

  List<Widget> _content(BuildContext context, DashboardData data) {
    final traveler = data.traveler;
    final sender = data.sender;

    return [
      Row(
        children: [
          Expanded(
            child: _Metric(
              icon: Icons.notifications_active_outlined,
              value: '${data.unreadNotifications}',
              label: 'Notifications',
              onTap: () => context.push('/notifications'),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: _Metric(
              icon: Icons.forum_outlined,
              value: '${data.unreadMessages}',
              label: 'Messages non lus',
              onTap: () => context.go('/conversations'),
            ),
          ),
        ],
      ),
      if (data.actionRequired.isNotEmpty) ...[
        SectionHeader(
          title: 'À traiter',
          subtitle: 'Colis reçus en attente d\'une action de votre part',
          actionLabel: 'Tout voir',
          onAction: () => context.push('/received-requests'),
        ),
        for (final request in data.actionRequired) ...[
          RequestCard(
            request: request,
            counterpartId: request.senderId,
            onTap: () => context.push('/request/${request.id}'),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
      ],
      SectionHeader(
        title: 'En tant que voyageur',
        actionLabel: traveler.total > 0 ? 'Colis reçus' : null,
        onAction: traveler.total > 0 ? () => context.push('/received-requests') : null,
      ),
      _StatusGrid(side: traveler),
      const SizedBox(height: AppSpacing.md),
      Row(
        children: [
          Expanded(
            child: _Metric(
              icon: Icons.scale_rounded,
              value: Formatters.kg(data.kgTransported),
              label: 'Transportés',
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: _Metric(
              icon: Icons.account_balance_wallet_outlined,
              value: _moneyLabel(traveler.money),
              label: 'Gains déclarés',
            ),
          ),
        ],
      ),
      SectionHeader(
        title: 'En tant qu\'expéditeur',
        actionLabel: sender.total > 0 ? 'Mes demandes' : null,
        onAction: sender.total > 0 ? () => context.push('/my-requests') : null,
      ),
      _StatusGrid(side: sender),
      const SizedBox(height: AppSpacing.md),
      _Metric(
        icon: Icons.payments_outlined,
        value: _moneyLabel(sender.money),
        label: 'Dépensé pour des colis livrés',
      ),
      if (data.upcomingTrips.isNotEmpty) ...[
        SectionHeader(
          title: 'Mes prochains départs',
          actionLabel: 'Mes voyages',
          onAction: () => context.push('/my-trips'),
        ),
        for (final trip in data.upcomingTrips) ...[
          TripCard(trip: trip, onTap: () => context.push('/trip/${trip.id}')),
          const SizedBox(height: AppSpacing.md),
        ],
      ],
      const SizedBox(height: AppSpacing.md),
      Text(
        'Les montants sont ceux convenus à la demande, pour les colis livrés. '
        'Le paiement se fait directement entre membres.',
        textAlign: TextAlign.center,
        style: context.texts.bodySmall,
      ),
    ];
  }

  static String _moneyLabel(List<MoneyAmount> amounts) {
    if (amounts.isEmpty) return '0';
    return amounts.map((m) => Formatters.money(m.amount, m.currency)).join(' + ');
  }
}

class _Metric extends StatelessWidget {
  const _Metric({required this.icon, required this.value, required this.label, this.onTap});

  final IconData icon;
  final String value;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: context.tokens.textSecondary),
          const SizedBox(height: AppSpacing.sm),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.texts.headlineSmall,
          ),
          Text(label, style: context.texts.bodySmall),
        ],
      ),
    );
  }
}

/// Répartition des colis par étape.
class _StatusGrid extends StatelessWidget {
  const _StatusGrid({required this.side});

  final ActivitySide side;

  static const _statuses = [
    (RequestStatus.pending, 'En attente'),
    (RequestStatus.accepted, 'Acceptés'),
    (RequestStatus.inTransit, 'En route'),
    (RequestStatus.completed, 'Livrés'),
  ];

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final colors = {
      RequestStatus.pending: tokens.warning,
      RequestStatus.accepted: tokens.success,
      RequestStatus.inTransit: tokens.info,
      RequestStatus.completed: context.colors.primary,
    };

    return AppCard(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg, horizontal: AppSpacing.sm),
      child: Row(
        children: [
          for (final (status, label) in _statuses)
            Expanded(
              child: Column(
                children: [
                  Text(
                    '${side.count(status)}',
                    style: context.texts.headlineSmall?.copyWith(color: colors[status]),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.texts.labelSmall,
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
