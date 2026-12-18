// lib/features/auth/presentation/screens/login_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/demo/demo_mode.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_feedback.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../providers/auth_providers.dart';
import '../widgets/auth_layout.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key, this.redirectTo});

  final String? redirectTo;

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _passwordFocus = FocusNode();
  bool _obscurePassword = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    final result = await ref.read(authNotifierProvider.notifier).signIn(
          email: _emailController.text.trim(),
          password: _passwordController.text,
        );

    if (!mounted) return;

    if (result == null) {
      AppFeedback.error(
        context,
        ref.read(authNotifierProvider).errorMessage ?? 'Échec de la connexion',
      );
      return;
    }

    _emailController.clear();
    _passwordController.clear();

    if (result.requiresVerification) {
      AppFeedback.info(context, 'Compte non vérifié — un nouveau code vient de vous être envoyé.');
      context.push('/otp-verification', extra: {
        'email': result.pendingEmail ?? '',
        'userId': result.pendingUserId ?? '',
        'isNewAccount': false,
      });
      return;
    }

    context.go(widget.redirectTo ?? '/home');
  }

  /// Démo : remplit le compte d'exemple et se connecte.
  void _enterDemo() {
    _emailController.text = kDemoEmail;
    _passwordController.text = kDemoPassword;
    _handleLogin();
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = ref.watch(authNotifierProvider).isLoading;

    return AuthLayout(
      title: 'Bon retour',
      subtitle: 'Connectez-vous pour publier un voyage ou suivre vos colis.',
      content: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (kDemoMode) ...[
              _DemoCard(onEnter: isLoading ? null : _enterDemo),
              const SizedBox(height: AppSpacing.xxl),
            ],
            AppTextField(
              label: 'Adresse email',
              controller: _emailController,
              hint: 'vous@exemple.com',
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              prefixIcon: Icons.mail_outline_rounded,
              validator: Validators.validateEmail,
              onFieldSubmitted: (_) => _passwordFocus.requestFocus(),
            ),
            const SizedBox(height: AppSpacing.xl),
            AppTextField(
              label: 'Mot de passe',
              controller: _passwordController,
              focusNode: _passwordFocus,
              hint: '••••••••',
              obscureText: _obscurePassword,
              textInputAction: TextInputAction.done,
              prefixIcon: Icons.lock_outline_rounded,
              validator: Validators.validatePassword,
              onFieldSubmitted: (_) => _handleLogin(),
              suffix: IconButton(
                icon: Icon(
                  _obscurePassword ? Icons.visibility_off_rounded : Icons.visibility_rounded,
                  size: 20,
                ),
                tooltip: _obscurePassword ? 'Afficher le mot de passe' : 'Masquer le mot de passe',
                onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
              ),
            ),
            const SizedBox(height: AppSpacing.xxl),
            AppButton(
              label: 'Se connecter',
              isLoading: isLoading,
              onPressed: _handleLogin,
            ),
            const SizedBox(height: AppSpacing.xl),
            const AuthDivider(),
            const SizedBox(height: AppSpacing.xl),
            AppButton.outline(
              label: 'Parcourir sans compte',
              icon: Icons.travel_explore_rounded,
              onPressed: () => context.go('/home'),
            ),
          ],
        ),
      ),
      footer: AuthFooterLink(
        question: 'Pas encore de compte ?',
        actionLabel: 'Créer un compte',
        onPressed: () => context.go('/signup'),
      ),
    );
  }
}

/// Encadré du mode démo : un compte d'exemple prêt à l'emploi.
class _DemoCard extends StatelessWidget {
  const _DemoCard({required this.onEnter});

  final VoidCallback? onEnter;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: context.colors.primaryContainer,
        borderRadius: AppRadius.lgAll,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Version de démonstration', style: context.texts.titleSmall),
          const SizedBox(height: AppSpacing.xs),
          Text(
            "Des voyages, des colis et des messages d'exemple. Rien n'est envoyé.",
            style: context.texts.bodySmall?.copyWith(height: 1.45),
          ),
          const SizedBox(height: AppSpacing.md),
          AppButton(
            label: "Entrer avec le compte d'Aminata",
            icon: Icons.arrow_forward_rounded,
            onPressed: onEnter,
          ),
        ],
      ),
    );
  }
}
