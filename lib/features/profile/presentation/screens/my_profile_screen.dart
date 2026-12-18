// lib/features/profile/presentation/screens/my_profile_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_enums.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/widgets/app_avatar.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_feedback.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../../core/widgets/status_pill.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../domain/entities/user_profile_entity.dart';
import '../providers/profile_providers.dart';

class MyProfileScreen extends ConsumerStatefulWidget {
  const MyProfileScreen({super.key});

  @override
  ConsumerState<MyProfileScreen> createState() => _MyProfileScreenState();
}

class _MyProfileScreenState extends ConsumerState<MyProfileScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final user = ref.read(authNotifierProvider).user;
    if (user != null) {
      await ref.read(myProfileNotifierProvider.notifier).loadProfile(user.id);
    }
  }

  Future<void> _signOut() async {
    final confirmed = await AppFeedback.confirm(
      context,
      title: 'Se déconnecter ?',
      message: 'Vous devrez saisir à nouveau votre email et votre mot de passe.',
      confirmLabel: 'Se déconnecter',
      isDestructive: true,
      icon: Icons.logout_rounded,
    );

    if (!confirmed || !mounted) return;

    await ref.read(authNotifierProvider.notifier).signOut();
    if (mounted) context.go('/login');
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(myProfileNotifierProvider);
    final profile = state.profile;
    final isAdmin = ref.watch(authNotifierProvider.select((s) => s.user?.isAdmin ?? false));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profil'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            tooltip: 'Paramètres',
            onPressed: () => context.push('/settings'),
          ),
          const SizedBox(width: AppSpacing.sm),
        ],
      ),
      body: Builder(
        builder: (context) {
          if (profile == null && state.isLoading) {
            return const LoadingView();
          }

          if (profile == null) {
            return ErrorStateView(
              message: state.errorMessage ?? 'Profil indisponible.',
              onRetry: _load,
            );
          }

          return RefreshIndicator(
            onRefresh: _load,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.lg,
                AppSpacing.lg,
                AppSpacing.huge,
              ),
              children: [
                _IdentityCard(profile: profile),
                if (profile.verificationStatus != VerificationStatus.approved) ...[
                  const SizedBox(height: AppSpacing.lg),
                  _VerificationPrompt(status: profile.verificationStatus),
                ],
                const SizedBox(height: AppSpacing.lg),
                _StatsRow(profile: profile),
                const SectionHeader(title: 'Mon activité'),
                AppCard(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                  child: Column(
                    children: [
                      _MenuRow(
                        icon: Icons.insights_rounded,
                        label: 'Tableau de bord',
                        onTap: () => context.push('/dashboard'),
                      ),
                      _MenuRow(
                        icon: Icons.luggage_outlined,
                        label: 'Mes voyages',
                        onTap: () => context.push('/my-trips'),
                      ),
                      _MenuRow(
                        icon: Icons.move_to_inbox_outlined,
                        label: 'Colis reçus',
                        onTap: () => context.push('/received-requests'),
                      ),
                      _MenuRow(
                        icon: Icons.inventory_2_outlined,
                        label: 'Mes demandes',
                        onTap: () => context.push('/my-requests'),
                      ),
                      _MenuRow(
                        icon: Icons.add_road_rounded,
                        label: 'Publier un voyage',
                        onTap: () => context.push('/create-trip'),
                        isLast: true,
                      ),
                    ],
                  ),
                ),
                const SectionHeader(title: 'Compte'),
                AppCard(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                  child: Column(
                    children: [
                      _MenuRow(
                        icon: Icons.person_outline_rounded,
                        label: 'Modifier mon profil',
                        onTap: () => context.push('/edit-profile'),
                      ),
                      _MenuRow(
                        icon: Icons.verified_user_outlined,
                        label: 'Vérification d\'identité',
                        onTap: () => context.push('/request-verification'),
                      ),
                      _MenuRow(
                        icon: Icons.shield_outlined,
                        label: 'Sécurité du compte',
                        onTap: () => context.push('/security'),
                      ),
                      if (isAdmin)
                        _MenuRow(
                          icon: Icons.admin_panel_settings_outlined,
                          label: 'Modération',
                          onTap: () => context.push('/moderation'),
                        ),
                      _MenuRow(
                        icon: Icons.settings_outlined,
                        label: 'Paramètres',
                        onTap: () => context.push('/settings'),
                        isLast: true,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xxl),
                AppButton.outline(
                  label: 'Se déconnecter',
                  icon: Icons.logout_rounded,
                  onPressed: _signOut,
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// Bloc d'identité : photo, nom, identifiant public partageable.
class _IdentityCard extends StatelessWidget {
  const _IdentityCard({required this.profile});

  final UserProfileEntity profile;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return AppCard(
      child: Column(
        children: [
          AppAvatar(
            name: profile.fullName,
            imageUrl: profile.avatarUrl,
            size: 84,
            isVerified: profile.verificationStatus == VerificationStatus.approved,
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            profile.fullName,
            textAlign: TextAlign.center,
            style: context.texts.headlineSmall,
          ),
          const SizedBox(height: AppSpacing.xs),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.xs,
            ),
            decoration: BoxDecoration(
              color: tokens.surfaceMuted,
              borderRadius: AppRadius.pillAll,
            ),
            child: Text('@${profile.publicId}', style: context.texts.labelMedium),
          ),
          if (profile.city != null || profile.country != null) ...[
            const SizedBox(height: AppSpacing.md),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.place_outlined, size: 15, color: tokens.textTertiary),
                const SizedBox(width: AppSpacing.xs),
                Text(
                  [profile.city, profile.country].whereType<String>().join(', '),
                  style: context.texts.bodySmall,
                ),
              ],
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          AppButton.secondary(
            label: 'Modifier mon profil',
            icon: Icons.edit_outlined,
            size: AppButtonSize.medium,
            onPressed: () => context.push('/edit-profile'),
          ),
        ],
      ),
    );
  }
}

class _StatsRow extends StatelessWidget {
  const _StatsRow({required this.profile});

  final UserProfileEntity profile;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _Stat(
            value: profile.ratingCount == 0 ? '—' : profile.ratingAvg.toStringAsFixed(1),
            label: 'Note moyenne',
            icon: Icons.star_rounded,
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: _Stat(
            value: '${profile.ratingCount}',
            label: profile.ratingCount > 1 ? 'Avis reçus' : 'Avis reçu',
            icon: Icons.reviews_outlined,
          ),
        ),
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label, required this.icon});

  final String value;
  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.lg,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: context.tokens.textSecondary),
          const SizedBox(height: AppSpacing.sm),
          Text(value, style: context.texts.headlineSmall),
          Text(label, style: context.texts.bodySmall),
        ],
      ),
    );
  }
}

/// Invitation à faire vérifier son identité — un profil vérifié inspire
/// nettement plus confiance aux expéditeurs.
class _VerificationPrompt extends StatelessWidget {
  const _VerificationPrompt({required this.status});

  final VerificationStatus status;

  @override
  Widget build(BuildContext context) {
    final (tone, title, message, showAction) = switch (status) {
      VerificationStatus.none => (
          AppNoticeTone.info,
          'Faites vérifier votre identité',
          'Un badge vérifié rassure vos interlocuteurs et fait accepter '
              'vos demandes plus vite.',
          true,
        ),
      VerificationStatus.pending => (
          AppNoticeTone.warning,
          'Vérification en cours',
          'Vos documents sont en cours d\'examen. Vous serez informé '
              'dès qu\'une décision sera prise.',
          false,
        ),
      VerificationStatus.rejected => (
          AppNoticeTone.danger,
          'Vérification refusée',
          'Vos documents n\'ont pas pu être validés. Vous pouvez '
              'soumettre une nouvelle demande.',
          true,
        ),
      VerificationStatus.approved => (AppNoticeTone.success, '', '', false),
    };

    return AppNoticeCard(
      tone: tone,
      icon: Icons.verified_user_outlined,
      title: title,
      message: message,
      action: showAction
          ? AppButton(
              label: 'Commencer la vérification',
              size: AppButtonSize.small,
              expanded: false,
              onPressed: () => context.push('/request-verification'),
            )
          : StatusPill.verification(context, status, compact: true),
    );
  }
}

class _MenuRow extends StatelessWidget {
  const _MenuRow({
    required this.icon,
    required this.label,
    required this.onTap,
    this.isLast = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return Column(
      children: [
        InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.lg,
            ),
            child: Row(
              children: [
                Icon(icon, size: 20, color: tokens.textSecondary),
                const SizedBox(width: AppSpacing.lg),
                Expanded(child: Text(label, style: context.texts.bodyLarge)),
                Icon(Icons.chevron_right_rounded, size: 20, color: tokens.textTertiary),
              ],
            ),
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
