// lib/features/notifications/presentation/screens/notifications_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_enums.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_skeleton.dart';
import '../../../../core/widgets/state_views.dart';
import '../../domain/entities/app_notification.dart';
import '../providers/notification_providers.dart';

class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => ref.read(notificationsNotifierProvider.notifier).refresh(),
    );
  }

  void _open(AppNotification notification) {
    ref.read(notificationsNotifierProvider.notifier).markRead(notification);
    final route = notification.route;
    if (route != null) context.push(route);
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(notificationsNotifierProvider);
    final notifier = ref.read(notificationsNotifierProvider.notifier);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          if (state.unreadCount > 0)
            TextButton(
              onPressed: notifier.markAllRead,
              child: const Text('Tout lire'),
            ),
          const SizedBox(width: AppSpacing.sm),
        ],
      ),
      body: Builder(
        builder: (context) {
          if (!state.hasLoaded && state.isLoading) return const ListRowSkeleton();

          if (!state.hasLoaded && state.errorMessage != null) {
            return ErrorStateView(message: state.errorMessage!, onRetry: notifier.refresh);
          }

          if (state.items.isEmpty) {
            return const EmptyStateView(
              icon: Icons.notifications_none_rounded,
              title: 'Rien de neuf',
              message: 'Vous serez prévenu ici à chaque étape de vos colis : '
                  'acceptation, prise en charge, livraison.',
            );
          }

          return RefreshIndicator(
            onRefresh: notifier.refresh,
            child: NotificationListener<ScrollNotification>(
              onNotification: (n) {
                if (n.metrics.extentAfter < 300) notifier.loadMore();
                return false;
              },
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                itemCount: state.items.length + (state.isLoadingMore ? 1 : 0),
                separatorBuilder: (_, __) => Padding(
                  padding: const EdgeInsets.only(left: 72),
                  child: Divider(height: 1, color: context.tokens.border),
                ),
                itemBuilder: (context, index) {
                  if (index >= state.items.length) {
                    return const Padding(
                      padding: EdgeInsets.all(AppSpacing.lg),
                      child: Center(child: CircularProgressIndicator.adaptive()),
                    );
                  }
                  final notification = state.items[index];
                  return _NotificationTile(
                    notification: notification,
                    onTap: () => _open(notification),
                  );
                },
              ),
            ),
          );
        },
      ),
    );
  }
}

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({required this.notification, required this.onTap});

  final AppNotification notification;
  final VoidCallback onTap;

  (IconData, Color, Color) _visual(BuildContext context) {
    final t = context.tokens;
    return switch (notification.type) {
      NotificationType.requestNew => (Icons.inventory_2_outlined, t.info, t.infoSurface),
      NotificationType.requestAccepted => (Icons.handshake_outlined, t.success, t.successSurface),
      NotificationType.requestInTransit => (Icons.local_shipping_outlined, t.info, t.infoSurface),
      NotificationType.requestDelivered => (Icons.task_alt_rounded, t.success, t.successSurface),
      NotificationType.requestRejected ||
      NotificationType.requestCancelled =>
        (Icons.block_rounded, t.danger, t.dangerSurface),
      NotificationType.reviewReceived => (Icons.star_rounded, t.warning, t.warningSurface),
      NotificationType.verificationApproved => (Icons.verified_rounded, t.success, t.successSurface),
      NotificationType.verificationRejected => (Icons.gpp_bad_outlined, t.danger, t.dangerSurface),
      NotificationType.securityAlert => (Icons.shield_outlined, t.warning, t.warningSurface),
      NotificationType.unknown => (Icons.notifications_none_rounded, t.textSecondary, t.surfaceMuted),
    };
  }

  @override
  Widget build(BuildContext context) {
    final (icon, color, background) = _visual(context);
    final unread = !notification.isRead;

    return Material(
      color: unread ? context.colors.primaryContainer.withValues(alpha: 0.35) : Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.md),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(color: background, shape: BoxShape.circle),
                child: Icon(icon, size: 20, color: color),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            notification.title,
                            style: context.texts.titleSmall?.copyWith(
                              fontWeight: unread ? FontWeight.w700 : FontWeight.w600,
                            ),
                          ),
                        ),
                        Text(
                          Formatters.relative(notification.createdAt),
                          style: context.texts.labelSmall,
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      notification.body,
                      style: context.texts.bodySmall?.copyWith(height: 1.4),
                    ),
                  ],
                ),
              ),
              if (unread) ...[
                const SizedBox(width: AppSpacing.sm),
                Container(
                  width: 8,
                  height: 8,
                  margin: const EdgeInsets.only(top: 6),
                  decoration: BoxDecoration(
                    color: context.colors.primary,
                    shape: BoxShape.circle,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
