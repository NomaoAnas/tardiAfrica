// lib/features/auth/presentation/screens/security_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_feedback.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/state_views.dart';
import '../providers/auth_providers.dart';

/// Sécurité du compte : mot de passe, sessions ouvertes, membres bloqués.
class SecurityScreen extends ConsumerStatefulWidget {
  const SecurityScreen({super.key});

  @override
  ConsumerState<SecurityScreen> createState() => _SecurityScreenState();
}

class _SecurityScreenState extends ConsumerState<SecurityScreen> {
  final _formKey = GlobalKey<FormState>();
  final _currentController = TextEditingController();
  final _newController = TextEditingController();
  final _confirmController = TextEditingController();
  bool _isSaving = false;
  bool _obscure = true;

  @override
  void dispose() {
    _currentController.dispose();
    _newController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _changePassword() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);
    final error = await ref.read(authNotifierProvider.notifier).changePassword(
          currentPassword: _currentController.text,
          newPassword: _newController.text,
        );
    if (!mounted) return;
    setState(() => _isSaving = false);

    if (error != null) {
      AppFeedback.error(context, error);
      return;
    }
    _formKey.currentState!.reset();
    _currentController.clear();
    _newController.clear();
    _confirmController.clear();
    AppFeedback.success(
      context,
      'Mot de passe modifié. Vos autres appareils ont été déconnectés.',
    );
  }

  Future<void> _signOutEverywhere() async {
    final confirmed = await AppFeedback.confirm(
      context,
      isDestructive: true,
      icon: Icons.devices_other_rounded,
      title: 'Déconnecter tous les appareils ?',
      message: 'Toutes les sessions, y compris celle-ci, seront fermées. '
          'Utile si vous avez perdu un téléphone.',
      confirmLabel: 'Tout déconnecter',
    );
    if (!confirmed || !mounted) return;

    final error = await ref.read(authNotifierProvider.notifier).signOutEverywhere();
    if (!mounted) return;
    if (error != null) {
      AppFeedback.error(context, error);
      return;
    }
    context.go('/login');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Sécurité du compte')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(AppSpacing.lg, 0, AppSpacing.lg, AppSpacing.huge),
        children: [
          const SectionHeader(
            title: 'Mot de passe',
            subtitle: 'Le changer ferme vos sessions sur les autres appareils',
          ),
          AppCard(
            child: Form(
              key: _formKey,
              child: Column(
                children: [
                  AppTextField(
                    label: 'Mot de passe actuel',
                    controller: _currentController,
                    obscureText: _obscure,
                    prefixIcon: Icons.lock_outline_rounded,
                    validator: (v) => (v == null || v.isEmpty) ? 'Mot de passe requis' : null,
                    suffix: IconButton(
                      tooltip: _obscure ? 'Afficher' : 'Masquer',
                      icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                      onPressed: () => setState(() => _obscure = !_obscure),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  AppTextField(
                    label: 'Nouveau mot de passe',
                    controller: _newController,
                    obscureText: _obscure,
                    prefixIcon: Icons.password_rounded,
                    helper: '8 caractères minimum',
                    validator: Validators.validatePassword,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  AppTextField(
                    label: 'Confirmer le nouveau mot de passe',
                    controller: _confirmController,
                    obscureText: _obscure,
                    prefixIcon: Icons.password_rounded,
                    validator: (v) =>
                        v != _newController.text ? 'Les mots de passe ne correspondent pas' : null,
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  AppButton(
                    label: 'Changer le mot de passe',
                    isLoading: _isSaving,
                    onPressed: _changePassword,
                  ),
                ],
              ),
            ),
          ),
          const SectionHeader(title: 'Sessions et confidentialité'),
          AppCard(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
            child: Column(
              children: [
                ListTile(
                  leading: Icon(Icons.block_rounded, color: context.tokens.textSecondary),
                  title: const Text('Membres bloqués'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push('/blocked-users'),
                ),
                Divider(height: 1, color: context.tokens.border),
                ListTile(
                  leading: Icon(Icons.devices_other_rounded, color: context.tokens.danger),
                  title: Text(
                    'Déconnecter tous les appareils',
                    style: TextStyle(color: context.tokens.danger),
                  ),
                  onTap: _signOutEverywhere,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          const AppNoticeCard(
            icon: Icons.shield_outlined,
            message: 'Votre email n\'est jamais visible par les autres membres. '
                'Votre téléphone n\'est partagé qu\'avec un voyageur ou un '
                'expéditeur avec qui un colis est en cours.',
          ),
        ],
      ),
    );
  }
}
