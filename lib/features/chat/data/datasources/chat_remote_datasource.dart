// lib/features/chat/data/datasources/chat_remote_datasource.dart
import '../../../../core/network/api_client.dart';
import '../../../../core/network/socket_client.dart';
import '../../domain/entities/chat_events.dart';
import '../../domain/entities/message_entity.dart';
import '../models/conversation_model.dart';
import '../models/message_model.dart';

abstract class ChatRemoteDatasource {
  Future<ConversationModel> getOrCreateConversation({
    required String otherUserId,
    String? tripId,
  });
  Future<List<ConversationModel>> getMyConversations();
  Future<int> getUnreadCount();
  Future<MessageModel> sendMessage({
    required String conversationId,
    required String content,
  });
  Future<MessagePage> getMessages(String conversationId, {DateTime? before});
  Future<void> markAsRead(String conversationId);

  Stream<MessageModel> watchMessages(String conversationId);
  void leaveConversation(String conversationId);
  Stream<ReadReceipt> watchReadReceipts(String conversationId);
  Stream<TypingEvent> watchTyping(String conversationId);
  void sendTyping(String conversationId, {required bool isTyping});
  Stream<ConversationUpdate> watchConversationUpdates();
  Stream<void> watchReconnects();
}

class ChatRemoteDatasourceImpl implements ChatRemoteDatasource {
  final ApiClient _api;
  final SocketClient _socket;

  const ChatRemoteDatasourceImpl(this._api, this._socket);

  /// Taille d'une page de messages : assez pour remplir l'écran, assez
  /// petite pour ouvrir instantanément une longue conversation.
  static const _pageSize = 40;

  @override
  Future<ConversationModel> getOrCreateConversation({
    required String otherUserId,
    String? tripId,
  }) async {
    // L'appariement canonique des participants est fait côté serveur : deux
    // ouvertures simultanées retombent sur la même conversation.
    final json = await _api.post('/chat/conversations', body: {
      'otherUserId': otherUserId,
      'tripId': tripId,
    });
    return ConversationModel.fromJson(json['conversation'] as Map<String, dynamic>);
  }

  @override
  Future<List<ConversationModel>> getMyConversations() async {
    final json = await _api.get('/chat/conversations');
    final raw = (json['conversations'] as List?) ?? const [];
    return raw.map((e) => ConversationModel.fromJson(e as Map<String, dynamic>)).toList();
  }

  @override
  Future<int> getUnreadCount() async {
    final json = await _api.get('/chat/unread-count');
    return (json['count'] as num?)?.toInt() ?? 0;
  }

  @override
  Future<MessageModel> sendMessage({
    required String conversationId,
    required String content,
  }) async {
    final json = await _api.post(
      '/chat/conversations/$conversationId/messages',
      body: {'content': content},
    );
    return MessageModel.fromJson(json['message'] as Map<String, dynamic>);
  }

  @override
  Future<MessagePage> getMessages(String conversationId, {DateTime? before}) async {
    final json = await _api.get('/chat/conversations/$conversationId/messages', query: {
      'limit': _pageSize,
      'before': before?.toUtc().toIso8601String(),
    });
    final raw = (json['messages'] as List?) ?? const [];
    return MessagePage(
      raw.map((e) => MessageModel.fromJson(e as Map<String, dynamic>)).toList(),
      hasMore: json['hasMore'] as bool? ?? false,
    );
  }

  @override
  Future<void> markAsRead(String conversationId) async {
    await _api.patch('/chat/conversations/$conversationId/read');
  }

  /// Flux temps réel via Socket.IO. La socket diffuse les messages de toutes
  /// les conversations rejointes ; on ne garde ici que celle demandée.
  @override
  Stream<MessageModel> watchMessages(String conversationId) {
    _socket.joinConversation(conversationId);

    return _socket.messages
        .where((payload) => payload['conversationId'] == conversationId)
        .map(MessageModel.fromJson);
  }

  @override
  void leaveConversation(String conversationId) => _socket.leaveConversation(conversationId);

  @override
  Stream<ReadReceipt> watchReadReceipts(String conversationId) {
    return _socket.readReceipts
        .where((payload) => payload['conversationId'] == conversationId)
        .map((payload) => ReadReceipt(readerId: payload['readerId'] as String? ?? ''));
  }

  @override
  Stream<TypingEvent> watchTyping(String conversationId) {
    return _socket.typing
        .where((payload) => payload['conversationId'] == conversationId)
        .map((payload) => TypingEvent(
              userId: payload['userId'] as String? ?? '',
              isTyping: payload['isTyping'] as bool? ?? false,
            ));
  }

  @override
  void sendTyping(String conversationId, {required bool isTyping}) {
    _socket.sendTyping(conversationId, isTyping: isTyping);
  }

  @override
  Stream<ConversationUpdate> watchConversationUpdates() {
    return _socket.conversationUpdates.map(ConversationUpdate.fromJson);
  }

  @override
  Stream<void> watchReconnects() => _socket.reconnects;
}
