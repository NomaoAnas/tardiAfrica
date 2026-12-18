import 'package:flutter/material.dart';

/// Palette de TardiAfrica.
///
/// Deux familles seulement : une **terracotta** chaleureuse pour la marque et
/// l'action, un **bleu profond** pour l'ancrage et les surfaces d'accent. Tout
/// le reste est neutre, légèrement réchauffé pour s'accorder à la marque.
///
/// Les rampes vont du plus clair (50) au plus foncé (900) : on choisit une
/// teinte par rôle, jamais une couleur au hasard.
class AppColors {
  AppColors._();

  // --- Marque : terracotta ---------------------------------------------
  static const Color brand50 = Color(0xFFFFF3ED);
  static const Color brand100 = Color(0xFFFFE1D0);
  static const Color brand200 = Color(0xFFFFC3A5);
  static const Color brand300 = Color(0xFFFB9E75);
  static const Color brand400 = Color(0xFFF37B4C);
  static const Color brand500 = Color(0xFFE2622C); // couleur principale
  static const Color brand600 = Color(0xFFC44D1D);
  static const Color brand700 = Color(0xFF9C3C17);
  static const Color brand800 = Color(0xFF7A3015);
  static const Color brand900 = Color(0xFF4F1F0E);

  // --- Accent : bleu profond -------------------------------------------
  static const Color ink50 = Color(0xFFECF3F6);
  static const Color ink100 = Color(0xFFCFE0E7);
  static const Color ink200 = Color(0xFF9FC0CE);
  static const Color ink300 = Color(0xFF6295AA);
  static const Color ink400 = Color(0xFF316F8A);
  static const Color ink500 = Color(0xFF17536D);
  static const Color ink600 = Color(0xFF104256);
  static const Color ink700 = Color(0xFF0C3444);
  static const Color ink800 = Color(0xFF082633);
  static const Color ink900 = Color(0xFF051A23);

  // --- Neutres (légèrement réchauffés) ---------------------------------
  static const Color neutral0 = Color(0xFFFFFFFF);
  static const Color neutral50 = Color(0xFFFAF9F7);
  static const Color neutral100 = Color(0xFFF4F2EF);
  static const Color neutral200 = Color(0xFFE7E4DF);
  static const Color neutral300 = Color(0xFFD5D1CA);
  static const Color neutral400 = Color(0xFFA9A49C);
  static const Color neutral500 = Color(0xFF7C7770);
  static const Color neutral600 = Color(0xFF5B5751);
  static const Color neutral700 = Color(0xFF413E3A);
  static const Color neutral800 = Color(0xFF2A2825);
  static const Color neutral900 = Color(0xFF1A1917);
  static const Color neutral950 = Color(0xFF111110);

  // --- Sémantique -------------------------------------------------------
  static const Color success = Color(0xFF1B8A5A);
  static const Color successSoft = Color(0xFFE4F5EC);
  static const Color successDark = Color(0xFF6FD9A8);

  static const Color warning = Color(0xFFB37500);
  static const Color warningSoft = Color(0xFFFFF3D6);
  static const Color warningDark = Color(0xFFF5C453);

  static const Color danger = Color(0xFFC93B3B);
  static const Color dangerSoft = Color(0xFFFCE9E9);
  static const Color dangerDark = Color(0xFFF08A8A);

  static const Color info = Color(0xFF2D6BE4);
  static const Color infoSoft = Color(0xFFE7EFFE);
  static const Color infoDark = Color(0xFF8CB2F5);

  /// Dégradé de marque, utilisé avec parcimonie : en-têtes et cartes mises en
  /// avant uniquement, jamais derrière du texte long.
  static const LinearGradient brandGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [brand400, brand600],
  );

  static const LinearGradient inkGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [ink500, ink800],
  );
}

/// Couleurs qui n'existent pas dans `ColorScheme` mais dont l'application a
/// besoin partout : fonds atténués, bordures, teintes de statut.
///
/// Passer par une `ThemeExtension` garantit qu'un écran ne peut pas oublier la
/// variante sombre : il lit `context.tokens.border`, jamais `Colors.grey`.
@immutable
class AppTokens extends ThemeExtension<AppTokens> {
  const AppTokens({
    required this.surfaceMuted,
    required this.surfaceRaised,
    required this.border,
    required this.borderStrong,
    required this.textPrimary,
    required this.textSecondary,
    required this.textTertiary,
    required this.success,
    required this.successSurface,
    required this.warning,
    required this.warningSurface,
    required this.danger,
    required this.dangerSurface,
    required this.info,
    required this.infoSurface,
    required this.shadow,
  });

  final Color surfaceMuted;
  final Color surfaceRaised;
  final Color border;
  final Color borderStrong;
  final Color textPrimary;
  final Color textSecondary;
  final Color textTertiary;

  final Color success;
  final Color successSurface;
  final Color warning;
  final Color warningSurface;
  final Color danger;
  final Color dangerSurface;
  final Color info;
  final Color infoSurface;

  final Color shadow;

  static const light = AppTokens(
    surfaceMuted: AppColors.neutral100,
    surfaceRaised: AppColors.neutral0,
    border: AppColors.neutral200,
    borderStrong: AppColors.neutral300,
    textPrimary: AppColors.neutral900,
    textSecondary: AppColors.neutral600,
    textTertiary: AppColors.neutral500,
    success: AppColors.success,
    successSurface: AppColors.successSoft,
    warning: AppColors.warning,
    warningSurface: AppColors.warningSoft,
    danger: AppColors.danger,
    dangerSurface: AppColors.dangerSoft,
    info: AppColors.info,
    infoSurface: AppColors.infoSoft,
    shadow: Color(0x14000000),
  );

  static const dark = AppTokens(
    surfaceMuted: Color(0xFF201F1D),
    surfaceRaised: Color(0xFF262523),
    border: Color(0xFF35332F),
    borderStrong: Color(0xFF474441),
    textPrimary: Color(0xFFF5F3F0),
    textSecondary: Color(0xFFB0ABA3),
    textTertiary: Color(0xFF8A857D),
    success: AppColors.successDark,
    successSurface: Color(0xFF133023),
    warning: AppColors.warningDark,
    warningSurface: Color(0xFF33280E),
    danger: AppColors.dangerDark,
    dangerSurface: Color(0xFF361A1A),
    info: AppColors.infoDark,
    infoSurface: Color(0xFF16233D),
    shadow: Color(0x66000000),
  );

  @override
  AppTokens copyWith({
    Color? surfaceMuted,
    Color? surfaceRaised,
    Color? border,
    Color? borderStrong,
    Color? textPrimary,
    Color? textSecondary,
    Color? textTertiary,
    Color? success,
    Color? successSurface,
    Color? warning,
    Color? warningSurface,
    Color? danger,
    Color? dangerSurface,
    Color? info,
    Color? infoSurface,
    Color? shadow,
  }) {
    return AppTokens(
      surfaceMuted: surfaceMuted ?? this.surfaceMuted,
      surfaceRaised: surfaceRaised ?? this.surfaceRaised,
      border: border ?? this.border,
      borderStrong: borderStrong ?? this.borderStrong,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textTertiary: textTertiary ?? this.textTertiary,
      success: success ?? this.success,
      successSurface: successSurface ?? this.successSurface,
      warning: warning ?? this.warning,
      warningSurface: warningSurface ?? this.warningSurface,
      danger: danger ?? this.danger,
      dangerSurface: dangerSurface ?? this.dangerSurface,
      info: info ?? this.info,
      infoSurface: infoSurface ?? this.infoSurface,
      shadow: shadow ?? this.shadow,
    );
  }

  @override
  AppTokens lerp(ThemeExtension<AppTokens>? other, double t) {
    if (other is! AppTokens) return this;
    return AppTokens(
      surfaceMuted: Color.lerp(surfaceMuted, other.surfaceMuted, t)!,
      surfaceRaised: Color.lerp(surfaceRaised, other.surfaceRaised, t)!,
      border: Color.lerp(border, other.border, t)!,
      borderStrong: Color.lerp(borderStrong, other.borderStrong, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textTertiary: Color.lerp(textTertiary, other.textTertiary, t)!,
      success: Color.lerp(success, other.success, t)!,
      successSurface: Color.lerp(successSurface, other.successSurface, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      warningSurface: Color.lerp(warningSurface, other.warningSurface, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      dangerSurface: Color.lerp(dangerSurface, other.dangerSurface, t)!,
      info: Color.lerp(info, other.info, t)!,
      infoSurface: Color.lerp(infoSurface, other.infoSurface, t)!,
      shadow: Color.lerp(shadow, other.shadow, t)!,
    );
  }
}

extension AppThemeContext on BuildContext {
  /// Jetons de couleur de l'application (fonds atténués, bordures, statuts).
  AppTokens get tokens => Theme.of(this).extension<AppTokens>() ?? AppTokens.light;

  ColorScheme get colors => Theme.of(this).colorScheme;

  TextTheme get texts => Theme.of(this).textTheme;

  bool get isDark => Theme.of(this).brightness == Brightness.dark;
}
