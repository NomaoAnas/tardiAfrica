// lib/core/widgets/status_pill.dart
import 'package:flutter/material.dart';

import '../constants/app_enums.dart';
import '../theme/app_colors.dart';
import '../theme/app_dimens.dart';

/// Pastille de statut.
///
/// Chaque statut a un libellé, une icône et une couleur définis **une seule
/// fois** ici : un voyage « complet » a donc exactement la même apparence dans
/// la liste, le détail et la recherche.
class StatusPill extends StatelessWidget {
  const StatusPill({
    super.key,
    required this.label,
    required this.color,
    required this.background,
    this.icon,
    this.compact = false,
  });

  factory StatusPill.trip(BuildContext context, TripStatus status, {bool compact = false}) {
    final tokens = context.tokens;

    final (label, icon, color, background) = switch (status) {
      TripStatus.active => ('Actif', Icons.flight_takeoff_rounded, tokens.success, tokens.successSurface),
      TripStatus.full => ('Complet', Icons.inventory_2_rounded, tokens.warning, tokens.warningSurface),
      TripStatus.completed => ('Terminé', Icons.check_circle_rounded, tokens.info, tokens.infoSurface),
      TripStatus.cancelled => ('Annulé', Icons.cancel_rounded, tokens.danger, tokens.dangerSurface),
      TripStatus.expired => ('Expiré', Icons.history_rounded, tokens.textTertiary, tokens.surfaceMuted),
    };

    return StatusPill(
      label: label,
      icon: icon,
      color: color,
      background: background,
      compact: compact,
    );
  }

  factory StatusPill.request(BuildContext context, RequestStatus status, {bool compact = false}) {
    final tokens = context.tokens;

    final (label, icon, color, background) = switch (status) {
      RequestStatus.pending => ('En attente', Icons.schedule_rounded, tokens.warning, tokens.warningSurface),
      RequestStatus.accepted => ('Acceptée', Icons.check_circle_rounded, tokens.success, tokens.successSurface),
      RequestStatus.inTransit => ('En transit', Icons.local_shipping_rounded, tokens.info, tokens.infoSurface),
      RequestStatus.rejected => ('Refusée', Icons.close_rounded, tokens.danger, tokens.dangerSurface),
      RequestStatus.completed => ('Livrée', Icons.task_alt_rounded, tokens.success, tokens.successSurface),
      RequestStatus.cancelled => ('Annulée', Icons.block_rounded, tokens.textTertiary, tokens.surfaceMuted),
    };

    return StatusPill(
      label: label,
      icon: icon,
      color: color,
      background: background,
      compact: compact,
    );
  }

  factory StatusPill.verification(
    BuildContext context,
    VerificationStatus status, {
    bool compact = false,
  }) {
    final tokens = context.tokens;

    final (label, icon, color, background) = switch (status) {
      VerificationStatus.none =>
        ('Non vérifié', Icons.shield_outlined, tokens.textTertiary, tokens.surfaceMuted),
      VerificationStatus.pending =>
        ('En cours d\'examen', Icons.hourglass_top_rounded, tokens.warning, tokens.warningSurface),
      VerificationStatus.approved =>
        ('Identité vérifiée', Icons.verified_rounded, tokens.success, tokens.successSurface),
      VerificationStatus.rejected =>
        ('Refusée', Icons.gpp_bad_rounded, tokens.danger, tokens.dangerSurface),
    };

    return StatusPill(
      label: label,
      icon: icon,
      color: color,
      background: background,
      compact: compact,
    );
  }

  final String label;
  final Color color;
  final Color background;
  final IconData? icon;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? AppSpacing.sm : AppSpacing.md,
        vertical: compact ? 3 : 6,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: AppRadius.pillAll,
        border: Border.all(color: color.withValues(alpha: 0.24)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: compact ? 12 : 14, color: color),
            const SizedBox(width: 5),
          ],
          Text(
            label,
            style: context.texts.labelSmall?.copyWith(
              color: color,
              fontSize: compact ? 11 : 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
