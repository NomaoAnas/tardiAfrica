import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:tardiafrica/core/network/api_client.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('un GET se termine et deux GET identiques partagent la requête', () async {
    var calls = 0;
    final api = ApiClient(
      httpClient: MockClient((request) async {
        calls++;
        return http.Response(jsonEncode({'ok': true}), 200,
            headers: {'content-type': 'application/json'});
      }),
    );

    final results = await Future.wait([api.get('/trips'), api.get('/trips')])
        .timeout(const Duration(seconds: 2));

    expect(results.first['ok'], isTrue);
    expect(calls, 1);

    // La requête terminée ne reste pas en mémoire : un nouvel appel repart.
    await api.get('/trips').timeout(const Duration(seconds: 2));
    expect(calls, 2);
  });
}
