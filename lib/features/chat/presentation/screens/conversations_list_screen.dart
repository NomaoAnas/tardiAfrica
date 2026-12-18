// lib/features/chat/presentation/screens/conversations_list_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/entities/user_summary.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/widgets/app_avatar.dart';
import '../../../../core/widgets/app_skeleton.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../requests/presentation/widgets/request_card.dart';
import '../../domain/entities/conversation_entity.dart';
import '../providers/chat_providers.dart';
import 'chat_screen.dart';

class ConversationsListScreen extends ConsumerWidget {
  const ConversationsListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authNotifierProvider).user;

    if (user == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Messages')),
        body: EmptyStateView(
          icon: Icons.lock_outline_rounded,
          title: 'Connectez-vous',
          message: 'Vos échanges avec les voyageurs et les expéditeurs '
              'apparaîtront ici.',
          actionLabel: 'Se connecter',
          onAction: () => context.push('/login?redirect=/conversations'),
        ),
      );
    }

    final conversationsAsync = ref.watch(conversationsNotifierProvider);
    final notifier = ref.read(conversationsNotifierProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: const Text('Messages')),
      body: conversationsAsync.when(
        loading: () => const ListRowSkeleton(),
        error: (error, _) => ErrorStateView(
          message: 'Vos conversations n\'ont pas pu être chargées.',
          onRetry: notifier.refresh,
        ),
        data: (conversations) {
          if (conversations.isEmpty) {
            return EmptyStateView(
              icon: Icons.forum_outlined,
              title: 'Aucune conversation',
              message: 'Contactez un voyageur depuis l\'annonce de son trajet '
                  'pour démarrer un échange.',
              actionLabel: 'Parcourir les voyages',
              onAction: () => context.go('/search'),
            );
          }

          return RefreshIndicator(
            onRefresh: notifier.refresh,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
              itemCount: conversations.length,
              separatorBuilder: (_, __) => Padding(
                padding: const EdgeInsets.only(left: 76),
                child: Divider(height: 1, color: context.tokens.border),
              ),
              itemBuilder: (context, index) => _ConversationTile(
                conversation: conversations[index],
                currentUserId: user.id,
              ),
            ),
          );
        },
      ),
    );
  }
}

class _ConversationTile extends ConsumerWidget {
  const _ConversationTile({required this.conversation, required this.currentUserId});

  final ConversationEntity conversation;
  final String currentUserId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final partnerId = conversation.otherParticipant(currentUserId);
    // Le résumé embarqué par l'API suffit ; le profil n'est chargé qu'à défaut.
    final embedded = conversation.partnerOf(currentUserId);
    final partner = embedded ??
        (partnerId.isEmpty ? null : ref.watch(requestPartyProvider(partnerId)).valueOrNull);

    final name = partner?.fullName ?? 'Membre TardiAfrica';
    final unread = conversation.unreadCount;
    final isMineLast = conversation.lastSenderId == currentUserId;

    return InkWell(
      onTap: () => context.push(
        '/chat/${conversation.id}',
        extra: _partnerArgs(partnerId, partner),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        child: Row(
          children: [
            AppAvatar(
              name: name,
              imageUrl: partner?.avatarUrl,
              size: 48,
              isVerified: partner?.isVerified ?? false,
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
                          name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.texts.titleSmall?.copyWith(
                            fontWeight: unread > 0 ? FontWeight.w700 : null,
                          ),
                        ),
                      ),
                      if (conversation.lastMessageAt != null) ...[
                        const SizedBox(width: AppSpacing.sm),
                        Text(
                          _relativeTime(conversation.lastMessageAt!),
                          style: context.texts.labelSmall?.copyWith(
                            color: unread > 0 ? context.colors.primary : null,
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          conversation.lastMessage == null
                              ? 'Aucun message pour l\'instant'
                              : '${isMineLast ? 'Vous : ' : ''}${conversation.lastMessage}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.texts.bodyMedium?.copyWith(
                            color: conversation.lastMessage == null
                                ? tokens.textTertiary
                                : unread > 0
                                    ? tokens.textPrimary
                                    : tokens.textSecondary,
                            fontWeight: unread > 0 ? FontWeight.w600 : null,
                            fontStyle: conversation.lastMessage == null
                                ? FontStyle.italic
                                : FontStyle.normal,
                          ),
                        ),
                      ),
                      if (unread > 0) ...[
                        const SizedBox(width: AppSpacing.sm),
                        Badge(
                          label: Text(unread > 99 ? '99+' : '$unread'),
                          backgroundColor: context.colors.primary,
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  static ChatPartner _partnerArgs(String partnerId, UserSummary? partner) => ChatPartner(
        name: partner?.fullName ?? 'Membre TardiAfrica',
        userId: partnerId.isEmpty ? null : partnerId,
        avatarUrl: partner?.avatarUrl,
        isVerified: partner?.isVerified ?? false,
      );

  /// Horodatage court, comme dans une messagerie : l'heure aujourd'hui, le
  /// jour cette semaine, la date au-delà.
  static String _relativeTime(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(date.year, date.month, date.day);
    final days = today.difference(day).inDays;

    if (days == 0) return DateFormat('HH:mm').format(date);
    if (days == 1) return 'Hier';
    if (days < 7) return DateFormat('EEE', 'fr_FR').format(date);
    return DateFormat('d MMM', 'fr_FR').format(date);
  }
}
