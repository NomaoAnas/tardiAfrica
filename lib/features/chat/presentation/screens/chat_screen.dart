// lib/features/chat/presentation/screens/chat_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/widgets/app_avatar.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../safety/presentation/providers/safety_providers.dart';
import '../../../safety/presentation/widgets/user_safety_menu.dart';
import '../../domain/entities/message_entity.dart';
import '../providers/chat_providers.dart';

/// Interlocuteur affiché dans l'en-tête, transmis par l'écran appelant pour
/// éviter un chargement de profil.
class ChatPartner {
  const ChatPartner({required this.name, this.userId, this.avatarUrl, this.isVerified = false});

  final String name;
  final String? userId;
  final String? avatarUrl;
  final bool isVerified;
}

class ChatScreen extends ConsumerStatefulWidget {
  const ChatScreen({super.key, required this.conversationId, this.partner});

  final String conversationId;
  final ChatPartner? partner;

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final _controller = TextEditingController();
  final _scrollController = ScrollController();
  final _focusNode = FocusNode();

  bool _canSend = false;

  @override
  void initState() {
    super.initState();
    _controller.addListener(() {
      final canSend = _controller.text.trim().isNotEmpty;
      if (canSend != _canSend) setState(() => _canSend = canSend);
    });
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _controller.dispose();
    _scrollController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  /// La liste est inversée : l'historique ancien est du côté de l'extent max.
  void _onScroll() {
    final position = _scrollController.position;
    if (position.maxScrollExtent - position.pixels < 300) {
      ref.read(chatNotifierProvider(widget.conversationId).notifier).loadOlder();
    }
  }

  void _scrollToBottom() {
    if (!_scrollController.hasClients) return;
    // La liste est inversée : le bas correspond à l'offset 0.
    _scrollController.animateTo(
      0,
      duration: AppDuration.medium,
      curve: Curves.easeOut,
    );
  }

  Future<void> _send() async {
    final content = _controller.text.trim();
    if (content.isEmpty) return;

    final user = ref.read(authNotifierProvider).user;
    if (user == null) return;

    // On vide le champ tout de suite : l'envoi peut prendre une seconde et
    // laisser le texte donnerait l'impression que rien ne s'est passé.
    _controller.clear();

    final success = await ref
        .read(chatNotifierProvider(widget.conversationId).notifier)
        .sendMessage(user.id, content);

    if (!mounted) return;

    if (!success) {
      // L'envoi a échoué : on restitue le texte pour que l'utilisateur puisse
      // réessayer sans le retaper.
      _controller.text = content;
      final error = ref.read(chatNotifierProvider(widget.conversationId)).errorMessage;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error ?? "Message non envoyé")),
      );
      return;
    }

    _scrollToBottom();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(chatNotifierProvider(widget.conversationId));
    final currentUserId = ref.watch(authNotifierProvider).user?.id;
    final partner = widget.partner;
    final name = partner?.name ?? 'Conversation';
    final partnerId = partner?.userId;
    final relationship =
        partnerId == null ? null : ref.watch(relationshipProvider(partnerId)).valueOrNull;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: InkWell(
          onTap: partnerId == null ? null : () => context.push('/public-profile/$partnerId'),
          child: Row(
            children: [
              AppAvatar(
                name: name,
                imageUrl: partner?.avatarUrl,
                isVerified: partner?.isVerified ?? false,
                size: 34,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.texts.titleMedium,
                    ),
                    AnimatedSwitcher(
                      duration: AppDuration.fast,
                      child: state.partnerTyping
                          ? Text(
                              'écrit…',
                              key: const ValueKey('typing'),
                              style: context.texts.labelSmall
                                  ?.copyWith(color: context.colors.primary),
                            )
                          : const SizedBox.shrink(key: ValueKey('idle')),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        actions: [
          if (partnerId != null) UserSafetyMenu(userId: partnerId, userName: name),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: Builder(
              builder: (context) {
                if (state.isLoading && state.messages.isEmpty) {
                  return const LoadingView();
                }

                if (state.errorMessage != null && state.messages.isEmpty) {
                  return ErrorStateView(message: state.errorMessage!);
                }

                if (state.messages.isEmpty) {
                  return const EmptyStateView(
                    compact: true,
                    icon: Icons.waving_hand_outlined,
                    title: 'Dites bonjour',
                    message: 'Présentez votre colis ou votre trajet — '
                        'les échanges clairs se concluent plus vite.',
                  );
                }

                return _MessageList(
                  messages: state.messages,
                  currentUserId: currentUserId,
                  controller: _scrollController,
                  isLoadingOlder: state.isLoadingOlder,
                );
              },
            ),
          ),
          if (relationship != null && !relationship.canInteract)
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: AppNoticeCard(
                  tone: AppNoticeTone.warning,
                  icon: Icons.block_rounded,
                  message: relationship.blockedByMe
                      ? 'Vous avez bloqué ce membre. Débloquez-le depuis le menu '
                          'pour reprendre la conversation.'
                      : 'Ce membre ne reçoit plus vos messages.',
                ),
              ),
            )
          else
            _Composer(
              controller: _controller,
              focusNode: _focusNode,
              canSend: _canSend,
              isSending: state.isSending,
              onSend: _send,
              onChanged:
                  ref.read(chatNotifierProvider(widget.conversationId).notifier).onComposing,
            ),
        ],
      ),
    );
  }
}

/// Liste des messages, groupés par jour.
///
/// La liste est construite à l'envers (`reverse: true`) : les nouveaux
/// messages arrivent naturellement en bas sans calcul de défilement.
class _MessageList extends StatelessWidget {
  const _MessageList({
    required this.messages,
    required this.currentUserId,
    required this.controller,
    required this.isLoadingOlder,
  });

  final List<MessageEntity> messages;
  final String? currentUserId;
  final ScrollController controller;
  final bool isLoadingOlder;

  @override
  Widget build(BuildContext context) {
    final reversed = messages.reversed.toList();

    return ListView.builder(
      controller: controller,
      reverse: true,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.lg,
      ),
      itemCount: reversed.length + (isLoadingOlder ? 1 : 0),
      itemBuilder: (context, index) {
        if (index >= reversed.length) {
          return const Padding(
            padding: EdgeInsets.all(AppSpacing.md),
            child: Center(child: CircularProgressIndicator.adaptive()),
          );
        }
        final message = reversed[index];
        final isMine = message.senderId == currentUserId;

        // `index + 1` est le message précédent dans le temps : on affiche la
        // date quand on change de journée.
        final previous = index + 1 < reversed.length ? reversed[index + 1] : null;
        final showDate = previous == null || !_sameDay(previous.createdAt, message.createdAt);

        // Messages consécutifs du même auteur : on resserre l'espacement.
        final next = index - 1 >= 0 ? reversed[index - 1] : null;
        final isLastOfGroup = next == null || next.senderId != message.senderId;

        return Column(
          children: [
            if (showDate) _DateSeparator(date: message.createdAt),
            _Bubble(
              message: message,
              isMine: isMine,
              showTime: isLastOfGroup,
              tightTop: previous != null &&
                  previous.senderId == message.senderId &&
                  _sameDay(previous.createdAt, message.createdAt),
            ),
          ],
        );
      },
    );
  }

  static bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
}

class _DateSeparator extends StatelessWidget {
  const _DateSeparator({required this.date});

  final DateTime date;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final isToday = now.year == date.year && now.month == date.month && now.day == date.day;
    final yesterday = now.subtract(const Duration(days: 1));
    final isYesterday =
        yesterday.year == date.year && yesterday.month == date.month && yesterday.day == date.day;

    final label = isToday
        ? "Aujourd'hui"
        : isYesterday
            ? 'Hier'
            : DateFormat('d MMMM yyyy', 'fr_FR').format(date);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.xs,
          ),
          decoration: BoxDecoration(
            color: context.tokens.surfaceMuted,
            borderRadius: AppRadius.pillAll,
          ),
          child: Text(label, style: context.texts.labelSmall),
        ),
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({
    required this.message,
    required this.isMine,
    required this.showTime,
    required this.tightTop,
  });

  final MessageEntity message;
  final bool isMine;
  final bool showTime;
  final bool tightTop;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final scheme = context.colors;

    final background = isMine ? scheme.primary : tokens.surfaceRaised;
    final foreground = isMine ? scheme.onPrimary : tokens.textPrimary;
    final metaColor = isMine ? scheme.onPrimary.withValues(alpha: 0.75) : tokens.textTertiary;

    // Le coin côté auteur reste peu arrondi : l'origine du message se lit
    // d'un coup d'œil, même sans couleur.
    final radius = BorderRadius.only(
      topLeft: const Radius.circular(AppRadius.lg),
      topRight: const Radius.circular(AppRadius.lg),
      bottomLeft: Radius.circular(isMine ? AppRadius.lg : AppRadius.xs),
      bottomRight: Radius.circular(isMine ? AppRadius.xs : AppRadius.lg),
    );

    return Padding(
      padding: EdgeInsets.only(top: tightTop ? AppSpacing.xs : AppSpacing.md),
      child: Row(
        mainAxisAlignment: isMine ? MainAxisAlignment.end : MainAxisAlignment.start,
        children: [
          Flexible(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: MediaQuery.sizeOf(context).width * 0.76,
              ),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.lg,
                  vertical: AppSpacing.md,
                ),
                decoration: BoxDecoration(
                  color: background,
                  borderRadius: radius,
                  border: isMine ? null : Border.all(color: tokens.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      message.content,
                      style: context.texts.bodyLarge?.copyWith(color: foreground, height: 1.4),
                    ),
                    if (showTime) ...[
                      const SizedBox(height: AppSpacing.xs),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            DateFormat('HH:mm').format(message.createdAt),
                            style: context.texts.labelSmall?.copyWith(
                              color: metaColor,
                              fontSize: 10.5,
                            ),
                          ),
                          // Coches de lecture, sur nos propres messages.
                          if (isMine) ...[
                            const SizedBox(width: 3),
                            Icon(
                              message.isRead ? Icons.done_all_rounded : Icons.done_rounded,
                              size: 13,
                              semanticLabel: message.isRead ? 'Lu' : 'Envoyé',
                              color: message.isRead ? scheme.onPrimary : metaColor,
                            ),
                          ],
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Composer extends StatelessWidget {
  const _Composer({
    required this.controller,
    required this.focusNode,
    required this.canSend,
    required this.isSending,
    required this.onSend,
    required this.onChanged,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final bool canSend;
  final bool isSending;
  final VoidCallback onSend;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return Container(
      decoration: BoxDecoration(
        color: tokens.surfaceRaised,
        border: Border(top: BorderSide(color: tokens.border)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: TextField(
                  controller: controller,
                  focusNode: focusNode,
                  onChanged: onChanged,
                  // Même limite que le serveur, sans afficher de compteur.
                  maxLength: 4000,
                  buildCounter: (_, {required currentLength, required isFocused, maxLength}) =>
                      null,
                  minLines: 1,
                  maxLines: 5,
                  textCapitalization: TextCapitalization.sentences,
                  textInputAction: TextInputAction.newline,
                  keyboardType: TextInputType.multiline,
                  style: context.texts.bodyLarge,
                  decoration: InputDecoration(
                    hintText: 'Écrire un message…',
                    fillColor: tokens.surfaceMuted,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                      vertical: AppSpacing.md,
                    ),
                    border: const OutlineInputBorder(
                      borderRadius: AppRadius.xlAll,
                      borderSide: BorderSide.none,
                    ),
                    enabledBorder: const OutlineInputBorder(
                      borderRadius: AppRadius.xlAll,
                      borderSide: BorderSide.none,
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: AppRadius.xlAll,
                      borderSide: BorderSide(color: context.colors.primary, width: 1.4),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              _SendButton(enabled: canSend, isSending: isSending, onPressed: onSend),
            ],
          ),
        ),
      ),
    );
  }
}

class _SendButton extends StatelessWidget {
  const _SendButton({required this.enabled, required this.isSending, required this.onPressed});

  final bool enabled;
  final bool isSending;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colors;
    final active = enabled && !isSending;

    return AnimatedContainer(
      duration: AppDuration.fast,
      width: 46,
      height: 46,
      decoration: BoxDecoration(
        color: active ? scheme.primary : context.tokens.surfaceMuted,
        shape: BoxShape.circle,
      ),
      child: Material(
        color: Colors.transparent,
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: active ? onPressed : null,
          child: Center(
            child: isSending
                ? SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      color: scheme.onPrimary,
                    ),
                  )
                : Icon(
                    Icons.arrow_upward_rounded,
                    size: 21,
                    color: active ? scheme.onPrimary : context.tokens.textTertiary,
                  ),
          ),
        ),
      ),
    );
  }
}
