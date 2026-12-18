// lib/features/safety/presentation/screens/blocked_users_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/entities/user_summary.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/widgets/app_avatar.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_feedback.dart';
import '../../../../core/widgets/app_skeleton.dart';
import '../../../../core/widgets/state_views.dart';
import '../providers/safety_providers.dart';

class BlockedUsersScreen extends ConsumerWidget {
  const BlockedUsersScreen({super.key});

  Future<void> _unblock(BuildContext context, WidgetRef ref, UserSummary user) async {
    final error = await ref.read(safetyActionsProvider).setBlocked(user.id, blocked: false);
    if (!context.mounted) return;
    error == null
        ? AppFeedback.success(context, '${user.fullName} est débloqué.')
        : AppFeedback.error(context, error);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final usersAsync = ref.watch(blockedUsersProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Membres bloqués')),
      body: usersAsync.when(
        loading: () => const ListRowSkeleton(count: 3),
        error: (_, __) => ErrorStateView(
          message: 'La liste n\'a pas pu être chargée.',
          onRetry: () => ref.invalidate(blockedUsersProvider),
        ),
        data: (users) {
          if (users.isEmpty) {
            return const EmptyStateView(
              icon: Icons.verified_user_outlined,
              title: 'Aucun membre bloqué',
              message: 'Depuis un profil ou une discussion, le menu ⋮ permet de '
                  'bloquer un membre qui vous importune.',
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
            itemCount: users.length,
            separatorBuilder: (_, __) => Divider(height: 1, color: context.tokens.border),
            itemBuilder: (context, index) {
              final user = users[index];
              return ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                leading: AppAvatar(name: user.fullName, imageUrl: user.avatarUrl, size: 42),
                title: Text(user.fullName, style: context.texts.titleSmall),
                subtitle: Text('@${user.publicId}', style: context.texts.bodySmall),
                trailing: AppButton.outline(
                  label: 'Débloquer',
                  size: AppButtonSize.small,
                  expanded: false,
                  onPressed: () => _unblock(context, ref, user),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
