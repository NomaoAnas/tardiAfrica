// lib/features/chat/domain/repositories/chat_repository.dart
import 'package:fpdart/fpdart.dart';
import '../../../../core/errors/failures.dart';
import '../entities/chat_events.dart';
import '../entities/conversation_entity.dart';
import '../entities/message_entity.dart';

abstract class ChatRepository {
  /// Récupère une conversation existante entre 2 utilisateurs (pour un voyage
  /// donné si fourni), ou en crée une nouvelle si elle n'existe pas encore.
  Future<Either<Failure, ConversationEntity>> getOrCreateConversation({
    required String userId,
    required String otherUserId,
    String? tripId,
  });

  Future<Either<Failure, List<ConversationEntity>>> getMyConversations(String userId);

  /// Total des messages non lus, toutes conversations confondues.
  Future<Either<Failure, int>> getUnreadCount();

  Future<Either<Failure, MessageEntity>> sendMessage({
    required String conversationId,
    required String senderId,
    required String content,
  });

  /// Messages les plus récents, ou ceux antérieurs à [before].
  Future<Either<Failure, MessagePage>> getMessages(String conversationId, {DateTime? before});

  /// Marque comme lus les messages recus dans la conversation
  Future<Either<Failure, void>> markAsRead(String conversationId);

  // --- Temps réel (Socket.IO) ---

  /// Flux des nouveaux messages d'une conversation.
  Stream<MessageEntity> watchMessages(String conversationId);

  /// Cesse de suivre une conversation (écran fermé).
  void leaveConversation(String conversationId);

  Stream<ReadReceipt> watchReadReceipts(String conversationId);

  Stream<TypingEvent> watchTyping(String conversationId);

  void sendTyping(String conversationId, {required bool isTyping});

  Stream<ConversationUpdate> watchConversationUpdates();

  /// Émis après une reconnexion : de quoi recharger ce qui a été manqué.
  Stream<void> watchReconnects();
}
