// lib/core/widgets/app_feedback.dart
import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_dimens.dart';
import 'app_button.dart';

/// Retours utilisateur : messages éphémères et confirmations.
///
/// Centraliser ces appels garantit qu'un succès et une erreur ne se
/// ressemblent jamais, et évite les `ScaffoldMessenger` bricolés au cas par cas.
class AppFeedback {
  AppFeedback._();

  static void success(BuildContext context, String message) =>
      _show(context, message, Icons.check_circle_rounded, context.tokens.success);

  static void error(BuildContext context, String message) =>
      _show(context, message, Icons.error_rounded, context.tokens.danger);

  static void info(BuildContext context, String message) =>
      _show(context, message, Icons.info_rounded, context.tokens.info);

  static void _show(BuildContext context, String message, IconData icon, Color accent) {
    final messenger = ScaffoldMessenger.of(context);

    // Un seul message à la fois : empiler les SnackBars les rend illisibles.
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 4),
        content: Row(
          children: [
            Icon(icon, size: 20, color: accent),
            const SizedBox(width: AppSpacing.md),
            Expanded(child: Text(message)),
          ],
        ),
      ),
    );
  }

  /// Demande une confirmation avant une action irréversible.
  /// Retourne `true` si l'utilisateur confirme.
  static Future<bool> confirm(
    BuildContext context, {
    required String title,
    required String message,
    String confirmLabel = 'Confirmer',
    String cancelLabel = 'Annuler',
    bool isDestructive = false,
    IconData? icon,
  }) async {
    final tokens = context.tokens;
    final accent = isDestructive ? tokens.danger : context.colors.primary;
    final accentSurface = isDestructive ? tokens.dangerSurface : context.colors.primaryContainer;

    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(color: accentSurface, shape: BoxShape.circle),
          child: Icon(
            icon ?? (isDestructive ? Icons.warning_amber_rounded : Icons.help_outline_rounded),
            color: accent,
            size: 26,
          ),
        ),
        title: Text(title, textAlign: TextAlign.center),
        content: Text(
          message,
          textAlign: TextAlign.center,
          style: context.texts.bodyMedium?.copyWith(height: 1.5),
        ),
        actionsPadding: const EdgeInsets.fromLTRB(
          AppSpacing.xl,
          0,
          AppSpacing.xl,
          AppSpacing.xl,
        ),
        actions: [
          Row(
            children: [
              Expanded(
                child: AppButton.secondary(
                  label: cancelLabel,
                  size: AppButtonSize.medium,
                  onPressed: () => Navigator.of(dialogContext).pop(false),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: isDestructive
                    ? AppButton.danger(
                        label: confirmLabel,
                        size: AppButtonSize.medium,
                        onPressed: () => Navigator.of(dialogContext).pop(true),
                      )
                    : AppButton(
                        label: confirmLabel,
                        size: AppButtonSize.medium,
                        onPressed: () => Navigator.of(dialogContext).pop(true),
                      ),
              ),
            ],
          ),
        ],
      ),
    );

    return result ?? false;
  }
}
