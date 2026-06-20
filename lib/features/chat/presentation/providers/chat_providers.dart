// lib/features/chat/presentation/providers/chat_providers.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/network/appwrite_client.dart';
import '../../data/datasources/chat_remote_datasource.dart';
import '../../data/repositories/chat_repository_impl.dart';
import '../../domain/entities/conversation_entity.dart';
import '../../domain/entities/message_entity.dart';
import '../../domain/repositories/chat_repository.dart';
import '../../domain/usecases/get_messages_usecase.dart';
import '../../domain/usecases/get_my_conversations_usecase.dart';
import '../../domain/usecases/get_or_create_conversation_usecase.dart';
import '../../domain/usecases/send_message_usecase.dart';
import '../../domain/usecases/watch_messages_usecase.dart';

// --- Infrastructure ---
final chatRemoteDatasourceProvider = Provider<ChatRemoteDatasource>((ref) {
  return ChatRemoteDatasourceImpl(AppwriteClientProvider.databases, AppwriteClientProvider.realtime);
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

// --- Liste des conversations ---
final myConversationsProvider = FutureProvider.autoDispose<List<ConversationEntity>>((ref) async {
  final usecase = ref.watch(getMyConversationsUsecaseProvider);
  // Le userId doit être fourni par l'écran via .family si besoin, ici on
  // suppose un accès via authNotifierProvider dans l'écran (voir ci-dessous)
  throw UnimplementedError();
});

/// Provider paramétré par userId pour charger les conversations
final myConversationsByUserProvider =
    FutureProvider.autoDispose.family<List<ConversationEntity>, String>((ref, userId) async {
  final usecase = ref.watch(getMyConversationsUsecaseProvider);
  final result = await usecase(userId);
  return result.fold(
    (failure) => throw Exception(failure.message),
    (conversations) => conversations,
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
  final String? errorMessage;

  const ChatState({
    this.messages = const [],
    this.isLoading = false,
    this.isSending = false,
    this.errorMessage,
  });

  ChatState copyWith({
    List<MessageEntity>? messages,
    bool? isLoading,
    bool? isSending,
    String? errorMessage,
    bool clearError = false,
  }) {
    return ChatState(
      messages: messages ?? this.messages,
      isLoading: isLoading ?? this.isLoading,
      isSending: isSending ?? this.isSending,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class ChatNotifier extends StateNotifier<ChatState> {
  final GetMessagesUsecase _getMessages;
  final SendMessageUsecase _sendMessage;
  final WatchMessagesUsecase _watchMessages;
  final String conversationId;

  ChatNotifier({
    required GetMessagesUsecase getMessages,
    required SendMessageUsecase sendMessage,
    required WatchMessagesUsecase watchMessages,
    required this.conversationId,
  })  : _getMessages = getMessages,
        _sendMessage = sendMessage,
        _watchMessages = watchMessages,
        super(const ChatState()) {
    _loadMessages();
    _subscribeToRealtime();
  }

  Future<void> _loadMessages() async {
    state = state.copyWith(isLoading: true, clearError: true);
    final result = await _getMessages(conversationId);
    result.fold(
      (failure) => state = state.copyWith(isLoading: false, errorMessage: failure.message),
      (messages) => state = state.copyWith(isLoading: false, messages: messages),
    );
  }

  void _subscribeToRealtime() {
    _watchMessages(conversationId).listen((message) {
      // Évite les doublons si le message vient d'être ajouté localement après envoi
      if (state.messages.any((m) => m.id == message.id)) return;
      state = state.copyWith(messages: [...state.messages, message]);
    });
  }

  Future<bool> sendMessage(String senderId, String content) async {
    if (content.trim().isEmpty) return false;
    state = state.copyWith(isSending: true, clearError: true);
    final result = await _sendMessage(conversationId: conversationId, senderId: senderId, content: content.trim());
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
    conversationId: conversationId,
  );
});