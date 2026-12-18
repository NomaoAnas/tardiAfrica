// lib/core/router/main_shell.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/chat/presentation/providers/chat_providers.dart';
import '../theme/app_colors.dart';

/// Ossature des quatre destinations principales.
///
/// Chaque onglet garde sa propre pile de navigation (`StatefulShellRoute`) :
/// revenir sur « Recherche » retrouve les filtres saisis, et non un écran
/// remis à zéro. Les écrans secondaires (détail d'un voyage, formulaires)
/// s'empilent au-dessus de la barre plutôt que dedans.
class MainShell extends ConsumerWidget {
  const MainShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  static const _destinations = [
    (Icons.home_outlined, Icons.home_rounded, 'Accueil'),
    (Icons.search_outlined, Icons.search_rounded, 'Rechercher'),
    (Icons.forum_outlined, Icons.forum_rounded, 'Messages'),
    (Icons.person_outline_rounded, Icons.person_rounded, 'Profil'),
  ];

  /// Seul l'onglet Messages porte un compteur.
  static Widget _withBadge(Widget icon, String label, int count) {
    if (label != 'Messages') return icon;
    return Badge(
      isLabelVisible: count > 0,
      label: Text(count > 99 ? '99+' : '$count'),
      child: icon,
    );
  }

  void _onTap(int index) {
    // Retaper l'onglet courant remonte à la racine de sa pile — le geste
    // attendu quand on est perdu au fond d'une navigation.
    navigationShell.goBranch(index, initialLocation: index == navigationShell.currentIndex);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unreadMessages = ref.watch(unreadMessagesCountProvider);

    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: context.tokens.border)),
        ),
        child: NavigationBar(
          selectedIndex: navigationShell.currentIndex,
          onDestinationSelected: _onTap,
          destinations: [
            for (final (icon, selectedIcon, label) in _destinations)
              NavigationDestination(
                icon: _withBadge(Icon(icon), label, unreadMessages),
                selectedIcon: _withBadge(Icon(selectedIcon), label, unreadMessages),
                label: label,
              ),
          ],
        ),
      ),
    );
  }
}
