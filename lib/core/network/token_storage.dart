import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../demo/demo_bridge.dart';
import '../demo/demo_mode.dart';

/// Conserve le JWT émis par l'API Node.
///
/// Le token remplace le cookie de session Appwrite : il est stocké dans le
/// keystore/keychain de l'appareil plutôt que dans `SharedPreferences`, car
/// il donne un accès complet au compte.
class TokenStorage {
  TokenStorage._();

  static const _key = 'tardiafrica_access_token';

  static const _storage = FlutterSecureStorage(
    // Sur iOS, le token doit rester lisible après un redémarrage de l'appareil
    // (premier déverrouillage) pour éviter une reconnexion forcée.
    iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock),
  );

  /// Cache mémoire : évite un appel au keystore à chaque requête HTTP.
  static String? _cached;
  static bool _loaded = false;

  static Future<String?> read() async {
    if (_loaded) return _cached;
    // La démo web n'a pas besoin du stockage chiffré : le jeton de démo
    // n'ouvre que des données fictives, gardées dans ce navigateur.
    if (kDemoMode) {
      _cached = DemoBridge.readToken();
      _loaded = true;
      return _cached;
    }
    try {
      _cached = await _storage.read(key: _key);
    } catch (_) {
      // Keystore indisponible (ex: appareil sans verrouillage) : on repart
      // d'un état non authentifié plutôt que de faire planter l'app.
      _cached = null;
    }
    _loaded = true;
    return _cached;
  }

  static Future<void> write(String token) async {
    _cached = token;
    _loaded = true;
    if (kDemoMode) {
      DemoBridge.writeToken(token);
      return;
    }
    try {
      await _storage.write(key: _key, value: token);
    } catch (_) {
      // Le token reste utilisable pour la session en cours.
    }
  }

  static Future<void> clear() async {
    _cached = null;
    _loaded = true;
    if (kDemoMode) {
      DemoBridge.writeToken(null);
      return;
    }
    try {
      await _storage.delete(key: _key);
    } catch (_) {
      // Rien à faire : le cache mémoire est déjà vidé.
    }
  }

  /// Valeur déjà chargée, sans appel asynchrone.
  static String? get cached => _cached;
}
