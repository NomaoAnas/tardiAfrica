// lib/core/demo/demo_mode.dart

/// Mode démo : l'application fonctionne sans Appwrite, avec des données
/// fictives gardées en mémoire. Activé à la compilation :
///   flutter build web --dart-define=DEMO_MODE=true
const bool kDemoMode = bool.fromEnvironment('DEMO_MODE');

/// Identifiants du compte de démonstration affichés à l'écran.
const String kDemoEmail = 'aminata@demo.tardiafrica.app';
const String kDemoPassword = 'tardi2026';

/// Code OTP accepté en mode démo (inscription d'un nouveau compte).
const String kDemoOtp = '123456';
