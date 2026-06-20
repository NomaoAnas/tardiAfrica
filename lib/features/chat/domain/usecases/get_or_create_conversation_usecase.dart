// lib/features/chat/domain/usecases/get_or_create_conversation_usecase.dart
import 'package:fpdart/fpdart.dart';
import '../../../../core/errors/failures.dart';
import '../entities/conversation_entity.dart';
import '../repositories/chat_repository.dart';

class GetOrCreateConversationUsecase {
  final ChatRepository repository;
  const GetOrCreateConversationUsecase(this.repository);

  Future<Either<Failure, ConversationEntity>> call({
    required String userId,
    required String otherUserId,
    String? tripId,
  }) {
    return repository.getOrCreateConversation(userId: userId, otherUserId: otherUserId, tripId: tripId);
  }
}