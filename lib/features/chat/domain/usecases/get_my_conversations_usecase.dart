// lib/features/chat/domain/usecases/get_my_conversations_usecase.dart
import 'package:fpdart/fpdart.dart';
import '../../../../core/errors/failures.dart';
import '../entities/conversation_entity.dart';
import '../repositories/chat_repository.dart';

class GetMyConversationsUsecase {
  final ChatRepository repository;
  const GetMyConversationsUsecase(this.repository);

  Future<Either<Failure, List<ConversationEntity>>> call(String userId) {
    return repository.getMyConversations(userId);
  }
}