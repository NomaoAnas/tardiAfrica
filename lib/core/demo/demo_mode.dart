/// Mode démonstration : `flutter build web --dart-define=DEMO_MODE=true`.
///
/// L'application parle alors au serveur de démonstration du site
/// (`window.TardiDemo`, chargé par /mobile-demo.js) au lieu de l'API Node :
/// mêmes routes, mêmes règles, des données d'exemple et aucun serveur.
const bool kDemoMode = bool.fromEnvironment('DEMO_MODE');

/// Identifiants du compte d'exemple, affichés sur l'écran de connexion.
const String kDemoEmail = 'aminata@demo.tardiafrica.app';
const String kDemoPassword = 'tardi2026';
const String kDemoOtp = '123456';
