// lib/features/chat/domain/repositories/chat_repository.dart
import 'package:fpdart/fpdart.dart';
import '../../../../core/errors/failures.dart';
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

  Future<Either<Failure, MessageEntity>> sendMessage({
    required String conversationId,
    required String senderId,
    required String content,
  });

  Future<Either<Failure, List<MessageEntity>>> getMessages(String conversationId);

  /// Flux temps réel des nouveaux messages d'une conversation (Appwrite Realtime)
  Stream<MessageEntity> watchMessages(String conversationId);
}