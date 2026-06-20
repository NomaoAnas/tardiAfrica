// lib/features/chat/data/repositories/chat_repository_impl.dart
import 'package:fpdart/fpdart.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../../core/errors/failures.dart';
import '../../domain/entities/conversation_entity.dart';
import '../../domain/entities/message_entity.dart';
import '../../domain/repositories/chat_repository.dart';
import '../datasources/chat_remote_datasource.dart';

class ChatRepositoryImpl implements ChatRepository {
  final ChatRemoteDatasource remoteDatasource;

  const ChatRepositoryImpl(this.remoteDatasource);

  @override
  Future<Either<Failure, ConversationEntity>> getOrCreateConversation({
    required String userId,
    required String otherUserId,
    String? tripId,
  }) async {
    try {
      final conversation =
          await remoteDatasource.getOrCreateConversation(userId: userId, otherUserId: otherUserId, tripId: tripId);
      return Right(conversation);
    } on ServerException catch (e) {
      return Left(ServerFailure(e.message));
    } catch (_) {
      return const Left(UnknownFailure());
    }
  }

  @override
  Future<Either<Failure, List<ConversationEntity>>> getMyConversations(String userId) async {
    try {
      final conversations = await remoteDatasource.getMyConversations(userId);
      return Right(conversations);
    } on ServerException catch (e) {
      return Left(ServerFailure(e.message));
    } catch (_) {
      return const Left(UnknownFailure());
    }
  }

  @override
  Future<Either<Failure, MessageEntity>> sendMessage({
    required String conversationId,
    required String senderId,
    required String content,
  }) async {
    try {
      final message =
          await remoteDatasource.sendMessage(conversationId: conversationId, senderId: senderId, content: content);
      return Right(message);
    } on ServerException catch (e) {
      return Left(ServerFailure(e.message));
    } catch (_) {
      return const Left(UnknownFailure());
    }
  }

  @override
  Future<Either<Failure, List<MessageEntity>>> getMessages(String conversationId) async {
    try {
      final messages = await remoteDatasource.getMessages(conversationId);
      return Right(messages);
    } on ServerException catch (e) {
      return Left(ServerFailure(e.message));
    } catch (_) {
      return const Left(UnknownFailure());
    }
  }

  @override
  Stream<MessageEntity> watchMessages(String conversationId) {
    return remoteDatasource.watchMessages(conversationId);
  }
}