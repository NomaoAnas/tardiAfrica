// lib/features/profile/presentation/screens/public_profile_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_enums.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/widgets/app_avatar.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_skeleton.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../../core/widgets/status_pill.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../reviews/presentation/widgets/reviews_section.dart';
import '../../../safety/presentation/widgets/user_safety_menu.dart';
import '../../../trips/presentation/providers/trip_providers.dart';
import '../../../trips/presentation/widgets/trip_card.dart';
import '../../domain/entities/user_profile_entity.dart';
import '../providers/profile_providers.dart';

class PublicProfileScreen extends ConsumerWidget {
  const PublicProfileScreen({super.key, required this.userId});

  final String userId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync = ref.watch(profileByUserIdProvider(userId));
    final currentUserId = ref.watch(authNotifierProvider).user?.id;
    final isSelf = currentUserId == userId;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profil'),
        actions: [
          if (!isSelf && currentUserId != null)
            UserSafetyMenu(
              userId: userId,
              userName: profileAsync.valueOrNull?.fullName ?? 'ce membre',
            ),
        ],
      ),
      body: profileAsync.when(
        loading: () => const LoadingView(),
        error: (error, _) => ErrorStateView(
          message: 'Ce profil est introuvable.',
          onRetry: () => ref.invalidate(profileByUserIdProvider(userId)),
        ),
        data: (profile) => ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.lg,
            AppSpacing.lg,
            AppSpacing.huge,
          ),
          children: [
            _Header(profile: profile),
            if (!isSelf) ...[
              const SizedBox(height: AppSpacing.lg),
              AppButton(
                label: 'Envoyer un message',
                icon: Icons.forum_outlined,
                onPressed: () {
                  if (currentUserId == null) {
                    context.push('/login?redirect=/public-profile/$userId');
                    return;
                  }
                  context.push('/start-conversation/$userId');
                },
              ),
            ],
            if (profile.phone != null && !isSelf) ...[
              const SizedBox(height: AppSpacing.md),
              // Le serveur ne communique le numéro que pendant un colis en cours.
              AppNoticeCard(
                icon: Icons.phone_outlined,
                title: profile.phone!,
                message: 'Numéro partagé car un colis est en cours entre vous.',
              ),
            ],
            const SectionHeader(title: 'Voyages proposés'),
            _UserTrips(userId: profile.userId),
            SectionHeader(
              title: 'Avis reçus',
              subtitle: profile.ratingCount > 0
                  ? '★ ${profile.ratingAvg.toStringAsFixed(1)} sur ${profile.ratingCount} avis'
                  : null,
            ),
            ReviewsSection(userId: profile.userId),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.profile});

  final UserProfileEntity profile;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return AppCard(
      child: Column(
        children: [
          AppAvatar(
            name: profile.fullName,
            imageUrl: profile.avatarUrl,
            size: 88,
            isVerified: profile.verificationStatus == VerificationStatus.approved,
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            profile.fullName,
            textAlign: TextAlign.center,
            style: context.texts.headlineSmall,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text('@${profile.publicId}', style: context.texts.labelMedium),
          const SizedBox(height: AppSpacing.md),
          StatusPill.verification(context, profile.verificationStatus),
          if (profile.city != null || profile.country != null) ...[
            const SizedBox(height: AppSpacing.md),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.place_outlined, size: 15, color: tokens.textTertiary),
                const SizedBox(width: AppSpacing.xs),
                Text(
                  [profile.city, profile.country].whereType<String>().join(', '),
                  style: context.texts.bodySmall,
                ),
              ],
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          Divider(color: tokens.border),
          const SizedBox(height: AppSpacing.lg),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _MiniStat(
                icon: Icons.star_rounded,
                value: profile.ratingCount == 0 ? '—' : profile.ratingAvg.toStringAsFixed(1),
                label: 'Note',
              ),
              Container(width: 1, height: 34, color: tokens.border),
              _MiniStat(
                icon: Icons.reviews_outlined,
                value: '${profile.ratingCount}',
                label: profile.ratingCount > 1 ? 'Avis' : 'Avis',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({required this.icon, required this.value, required this.label});

  final IconData icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, size: 18, color: context.tokens.textSecondary),
        const SizedBox(height: AppSpacing.xs),
        Text(value, style: context.texts.titleMedium),
        Text(label, style: context.texts.labelSmall),
      ],
    );
  }
}

class _UserTrips extends ConsumerWidget {
  const _UserTrips({required this.userId});

  final String userId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tripsAsync = ref.watch(userTripsProvider(userId));

    return tripsAsync.when(
      loading: () => const SkeletonGroup(child: TripCardSkeleton()),
      error: (error, _) => ErrorStateView(
        compact: true,
        message: 'Les voyages de ce membre n\'ont pas pu être chargés.',
        onRetry: () => ref.invalidate(userTripsProvider(userId)),
      ),
      data: (trips) {
        if (trips.isEmpty) {
          return const EmptyStateView(
            compact: true,
            icon: Icons.luggage_outlined,
            title: 'Aucun voyage publié',
            message: 'Ce membre n\'a pas encore annoncé de trajet.',
          );
        }

        return Column(
          children: [
            for (final trip in trips) ...[
              TripCard(trip: trip, onTap: () => context.push('/trip/${trip.id}')),
              const SizedBox(height: AppSpacing.md),
            ],
          ],
        );
      },
    );
  }
}
