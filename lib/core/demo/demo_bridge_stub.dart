/// Version sans navigateur : le mode démo n'existe que sur le web.
class DemoBridge {
  DemoBridge._();

  static bool get isAvailable => false;

  static Future<String> request(
    String method,
    String path, {
    String? bearer,
    String? query,
    String? body,
  }) async =>
      throw UnsupportedError('Mode démo disponible sur le web uniquement');

  static void on(String event, void Function(String json) callback) {}

  static void emit(String event, String json) {}

  static String? readToken() => null;

  static void writeToken(String? token) {}

  static void log(String line) {}
}
