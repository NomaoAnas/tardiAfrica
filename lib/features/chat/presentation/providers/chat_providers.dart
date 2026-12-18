// lib/features/chat/presentation/providers/chat_providers.dart
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/network/network_providers.dart';
import '../../../../core/network/socket_client.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../data/datasources/chat_remote_datasource.dart';
import '../../data/repositories/chat_repository_impl.dart';
import '../../domain/entities/chat_events.dart';
import '../../domain/entities/conversation_entity.dart';
import '../../domain/entities/message_entity.dart';
import '../../domain/repositories/chat_repository.dart';
import '../../domain/usecases/chat_realtime_usecases.dart';
import '../../domain/usecases/get_messages_usecase.dart';
import '../../domain/usecases/get_my_conversations_usecase.dart';
import '../../domain/usecases/get_or_create_conversation_usecase.dart';
import '../../domain/usecases/mark_conversation_read_usecase.dart';
import '../../domain/usecases/send_message_usecase.dart';
import '../../domain/usecases/watch_messages_usecase.dart';

// --- Infrastructure ---
final chatRemoteDatasourceProvider = Provider<ChatRemoteDatasource>((ref) {
  return ChatRemoteDatasourceImpl(ref.watch(apiClientProvider), SocketClient.instance);
});

final chatRepositoryProvider = Provider<ChatRepository>((ref) {
  return ChatRepositoryImpl(ref.watch(chatRemoteDatasourceProvider));
});

// --- Usecases ---
final getOrCreateConversationUsecaseProvider =
    Provider((ref) => GetOrCreateConversationUsecase(ref.watch(chatRepositoryProvider)));
final getMyConversationsUsecaseProvider =
    Provider((ref) => GetMyConversationsUsecase(ref.watch(chatRepositoryProvider)));
final sendMessageUsecaseProvider = Provider((ref) => SendMessageUsecase(ref.watch(chatRepositoryProvider)));
final getMessagesUsecaseProvider = Provider((ref) => GetMessagesUsecase(ref.watch(chatRepositoryProvider)));
final watchMessagesUsecaseProvider = Provider((ref) => WatchMessagesUsecase(ref.watch(chatRepositoryProvider)));
final markConversationReadUsecaseProvider =
    Provider((ref) => MarkConversationReadUsecase(ref.watch(chatRepositoryProvider)));
final getUnreadMessagesCountUsecaseProvider =
    Provider((ref) => GetUnreadMessagesCountUsecase(ref.watch(chatRepositoryProvider)));
final chatPresenceUsecaseProvider =
    Provider((ref) => ChatPresenceUsecase(ref.watch(chatRepositoryProvider)));

// --- Liste des conversations ---

/// Conversations du membre connecté, tenues à jour par la socket.
///
/// Un nouveau message ne déclenche pas de rechargement : la conversation
/// concernée est modifiée sur place et remonte en tête de liste. On ne
/// recharge que pour une conversation inconnue ou après une reconnexion.
class ConversationsNotifier extends StateNotifier<AsyncValue<List<ConversationEntity>>> {
  ConversationsNotifier({
    required GetMyConversationsUsecase getConversations,
    required ChatPresenceUsecase presence,
    required String? userId,
  })  : _getConversations = getConversations,
        _userId = userId,
        super(const AsyncValue.loading()) {
    if (userId == null) {
      state = const AsyncValue.data([]);
      return;
    }
    _subscriptions.addAll([
      presence.conversationUpdates().listen(_onUpdate),
      presence.reconnects().listen((_) => refresh()),
    ]);
    refresh();
  }

  final GetMyConversationsUsecase _getConversations;
  final String? _userId;
  final List<StreamSubscription<dynamic>> _subscriptions = [];

  Future<void> refresh() async {
    final userId = _userId;
    if (userId == null) return;
    final result = await _getConversations(userId);
    if (!mounted) return;
    result.fold(
      (failure) {
        // Une liste déjà affichée reste visible si le rafraîchissement échoue.
        if (!state.hasValue) state = AsyncValue.error(failure.message, StackTrace.current);
      },
      (conversations) => state = AsyncValue.data(conversations),
    );
  }

  void _onUpdate(ConversationUpdate update) {
    final current = state.valueOrNull;
    if (current == null) return;

    final index = current.indexWhere((c) => c.id == update.conversationId);
    if (index == -1) {
      refresh();
      return;
    }

    final updated = current[index].copyWith(
      lastMessage: update.lastMessage,
      lastMessageAt: update.lastMessageAt,
      lastSenderId: update.lastSenderId,
      unreadCount: update.unreadCount,
    );
    final list = [...current]..removeAt(index);
    // Seul un nouveau message fait remonter la conversation.
    if (update.lastMessageAt != null) {
      list.insert(0, updated);
    } else {
      list.insert(index, updated);
    }
    state = AsyncValue.data(list);
  }

  @override
  void dispose() {
    for (final subscription in _subscriptions) {
      subscription.cancel();
    }
    super.dispose();
  }
}

final conversationsNotifierProvider =
    StateNotifierProvider<ConversationsNotifier, AsyncValue<List<ConversationEntity>>>((ref) {
  return ConversationsNotifier(
    getConversations: ref.watch(getMyConversationsUsecaseProvider),
    presence: ref.watch(chatPresenceUsecaseProvider),
    userId: ref.watch(authNotifierProvider.select((s) => s.user?.id)),
  );
});

/// Nombre total de messages non lus, pour le badge de l'onglet Messages.
///
/// Recalculé côté serveur (une agrégation légère) après chaque événement,
/// avec un léger délai pour absorber une rafale de messages.
class UnreadMessagesNotifier extends StateNotifier<int> {
  UnreadMessagesNotifier({
    required GetUnreadMessagesCountUsecase getCount,
    required ChatPresenceUsecase presence,
    required bool enabled,
  })  : _getCount = getCount,
        super(0) {
    if (!enabled) return;
    _subscriptions.addAll([
      presence.conversationUpdates().listen((_) => _scheduleRefresh()),
      presence.reconnects().listen((_) => _scheduleRefresh()),
    ]);
    refresh();
  }

  final GetUnreadMessagesCountUsecase _getCount;
  final List<StreamSubscription<dynamic>> _subscriptions = [];
  Timer? _debounce;

  void _scheduleRefresh() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), refresh);
  }

  Future<void> refresh() async {
    final result = await _getCount();
    if (!mounted) return;
    result.fold((_) {}, (count) => state = count);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    for (final subscription in _subscriptions) {
      subscription.cancel();
    }
    super.dispose();
  }
}

final unreadMessagesCountProvider = StateNotifierProvider<UnreadMessagesNotifier, int>((ref) {
  final userId = ref.watch(authNotifierProvider.select((s) => s.user?.id));
  return UnreadMessagesNotifier(
    getCount: ref.watch(getUnreadMessagesCountUsecaseProvider),
    presence: ref.watch(chatPresenceUsecaseProvider),
    enabled: userId != null,
  );
});

/// Ouvre (ou crée) une conversation avec un autre utilisateur
final conversationProvider = FutureProvider.autoDispose
    .family<ConversationEntity, ({String userId, String otherUserId, String? tripId})>((ref, params) async {
  final usecase = ref.watch(getOrCreateConversationUsecaseProvider);
  final result =
      await usecase(userId: params.userId, otherUserId: params.otherUserId, tripId: params.tripId);
  return result.fold(
    (failure) => throw Exception(failure.message),
    (conversation) => conversation,
  );
});

// --- État d'une conversation ouverte (messages + envoi + realtime) ---
class ChatState {
  final List<MessageEntity> messages;
  final bool isLoading;
  final bool isSending;
  final bool isLoadingOlder;
  final bool hasOlder;
  final bool partnerTyping;
  final String? errorMessage;

  const ChatState({
    this.messages = const [],
    this.isLoading = false,
    this.isSending = false,
    this.isLoadingOlder = false,
    this.hasOlder = false,
    this.partnerTyping = false,
    this.errorMessage,
  });

  ChatState copyWith({
    List<MessageEntity>? messages,
    bool? isLoading,
    bool? isSending,
    bool? isLoadingOlder,
    bool? hasOlder,
    bool? partnerTyping,
    String? errorMessage,
    bool clearError = false,
  }) {
    return ChatState(
      messages: messages ?? this.messages,
      isLoading: isLoading ?? this.isLoading,
      isSending: isSending ?? this.isSending,
      isLoadingOlder: isLoadingOlder ?? this.isLoadingOlder,
      hasOlder: hasOlder ?? this.hasOlder,
      partnerTyping: partnerTyping ?? this.partnerTyping,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class ChatNotifier extends StateNotifier<ChatState> {
  final GetMessagesUsecase _getMessages;
  final SendMessageUsecase _sendMessage;
  final WatchMessagesUsecase _watchMessages;
  final MarkConversationReadUsecase _markAsRead;
  final ChatPresenceUsecase _presence;
  final String conversationId;
  final String? currentUserId;

  final List<StreamSubscription<dynamic>> _subscriptions = [];
  Timer? _typingIdle;
  Timer? _partnerTypingTimeout;
  bool _typingSent = false;

  ChatNotifier({
    required GetMessagesUsecase getMessages,
    required SendMessageUsecase sendMessage,
    required WatchMessagesUsecase watchMessages,
    required MarkConversationReadUsecase markAsRead,
    required ChatPresenceUsecase presence,
    required this.conversationId,
    required this.currentUserId,
  })  : _getMessages = getMessages,
        _sendMessage = sendMessage,
        _watchMessages = watchMessages,
        _markAsRead = markAsRead,
        _presence = presence,
        super(const ChatState()) {
    _loadMessages();
    _subscribeToRealtime();
  }

  Future<void> _loadMessages() async {
    state = state.copyWith(isLoading: state.messages.isEmpty, clearError: true);
    final result = await _getMessages(conversationId);
    if (!mounted) return;
    result.fold(
      (failure) => state = state.copyWith(isLoading: false, errorMessage: failure.message),
      (page) {
        state = state.copyWith(
          isLoading: false,
          messages: _merge(state.messages, page.messages),
          // Après une reconnexion, on garde la possibilité de remonter plus
          // loin si elle existait déjà.
          hasOlder: state.hasOlder || page.hasMore,
        );
        // L'ecran est ouvert : les messages recus sont, de fait, lus.
        // Echec silencieux, c'est un confort et non une operation critique.
        _markAsRead(conversationId);
      },
    );
  }

  /// Charge la page précédente quand l'utilisateur remonte l'historique.
  Future<void> loadOlder() async {
    if (!state.hasOlder || state.isLoadingOlder || state.messages.isEmpty) return;
    state = state.copyWith(isLoadingOlder: true);
    final result = await _getMessages(conversationId, before: state.messages.first.createdAt);
    if (!mounted) return;
    result.fold(
      (failure) => state = state.copyWith(isLoadingOlder: false),
      (page) => state = state.copyWith(
        isLoadingOlder: false,
        hasOlder: page.hasMore,
        messages: _merge(page.messages, state.messages),
      ),
    );
  }

  /// Fusionne deux listes sans doublon, dans l'ordre chronologique.
  static List<MessageEntity> _merge(List<MessageEntity> a, List<MessageEntity> b) {
    final byId = <String, MessageEntity>{for (final m in a) m.id: m, for (final m in b) m.id: m};
    return byId.values.toList()..sort((x, y) => x.createdAt.compareTo(y.createdAt));
  }

  void _subscribeToRealtime() {
    _subscriptions.addAll([
      _watchMessages(conversationId).listen((message) {
        // Le message qu'on vient d'envoyer nous revient aussi par la socket :
        // on ignore ceux déjà présents pour ne pas l'afficher en double.
        if (state.messages.any((m) => m.id == message.id)) return;
        final fromPartner = message.senderId != currentUserId;
        state = state.copyWith(
          messages: [...state.messages, message],
          // Un message reçu met fin à l'indicateur de saisie.
          partnerTyping: fromPartner ? false : state.partnerTyping,
        );
        // Message arrivé alors que la conversation est affichée : déjà lu.
        if (fromPartner) _markAsRead(conversationId);
      }),
      // L'interlocuteur a lu : nos messages passent en « lu ».
      _presence.readReceipts(conversationId).listen((receipt) {
        if (receipt.readerId == currentUserId) return;
        state = state.copyWith(
          messages: [
            for (final m in state.messages)
              if (m.senderId == currentUserId && !m.isRead) m.markRead() else m,
          ],
        );
      }),
      _presence.typing(conversationId).listen((event) {
        if (event.userId == currentUserId) return;
        _partnerTypingTimeout?.cancel();
        state = state.copyWith(partnerTyping: event.isTyping);
        // Filet de sécurité si l'événement « a fini d'écrire » se perd.
        if (event.isTyping) {
          _partnerTypingTimeout = Timer(const Duration(seconds: 6), () {
            if (mounted) state = state.copyWith(partnerTyping: false);
          });
        }
      }),
      // Des messages ont pu arriver pendant la coupure.
      _presence.reconnects().listen((_) => _loadMessages()),
    ]);
  }

  /// À appeler à chaque frappe. N'émet qu'au début et à la fin de la saisie,
  /// pas à chaque caractère.
  void onComposing(String text) {
    if (text.trim().isEmpty) {
      _stopTyping();
      return;
    }
    if (!_typingSent) {
      _typingSent = true;
      _presence.sendTyping(conversationId, isTyping: true);
    }
    _typingIdle?.cancel();
    _typingIdle = Timer(const Duration(seconds: 3), _stopTyping);
  }

  void _stopTyping() {
    _typingIdle?.cancel();
    if (!_typingSent) return;
    _typingSent = false;
    _presence.sendTyping(conversationId, isTyping: false);
  }

  @override
  void dispose() {
    // Sans cela, les souscriptions survivraient à la fermeture de l'écran et
    // continueraient d'écrire dans un notifier détruit.
    _stopTyping();
    _partnerTypingTimeout?.cancel();
    for (final subscription in _subscriptions) {
      subscription.cancel();
    }
    _presence.leave(conversationId);
    super.dispose();
  }

  Future<bool> sendMessage(String senderId, String content) async {
    if (content.trim().isEmpty) return false;
    _stopTyping();
    state = state.copyWith(isSending: true, clearError: true);
    final result = await _sendMessage(conversationId: conversationId, senderId: senderId, content: content.trim());
    if (!mounted) return result.isRight();
    return result.fold(
      (failure) {
        state = state.copyWith(isSending: false, errorMessage: failure.message);
        return false;
      },
      (message) {
        if (!state.messages.any((m) => m.id == message.id)) {
          state = state.copyWith(isSending: false, messages: [...state.messages, message]);
        } else {
          state = state.copyWith(isSending: false);
        }
        return true;
      },
    );
  }
}

final chatNotifierProvider =
    StateNotifierProvider.autoDispose.family<ChatNotifier, ChatState, String>((ref, conversationId) {
  return ChatNotifier(
    getMessages: ref.watch(getMessagesUsecaseProvider),
    sendMessage: ref.watch(sendMessageUsecaseProvider),
    watchMessages: ref.watch(watchMessagesUsecaseProvider),
    markAsRead: ref.watch(markConversationReadUsecaseProvider),
    presence: ref.watch(chatPresenceUsecaseProvider),
    conversationId: conversationId,
    currentUserId: ref.read(authNotifierProvider).user?.id,
  );
});
