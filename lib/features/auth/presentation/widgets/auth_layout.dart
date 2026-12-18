// lib/features/auth/presentation/widgets/auth_layout.dart
import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';

/// Ossature commune aux écrans d'authentification.
///
/// Les trois écrans (connexion, inscription, code) partagent la même
/// respiration et la même largeur maximale : sur tablette, le formulaire reste
/// centré et lisible au lieu de s'étirer sur toute la largeur.
class AuthLayout extends StatelessWidget {
  const AuthLayout({
    super.key,
    required this.title,
    required this.subtitle,
    required this.content,
    this.footer,
    this.showBack = false,
    this.icon,
  });

  final String title;
  final String subtitle;
  /// Corps de l'écran (le formulaire).
  final Widget content;
  final Widget? footer;
  final bool showBack;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: showBack
          ? AppBar(
              leading: const BackButton(),
              backgroundColor: Colors.transparent,
              elevation: 0,
            )
          : null,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.xxl,
              AppSpacing.xxl,
              AppSpacing.xxl,
              AppSpacing.xxxl,
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (!showBack) ...[
                    const _BrandMark(),
                    const SizedBox(height: AppSpacing.xxxl),
                  ],
                  if (icon != null) ...[
                    Container(
                      width: 58,
                      height: 58,
                      decoration: BoxDecoration(
                        color: context.colors.primaryContainer,
                        borderRadius: AppRadius.lgAll,
                      ),
                      child: Icon(icon, size: 28, color: context.colors.primary),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                  ],
                  Text(title, style: context.texts.headlineMedium),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    subtitle,
                    style: context.texts.bodyMedium?.copyWith(height: 1.5),
                  ),
                  const SizedBox(height: AppSpacing.xxxl),
                  content,
                  if (footer != null) ...[
                    const SizedBox(height: AppSpacing.xxl),
                    footer!,
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Logo + nom de l'application.
class _BrandMark extends StatelessWidget {
  const _BrandMark();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 46,
          height: 46,
          clipBehavior: Clip.antiAlias,
          decoration: const BoxDecoration(
            gradient: AppColors.brandGradient,
            borderRadius: AppRadius.mdAll,
          ),
          child: Image.asset(
            'assets/images/logo.png',
            fit: BoxFit.cover,
            // Le logo peut manquer sur une nouvelle installation : on retombe
            // sur la marque dessinée plutôt que sur une icône d'erreur.
            errorBuilder: (_, __, ___) => const Icon(
              Icons.flight_takeoff_rounded,
              size: 24,
              color: Colors.white,
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        // Le bloc de texte doit ceder la place : sur un ecran etroit, ou avec
        // une police agrandie, le sous-titre depassait la largeur disponible.
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'TardiAfrica',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.texts.titleLarge,
              ),
              Text(
                'Transport collaboratif de colis',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.texts.bodySmall,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Ligne de bas d'écran « question + lien » (« Pas encore de compte ? »).
///
/// Un `Wrap` plutôt qu'une `Row` : la phrase et le lien passent à la ligne au
/// lieu de déborder sur un écran étroit ou avec une police agrandie.
class AuthFooterLink extends StatelessWidget {
  const AuthFooterLink({
    super.key,
    required this.question,
    required this.actionLabel,
    required this.onPressed,
  });

  final String question;
  final String actionLabel;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(question, style: context.texts.bodyMedium),
        TextButton(
          onPressed: onPressed,
          style: TextButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
            minimumSize: Size.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          child: Text(actionLabel),
        ),
      ],
    );
  }
}

/// Séparateur « ou » entre deux groupes d'actions.
class AuthDivider extends StatelessWidget {
  const AuthDivider({super.key, this.label = 'ou'});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Expanded(child: Divider()),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          child: Text(label, style: context.texts.bodySmall),
        ),
        const Expanded(child: Divider()),
      ],
    );
  }
}
