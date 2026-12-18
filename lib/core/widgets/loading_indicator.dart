// lib/core/widgets/loading_indicator.dart
import 'package:flutter/material.dart';

/// Indicateur de chargement simple.
/// Pour un écran entier, préférer `LoadingView` ou un squelette de contenu.
class LoadingIndicator extends StatelessWidget {
  const LoadingIndicator({super.key, this.size = 26});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SizedBox(
        width: size,
        height: size,
        child: const CircularProgressIndicator(strokeWidth: 2.6),
      ),
    );
  }
}
