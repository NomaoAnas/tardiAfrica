import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';

/// Configuration de l'API Node.js.
///
/// L'URL peut être fixée au build sans toucher au code :
/// `flutter run --dart-define=API_BASE_URL=https://api.tardiafrica.com`
class ApiConfig {
  ApiConfig._();

  static const String _override = String.fromEnvironment('API_BASE_URL');

  /// Port par défaut du serveur Node (voir `server/.env`).
  static const int _devPort = 4000;

  static String get baseUrl {
    if (_override.isNotEmpty) return _stripTrailingSlash(_override);
    return _stripTrailingSlash(_devBaseUrl);
  }

  /// Racine des routes REST.
  static String get apiUrl => '$baseUrl/api';

  /// Racine du socket temps réel (même hôte que l'API).
  static String get socketUrl => baseUrl;

  /// En développement, l'hôte joignable dépend de la plateforme :
  /// l'émulateur Android ne voit pas `localhost` (c'est le sien), il faut
  /// passer par l'alias 10.0.2.2 qui pointe vers la machine hôte.
  static String get _devBaseUrl {
    if (kIsWeb) return 'http://localhost:$_devPort';
    if (Platform.isAndroid) return 'http://10.0.2.2:$_devPort';
    return 'http://localhost:$_devPort';
  }

  static String _stripTrailingSlash(String url) =>
      url.endsWith('/') ? url.substring(0, url.length - 1) : url;

  /// Délai au-delà duquel une requête est considérée comme perdue.
  static const Duration timeout = Duration(seconds: 20);
}
