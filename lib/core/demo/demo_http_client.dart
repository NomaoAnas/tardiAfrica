import 'dart:convert';

import 'package:http/http.dart' as http;

import 'demo_bridge.dart';

/// Client HTTP du mode démo : chaque requête de [ApiClient] est servie par le
/// serveur de démonstration du navigateur au lieu de partir sur le réseau.
///
/// [ApiClient] ne voit aucune différence : il reçoit les mêmes codes HTTP et
/// le même JSON que l'API Node, et ses règles d'erreur restent valables.
class DemoHttpClient extends http.BaseClient {
  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    if (request is http.MultipartRequest) {
      return _json(request, 400, {
        'error': {'message': "L'envoi de photos n'est pas disponible dans la démo"},
      });
    }

    final raw = await request.finalize().bytesToString();
    var path = request.url.path;
    if (path.startsWith('/api/')) path = path.substring(4);

    final query = request.url.queryParameters;
    final auth = request.headers['Authorization'] ?? request.headers['authorization'];
    final bearer = auth != null && auth.startsWith('Bearer ') ? auth.substring(7) : null;

    final reply = jsonDecode(await DemoBridge.request(
      request.method,
      path,
      bearer: bearer,
      query: query.isEmpty ? null : jsonEncode(query),
      body: raw.isEmpty ? null : raw,
    )) as Map<String, dynamic>;

    DemoBridge.log('reçu ${request.method} $path ${reply['status']}');
    return _json(request, reply['status'] as int, reply['body']);
  }

  http.StreamedResponse _json(http.BaseRequest request, int status, Object? body) {
    final bytes = utf8.encode(jsonEncode(body ?? const {}));
    return http.StreamedResponse(
      Stream.value(bytes),
      status,
      contentLength: bytes.length,
      request: request,
      headers: const {'content-type': 'application/json; charset=utf-8'},
    );
  }
}
