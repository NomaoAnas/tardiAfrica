// lib/core/widgets/app_avatar.dart
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Avatar d'un membre.
///
/// Sans photo, on affiche les initiales sur une couleur dérivée du nom : deux
/// membres différents n'ont jamais la même pastille, et le rendu reste stable
/// d'un écran à l'autre.
class AppAvatar extends StatelessWidget {
  const AppAvatar({
    super.key,
    required this.name,
    this.imageUrl,
    this.size = 44,
    this.isVerified = false,
    this.onTap,
  });

  final String name;
  final String? imageUrl;
  final double size;
  final bool isVerified;
  final VoidCallback? onTap;

  /// Palette d'ancrage : teintes assez foncées pour porter du texte blanc.
  static const _palette = [
    AppColors.brand600,
    AppColors.ink500,
    Color(0xFF6A4C93),
    Color(0xFF1B7A6B),
    Color(0xFFA8451F),
    Color(0xFF2C5F8A),
    Color(0xFF8A6D1F),
  ];

  String get _initials {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first.characters.first.toUpperCase();
    return (parts.first.characters.first + parts.last.characters.first).toUpperCase();
  }

  Color get _background {
    if (name.isEmpty) return _palette.first;
    final hash = name.codeUnits.fold<int>(0, (sum, unit) => sum + unit);
    return _palette[hash % _palette.length];
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final hasImage = imageUrl != null && imageUrl!.isNotEmpty;

    Widget avatar = Container(
      width: size,
      height: size,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: _background,
        shape: BoxShape.circle,
        border: Border.all(color: tokens.surfaceRaised, width: size > 60 ? 3 : 0),
      ),
      child: hasImage
          ? CachedNetworkImage(
              imageUrl: imageUrl!,
              fit: BoxFit.cover,
              // Pendant le chargement on garde la pastille d'initiales : pas
              // de trou gris dans la liste.
              placeholder: (_, __) => _initialsLabel(context),
              errorWidget: (_, __, ___) => _initialsLabel(context),
            )
          : _initialsLabel(context),
    );

    if (isVerified) {
      final badgeSize = (size * 0.32).clamp(14.0, 26.0);
      avatar = Stack(
        clipBehavior: Clip.none,
        children: [
          avatar,
          Positioned(
            right: -1,
            bottom: -1,
            child: Container(
              width: badgeSize,
              height: badgeSize,
              decoration: BoxDecoration(
                color: tokens.success,
                shape: BoxShape.circle,
                border: Border.all(color: tokens.surfaceRaised, width: 2),
              ),
              child: Icon(
                Icons.check_rounded,
                size: badgeSize * 0.6,
                color: context.isDark ? AppColors.neutral950 : Colors.white,
              ),
            ),
          ),
        ],
      );
    }

    if (onTap == null) return avatar;

    return GestureDetector(onTap: onTap, child: avatar);
  }

  Widget _initialsLabel(BuildContext context) {
    return Container(
      color: _background,
      alignment: Alignment.center,
      child: Text(
        _initials,
        style: TextStyle(
          color: Colors.white,
          fontSize: size * 0.38,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.2,
        ),
      ),
    );
  }
}
