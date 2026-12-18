// lib/features/safety/presentation/widgets/user_safety_menu.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_enums.dart';
import '../../../../core/widgets/app_feedback.dart';
import '../providers/safety_providers.dart';
import 'report_sheet.dart';

enum _SafetyAction { report, block, unblock }

/// Menu « ⋮ » des écrans où l'on interagit avec un autre membre (profil
/// public, discussion) : signaler, bloquer ou débloquer.
class UserSafetyMenu extends ConsumerWidget {
  const UserSafetyMenu({super.key, required this.userId, required this.userName});

  final String userId;
  final String userName;

  Future<void> _onSelected(BuildContext context, WidgetRef ref, _SafetyAction action) async {
    switch (action) {
      case _SafetyAction.report:
        await ReportSheet.show(context, targetType: ReportTargetType.user, targetId: userId);
      case _SafetyAction.block:
        final confirmed = await AppFeedback.confirm(
          context,
          isDestructive: true,
          icon: Icons.block_rounded,
          title: 'Bloquer $userName ?',
          message: 'Vous ne pourrez plus échanger de messages. '
              'Vous pourrez le débloquer depuis vos paramètres.',
          confirmLabel: 'Bloquer',
        );
        if (!confirmed || !context.mounted) return;
        final error = await ref.read(safetyActionsProvider).setBlocked(userId, blocked: true);
        if (!context.mounted) return;
        error == null
            ? AppFeedback.success(context, '$userName est bloqué.')
            : AppFeedback.error(context, error);
      case _SafetyAction.unblock:
        final error = await ref.read(safetyActionsProvider).setBlocked(userId, blocked: false);
        if (!context.mounted) return;
        error == null
            ? AppFeedback.success(context, '$userName est débloqué.')
            : AppFeedback.error(context, error);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final blockedByMe =
        ref.watch(relationshipProvider(userId)).valueOrNull?.blockedByMe ?? false;

    return PopupMenuButton<_SafetyAction>(
      tooltip: 'Plus d\'options',
      icon: const Icon(Icons.more_vert_rounded),
      onSelected: (action) => _onSelected(context, ref, action),
      itemBuilder: (_) => [
        const PopupMenuItem(
          value: _SafetyAction.report,
          child: ListTile(
            leading: Icon(Icons.flag_outlined),
            title: Text('Signaler'),
            contentPadding: EdgeInsets.zero,
          ),
        ),
        PopupMenuItem(
          value: blockedByMe ? _SafetyAction.unblock : _SafetyAction.block,
          child: ListTile(
            leading: Icon(blockedByMe ? Icons.lock_open_rounded : Icons.block_rounded),
            title: Text(blockedByMe ? 'Débloquer' : 'Bloquer'),
            contentPadding: EdgeInsets.zero,
          ),
        ),
      ],
    );
  }
}
