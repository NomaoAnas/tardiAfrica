import 'package:appwrite/appwrite.dart';

/// Centralise la configuration Appwrite : endpoint, projet, IDs des
/// collections/buckets. À adapter avec tes vraies valeurs de console Appwrite.
class AppwriteConstants {
  AppwriteConstants._();

  static const String endpoint = 'https://nyc.cloud.appwrite.io/v1';
  static const String projectId = '694bfb010023a8b1c45d';
  static const String databaseId = 'TardiData2003';

  // Collections
  static const String usersCollection = 'userTardi9999';
  static const String tripsCollection = 'tripsTardi9693';
  static const String requestsCollection = 'package_requestsTardi2000';
  static const String verificationRequestsCollection = 'verification_requestsTardi';
  static const String reviewsCollection = 'reviews';
  static const String conversationsCollection = 'conversationTardi1946';
  static const String messagesCollection = 'Tardimessages2026';
  static const String notificationsCollection = 'notifications';
  static const String reportsCollection = 'reports';


  // Storage buckets
  static const String avatarsBucket = '6a3b522200128be3958d';
  static const String packageImagesBucket = 'packageImagesTardi';
  static const String verificationDocsBucket = 'verification_documentsTardi';
}

/// Fournit des instances uniques (singleton) des services Appwrite utilisés
/// dans toute l'application.
class AppwriteClientProvider {
  AppwriteClientProvider._();

  static final Client client = Client()
      .setEndpoint(AppwriteConstants.endpoint)
      .setProject(AppwriteConstants.projectId)
      .setSelfSigned(status: true); // à retirer en production avec un vrai certificat

  static final Account account = Account(client);
  static final Databases databases = Databases(client);
  static final Storage storage = Storage(client);
  static final Realtime realtime = Realtime(client);
}