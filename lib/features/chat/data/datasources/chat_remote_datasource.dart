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

  /// Ordonne les 2 IDs de façon canonique (toujours le même ordre peu
  /// importe qui initie la conversation), pour éviter les doublons.
  (String, String) _canonicalPair(String idA, String idB) {
    return idA.compareTo(idB) <= 0 ? (idA, idB) : (idB, idA);
  }

  @override
  Future<ConversationModel> getOrCreateConversation({
    required String userId,
    required String otherUserId,
    String? tripId,
  }) async {
    try {
      final (p1, p2) = _canonicalPair(userId, otherUserId);

      final queries = <String>[
        Query.equal('participant1Id', p1),
        Query.equal('participant2Id', p2),
        Query.limit(1),
      ];
      if (tripId != null) {
        queries.add(Query.equal('tripId', tripId));
      }

      final existing = await databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.conversationsCollection,
        queries: queries,
      );

      if (existing.documents.isNotEmpty) {
        final doc = existing.documents.first;
        return ConversationModel.fromMap(doc.$id, doc.data);
      }

      final doc = await databases.createDocument(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.conversationsCollection,
        documentId: ID.unique(),
        data: {
          'participant1Id': p1,
          'participant2Id': p2,
          'tripId': tripId,
          'lastMessage': null,
          'lastMessageAt': null,
          'createdAt': DateTime.now().toIso8601String(),
        },
        permissions: [
          // ✅ Lecture pour tous les utilisateurs connectés
          'read("users")',
          // ✅ Mise à jour pour tous les utilisateurs connectés
          'update("users")',
          // ✅ Suppression pour tous les utilisateurs connectés
          'delete("users")',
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
          Query.or([
            Query.equal('participant1Id', userId),
            Query.equal('participant2Id', userId),
          ]),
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
      final participants = [convDoc.data['participant1Id'] as String, convDoc.data['participant2Id'] as String];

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
          // ✅ Lecture pour tous les utilisateurs connectés
          'read("users")',
          // ✅ Mise à jour pour tous les utilisateurs connectés
          'update("users")',
        ],
      );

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