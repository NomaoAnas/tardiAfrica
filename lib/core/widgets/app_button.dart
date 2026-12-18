// lib/core/widgets/app_button.dart
import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_dimens.dart';

enum AppButtonVariant {
  /// Action principale de l'écran — une seule par vue.
  primary,

  /// Action secondaire, sur fond atténué.
  secondary,

  /// Action tertiaire, contour seulement.
  outline,

  /// Action discrète, sans fond ni contour.
  ghost,

  /// Action destructive (supprimer, annuler définitivement).
  danger,
}

enum AppButtonSize { small, medium, large }

/// Bouton de l'application.
///
/// Une seule classe couvre tous les cas : l'état de chargement remplace le
/// libellé sans changer la largeur du bouton, ce qui évite le saut de mise en
/// page à chaque soumission de formulaire.
class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = AppButtonVariant.primary,
    this.size = AppButtonSize.large,
    this.icon,
    this.trailingIcon,
    this.isLoading = false,
    this.expanded = true,
  });

  /// Raccourci pour l'action secondaire la plus fréquente.
  const AppButton.secondary({
    super.key,
    required this.label,
    required this.onPressed,
    this.size = AppButtonSize.large,
    this.icon,
    this.trailingIcon,
    this.isLoading = false,
    this.expanded = true,
  }) : variant = AppButtonVariant.secondary;

  const AppButton.outline({
    super.key,
    required this.label,
    required this.onPressed,
    this.size = AppButtonSize.large,
    this.icon,
    this.trailingIcon,
    this.isLoading = false,
    this.expanded = true,
  }) : variant = AppButtonVariant.outline;

  const AppButton.ghost({
    super.key,
    required this.label,
    required this.onPressed,
    this.size = AppButtonSize.medium,
    this.icon,
    this.trailingIcon,
    this.isLoading = false,
    this.expanded = false,
  }) : variant = AppButtonVariant.ghost;

  const AppButton.danger({
    super.key,
    required this.label,
    required this.onPressed,
    this.size = AppButtonSize.large,
    this.icon,
    this.trailingIcon,
    this.isLoading = false,
    this.expanded = true,
  }) : variant = AppButtonVariant.danger;

  final String label;
  final VoidCallback? onPressed;
  final AppButtonVariant variant;
  final AppButtonSize size;
  final IconData? icon;
  final IconData? trailingIcon;
  final bool isLoading;
  final bool expanded;

  double get _height => switch (size) {
        AppButtonSize.small => 38,
        AppButtonSize.medium => 46,
        AppButtonSize.large => 54,
      };

  double get _fontSize => switch (size) {
        AppButtonSize.small => 13,
        AppButtonSize.medium => 14.5,
        AppButtonSize.large => 15.5,
      };

  double get _iconSize => switch (size) {
        AppButtonSize.small => 16,
        AppButtonSize.medium => 18,
        AppButtonSize.large => 20,
      };

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final scheme = context.colors;

    final (background, foreground, border) = switch (variant) {
      AppButtonVariant.primary => (scheme.primary, scheme.onPrimary, null),
      AppButtonVariant.secondary => (tokens.surfaceMuted, tokens.textPrimary, null),
      AppButtonVariant.outline => (Colors.transparent, tokens.textPrimary, tokens.borderStrong),
      AppButtonVariant.ghost => (Colors.transparent, scheme.primary, null),
      AppButtonVariant.danger => (tokens.dangerSurface, tokens.danger, null),
    };

    final isDisabled = onPressed == null || isLoading;

    final button = Opacity(
      // Un bouton en chargement reste visuellement « plein » : seule
      // l'interaction est coupée, l'utilisateur voit que ça travaille.
      opacity: onPressed == null && !isLoading ? 0.45 : 1,
      child: Material(
        color: background,
        borderRadius: AppRadius.mdAll,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: isDisabled ? null : onPressed,
          child: Ink(
            height: _height,
            decoration: BoxDecoration(
              borderRadius: AppRadius.mdAll,
              border: border == null ? null : Border.all(color: border),
            ),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: size == AppButtonSize.small ? AppSpacing.md : AppSpacing.xl,
              ),
              child: Row(
                mainAxisSize: expanded ? MainAxisSize.max : MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (isLoading)
                    SizedBox(
                      height: _iconSize,
                      width: _iconSize,
                      child: CircularProgressIndicator(strokeWidth: 2.2, color: foreground),
                    )
                  else ...[
                    if (icon != null) ...[
                      Icon(icon, size: _iconSize, color: foreground),
                      const SizedBox(width: AppSpacing.sm),
                    ],
                    Flexible(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.texts.labelLarge?.copyWith(
                          color: foreground,
                          fontSize: _fontSize,
                        ),
                      ),
                    ),
                    if (trailingIcon != null) ...[
                      const SizedBox(width: AppSpacing.sm),
                      Icon(trailingIcon, size: _iconSize, color: foreground),
                    ],
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );

    return expanded ? SizedBox(width: double.infinity, child: button) : button;
  }
}
