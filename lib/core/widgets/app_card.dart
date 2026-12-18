// lib/core/widgets/app_card.dart
import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_dimens.dart';

/// Conteneur de contenu standard : fond surélevé, bordure fine, coins arrondis.
///
/// L'ombre est volontairement très légère — la hiérarchie vient de la bordure
/// et du fond, pas d'une élévation marquée qui alourdirait les listes.
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(AppSpacing.lg),
    this.margin,
    this.borderRadius = AppRadius.lgAll,
    this.borderColor,
    this.color,
    this.elevated = false,
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final BorderRadius borderRadius;
  final Color? borderColor;
  final Color? color;
  final bool elevated;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    final content = DecoratedBox(
      decoration: BoxDecoration(
        color: color ?? tokens.surfaceRaised,
        borderRadius: borderRadius,
        border: Border.all(color: borderColor ?? tokens.border),
        boxShadow: elevated
            ? [BoxShadow(color: tokens.shadow, blurRadius: 18, offset: const Offset(0, 6))]
            : null,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: borderRadius,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );

    return margin == null ? content : Padding(padding: margin!, child: content);
  }
}

/// Bloc d'information sur fond teinté (astuce, avertissement, rappel).
class AppNoticeCard extends StatelessWidget {
  const AppNoticeCard({
    super.key,
    required this.message,
    this.title,
    this.icon = Icons.info_outline_rounded,
    this.tone = AppNoticeTone.info,
    this.action,
  });

  final String message;
  final String? title;
  final IconData icon;
  final AppNoticeTone tone;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    final (foreground, background) = switch (tone) {
      AppNoticeTone.info => (tokens.info, tokens.infoSurface),
      AppNoticeTone.success => (tokens.success, tokens.successSurface),
      AppNoticeTone.warning => (tokens.warning, tokens.warningSurface),
      AppNoticeTone.danger => (tokens.danger, tokens.dangerSurface),
    };

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: background,
        borderRadius: AppRadius.mdAll,
        border: Border.all(color: foreground.withValues(alpha: 0.22)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: foreground),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (title != null) ...[
                  Text(
                    title!,
                    style: context.texts.titleSmall?.copyWith(color: foreground),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                ],
                Text(
                  message,
                  style: context.texts.bodySmall?.copyWith(
                    color: tokens.textSecondary,
                    height: 1.45,
                  ),
                ),
                if (action != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  action!,
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

enum AppNoticeTone { info, success, warning, danger }
