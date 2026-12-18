// lib/features/home/presentation/screens/home_screen.dart
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_photos.dart';
import '../../../../core/widgets/app_avatar.dart';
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
      body: RefreshIndicator(
        onRefresh: () async => ref.invalidate(availableTripsProvider),
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: _Hero(
                isAuthenticated: isAuthenticated,
                fullName: profile?.fullName,
                avatarUrl: profile?.avatarUrl,
                onSearch: () => context.push('/search'),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.xl,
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
                  title: 'Prochains départs',
                  subtitle: 'Des voyageurs avec de la place dans leur valise',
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
    );
  }
}

/// Ouverture en photo : salutation et recherche, comme l'accueil du site.
class _Hero extends StatelessWidget {
  const _Hero({
    required this.isAuthenticated,
    required this.fullName,
    required this.avatarUrl,
    required this.onSearch,
  });

  final bool isAuthenticated;
  final String? fullName;
  final String? avatarUrl;
  final VoidCallback onSearch;

  String get _firstName {
    final name = fullName?.trim();
    if (name == null || name.isEmpty) return '';
    return name.split(' ').first;
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;

    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: 330 + top),
      child: Stack(
        children: [
          const Positioned.fill(child: PhotoBackground(photo: AppPhoto.lagos, width: 1600)),
          const Positioned.fill(
              child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0x99051A23), Color(0x1A051A23), Color(0xE6051A23)],
                stops: [0, 0.38, 1],
              ),
            ),
          )),
          Padding(
            padding: EdgeInsets.fromLTRB(AppSpacing.lg, top + AppSpacing.sm, AppSpacing.sm, AppSpacing.xl),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    ClipRRect(
                      borderRadius: AppRadius.smAll,
                      child: Image.asset('assets/images/logo.png', width: 30, height: 30),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        'TardiAfrica',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.texts.titleMedium?.copyWith(color: Colors.white),
                      ),
                    ),
                    if (isAuthenticated) ...[
                      const IconTheme(
                        data: IconThemeData(color: Colors.white),
                        child: NotificationBell(),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(right: AppSpacing.sm),
                        child: AppAvatar(
                          name: fullName ?? '',
                          imageUrl: avatarUrl,
                          size: 36,
                          onTap: () => context.push('/profile'),
                        ),
                      ),
                    ] else
                      TextButton(
                        onPressed: () => context.push('/login'),
                        style: TextButton.styleFrom(foregroundColor: Colors.white),
                        child: const Text('Connexion'),
                      ),
                  ],
                ),
                const SizedBox(height: 120),
                Text(
                  isAuthenticated && _firstName.isNotEmpty ? 'Bonjour $_firstName.' : 'Vos colis voyagent.',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.texts.displaySmall?.copyWith(color: Colors.white),
                ),
                const SizedBox(height: AppSpacing.xs),
                Padding(
                  padding: const EdgeInsets.only(right: AppSpacing.sm),
                  child: Text(
                    'Où part votre prochain colis ?',
                    style: context.texts.bodyLarge?.copyWith(color: Colors.white.withValues(alpha: 0.82)),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Padding(
                  padding: const EdgeInsets.only(right: AppSpacing.sm),
                  child: _GlassSearch(onTap: onSearch),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Champ de recherche en verre dépoli, posé sur la photo. Appuyer ouvre
/// l'écran de recherche complet, avec ses filtres.
class _GlassSearch extends StatelessWidget {
  const _GlassSearch({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: AppRadius.mdAll,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Material(
          color: Colors.white.withValues(alpha: 0.16),
          child: InkWell(
            onTap: onTap,
            child: Container(
              height: 54,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              decoration: BoxDecoration(
                borderRadius: AppRadius.mdAll,
                border: Border.all(color: Colors.white.withValues(alpha: 0.28)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.search_rounded, size: 20, color: Colors.white),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Text(
                      'Départ, destination, date',
                      style: context.texts.bodyLarge?.copyWith(color: Colors.white.withValues(alpha: 0.85)),
                    ),
                  ),
                  Container(
                    width: 32,
                    height: 32,
                    decoration: const BoxDecoration(color: AppColors.brand500, shape: BoxShape.circle),
                    child: const Icon(Icons.arrow_forward_rounded, size: 18, color: Colors.white),
                  ),
                ],
              ),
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
      borderRadius: AppRadius.lgAll,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: AppRadius.lgAll,
            border: Border.all(color: tokens.border),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
            child: Column(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: context.colors.primaryContainer,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, size: 20, color: context.colors.primary),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: context.texts.labelMedium?.copyWith(color: tokens.textPrimary),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Bandeau d'incitation destiné aux voyageurs, sur la photo de la valise.
class _TravelerBanner extends StatelessWidget {
  const _TravelerBanner({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: AppRadius.xlAll,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 210),
        child: Stack(
          children: [
            const Positioned.fill(child: PhotoBackground(photo: AppPhoto.packing)),
            const Positioned.fill(
                child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  colors: [Color(0xE6051A23), Color(0x33051A23)],
                ),
              ),
            )),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'JE VOYAGE',
                    style: context.texts.labelSmall?.copyWith(
                      color: AppColors.brand300,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  SizedBox(
                    width: 230,
                    child: Text(
                      'Vos kilos libres paient une partie du billet.',
                      style: context.texts.headlineSmall?.copyWith(color: Colors.white),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xxl),
                  _BannerButton(onPressed: onPressed),
                ],
              ),
            ),
          ],
        ),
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
