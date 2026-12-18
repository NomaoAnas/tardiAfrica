import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_colors.dart';
import 'app_dimens.dart';

/// Thèmes clair et sombre de TardiAfrica.
///
/// Tout ce qui est visuel est défini ici : les écrans ne fixent ni couleur ni
/// rayon en dur, ils héritent. C'est ce qui rend le mode sombre correct
/// partout sans travail supplémentaire.
class AppTheme {
  AppTheme._();

  static ThemeData get lightTheme => _build(Brightness.light);
  static ThemeData get darkTheme => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final tokens = isDark ? AppTokens.dark : AppTokens.light;

    final scheme = isDark
        ? const ColorScheme.dark(
            primary: AppColors.brand400,
            onPrimary: AppColors.neutral950,
            primaryContainer: AppColors.brand800,
            onPrimaryContainer: AppColors.brand100,
            secondary: AppColors.ink200,
            onSecondary: AppColors.ink900,
            secondaryContainer: AppColors.ink700,
            onSecondaryContainer: AppColors.ink50,
            surface: Color(0xFF171614),
            onSurface: Color(0xFFF5F3F0),
            surfaceContainerHighest: Color(0xFF2B2A27),
            outline: Color(0xFF474441),
            outlineVariant: Color(0xFF35332F),
            error: AppColors.dangerDark,
            onError: Color(0xFF3B0F0F),
          )
        : const ColorScheme.light(
            primary: AppColors.brand500,
            onPrimary: AppColors.neutral0,
            primaryContainer: AppColors.brand50,
            onPrimaryContainer: AppColors.brand800,
            secondary: AppColors.ink600,
            onSecondary: AppColors.neutral0,
            secondaryContainer: AppColors.ink50,
            onSecondaryContainer: AppColors.ink800,
            surface: AppColors.neutral0,
            onSurface: AppColors.neutral900,
            surfaceContainerHighest: AppColors.neutral100,
            outline: AppColors.neutral300,
            outlineVariant: AppColors.neutral200,
            error: AppColors.danger,
            onError: AppColors.neutral0,
          );

    final textTheme = _textTheme(tokens);
    final scaffoldBackground = isDark ? const Color(0xFF121110) : AppColors.neutral50;

    return ThemeData(
      useMaterial3: true,
      fontFamily: fontFamily,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: scaffoldBackground,
      canvasColor: scaffoldBackground,
      splashFactory: InkSparkle.splashFactory,
      extensions: [tokens],
      textTheme: textTheme,

      appBarTheme: AppBarTheme(
        backgroundColor: scaffoldBackground,
        surfaceTintColor: Colors.transparent,
        foregroundColor: tokens.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleSpacing: AppSpacing.lg,
        titleTextStyle: textTheme.titleLarge,
        iconTheme: IconThemeData(color: tokens.textPrimary, size: 22),
        systemOverlayStyle: isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      ),

      cardTheme: CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        color: tokens.surfaceRaised,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.lgAll,
          side: BorderSide(color: tokens.border),
        ),
      ),

      // Les champs reposent sur un fond atténué plutôt que sur une bordure
      // marquée : plus calme, et l'état focus reste très lisible.
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: tokens.surfaceMuted,
        hintStyle: textTheme.bodyMedium?.copyWith(color: tokens.textTertiary),
        labelStyle: textTheme.bodyMedium?.copyWith(color: tokens.textSecondary),
        floatingLabelStyle: textTheme.labelLarge?.copyWith(color: scheme.primary),
        prefixIconColor: tokens.textSecondary,
        suffixIconColor: tokens.textSecondary,
        contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.lg),
        border: _inputBorder(tokens.border),
        enabledBorder: _inputBorder(tokens.border),
        focusedBorder: _inputBorder(scheme.primary, width: 1.6),
        errorBorder: _inputBorder(scheme.error),
        focusedErrorBorder: _inputBorder(scheme.error, width: 1.6),
        disabledBorder: _inputBorder(tokens.border),
        errorStyle: textTheme.bodySmall?.copyWith(color: scheme.error),
      ),

      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: scheme.primary,
          foregroundColor: scheme.onPrimary,
          disabledBackgroundColor: tokens.surfaceMuted,
          disabledForegroundColor: tokens.textTertiary,
          minimumSize: const Size.fromHeight(52),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
          elevation: 0,
          shape: const RoundedRectangleBorder(borderRadius: AppRadius.mdAll),
          textStyle: textTheme.labelLarge,
        ),
      ),

      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(52),
          shape: const RoundedRectangleBorder(borderRadius: AppRadius.mdAll),
          textStyle: textTheme.labelLarge,
        ),
      ),

      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: tokens.textPrimary,
          minimumSize: const Size.fromHeight(52),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
          side: BorderSide(color: tokens.borderStrong),
          shape: const RoundedRectangleBorder(borderRadius: AppRadius.mdAll),
          textStyle: textTheme.labelLarge,
        ),
      ),

      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: scheme.primary,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.sm),
          shape: const RoundedRectangleBorder(borderRadius: AppRadius.smAll),
          textStyle: textTheme.labelLarge,
        ),
      ),

      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          foregroundColor: tokens.textPrimary,
          highlightColor: scheme.primary.withValues(alpha: 0.08),
        ),
      ),

      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        elevation: 2,
        highlightElevation: 4,
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.mdAll),
      ),

      chipTheme: ChipThemeData(
        backgroundColor: tokens.surfaceMuted,
        selectedColor: scheme.primaryContainer,
        checkmarkColor: scheme.onPrimaryContainer,
        side: BorderSide(color: tokens.border),
        labelStyle: textTheme.labelMedium,
        secondaryLabelStyle: textTheme.labelMedium?.copyWith(color: scheme.onPrimaryContainer),
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.sm),
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.pillAll),
        showCheckmark: false,
      ),

      dividerTheme: DividerThemeData(
        color: tokens.border,
        thickness: 1,
        space: 1,
      ),

      listTileTheme: ListTileThemeData(
        contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.xs),
        iconColor: tokens.textSecondary,
        titleTextStyle: textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600),
        subtitleTextStyle: textTheme.bodySmall,
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.mdAll),
      ),

      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: tokens.surfaceRaised,
        surfaceTintColor: Colors.transparent,
        modalBackgroundColor: tokens.surfaceRaised,
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.sheet),
        showDragHandle: true,
        dragHandleColor: tokens.borderStrong,
      ),

      dialogTheme: DialogThemeData(
        backgroundColor: tokens.surfaceRaised,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.lgAll),
        titleTextStyle: textTheme.titleMedium,
        contentTextStyle: textTheme.bodyMedium,
      ),

      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: isDark ? AppColors.neutral200 : AppColors.neutral900,
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: isDark ? AppColors.neutral900 : AppColors.neutral0,
          fontWeight: FontWeight.w500,
        ),
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.mdAll),
        insetPadding: const EdgeInsets.all(AppSpacing.lg),
        elevation: 0,
      ),

      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: tokens.surfaceRaised,
        surfaceTintColor: Colors.transparent,
        indicatorColor: scheme.primaryContainer,
        indicatorShape: const RoundedRectangleBorder(borderRadius: AppRadius.pillAll),
        elevation: 0,
        height: 68,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return textTheme.labelSmall?.copyWith(
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? scheme.primary : tokens.textSecondary,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            size: 24,
            color: selected ? scheme.onPrimaryContainer : tokens.textSecondary,
          );
        }),
      ),

      tabBarTheme: TabBarThemeData(
        labelColor: scheme.primary,
        unselectedLabelColor: tokens.textSecondary,
        labelStyle: textTheme.labelLarge,
        unselectedLabelStyle: textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w500),
        indicatorSize: TabBarIndicatorSize.tab,
        dividerColor: tokens.border,
        indicator: UnderlineTabIndicator(
          borderSide: BorderSide(color: scheme.primary, width: 2.5),
          insets: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        ),
      ),

      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? scheme.onPrimary : tokens.surfaceRaised,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? scheme.primary : tokens.borderStrong,
        ),
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
      ),

      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: scheme.primary,
        linearTrackColor: tokens.surfaceMuted,
        circularTrackColor: Colors.transparent,
      ),

      popupMenuTheme: PopupMenuThemeData(
        color: tokens.surfaceRaised,
        surfaceTintColor: Colors.transparent,
        elevation: 4,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.mdAll,
          side: BorderSide(color: tokens.border),
        ),
        textStyle: textTheme.bodyMedium,
      ),

      datePickerTheme: DatePickerThemeData(
        backgroundColor: tokens.surfaceRaised,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.lgAll),
      ),

      timePickerTheme: TimePickerThemeData(
        backgroundColor: tokens.surfaceRaised,
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.lgAll),
      ),
    );
  }

  static OutlineInputBorder _inputBorder(Color color, {double width = 1}) {
    return OutlineInputBorder(
      borderRadius: AppRadius.mdAll,
      borderSide: BorderSide(color: color, width: width),
    );
  }

  /// Une seule famille, Tardi Sans (dérivée de Mona Sans, voir
  /// assets/fonts/OFL.txt), comme sur le site : des titres serrés et gras,
  /// un texte courant ouvert. Embarquée dans l'app, elle s'affiche hors ligne.
  static const String fontFamily = 'TardiSans';

  static TextTheme _textTheme(AppTokens tokens) {
    TextStyle heading(double size, FontWeight weight, {double height = 1.2, double spacing = -0.4}) {
      return TextStyle(
        fontFamily: fontFamily,
        fontSize: size,
        fontWeight: weight,
        height: height,
        letterSpacing: spacing,
        color: tokens.textPrimary,
      );
    }

    TextStyle text(double size, FontWeight weight, Color color, {double height = 1.45}) {
      return TextStyle(
        fontFamily: fontFamily,
        fontSize: size,
        fontWeight: weight,
        height: height,
        color: color,
        fontFeatures: const [FontFeature.tabularFigures()],
      );
    }

    return TextTheme(
      displayLarge: heading(52, FontWeight.w800, height: 1.0, spacing: -2.0),
      displayMedium: heading(42, FontWeight.w800, height: 1.02, spacing: -1.6),
      displaySmall: heading(34, FontWeight.w800, height: 1.06, spacing: -1.2),
      headlineLarge: heading(28, FontWeight.w800, height: 1.12, spacing: -0.9),
      headlineMedium: heading(24, FontWeight.w700, height: 1.15, spacing: -0.7),
      headlineSmall: heading(20, FontWeight.w700, height: 1.2, spacing: -0.45),
      titleLarge: heading(18, FontWeight.w700, height: 1.25, spacing: -0.3),
      titleMedium: heading(16, FontWeight.w600, height: 1.3, spacing: -0.15),
      titleSmall: text(14, FontWeight.w600, tokens.textPrimary, height: 1.3),
      bodyLarge: text(16, FontWeight.w400, tokens.textPrimary),
      bodyMedium: text(14, FontWeight.w400, tokens.textSecondary),
      bodySmall: text(12.5, FontWeight.w400, tokens.textTertiary, height: 1.4),
      labelLarge: text(15, FontWeight.w600, tokens.textPrimary, height: 1.2),
      labelMedium: text(13, FontWeight.w600, tokens.textSecondary, height: 1.2),
      labelSmall: text(11.5, FontWeight.w600, tokens.textTertiary, height: 1.2),
    );
  }
}
