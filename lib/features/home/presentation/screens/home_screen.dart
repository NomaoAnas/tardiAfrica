// lib/features/home/presentation/screens/home_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/widgets/app_avatar.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_skeleton.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../notifications/presentation/widgets/notification_bell.dart';
import '../../../profile/presentation/providers/profile_providers.dart';
import '../../../trips/presentation/providers/trip_providers.dart';
import '../../../trips/presentation/widgets/trip_card.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final user = ref.read(authNotifierProvider).user;
      if (user != null) {
        ref.read(myProfileNotifierProvider.notifier).loadProfile(user.id);
      }
    });
  }

  void _requireAuth(String route) {
    if (ref.read(authNotifierProvider).isAuthenticated) {
      context.push(route);
    } else {
      context.push('/login?redirect=$route');
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAuthenticated = ref.watch(authNotifierProvider).isAuthenticated;
    final profile = ref.watch(myProfileNotifierProvider).profile;
    final tripsAsync = ref.watch(availableTripsProvider);

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: () async => ref.invalidate(availableTripsProvider),
          child: CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.md,
                    AppSpacing.lg,
                    0,
                  ),
                  child: _Header(
                    isAuthenticated: isAuthenticated,
                    fullName: profile?.fullName,
                    avatarUrl: profile?.avatarUrl,
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.xxl,
                    AppSpacing.lg,
                    0,
                  ),
                  child: _SearchTrigger(onTap: () => context.push('/search')),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.lg,
                    AppSpacing.lg,
                    0,
                  ),
                  child: _QuickActions(
                    isAuthenticated: isAuthenticated,
                    onAction: _requireAuth,
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.xxl,
                    AppSpacing.lg,
                    0,
                  ),
                  child: _TravelerBanner(
                    onPressed: () => _requireAuth('/create-trip'),
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                  child: SectionHeader(
                    title: 'Voyages disponibles',
                    subtitle: 'Les prochains départs proposés par la communauté',
                    actionLabel: isAuthenticated ? 'Mes voyages' : null,
                    onAction: isAuthenticated ? () => context.push('/my-trips') : null,
                  ),
                ),
              ),
              tripsAsync.when(
                loading: () => const TripListSkeletonSliver(
                  count: 3,
                  padding: EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    0,
                    AppSpacing.lg,
                    AppSpacing.xxl,
                  ),
                ),
                error: (error, _) => SliverToBoxAdapter(
                  child: ErrorStateView(
                    compact: true,
                    message: 'Les voyages n\'ont pas pu être chargés.',
                    onRetry: () => ref.invalidate(availableTripsProvider),
                  ),
                ),
                data: (trips) {
                  if (trips.isEmpty) {
                    return SliverToBoxAdapter(
                      child: EmptyStateView(
                        compact: true,
                        icon: Icons.travel_explore_rounded,
                        title: 'Aucun voyage pour le moment',
                        message: 'Soyez le premier à proposer un trajet — '
                            'votre espace bagage intéresse déjà quelqu\'un.',
                        actionLabel: 'Publier un voyage',
                        onAction: () => _requireAuth('/create-trip'),
                      ),
                    );
                  }

                  return SliverPadding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      0,
                      AppSpacing.lg,
                      AppSpacing.xxxl,
                    ),
                    sliver: SliverList.separated(
                      itemCount: trips.length,
                      separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.md),
                      itemBuilder: (context, index) {
                        final trip = trips[index];
                        return TripCard(
                          trip: trip,
                          onTap: () => context.push('/trip/${trip.id}'),
                        );
                      },
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// En-tête : salutation pour un membre connecté, invitation à s'inscrire sinon.
class _Header extends StatelessWidget {
  const _Header({
    required this.isAuthenticated,
    required this.fullName,
    required this.avatarUrl,
  });

  final bool isAuthenticated;
  final String? fullName;
  final String? avatarUrl;

  String get _firstName {
    final name = fullName?.trim();
    if (name == null || name.isEmpty) return '';
    return name.split(' ').first;
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isAuthenticated && _firstName.isNotEmpty
                    ? 'Bonjour $_firstName'
                    : 'Bienvenue sur TardiAfrica',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.texts.headlineSmall,
              ),
              const SizedBox(height: 2),
              Text(
                'Vos colis voyagent avec ceux qui partent',
                style: context.texts.bodySmall,
              ),
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        if (isAuthenticated) ...[
          const NotificationBell(),
          const SizedBox(width: AppSpacing.xs),
        ],
        if (isAuthenticated)
          AppAvatar(
            name: fullName ?? '',
            imageUrl: avatarUrl,
            size: 44,
            onTap: () => context.push('/profile'),
          )
        else
          AppButton(
            label: 'Connexion',
            size: AppButtonSize.small,
            expanded: false,
            onPressed: () => context.push('/login'),
          ),
      ],
    );
  }
}

/// Faux champ de recherche : appuyer ouvre l'écran de recherche complet, avec
/// ses filtres, plutôt que de dupliquer la saisie ici.
class _SearchTrigger extends StatelessWidget {
  const _SearchTrigger({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return Material(
      color: tokens.surfaceMuted,
      borderRadius: AppRadius.mdAll,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: AppRadius.mdAll,
            border: Border.all(color: tokens.border),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.lg,
            ),
            child: Row(
              children: [
                Icon(Icons.search_rounded, size: 20, color: tokens.textSecondary),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text(
                    'Départ, destination, date…',
                    style: context.texts.bodyMedium?.copyWith(color: tokens.textTertiary),
                  ),
                ),
                Icon(Icons.tune_rounded, size: 18, color: tokens.textSecondary),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Quatre raccourcis vers les parcours principaux.
class _QuickActions extends StatelessWidget {
  const _QuickActions({required this.isAuthenticated, required this.onAction});

  final bool isAuthenticated;
  final void Function(String route) onAction;

  @override
  Widget build(BuildContext context) {
    final actions = [
      (Icons.add_road_rounded, 'Publier', '/create-trip'),
      (Icons.inventory_2_outlined, 'Mes demandes', '/my-requests'),
      (Icons.luggage_outlined, 'Mes voyages', '/my-trips'),
      (Icons.insights_rounded, 'Suivi', '/dashboard'),
    ];

    return Row(
      children: [
        for (final (icon, label, route) in actions) ...[
          Expanded(
            child: _QuickAction(
              icon: icon,
              label: label,
              onTap: () => onAction(route),
            ),
          ),
          if (route != actions.last.$3) const SizedBox(width: AppSpacing.sm),
        ],
      ],
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return Material(
      color: tokens.surfaceRaised,
      borderRadius: AppRadius.mdAll,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: AppRadius.mdAll,
            border: Border.all(color: tokens.border),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
            child: Column(
              children: [
                Icon(icon, size: 22, color: context.colors.primary),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: context.texts.labelSmall?.copyWith(color: tokens.textSecondary),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Bandeau d'incitation destiné aux voyageurs.
class _TravelerBanner extends StatelessWidget {
  const _TravelerBanner({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: const BoxDecoration(
        gradient: AppColors.inkGradient,
        borderRadius: AppRadius.lgAll,
      ),
      child: Stack(
        children: [
          // Illustration discrète, volontairement rognée par le bord de la
          // carte : elle habille sans concurrencer le texte.
          Positioned(
            right: -14,
            bottom: -18,
            child: Icon(
              Icons.luggage_rounded,
              size: 116,
              color: Colors.white.withValues(alpha: 0.10),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Vous voyagez bientôt ?',
                  style: context.texts.titleMedium?.copyWith(color: Colors.white),
                ),
                const SizedBox(height: AppSpacing.xs),
                SizedBox(
                  width: 240,
                  child: Text(
                    'Proposez les kilos libres de votre bagage et rentabilisez votre trajet.',
                    style: context.texts.bodySmall?.copyWith(
                      color: Colors.white.withValues(alpha: 0.82),
                      height: 1.45,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                _BannerButton(onPressed: onPressed),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BannerButton extends StatelessWidget {
  const _BannerButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: AppRadius.smAll,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onPressed,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Flexible : avec une police agrandie, le libellé dépassait la
              // largeur de la carte au lieu de se tronquer.
              Flexible(
                child: Text(
                  'Publier un voyage',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.texts.labelMedium?.copyWith(color: AppColors.ink800),
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              const Icon(Icons.arrow_forward_rounded, size: 16, color: AppColors.ink800),
            ],
          ),
        ),
      ),
    );
  }
}
