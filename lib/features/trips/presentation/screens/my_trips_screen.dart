// lib/features/trips/presentation/screens/my_trips_screen.dart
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
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../domain/entities/trip_entity.dart';
import '../providers/trip_providers.dart';
import '../widgets/trip_card.dart';

class MyTripsScreen extends ConsumerStatefulWidget {
  const MyTripsScreen({super.key});

  @override
  ConsumerState<MyTripsScreen> createState() => _MyTripsScreenState();
}

class _MyTripsScreenState extends ConsumerState<MyTripsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final user = ref.read(authNotifierProvider).user;
    if (user != null) {
      await ref.read(myTripsNotifierProvider.notifier).loadMyTrips(user.id);
    }
  }

  Future<void> _confirmDelete(TripEntity trip) async {
    final confirmed = await AppFeedback.confirm(
      context,
      isDestructive: true,
      icon: Icons.delete_outline_rounded,
      title: 'Supprimer ce voyage ?',
      message: '${trip.departureCity} → ${trip.arrivalCity}\n\n'
          'Les demandes reçues sur ce voyage seront perdues. '
          'Cette action est irréversible.',
      confirmLabel: 'Supprimer',
    );

    if (!confirmed || !mounted) return;

    final success = await ref.read(myTripsNotifierProvider.notifier).deleteTrip(trip.id);
    if (!mounted) return;

    if (success) {
      AppFeedback.success(context, 'Voyage supprimé.');
    } else {
      AppFeedback.error(
        context,
        ref.read(myTripsNotifierProvider).errorMessage ?? 'Suppression impossible',
      );
    }
  }

  Future<void> _changeStatus(TripEntity trip, TripStatus status) async {
    final success =
        await ref.read(myTripsNotifierProvider.notifier).updateTripStatus(trip.id, status);
    if (!mounted) return;

    if (success) {
      AppFeedback.success(context, 'Statut mis à jour.');
    } else {
      AppFeedback.error(
        context,
        ref.read(myTripsNotifierProvider).errorMessage ?? 'Mise à jour impossible',
      );
    }
  }

  Future<void> _openActions(TripEntity trip) async {
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                0,
                AppSpacing.lg,
                AppSpacing.md,
              ),
              child: Text(
                '${trip.departureCity} → ${trip.arrivalCity}',
                style: context.texts.titleMedium,
              ),
            ),
            const Divider(),
            _SheetAction(
              icon: Icons.inbox_rounded,
              label: 'Demandes reçues',
              onTap: () {
                Navigator.pop(sheetContext);
                context.push('/trip-requests/${trip.id}');
              },
            ),
            _SheetAction(
              icon: Icons.edit_outlined,
              label: 'Modifier le voyage',
              onTap: () {
                Navigator.pop(sheetContext);
                context.push('/edit-trip/${trip.id}');
              },
            ),
            // Un voyage terminé ou annulé ne se rouvre pas : on masque les
            // transitions qui n'auraient pas de sens.
            if (trip.status == TripStatus.active)
              _SheetAction(
                icon: Icons.inventory_2_rounded,
                label: 'Marquer comme complet',
                onTap: () {
                  Navigator.pop(sheetContext);
                  _changeStatus(trip, TripStatus.full);
                },
              ),
            if (trip.status == TripStatus.full)
              _SheetAction(
                icon: Icons.lock_open_rounded,
                label: 'Rouvrir aux demandes',
                onTap: () {
                  Navigator.pop(sheetContext);
                  _changeStatus(trip, TripStatus.active);
                },
              ),
            if (trip.status == TripStatus.active || trip.status == TripStatus.full)
              _SheetAction(
                icon: Icons.task_alt_rounded,
                label: 'Marquer comme terminé',
                onTap: () {
                  Navigator.pop(sheetContext);
                  _changeStatus(trip, TripStatus.completed);
                },
              ),
            const Divider(),
            _SheetAction(
              icon: Icons.delete_outline_rounded,
              label: 'Supprimer',
              isDestructive: true,
              onTap: () {
                Navigator.pop(sheetContext);
                _confirmDelete(trip);
              },
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(myTripsNotifierProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Mes voyages')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/create-trip'),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Publier'),
      ),
      body: Builder(
        builder: (context) {
          if (state.isLoading && state.trips.isEmpty) {
            return const TripListSkeleton();
          }

          if (state.errorMessage != null && state.trips.isEmpty) {
            return ErrorStateView(message: state.errorMessage!, onRetry: _load);
          }

          if (state.trips.isEmpty) {
            return EmptyStateView(
              icon: Icons.luggage_outlined,
              title: 'Aucun voyage publié',
              message: 'Annoncez votre prochain trajet et les kilos libres '
                  'de votre bagage trouveront preneur.',
              actionLabel: 'Publier un voyage',
              onAction: () => context.push('/create-trip'),
            );
          }

          return RefreshIndicator(
            onRefresh: _load,
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.lg,
                AppSpacing.lg,
                96, // laisse passer le bouton flottant
              ),
              itemCount: state.trips.length,
              separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.md),
              itemBuilder: (context, index) {
                final trip = state.trips[index];
                return TripCard(
                  trip: trip,
                  onTap: () => context.push('/trip/${trip.id}'),
                  trailing: AppButton.ghost(
                    label: 'Gérer',
                    trailingIcon: Icons.more_horiz_rounded,
                    size: AppButtonSize.small,
                    onPressed: () => _openActions(trip),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}

class _SheetAction extends StatelessWidget {
  const _SheetAction({
    required this.icon,
    required this.label,
    required this.onTap,
    this.isDestructive = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool isDestructive;

  @override
  Widget build(BuildContext context) {
    final color = isDestructive ? context.tokens.danger : context.tokens.textPrimary;

    return ListTile(
      leading: Icon(icon, color: color, size: 20),
      title: Text(label, style: context.texts.bodyLarge?.copyWith(color: color)),
      onTap: onTap,
    );
  }
}
