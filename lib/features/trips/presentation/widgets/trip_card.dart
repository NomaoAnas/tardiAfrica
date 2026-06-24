import 'package:flutter/material.dart';
import '../../domain/entities/trip_entity.dart';

class TripCard extends StatelessWidget {
  final TripEntity trip;
  final VoidCallback? onTap;

  const TripCard({super.key, required this.trip, this.onTap});

  static const _months = [
    '', 'janv.', 'févr.', 'mars', 'avr.', 'mai', 'juin',
    'juil.', 'août', 'sept.', 'oct.', 'nov.', 'déc.',
  ];

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final daysLeft = trip.departureDate.difference(DateTime.now()).inDays;

    // Formater la devise
    final currencySymbol = _getCurrencySymbol(trip.currency);

    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          color: colorScheme.surface,
          border: Border.all(
            color: colorScheme.outlineVariant,
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: colorScheme.shadow.withOpacity(0.05),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Ligne trajet avec icône avion
            Row(
              children: [
                Expanded(
                  child: Text(
                    trip.departureCity,
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: colorScheme.onSurface,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Icon(
                    Icons.flight_takeoff_rounded,
                    size: 18,
                    color: colorScheme.primary,
                  ),
                ),
                Expanded(
                  child: Text(
                    trip.arrivalCity,
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: colorScheme.onSurface,
                    ),
                    textAlign: TextAlign.end,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 2),
            Row(
              children: [
                Expanded(
                  child: Text(
                    trip.departureCountry,
                    style: textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 34),
                Expanded(
                  child: Text(
                    trip.arrivalCountry,
                    style: textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                    textAlign: TextAlign.end,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Container(
              height: 1,
              color: colorScheme.outlineVariant,
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                _Pill(
                  icon: Icons.calendar_today_rounded,
                  label:
                      '${trip.departureDate.day} ${_months[trip.departureDate.month]}',
                  colorScheme: colorScheme,
                ),
                const SizedBox(width: 8),
                _Pill(
                  icon: Icons.scale_outlined,
                  label: '${trip.availableWeight.toStringAsFixed(0)} kg',
                  colorScheme: colorScheme,
                ),
                const Spacer(),
                // Prix avec devise
                Text(
                  '${trip.pricePerKg.toStringAsFixed(0)} $currencySymbol',
                  style: textTheme.titleMedium?.copyWith(
                    color: colorScheme.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            if (daysLeft >= 0 && daysLeft <= 7) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: daysLeft == 0
                      ? colorScheme.error.withOpacity(0.12)
                      : colorScheme.primary.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  daysLeft == 0 ? "🚀 Départ aujourd'hui" : "⏳ Départ dans $daysLeft j",
                  style: TextStyle(
                    color: daysLeft == 0
                        ? colorScheme.error
                        : colorScheme.primary,
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// Retourne le symbole de la devise en fonction du code
  String _getCurrencySymbol(String currency) {
    switch (currency.toLowerCase()) {
      case 'fcfa':
      case 'xof':
      case 'xaf':
        return 'FCFA';
      case 'euro':
      case 'eur':
        return '€';
      case 'dollar':
      case 'usd':
        return '\$';
      case 'cfa':
        return 'CFA';
      default:
        return currency.toUpperCase();
    }
  }
}

class _Pill extends StatelessWidget {
  final IconData icon;
  final String label;
  final ColorScheme colorScheme;

  const _Pill({
    required this.icon,
    required this.label,
    required this.colorScheme,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: isDark
            ? colorScheme.surfaceContainerHighest.withOpacity(0.3)
            : colorScheme.surfaceContainerHighest.withOpacity(0.5),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 14,
            color: colorScheme.onSurfaceVariant,
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}