// lib/features/reviews/presentation/widgets/reviews_section.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_avatar.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/state_views.dart';
import '../../domain/entities/review.dart';
import '../providers/review_providers.dart';

/// Derniers avis reçus par un membre, pour son profil public.
class ReviewsSection extends ConsumerWidget {
  const ReviewsSection({super.key, required this.userId});

  final String userId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ref.watch(userReviewsProvider(userId)).when(
          loading: () => const Padding(
            padding: EdgeInsets.all(AppSpacing.lg),
            child: Center(child: CircularProgressIndicator.adaptive()),
          ),
          error: (_, __) => ErrorStateView(
            compact: true,
            message: 'Les avis n\'ont pas pu être chargés.',
            onRetry: () => ref.invalidate(userReviewsProvider(userId)),
          ),
          data: (page) {
            if (page.items.isEmpty) {
              return const EmptyStateView(
                compact: true,
                icon: Icons.reviews_outlined,
                title: 'Pas encore d\'avis',
                message: 'Les avis apparaissent après une livraison réussie.',
              );
            }
            return Column(
              children: [
                for (final review in page.items) ...[
                  _ReviewTile(review: review),
                  const SizedBox(height: AppSpacing.md),
                ],
              ],
            );
          },
        );
  }
}

class _ReviewTile extends StatelessWidget {
  const _ReviewTile({required this.review});

  final Review review;

  @override
  Widget build(BuildContext context) {
    final author = review.author;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AppAvatar(
                name: author?.fullName ?? '?',
                imageUrl: author?.avatarUrl,
                size: 36,
                isVerified: author?.isVerified ?? false,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(author?.fullName ?? 'Membre TardiAfrica', style: context.texts.titleSmall),
                    Text(
                      '${review.role == 'sender' ? 'Expéditeur' : 'Voyageur'} · '
                      '${Formatters.date(review.createdAt)}',
                      style: context.texts.bodySmall,
                    ),
                  ],
                ),
              ),
              Row(
                children: [
                  for (var i = 1; i <= 5; i++)
                    Icon(
                      i <= review.rating ? Icons.star_rounded : Icons.star_outline_rounded,
                      size: 16,
                      color: i <= review.rating ? context.tokens.warning : context.tokens.borderStrong,
                    ),
                ],
              ),
            ],
          ),
          if (review.comment?.isNotEmpty ?? false) ...[
            const SizedBox(height: AppSpacing.md),
            Text(review.comment!, style: context.texts.bodyMedium?.copyWith(height: 1.5)),
          ],
        ],
      ),
    );
  }
}
