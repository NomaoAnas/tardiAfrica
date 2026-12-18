import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'api_client.dart';

/// Client HTTP unique partagé par toutes les datasources.
final apiClientProvider = Provider<ApiClient>((ref) {
  final client = ApiClient();
  ref.onDispose(client.close);
  return client;
});
