// lib/core/widgets/app_skeleton.dart
import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

import '../theme/app_colors.dart';
import '../theme/app_dimens.dart';

/// Bloc de chargement en forme de contenu.
///
/// Un squelette qui reprend la forme réelle de la carte évite le saut de mise
/// en page quand les données arrivent, contrairement à un spinner centré.
class Skeleton extends StatelessWidget {
  const Skeleton({
    super.key,
    this.width,
    this.height = 14,
    this.radius = AppRadius.sm,
  });

  final double? width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: context.tokens.surfaceMuted,
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}

/// Enveloppe animée : un seul `Shimmer` pour toute la liste plutôt qu'un par
/// carte, ce qui garde l'animation synchronisée et légère.
class SkeletonGroup extends StatelessWidget {
  const SkeletonGroup({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return Shimmer.fromColors(
      baseColor: tokens.surfaceMuted,
      highlightColor: context.isDark
          ? tokens.border
          : Color.alphaBlend(Colors.white.withValues(alpha: 0.65), tokens.surfaceMuted),
      period: const Duration(milliseconds: 1400),
      child: child,
    );
  }
}

/// Squelette d'une carte de voyage, calé sur la vraie `TripCard`.
class TripCardSkeleton extends StatelessWidget {
  const TripCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: context.tokens.surfaceRaised,
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: context.tokens.border),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Skeleton(width: 40, height: 40, radius: 20),
              SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Skeleton(width: 120, height: 13),
                    SizedBox(height: AppSpacing.sm),
                    Skeleton(width: 80, height: 11),
                  ],
                ),
              ),
              Skeleton(width: 62, height: 22, radius: AppRadius.pill),
            ],
          ),
          SizedBox(height: AppSpacing.lg),
          Skeleton(height: 46, radius: AppRadius.md),
          SizedBox(height: AppSpacing.lg),
          Row(
            children: [
              Expanded(child: Skeleton(height: 34, radius: AppRadius.md)),
              SizedBox(width: AppSpacing.sm),
              Expanded(child: Skeleton(height: 34, radius: AppRadius.md)),
              SizedBox(width: AppSpacing.sm),
              Expanded(child: Skeleton(height: 34, radius: AppRadius.md)),
            ],
          ),
        ],
      ),
    );
  }
}

/// Liste de squelettes de voyages, en **sliver**.
///
/// À utiliser dans un `CustomScrollView` : [TripListSkeleton] est une
/// `ListView`, qui placée dans un `SliverToBoxAdapter` recevrait une hauteur
/// non bornée. La mise en page échoue alors, et la couche sémantique tombe en
/// erreur à chaque frame dès qu'un service d'accessibilité est actif.
class TripListSkeletonSliver extends StatelessWidget {
  const TripListSkeletonSliver({super.key, this.count = 3, this.padding = AppSpacing.list});

  final int count;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return SliverPadding(
      padding: padding,
      sliver: SliverList.separated(
        itemCount: count,
        separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.md),
        // Un Shimmer par carte plutôt qu'un seul pour la liste : les cartes
        // sont construites dans la même frame, l'animation reste synchrone.
        itemBuilder: (_, __) => const SkeletonGroup(child: TripCardSkeleton()),
      ),
    );
  }
}

/// Liste de squelettes de voyages, pour un corps d'écran classique.
/// Dans un `CustomScrollView`, utiliser [TripListSkeletonSliver].
class TripListSkeleton extends StatelessWidget {
  const TripListSkeleton({super.key, this.count = 4, this.padding = AppSpacing.list});

  final int count;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return SkeletonGroup(
      child: ListView.separated(
        padding: padding,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: count,
        separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.md),
        itemBuilder: (_, __) => const TripCardSkeleton(),
      ),
    );
  }
}

/// Squelette de ligne de liste (conversations, demandes).
class ListRowSkeleton extends StatelessWidget {
  const ListRowSkeleton({super.key, this.count = 6});

  final int count;

  @override
  Widget build(BuildContext context) {
    return SkeletonGroup(
      child: ListView.separated(
        padding: AppSpacing.list,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: count,
        separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.lg),
        itemBuilder: (_, __) => const Row(
          children: [
            Skeleton(width: 48, height: 48, radius: 24),
            SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Skeleton(width: 140, height: 13),
                  SizedBox(height: AppSpacing.sm),
                  Skeleton(height: 11),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
