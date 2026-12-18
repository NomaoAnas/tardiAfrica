// lib/features/trips/presentation/widgets/trip_card.dart
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/constants/app_enums.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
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
    final dateFormat = DateFormat('d MMM yyyy', 'fr_FR');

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
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _Route(
                  fromCity: trip.departureCity,
                  fromCountry: trip.departureCountry,
                  toCity: trip.arrivalCity,
                  toCountry: trip.arrivalCountry,
                ),
                const SizedBox(height: AppSpacing.lg),
                Row(
                  children: [
                    Expanded(
                      child: _Metric(
                        icon: Icons.event_rounded,
                        label: dateFormat.format(trip.departureDate),
                        caption: trip.departureTime,
                      ),
                    ),
                    _VerticalRule(color: tokens.border),
                    Expanded(
                      child: _Metric(
                        icon: Icons.scale_rounded,
                        label: '${_formatNumber(trip.availableWeight)} kg',
                        caption: 'disponibles',
                      ),
                    ),
                    _VerticalRule(color: tokens.border),
                    Expanded(
                      child: _Metric(
                        icon: Icons.sell_rounded,
                        label: '${_formatNumber(trip.pricePerKg)} ${trip.currency}',
                        caption: 'par kg',
                        emphasize: true,
                      ),
                    ),
                  ],
                ),
                if (showStatus || trailing != null) ...[
                  const SizedBox(height: AppSpacing.lg),
                  Row(
                    children: [
                      if (showStatus) StatusPill.trip(context, trip.status, compact: true),
                      if (_departureHint != null) ...[
                        const SizedBox(width: AppSpacing.sm),
                        Flexible(
                          child: Text(
                            _departureHint!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: context.texts.labelSmall?.copyWith(
                              color: _isUrgent ? context.tokens.warning : context.tokens.textTertiary,
                            ),
                          ),
                        ),
                      ] else if (trip.acceptedPackageTypes.isNotEmpty) ...[
                        const SizedBox(width: AppSpacing.sm),
                        Flexible(
                          child: Text(
                            trip.acceptedPackageTypes.join(' · '),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: context.texts.bodySmall,
                          ),
                        ),
                      ],
                      const Spacer(),
                      if (trailing != null) trailing!,
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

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
      0 => "Départ aujourd'hui",
      1 => 'Départ demain',
      _ => 'Départ dans $days jours',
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

/// Itinéraire départ -> arrivée, avec la ligne de trajet entre les deux.
class _Route extends StatelessWidget {
  const _Route({
    required this.fromCity,
    required this.fromCountry,
    required this.toCity,
    required this.toCountry,
  });

  final String fromCity;
  final String fromCountry;
  final String toCity;
  final String toCountry;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: _Endpoint(city: fromCity, country: fromCountry, alignment: CrossAxisAlignment.start),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          child: Column(
            children: [
              Icon(Icons.flight_takeoff_rounded, size: 18, color: context.colors.primary),
              const SizedBox(height: AppSpacing.xs),
              SizedBox(
                width: 46,
                child: Divider(color: tokens.borderStrong, thickness: 1, height: 1),
              ),
            ],
          ),
        ),
        Expanded(
          child: _Endpoint(city: toCity, country: toCountry, alignment: CrossAxisAlignment.end),
        ),
      ],
    );
  }
}

class _Endpoint extends StatelessWidget {
  const _Endpoint({required this.city, required this.country, required this.alignment});

  final String city;
  final String country;
  final CrossAxisAlignment alignment;

  @override
  Widget build(BuildContext context) {
    final isEnd = alignment == CrossAxisAlignment.end;

    return Column(
      crossAxisAlignment: alignment,
      children: [
        Text(
          city,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: isEnd ? TextAlign.end : TextAlign.start,
          style: context.texts.titleMedium,
        ),
        const SizedBox(height: 2),
        Text(
          country,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: isEnd ? TextAlign.end : TextAlign.start,
          style: context.texts.bodySmall,
        ),
      ],
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({
    required this.icon,
    required this.label,
    required this.caption,
    this.emphasize = false,
  });

  final IconData icon;
  final String label;
  final String caption;
  final bool emphasize;

  @override
  Widget build(BuildContext context) {
    final color = emphasize ? context.colors.primary : context.tokens.textSecondary;

    return Column(
      children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(height: AppSpacing.sm),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: context.texts.titleSmall?.copyWith(
            color: emphasize ? context.colors.primary : context.tokens.textPrimary,
          ),
        ),
        const SizedBox(height: 1),
        Text(
          caption,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: context.texts.labelSmall,
        ),
      ],
    );
  }
}

class _VerticalRule extends StatelessWidget {
  const _VerticalRule({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 42,
      margin: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
      color: color,
    );
  }
}
