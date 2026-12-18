// Accès au serveur de démonstration. Seule la version web en a un ; sur
// Android et iOS ces fonctions ne sont jamais appelées.
export 'demo_bridge_stub.dart' if (dart.library.js_interop) 'demo_bridge_web.dart';
