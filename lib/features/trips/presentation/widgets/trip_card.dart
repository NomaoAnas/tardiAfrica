// lib/features/trips/presentation/widgets/trip_card.dart
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/constants/app_enums.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/widgets/route_line.dart';
import '../../../../core/widgets/status_pill.dart';
import '../../domain/entities/trip_entity.dart';

/// Carte d'un voyage.
///
/// L'itinéraire est la donnée dominante : il occupe le haut de la carte sur
/// une seule ligne visuelle, le reste (date, poids, prix) vient en appui.
class TripCard extends StatelessWidget {
  const TripCard({
    super.key,
    required this.trip,
    this.onTap,
    this.trailing,
    this.showStatus = true,
  });

  final TripEntity trip;
  final VoidCallback? onTap;
  final Widget? trailing;
  final bool showStatus;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final dateLabel = DateFormat('EEE d MMM', 'fr_FR').format(trip.departureDate);
    final hint = _departureHint;

    return Material(
      color: tokens.surfaceRaised,
      borderRadius: AppRadius.lgAll,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: AppRadius.lgAll,
            border: Border.all(color: tokens.border),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.lg, AppSpacing.lg, AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${_capitalize(dateLabel)} · ${trip.departureTime}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.texts.labelMedium,
                      ),
                    ),
                    if (hint != null)
                      _Hint(label: hint, urgent: _isUrgent)
                    else if (showStatus && trip.status != TripStatus.active)
                      StatusPill.trip(context, trip.status, compact: true),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                RouteLine(
                  fromCity: trip.departureCity,
                  toCity: trip.arrivalCity,
                  fromCaption: trip.departureCity,
                  toCaption: trip.arrivalCity,
                ),
                const SizedBox(height: AppSpacing.md),
                const TicketDivider(),
                const SizedBox(height: AppSpacing.xs),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: _Figure(
                        value: '${_formatNumber(trip.availableWeight)} kg',
                        caption: 'de place libre',
                      ),
                    ),
                    Flexible(
                      child: _Figure(
                        value: '${_formatNumber(trip.pricePerKg)} ${currencyShort(trip.currency)}',
                        caption: 'par kilo',
                        accent: true,
                        end: true,
                      ),
                    ),
                    if (trailing != null) ...[
                      const SizedBox(width: AppSpacing.md),
                      trailing!,
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static String _capitalize(String v) => v.isEmpty ? v : v[0].toUpperCase() + v.substring(1);

  /// Nombre de jours restants avant le départ, sur la seule date (l'heure
  /// fausserait le compte : un départ ce soir doit se lire « aujourd'hui »).
  int get _daysUntilDeparture {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final departure = DateTime(
      trip.departureDate.year,
      trip.departureDate.month,
      trip.departureDate.day,
    );
    return departure.difference(today).inDays;
  }

  /// Départ imminent : l'expéditeur doit se décider vite.
  bool get _isUrgent => _daysUntilDeparture >= 0 && _daysUntilDeparture <= 3;

  /// Repère temporel affiché à côté du statut. Absent pour un voyage clos ou
  /// trop lointain, où il n'apporterait rien.
  String? get _departureHint {
    if (trip.status != TripStatus.active) return null;

    final days = _daysUntilDeparture;
    if (days < 0 || days > 30) return null;

    return switch (days) {
      0 => "Aujourd'hui",
      1 => 'Demain',
      _ => 'Dans $days jours',
    };
  }

  /// 12.0 -> « 12 », 12.5 -> « 12,5 » : on n'affiche la décimale que si elle
  /// porte de l'information.
  static String _formatNumber(double value) {
    final rounded = (value * 10).round() / 10;
    if (rounded == rounded.roundToDouble()) return rounded.toInt().toString();
    return rounded.toString().replaceAll('.', ',');
  }
}

/// Repère de départ : « Demain », « Dans 4 jours ».
class _Hint extends StatelessWidget {
  const _Hint({required this.label, required this.urgent});

  final String label;
  final bool urgent;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: urgent ? tokens.warningSurface : tokens.surfaceMuted,
        borderRadius: AppRadius.pillAll,
      ),
      child: Text(
        label,
        style: context.texts.labelSmall?.copyWith(
          color: urgent ? tokens.warning : tokens.textSecondary,
        ),
      ),
    );
  }
}

class _Figure extends StatelessWidget {
  const _Figure({required this.value, required this.caption, this.accent = false, this.end = false});

  final String value;
  final String caption;
  final bool accent;
  final bool end;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: end ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: end ? Alignment.centerRight : Alignment.centerLeft,
          child: Text(
            value,
            maxLines: 1,
            style: context.texts.titleLarge?.copyWith(
              color: accent ? context.colors.primary : context.tokens.textPrimary,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
        Text(caption, maxLines: 1, overflow: TextOverflow.ellipsis, style: context.texts.bodySmall),
      ],
    );
  }
}
