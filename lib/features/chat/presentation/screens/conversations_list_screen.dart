// lib/features/chat/presentation/screens/conversations_list_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../profile/presentation/providers/profile_providers.dart';
import '../../domain/entities/conversation_entity.dart';
import '../providers/chat_providers.dart';

class ConversationsListScreen extends ConsumerWidget {
  const ConversationsListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authNotifierProvider).user;
    if (user == null) {
      return const Scaffold(body: Center(child: Text("Connectez-vous pour voir vos messages")));
    }

    final conversationsAsync = ref.watch(myConversationsByUserProvider(user.id));

    return Scaffold(
      appBar: AppBar(title: const Text('Messages')),
      body: conversationsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Erreur : $e')),
        data: (conversations) {
          if (conversations.isEmpty) {
            return const Center(child: Text("Aucune conversation pour le moment"));
          }
          return ListView.separated(
            itemCount: conversations.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final conversation = conversations[index];
              final otherUserId = conversation.otherParticipant(user.id);
              return _ConversationTile(conversation: conversation, otherUserId: otherUserId);
            },
          );
        },
      ),
    );
  }
}

class _ConversationTile extends ConsumerWidget {
  final ConversationEntity conversation;
  final String otherUserId;

  const _ConversationTile({required this.conversation, required this.otherUserId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final otherProfileAsync = ref.watch(_otherProfileProvider(otherUserId));

    return otherProfileAsync.when(
      loading: () => const ListTile(title: Text('Chargement...')),
      error: (_, __) => const SizedBox.shrink(),
      data: (profile) => ListTile(
        leading: CircleAvatar(
          backgroundColor: AppColors.primary.withValues(alpha: 0.15),
          backgroundImage: profile.avatarUrl != null ? NetworkImage(profile.avatarUrl!) : null,
          child: profile.avatarUrl == null
              ? Text(profile.fullName.isNotEmpty ? profile.fullName[0].toUpperCase() : '?')
              : null,
        ),
        title: Text(profile.fullName),
        subtitle: Text(
          conversation.lastMessage ?? 'Démarrer la conversation',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        onTap: () => context.push('/chat/${conversation.id}', extra: profile.fullName),
      ),
    );
  }
}

final _otherProfileProvider = FutureProvider.family((ref, String userId) async {
  final usecase = ref.watch(getProfileUsecaseProvider);
  final result = await usecase(userId);
  return result.fold(
    (failure) => throw Exception(failure.message),
    (profile) => profile,
  );
});