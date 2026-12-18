// lib/features/settings/presentation/screens/settings_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/network/api_config.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_feedback.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../providers/theme_provider.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  Future<void> _signOut(BuildContext context, WidgetRef ref) async {
    final confirmed = await AppFeedback.confirm(
      context,
      title: 'Se déconnecter ?',
      message: 'Vous devrez saisir à nouveau votre email et votre mot de passe.',
      confirmLabel: 'Se déconnecter',
      isDestructive: true,
      icon: Icons.logout_rounded,
    );

    if (!confirmed || !context.mounted) return;

    await ref.read(authNotifierProvider.notifier).signOut();
    if (context.mounted) context.go('/login');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    final isAuthenticated = ref.watch(authNotifierProvider).isAuthenticated;

    return Scaffold(
      appBar: AppBar(title: const Text('Paramètres')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          0,
          AppSpacing.lg,
          AppSpacing.huge,
        ),
        children: [
          const SectionHeader(
            title: 'Apparence',
            subtitle: 'Choisissez le thème de l\'application',
          ),
          AppCard(
            padding: const EdgeInsets.all(AppSpacing.sm),
            child: Column(
              children: [
                for (final mode in ThemeMode.values)
                  _ThemeOption(
                    mode: mode,
                    selected: themeMode == mode,
                    onSelect: () => ref.read(themeModeProvider.notifier).setThemeMode(mode),
                  ),
              ],
            ),
          ),
          if (isAuthenticated) ...[
            const SectionHeader(title: 'Confidentialité et sécurité'),
            AppCard(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
              child: Column(
                children: [
                  ListTile(
                    leading: Icon(Icons.shield_outlined, color: context.tokens.textSecondary),
                    title: const Text('Sécurité du compte'),
                    subtitle: const Text('Mot de passe, appareils connectés'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => context.push('/security'),
                  ),
                  Divider(height: 1, indent: 56, color: context.tokens.border),
                  ListTile(
                    leading: Icon(Icons.block_rounded, color: context.tokens.textSecondary),
                    title: const Text('Membres bloqués'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => context.push('/blocked-users'),
                  ),
                ],
              ),
            ),
          ],
          const SectionHeader(title: 'À propos'),
          AppCard(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
            child: Column(
              children: [
                const _InfoRow(
                  icon: Icons.info_outline_rounded,
                  label: 'Version',
                  value: '0.1.0',
                ),
                _InfoRow(
                  icon: Icons.dns_outlined,
                  label: 'Serveur',
                  // Utile en développement pour vérifier d'un coup d'œil
                  // sur quelle API l'application est branchée.
                  value: Uri.parse(ApiConfig.baseUrl).host,
                  isLast: true,
                ),
              ],
            ),
          ),
          if (isAuthenticated) ...[
            const SizedBox(height: AppSpacing.xxl),
            AppButton.outline(
              label: 'Se déconnecter',
              icon: Icons.logout_rounded,
              onPressed: () => _signOut(context, ref),
            ),
          ],
        ],
      ),
    );
  }
}

class _ThemeOption extends StatelessWidget {
  const _ThemeOption({required this.mode, required this.selected, required this.onSelect});

  final ThemeMode mode;
  final bool selected;
  final VoidCallback onSelect;

  (IconData, String, String) get _describe => switch (mode) {
        ThemeMode.system => (
            Icons.brightness_auto_rounded,
            'Automatique',
            'Suit le réglage de votre appareil',
          ),
        ThemeMode.light => (Icons.light_mode_rounded, 'Clair', 'Fond clair en permanence'),
        ThemeMode.dark => (Icons.dark_mode_rounded, 'Sombre', 'Fond sombre en permanence'),
      };

  @override
  Widget build(BuildContext context) {
    final (icon, title, subtitle) = _describe;
    final scheme = context.colors;
    final tokens = context.tokens;

    return Material(
      color: Colors.transparent,
      borderRadius: AppRadius.mdAll,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onSelect,
        child: AnimatedContainer(
          duration: AppDuration.fast,
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: selected ? scheme.primaryContainer : Colors.transparent,
            borderRadius: AppRadius.mdAll,
          ),
          child: Row(
            children: [
              Icon(icon, size: 20, color: selected ? scheme.primary : tokens.textSecondary),
              const SizedBox(width: AppSpacing.lg),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: context.texts.bodyLarge),
                    Text(subtitle, style: context.texts.bodySmall),
                  ],
                ),
              ),
              if (selected)
                Icon(Icons.check_circle_rounded, size: 20, color: scheme.primary)
              else
                Icon(Icons.circle_outlined, size: 20, color: tokens.borderStrong),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
    this.isLast = false,
  });

  final IconData icon;
  final String label;
  final String value;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.lg,
          ),
          child: Row(
            children: [
              Icon(icon, size: 20, color: tokens.textSecondary),
              const SizedBox(width: AppSpacing.lg),
              Expanded(child: Text(label, style: context.texts.bodyLarge)),
              Flexible(
                child: Text(
                  value,
                  textAlign: TextAlign.end,
                  overflow: TextOverflow.ellipsis,
                  style: context.texts.bodyMedium,
                ),
              ),
            ],
          ),
        ),
        if (!isLast)
          Padding(
            padding: const EdgeInsets.only(left: 56),
            child: Divider(height: 1, color: tokens.border),
          ),
      ],
    );
  }
}
