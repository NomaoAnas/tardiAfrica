import 'package:flutter/widgets.dart';

/// Échelle d'espacement (base 4). Utiliser ces valeurs plutôt que des nombres
/// libres garde les marges cohérentes d'un écran à l'autre.
class AppSpacing {
  AppSpacing._();

  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 24;
  static const double xxxl = 32;
  static const double huge = 48;

  /// Marge horizontale standard du contenu d'un écran.
  static const EdgeInsets screen = EdgeInsets.symmetric(horizontal: lg);

  /// Marge d'une liste : même gouttière, plus de l'air en haut et en bas.
  static const EdgeInsets list = EdgeInsets.fromLTRB(lg, lg, lg, xxxl);
}

/// Rayons d'arrondi. Trois niveaux seulement : contrôles, cartes, feuilles.
class AppRadius {
  AppRadius._();

  static const double xs = 6;
  static const double sm = 10;
  static const double md = 14;
  static const double lg = 20;
  static const double xl = 28;
  static const double pill = 999;

  static const BorderRadius smAll = BorderRadius.all(Radius.circular(sm));
  static const BorderRadius mdAll = BorderRadius.all(Radius.circular(md));
  static const BorderRadius lgAll = BorderRadius.all(Radius.circular(lg));
  static const BorderRadius xlAll = BorderRadius.all(Radius.circular(xl));
  static const BorderRadius pillAll = BorderRadius.all(Radius.circular(pill));

  /// Feuille modale : arrondie en haut seulement.
  static const BorderRadius sheet = BorderRadius.vertical(top: Radius.circular(xl));
}

/// Durées d'animation. Court pour les retours immédiats, moyen pour les
/// transitions de contenu.
class AppDuration {
  AppDuration._();

  static const Duration fast = Duration(milliseconds: 150);
  static const Duration medium = Duration(milliseconds: 260);
  static const Duration slow = Duration(milliseconds: 420);
}
