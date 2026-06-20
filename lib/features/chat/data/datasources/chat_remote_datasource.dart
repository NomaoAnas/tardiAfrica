// lib/features/chat/data/datasources/chat_remote_datasource.dart
import 'package:appwrite/appwrite.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../../core/network/appwrite_client.dart';
import '../models/conversation_model.dart';
import '../models/message_model.dart';

abstract class ChatRemoteDatasource {
  Future<ConversationModel> getOrCreateConversation({
    required String userId,
    required String otherUserId,
    String? tripId,
  });
  Future<List<ConversationModel>> getMyConversations(String userId);
  Future<MessageModel> sendMessage({
    required String conversationId,
    required String senderId,
    required String content,
  });
  Future<List<MessageModel>> getMessages(String conversationId);
  Stream<MessageModel> watchMessages(String conversationId);
}

class ChatRemoteDatasourceImpl implements ChatRemoteDatasource {
  final Databases databases;
  final Realtime realtime;

  const ChatRemoteDatasourceImpl(this.databases, this.realtime);

  @override
  Future<ConversationModel> getOrCreateConversation({
    required String userId,
    required String otherUserId,
    String? tripId,
  }) async {
    try {
      // Cherche une conversation existante entre ces 2 participants
      final existing = await databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.conversationsCollection,
        queries: [
          Query.contains('participantIds', userId),
          Query.limit(50),
        ],
      );

      for (final doc in existing.documents) {
        final participants = (doc.data['participantIds'] as List).map((e) => e.toString()).toList();
        final docTripId = doc.data['tripId'] as String?;
        if (participants.contains(otherUserId) && docTripId == tripId) {
          return ConversationModel.fromMap(doc.$id, doc.data);
        }
      }

      // Aucune conversation existante -> on en crée une
      final doc = await databases.createDocument(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.conversationsCollection,
        documentId: ID.unique(),
        data: {
          'participantIds': [userId, otherUserId],
          'tripId': tripId,
          'lastMessage': null,
          'lastMessageAt': null,
          'createdAt': DateTime.now().toIso8601String(),
        },
        permissions: [
          Permission.read(Role.user(userId)),
          Permission.read(Role.user(otherUserId)),
          Permission.update(Role.user(userId)),
          Permission.update(Role.user(otherUserId)),
        ],
      );
      return ConversationModel.fromMap(doc.$id, doc.data);
    } on AppwriteException catch (e) {
      throw ServerException(e.message ?? "Erreur lors de l'ouverture de la conversation");
    }
  }

  @override
  Future<List<ConversationModel>> getMyConversations(String userId) async {
    try {
      final result = await databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.conversationsCollection,
        queries: [
          Query.contains('participantIds', userId),
          Query.orderDesc('lastMessageAt'),
        ],
      );
      return result.documents.map((doc) => ConversationModel.fromMap(doc.$id, doc.data)).toList();
    } on AppwriteException catch (e) {
      throw ServerException(e.message ?? "Erreur lors du chargement des conversations");
    }
  }

  @override
  Future<MessageModel> sendMessage({
    required String conversationId,
    required String senderId,
    required String content,
  }) async {
    try {
      final convDoc = await databases.getDocument(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.conversationsCollection,
        documentId: conversationId,
      );
      final participants = (convDoc.data['participantIds'] as List).map((e) => e.toString()).toList();

      final doc = await databases.createDocument(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.messagesCollection,
        documentId: ID.unique(),
        data: {
          'conversationId': conversationId,
          'senderId': senderId,
          'content': content,
          'type': 'text',
          'isRead': false,
          'createdAt': DateTime.now().toIso8601String(),
        },
        permissions: [
          for (final p in participants) Permission.read(Role.user(p)),
          Permission.update(Role.user(senderId)),
        ],
      );

      // Met à jour le résumé de la conversation
      await databases.updateDocument(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.conversationsCollection,
        documentId: conversationId,
        data: {
          'lastMessage': content,
          'lastMessageAt': DateTime.now().toIso8601String(),
        },
      );

      return MessageModel.fromMap(doc.$id, doc.data);
    } on AppwriteException catch (e) {
      throw ServerException(e.message ?? "Erreur lors de l'envoi du message");
    }
  }

  @override
  Future<List<MessageModel>> getMessages(String conversationId) async {
    try {
      final result = await databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.messagesCollection,
        queries: [
          Query.equal('conversationId', conversationId),
          Query.orderAsc('createdAt'),
          Query.limit(200),
        ],
      );
      return result.documents.map((doc) => MessageModel.fromMap(doc.$id, doc.data)).toList();
    } on AppwriteException catch (e) {
      throw ServerException(e.message ?? "Erreur lors du chargement des messages");
    }
  }

  @override
  Stream<MessageModel> watchMessages(String conversationId) {
    final channel =
        'databases.${AppwriteConstants.databaseId}.collections.${AppwriteConstants.messagesCollection}.documents';

    final subscription = realtime.subscribe([channel]);

    return subscription.stream
        .where((event) =>
            event.events.any((e) => e.endsWith('.create')) &&
            event.payload['conversationId'] == conversationId)
        .map((event) => MessageModel.fromMap(event.payload['\$id'] as String, event.payload));
  }
}