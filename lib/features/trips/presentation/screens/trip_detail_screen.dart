// lib/features/trips/presentation/screens/trip_detail_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/constants/app_enums.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/widgets/app_avatar.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../../core/widgets/status_pill.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../profile/domain/entities/user_profile_entity.dart';
import '../../../profile/presentation/providers/profile_providers.dart';
import '../../domain/entities/trip_entity.dart';
import '../providers/trip_providers.dart';

/// Profil du voyageur qui publie le trajet.
final _ownerProfileProvider = FutureProvider.family<UserProfileEntity, String>((ref, ownerId) async {
  final result = await ref.watch(getProfileUsecaseProvider)(ownerId);
  return result.fold((failure) => throw Exception(failure.message), (profile) => profile);
});

class TripDetailScreen extends ConsumerWidget {
  const TripDetailScreen({super.key, required this.tripId});

  final String tripId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tripAsync = ref.watch(tripDetailProvider(tripId));
    final currentUser = ref.watch(authNotifierProvider.select((s) => s.user));

    return tripAsync.when(
      loading: () => const Scaffold(
        body: LoadingView(message: 'Chargement du voyage…'),
      ),
      error: (error, _) => Scaffold(
        appBar: AppBar(),
        body: ErrorStateView(
          message: 'Ce voyage est introuvable ou a été supprimé.',
          onRetry: () => ref.invalidate(tripDetailProvider(tripId)),
        ),
      ),
      data: (trip) {
        final isOwnTrip = currentUser != null && currentUser.id == trip.ownerId;
        final canRequest = trip.status == TripStatus.active && !isOwnTrip;

        return Scaffold(
          body: CustomScrollView(
            slivers: [
              _TripHeader(trip: trip),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.xl,
                  AppSpacing.lg,
                  AppSpacing.huge,
                ),
                sliver: SliverList.list(
                  children: [
                    _OwnerCard(ownerId: trip.ownerId, isOwnTrip: isOwnTrip),
                    const SizedBox(height: AppSpacing.lg),
                    _PriceCard(trip: trip),
                    const SizedBox(height: AppSpacing.lg),
                    _DetailsCard(trip: trip),
                    if (trip.description != null && trip.description!.trim().isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.lg),
                      _NoteCard(text: trip.description!),
                    ],
                    if (trip.acceptedPackageTypes.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.lg),
                      _PackageTypesCard(types: trip.acceptedPackageTypes),
                    ],
                    if (isOwnTrip) ...[
                      const SizedBox(height: AppSpacing.lg),
                      const AppNoticeCard(
                        icon: Icons.person_pin_circle_rounded,
                        title: 'C\'est votre voyage',
                        message: 'Retrouvez les demandes reçues et modifiez votre annonce '
                            'depuis « Mes voyages ».',
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      AppButton.outline(
                        label: 'Voir les demandes reçues',
                        icon: Icons.inbox_rounded,
                        onPressed: () => context.push('/trip-requests/${trip.id}'),
                      ),
                    ] else if (trip.status != TripStatus.active) ...[
                      const SizedBox(height: AppSpacing.lg),
                      AppNoticeCard(
                        tone: AppNoticeTone.warning,
                        icon: Icons.event_busy_rounded,
                        title: 'Voyage indisponible',
                        message: _unavailableReason(trip.status),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          bottomNavigationBar: canRequest
              ? _ActionBar(trip: trip, isAuthenticated: currentUser != null)
              : null,
        );
      },
    );
  }

  static String _unavailableReason(TripStatus status) {
    return switch (status) {
      TripStatus.full => 'Tout l\'espace bagage de ce voyage est déjà réservé.',
      TripStatus.completed => 'Ce voyage est terminé.',
      TripStatus.cancelled => 'Le voyageur a annulé ce trajet.',
      TripStatus.expired => 'La date de départ est passée.',
      TripStatus.active => '',
    };
  }
}

/// En-tête : itinéraire sur fond de marque, replié en titre simple au défilement.
class _TripHeader extends StatelessWidget {
  const _TripHeader({required this.trip});

  final TripEntity trip;

  @override
  Widget build(BuildContext context) {
    return SliverAppBar(
      pinned: true,
      expandedHeight: 196,
      backgroundColor: AppColors.ink700,
      foregroundColor: Colors.white,
      systemOverlayStyle: SystemUiOverlayStyle.light,
      title: Text(
        '${trip.departureCity} → ${trip.arrivalCity}',
        style: context.texts.titleMedium?.copyWith(color: Colors.white),
        overflow: TextOverflow.ellipsis,
      ),
      flexibleSpace: FlexibleSpaceBar(
        collapseMode: CollapseMode.parallax,
        background: Container(
          decoration: const BoxDecoration(gradient: AppColors.inkGradient),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.huge,
                AppSpacing.lg,
                AppSpacing.xl,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(child: _HeaderPlace(city: trip.departureCity, country: trip.departureCountry)),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                        child: Icon(
                          Icons.flight_takeoff_rounded,
                          color: Colors.white.withValues(alpha: 0.75),
                        ),
                      ),
                      Expanded(
                        child: _HeaderPlace(
                          city: trip.arrivalCity,
                          country: trip.arrivalCountry,
                          alignEnd: true,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  StatusPill.trip(context, trip.status, compact: true),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _HeaderPlace extends StatelessWidget {
  const _HeaderPlace({required this.city, required this.country, this.alignEnd = false});

  final String city;
  final String country;
  final bool alignEnd;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: alignEnd ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        Text(
          city,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: alignEnd ? TextAlign.end : TextAlign.start,
          style: context.texts.headlineSmall?.copyWith(color: Colors.white),
        ),
        const SizedBox(height: 2),
        Text(
          country,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: alignEnd ? TextAlign.end : TextAlign.start,
          style: context.texts.bodySmall?.copyWith(
            color: Colors.white.withValues(alpha: 0.75),
          ),
        ),
      ],
    );
  }
}

class _OwnerCard extends ConsumerWidget {
  const _OwnerCard({required this.ownerId, required this.isOwnTrip});

  final String ownerId;
  final bool isOwnTrip;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ownerAsync = ref.watch(_ownerProfileProvider(ownerId));

    return ownerAsync.when(
      loading: () => const AppCard(
        child: SizedBox(height: 52, child: LoadingView()),
      ),
      // Le profil du voyageur est secondaire : s'il échoue, on n'empêche pas
      // la consultation du voyage, on masque simplement le bloc.
      error: (_, __) => const SizedBox.shrink(),
      data: (owner) => AppCard(
        onTap: isOwnTrip ? null : () => context.push('/public-profile/${owner.userId}'),
        child: Row(
          children: [
            AppAvatar(
              name: owner.fullName,
              imageUrl: owner.avatarUrl,
              size: 48,
              isVerified: owner.verificationStatus == VerificationStatus.approved,
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    owner.fullName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.texts.titleSmall,
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      if (owner.ratingCount > 0) ...[
                        Icon(Icons.star_rounded, size: 14, color: context.tokens.warning),
                        const SizedBox(width: 2),
                        Text(
                          '${owner.ratingAvg.toStringAsFixed(1)} · ${owner.ratingCount} avis',
                          style: context.texts.bodySmall,
                        ),
                      ] else
                        Text('Nouveau membre', style: context.texts.bodySmall),
                    ],
                  ),
                ],
              ),
            ),
            if (!isOwnTrip)
              Icon(Icons.chevron_right_rounded, color: context.tokens.textTertiary),
          ],
        ),
      ),
    );
  }
}

class _PriceCard extends StatelessWidget {
  const _PriceCard({required this.trip});

  final TripEntity trip;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return AppCard(
      color: context.colors.primaryContainer,
      borderColor: context.colors.primary.withValues(alpha: 0.2),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Tarif', style: context.texts.labelMedium),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  '${_format(trip.pricePerKg)} ${trip.currency}',
                  style: context.texts.headlineSmall?.copyWith(color: context.colors.primary),
                ),
                Text('par kilogramme', style: context.texts.bodySmall),
              ],
            ),
          ),
          Container(width: 1, height: 52, color: tokens.border),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(left: AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Espace restant', style: context.texts.labelMedium),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    '${_format(trip.availableWeight)} kg',
                    style: context.texts.headlineSmall,
                  ),
                  Text('sur ce vol', style: context.texts.bodySmall),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  static String _format(double value) {
    final rounded = (value * 10).round() / 10;
    if (rounded == rounded.roundToDouble()) return rounded.toInt().toString();
    return rounded.toString().replaceAll('.', ',');
  }
}

class _DetailsCard extends StatelessWidget {
  const _DetailsCard({required this.trip});

  final TripEntity trip;

  @override
  Widget build(BuildContext context) {
    final dayFormat = DateFormat('EEEE d MMMM yyyy', 'fr_FR');

    return AppCard(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Column(
        children: [
          _DetailRow(
            icon: Icons.event_rounded,
            label: 'Départ',
            value: '${dayFormat.format(trip.departureDate)} à ${trip.departureTime}',
          ),
          if (trip.requestDeadline != null)
            _DetailRow(
              icon: Icons.hourglass_bottom_rounded,
              label: 'Demandes jusqu\'au',
              value: dayFormat.format(trip.requestDeadline!),
            ),
          if (trip.dropZone != null && trip.dropZone!.trim().isNotEmpty)
            _DetailRow(
              icon: Icons.place_outlined,
              label: 'Point de dépôt',
              value: trip.dropZone!,
            ),
          _DetailRow(
            icon: Icons.schedule_rounded,
            label: 'Annonce publiée',
            value: DateFormat('d MMMM yyyy', 'fr_FR').format(trip.createdAt),
            isLast: true,
          ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
    this.isLast = false,
  });

  final IconData icon;
  final String label;
  final String value;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md,
          ),
          child: Row(
            children: [
              Icon(icon, size: 18, color: tokens.textSecondary),
              const SizedBox(width: AppSpacing.md),
              Expanded(child: Text(label, style: context.texts.bodyMedium)),
              const SizedBox(width: AppSpacing.md),
              Flexible(
                child: Text(
                  value,
                  textAlign: TextAlign.end,
                  style: context.texts.titleSmall,
                ),
              ),
            ],
          ),
        ),
        if (!isLast)
          Padding(
            padding: const EdgeInsets.only(left: AppSpacing.huge),
            child: Divider(height: 1, color: tokens.border),
          ),
      ],
    );
  }
}

class _NoteCard extends StatelessWidget {
  const _NoteCard({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Message du voyageur', style: context.texts.titleSmall),
          const SizedBox(height: AppSpacing.sm),
          Text(text, style: context.texts.bodyMedium?.copyWith(height: 1.55)),
        ],
      ),
    );
  }
}

class _PackageTypesCard extends StatelessWidget {
  const _PackageTypesCard({required this.types});

  final List<String> types;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Colis acceptés', style: context.texts.titleSmall),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final type in types)
                Chip(
                  label: Text(type),
                  visualDensity: VisualDensity.compact,
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Barre d'action persistante : les deux gestes utiles restent accessibles
/// sans avoir à remonter en haut de la page.
class _ActionBar extends StatelessWidget {
  const _ActionBar({required this.trip, required this.isAuthenticated});

  final TripEntity trip;
  final bool isAuthenticated;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return Container(
      decoration: BoxDecoration(
        color: tokens.surfaceRaised,
        border: Border(top: BorderSide(color: tokens.border)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Row(
            children: [
              AppButton.outline(
                label: 'Message',
                icon: Icons.forum_outlined,
                expanded: false,
                onPressed: () {
                  if (!isAuthenticated) {
                    context.push('/login?redirect=/trip/${trip.id}');
                    return;
                  }
                  context.push(
                    '/start-conversation/${trip.ownerId}',
                    extra: {'tripId': trip.id},
                  );
                },
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: AppButton(
                  label: 'Envoyer un colis',
                  icon: Icons.local_shipping_outlined,
                  onPressed: () {
                    final target = '/create-request/${trip.id}';
                    context.push(isAuthenticated ? target : '/login?redirect=$target');
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
