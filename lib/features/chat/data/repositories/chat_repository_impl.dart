// lib/features/chat/data/repositories/chat_repository_impl.dart
import 'package:fpdart/fpdart.dart';

import '../../../../core/errors/failures.dart';
import '../../domain/entities/chat_events.dart';
import '../../domain/entities/conversation_entity.dart';
import '../../domain/entities/message_entity.dart';
import '../../domain/repositories/chat_repository.dart';
import '../datasources/chat_remote_datasource.dart';

class ChatRepositoryImpl implements ChatRepository {
  final ChatRemoteDatasource remoteDatasource;

  const ChatRepositoryImpl(this.remoteDatasource);

  Future<Either<Failure, T>> _guard<T>(Future<T> Function() run) async {
    try {
      return Right(await run());
    } catch (error) {
      return Left(Failure.from(error));
    }
  }

  @override
  Future<Either<Failure, ConversationEntity>> getOrCreateConversation({
    required String userId,
    required String otherUserId,
    String? tripId,
  }) {
    // `userId` est déduit du token côté serveur ; il reste dans la signature
    // pour ne pas casser les appelants.
    return _guard(() => remoteDatasource.getOrCreateConversation(
          otherUserId: otherUserId,
          tripId: tripId,
        ));
  }

  @override
  Future<Either<Failure, List<ConversationEntity>>> getMyConversations(String userId) {
    return _guard(() => remoteDatasource.getMyConversations());
  }

  @override
  Future<Either<Failure, int>> getUnreadCount() => _guard(remoteDatasource.getUnreadCount);

  @override
  Future<Either<Failure, MessageEntity>> sendMessage({
    required String conversationId,
    required String senderId,
    required String content,
  }) {
    return _guard(() => remoteDatasource.sendMessage(
          conversationId: conversationId,
          content: content,
        ));
  }

  @override
  Future<Either<Failure, MessagePage>> getMessages(String conversationId, {DateTime? before}) {
    return _guard(() => remoteDatasource.getMessages(conversationId, before: before));
  }

  @override
  Future<Either<Failure, void>> markAsRead(String conversationId) {
    return _guard(() => remoteDatasource.markAsRead(conversationId));
  }

  @override
  Stream<MessageEntity> watchMessages(String conversationId) {
    return remoteDatasource.watchMessages(conversationId);
  }

  @override
  void leaveConversation(String conversationId) {
    remoteDatasource.leaveConversation(conversationId);
  }

  @override
  Stream<ReadReceipt> watchReadReceipts(String conversationId) {
    return remoteDatasource.watchReadReceipts(conversationId);
  }

  @override
  Stream<TypingEvent> watchTyping(String conversationId) {
    return remoteDatasource.watchTyping(conversationId);
  }

  @override
  void sendTyping(String conversationId, {required bool isTyping}) {
    remoteDatasource.sendTyping(conversationId, isTyping: isTyping);
  }

  @override
  Stream<ConversationUpdate> watchConversationUpdates() {
    return remoteDatasource.watchConversationUpdates();
  }

  @override
  Stream<void> watchReconnects() => remoteDatasource.watchReconnects();
}
