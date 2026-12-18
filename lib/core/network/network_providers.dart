import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../demo/demo_http_client.dart';
import '../demo/demo_mode.dart';
import 'api_client.dart';

/// Client HTTP unique partagé par toutes les datasources.
final apiClientProvider = Provider<ApiClient>((ref) {
  // En mode démo, les requêtes sont servies dans le navigateur.
  final client = ApiClient(httpClient: kDemoMode ? DemoHttpClient() : null);
  ref.onDispose(client.close);
  return client;
});
