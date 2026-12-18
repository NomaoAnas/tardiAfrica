import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_photos.dart';

/// Itinéraire façon carte d'embarquement : PAR - - ✈ - - DKR.
///
/// C'est la signature visuelle de TardiAfrica, la même que sur le site.
class RouteLine extends StatelessWidget {
  const RouteLine({
    super.key,
    required this.fromCity,
    required this.toCity,
    this.fromCaption,
    this.toCaption,
    this.size = 30,
    this.light = false,
  });

  final String fromCity;
  final String toCity;
  final String? fromCaption;
  final String? toCaption;

  /// Taille des codes de ville.
  final double size;

  /// Sur une photo ou un fond sombre.
  final bool light;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final codeColor = light ? Colors.white : tokens.textPrimary;
    final captionColor = light ? Colors.white.withValues(alpha: 0.72) : tokens.textSecondary;
    final lineColor = light ? Colors.white.withValues(alpha: 0.45) : tokens.borderStrong;
    final planeColor = light ? AppColors.brand300 : context.colors.primary;

    Widget end(String city, String? caption, CrossAxisAlignment align, double maxWidth) => ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: Column(
            crossAxisAlignment: align,
            mainAxisSize: MainAxisSize.min,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  cityCode(city),
                  style: context.texts.displaySmall?.copyWith(
                    fontSize: size,
                    height: 1,
                    letterSpacing: 0.2,
                    color: codeColor,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                caption ?? city,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: align == CrossAxisAlignment.end ? TextAlign.end : TextAlign.start,
                style: context.texts.bodySmall?.copyWith(color: captionColor),
              ),
            ],
          ),
        );

    return LayoutBuilder(builder: (context, constraints) {
      // Chaque extrémité prend au plus un gros tiers : le trajet garde sa
      // ligne, même sur un écran étroit ou avec une police agrandie.
      final side = constraints.maxWidth * 0.36;
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          end(fromCity, fromCaption, CrossAxisAlignment.start, side),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(top: size * 0.32, left: 8, right: 8),
              child: Row(
                children: [
                  Expanded(child: _Dashes(color: lineColor)),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Transform.rotate(
                      angle: 1.5708,
                      child: Icon(Icons.flight_rounded, size: size * 0.6, color: planeColor),
                    ),
                  ),
                  Expanded(child: _Dashes(color: lineColor)),
                ],
              ),
            ),
          ),
          end(toCity, toCaption, CrossAxisAlignment.end, side),
        ],
      );
    });
  }
}

class _Dashes extends StatelessWidget {
  const _Dashes({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(size: const Size(double.infinity, 2), painter: DashPainter(color));
  }
}

/// Trait pointillé horizontal, centré verticalement.
class DashPainter extends CustomPainter {
  const DashPainter(this.color, {this.dash = 4, this.gap = 4});

  final Color color;
  final double dash;
  final double gap;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;
    final y = size.height / 2;
    for (double x = 0; x < size.width; x += dash + gap) {
      canvas.drawLine(Offset(x, y), Offset((x + dash).clamp(0, size.width), y), paint);
    }
  }

  @override
  bool shouldRepaint(DashPainter old) => old.color != color;
}

/// Découpe de billet : un pointillé entre deux encoches, sur toute la largeur
/// de la carte (le parent doit avoir le même padding horizontal [inset]).
class TicketDivider extends StatelessWidget {
  const TicketDivider({super.key, this.inset = 16, this.notchColor, this.lineColor});

  final double inset;
  final Color? notchColor;
  final Color? lineColor;

  @override
  Widget build(BuildContext context) {
    final notch = notchColor ?? Theme.of(context).scaffoldBackgroundColor;
    final line = lineColor ?? context.tokens.border;
    const r = 9.0;
    return SizedBox(
      height: r * 2,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: -inset - r,
            top: 0,
            child: _Notch(color: notch, border: context.tokens.border),
          ),
          Positioned(
            right: -inset - r,
            top: 0,
            child: _Notch(color: notch, border: context.tokens.border),
          ),
          Positioned.fill(
            left: r - inset + 6,
            right: r - inset + 6,
            child: CustomPaint(painter: DashPainter(line, dash: 5, gap: 5)),
          ),
        ],
      ),
    );
  }
}

class _Notch extends StatelessWidget {
  const _Notch({required this.color, required this.border});

  final Color color;
  final Color border;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 18,
      height: 18,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(color: border),
      ),
    );
  }
}

/// Devise courte pour les prix : « eur » → €, « fcfa » → FCFA.
String currencyShort(String code) => switch (code.toLowerCase()) {
      'eur' => '€',
      'gbp' => '£',
      'usd' => r'$',
      'cad' => r'$ CA',
      'ngn' => '₦',
      'ghs' => '₵',
      'chf' => 'CHF',
      _ => code.toUpperCase(),
    };
