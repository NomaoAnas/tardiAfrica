import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../demo/demo_mode.dart';
import '../errors/exceptions.dart';
import 'api_config.dart';
import 'token_storage.dart';

/// Client HTTP de l'API Node.js.
///
/// Il remplace les SDK `Account` / `Databases` / `Storage` d'Appwrite :
/// il attache le JWT, décode le JSON et traduit les codes HTTP en exceptions
/// du domaine (`AuthException`, `NotFoundException`, …) que les repositories
/// convertissent déjà en `Failure`.
///
/// Deux optimisations pour les réseaux mobiles :
/// - les GET identiques lancés en même temps (plusieurs widgets qui
///   chargent le même profil) partagent une seule requête ;
/// - un GET qui échoue sur une coupure réseau ou une surcharge passagère
///   (502/503/504) est retenté deux fois avec un délai croissant. Les
///   écritures ne sont jamais rejouées automatiquement : elles ne sont pas
///   forcément idempotentes.
class ApiClient {
  ApiClient({http.Client? httpClient}) : _http = httpClient ?? http.Client();

  final http.Client _http;

  /// Appelé quand l'API répond 401 : permet à la couche auth de purger la
  /// session sans que chaque datasource ait à le gérer.
  static void Function()? onUnauthorized;

  static const _retryDelays = [Duration(milliseconds: 400), Duration(milliseconds: 1200)];

  final Map<String, Future<Map<String, dynamic>>> _inFlight = {};

  Uri _uri(String path, [Map<String, dynamic>? query]) {
    final cleanPath = path.startsWith('/') ? path : '/$path';
    final params = query?.entries
        .where((e) => e.value != null)
        .map((e) => MapEntry(e.key, '${e.value}'));

    return Uri.parse('${ApiConfig.apiUrl}$cleanPath').replace(
      queryParameters: params == null || params.isEmpty ? null : Map.fromEntries(params),
    );
  }

  Future<Map<String, String>> _headers({bool json = true}) async {
    final token = await TokenStorage.read();
    return {
      if (json) 'Content-Type': 'application/json; charset=utf-8',
      'Accept': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  Future<Map<String, dynamic>> get(String path, {Map<String, dynamic>? query}) {
    final uri = _uri(path, query);
    final key = uri.toString();

    final pending = _inFlight[key];
    if (pending != null) return pending;

    final future = _withRetry(
      () => _send(() async => _http.get(uri, headers: await _headers(json: false))),
    ).whenComplete(() {
      // Bloc et non `=>` : `remove` renvoie ce même Future, et whenComplete
      // attendrait alors la fin de la requête… qui l'attend elle-même.
      _inFlight.remove(key);
    });

    _inFlight[key] = future;
    return future;
  }

  Future<Map<String, dynamic>> post(String path, {Map<String, dynamic>? body}) {
    return _send(() async => _http.post(
          _uri(path),
          headers: await _headers(),
          body: jsonEncode(body ?? const {}),
        ));
  }

  Future<Map<String, dynamic>> patch(String path, {Map<String, dynamic>? body}) {
    return _send(() async => _http.patch(
          _uri(path),
          headers: await _headers(),
          body: jsonEncode(body ?? const {}),
        ));
  }

  Future<Map<String, dynamic>> delete(String path) {
    return _send(() async => _http.delete(_uri(path), headers: await _headers(json: false)));
  }

  /// Contenu binaire authentifié (documents consultés par la modération).
  Future<Uint8List> getBytes(String path) async {
    late final http.Response response;
    try {
      response = await _http
          .get(_uri(path), headers: await _headers(json: false))
          .timeout(ApiConfig.timeout);
    } on TimeoutException {
      throw const NetworkException("Le serveur met trop de temps à répondre");
    } on SocketException {
      throw const NetworkException();
    } on http.ClientException {
      throw const NetworkException("Serveur injoignable, vérifiez votre connexion");
    }

    if (response.statusCode >= 200 && response.statusCode < 300) return response.bodyBytes;
    _decode(response); // lève l'exception correspondant au statut
    throw const ServerException("Réponse invalide du serveur");
  }

  /// Envoi de fichiers en multipart (avatar, documents de vérification).
  /// Les fichiers ne vont plus directement sur Appwrite : le serveur Node les
  /// relaie vers le bucket avec sa clé API.
  Future<Map<String, dynamic>> upload(
    String path, {
    required String field,
    required List<String> filePaths,
    Map<String, String> fields = const {},
    String method = 'POST',
  }) {
    // Pas de fichiers dans la démo web : rien ne quitte le navigateur.
    if (kDemoMode) {
      return Future.error(
        const ValidationException("L'envoi de fichiers n'est pas disponible dans la démo"),
      );
    }
    return _send(() async {
      final request = http.MultipartRequest(method, _uri(path))
        ..headers.addAll(await _headers(json: false))
        ..fields.addAll(fields);

      for (final filePath in filePaths) {
        request.files.add(await http.MultipartFile.fromPath(field, filePath));
      }

      final streamed = await request.send();
      return http.Response.fromStream(streamed);
    });
  }

  Future<Map<String, dynamic>> _withRetry(Future<Map<String, dynamic>> Function() run) async {
    for (var attempt = 0;; attempt++) {
      try {
        return await run();
      } on AppException catch (error) {
        // Un délai d'attente dépassé n'est pas rejoué : l'utilisateur a déjà
        // patienté vingt secondes, mieux vaut lui rendre la main.
        final transient =
            error is _TransientNetworkException || error is _TransientServerException;
        if (!transient || attempt >= _retryDelays.length) {
          // L'appelant ne connaît que les exceptions publiques.
          if (error is _TransientServerException) throw ServerException(error.message);
          if (error is _TransientNetworkException) throw NetworkException(error.message);
          rethrow;
        }
        await Future<void>.delayed(_retryDelays[attempt]);
      }
    }
  }

  Future<Map<String, dynamic>> _send(Future<http.Response> Function() run) async {
    late final http.Response response;
    try {
      response = await run().timeout(ApiConfig.timeout);
    } on SocketException {
      throw const _TransientNetworkException("Pas de connexion internet");
    } on http.ClientException {
      throw const _TransientNetworkException("Serveur injoignable, vérifiez votre connexion");
    } on TimeoutException {
      throw const NetworkException("Le serveur met trop de temps à répondre");
    }

    return _decode(response);
  }

  Map<String, dynamic> _decode(http.Response response) {
    final status = response.statusCode;
    final hasBody = response.bodyBytes.isNotEmpty;

    Map<String, dynamic> body = const {};
    if (hasBody) {
      try {
        final decoded = jsonDecode(utf8.decode(response.bodyBytes));
        if (decoded is Map<String, dynamic>) body = decoded;
      } catch (_) {
        // Réponse non JSON (page d'erreur d'un proxy, HTML…) : on la traite
        // comme une panne serveur plutôt que de propager une erreur de parsing.
        if (status >= 200 && status < 300) return const {};
        if (_isTransient(status)) {
          throw const _TransientServerException("Le serveur est momentanément indisponible");
        }
        throw const ServerException("Réponse invalide du serveur");
      }
    }

    if (status >= 200 && status < 300) return body;

    final message = (body['error'] is Map ? body['error']['message'] : null) as String? ??
        body['message'] as String? ??
        _defaultMessage(status);

    switch (status) {
      case 400:
      case 422:
        throw ValidationException(message);
      case 401:
        onUnauthorized?.call();
        throw AuthException(message);
      case 403:
        throw ForbiddenException(message);
      case 404:
        throw NotFoundException(message);
      case 409:
        throw ConflictException(message);
      case 429:
        throw ServerException(message);
      default:
        if (_isTransient(status)) throw _TransientServerException(message);
        throw ServerException(message);
    }
  }

  static bool _isTransient(int status) => status == 502 || status == 503 || status == 504;

  String _defaultMessage(int status) {
    if (status >= 500) return "Le serveur a rencontré une erreur";
    return "La requête a échoué ($status)";
  }

  void close() => _http.close();
}

/// Panne passagère (proxy ou instance surchargée) : seule cause, avec la
/// coupure réseau, qui justifie de rejouer un GET.
class _TransientServerException extends ServerException {
  const _TransientServerException(super.message);
}

/// Connexion refusée ou coupée net : souvent un changement de réseau mobile,
/// qui se rétablit en moins d'une seconde.
class _TransientNetworkException extends NetworkException {
  const _TransientNetworkException(super.message);
}
