import 'dart:js_interop';

@JS('TardiDemo')
external _Bridge? get _bridge;

extension type _Bridge._(JSObject _) implements JSObject {
  external JSPromise<JSString> request(
    JSString method,
    JSString path,
    JSString? bearer,
    JSString? query,
    JSString? body,
  );
  external void on(JSString event, JSFunction callback);
  external void emit(JSString event, JSString json);
  external JSString? getToken();
  external void setToken(JSString? token);
  external void log(JSString line);
}

/// Appels vers `window.TardiDemo` (voir website/src/demo-bridge.ts).
class DemoBridge {
  DemoBridge._();

  static bool get isAvailable => _bridge != null;

  static Future<String> request(
    String method,
    String path, {
    String? bearer,
    String? query,
    String? body,
  }) async {
    final bridge = _bridge;
    if (bridge == null) {
      throw StateError('Serveur de démonstration introuvable (mobile-demo.js)');
    }
    final reply = await bridge.request(method.toJS, path.toJS, bearer?.toJS, query?.toJS, body?.toJS).toDart;
    return reply.toDart;
  }

  static void on(String event, void Function(String json) callback) {
    _bridge?.on(event.toJS, ((JSString json) => callback(json.toDart)).toJS);
  }

  static void emit(String event, String json) => _bridge?.emit(event.toJS, json.toJS);

  /// Jeton de la démo, gardé dans le localStorage du site.
  static String? readToken() => _bridge?.getToken()?.toDart;

  static void writeToken(String? token) => _bridge?.setToken(token?.toJS);

  /// Diagnostic temporaire : ajoute une ligne au journal de la démo.
  static void log(String line) => _bridge?.log(line.toJS);
}
