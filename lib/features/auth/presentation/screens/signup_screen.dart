// lib/features/auth/presentation/screens/signup_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_feedback.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../providers/auth_providers.dart';
import '../widgets/auth_layout.dart';

class SignupScreen extends ConsumerStatefulWidget {
  const SignupScreen({super.key});

  @override
  ConsumerState<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends ConsumerState<SignupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _emailFocus = FocusNode();
  final _passwordFocus = FocusNode();

  bool _obscurePassword = true;
  String _password = '';

  @override
  void initState() {
    super.initState();
    _passwordController.addListener(() {
      if (_password != _passwordController.text) {
        setState(() => _password = _passwordController.text);
      }
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _emailFocus.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  Future<void> _handleSignup() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    final email = _emailController.text.trim();
    final userId = await ref.read(authNotifierProvider.notifier).signUp(
          fullName: _nameController.text.trim(),
          email: email,
          password: _passwordController.text,
        );

    if (!mounted) return;

    if (userId == null) {
      AppFeedback.error(
        context,
        ref.read(authNotifierProvider).errorMessage ?? "Erreur lors de l'inscription",
      );
      return;
    }

    context.push('/otp-verification', extra: {
      'email': email,
      'userId': userId,
      'isNewAccount': true,
    });
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = ref.watch(authNotifierProvider).isLoading;

    return AuthLayout(
      title: 'Créer un compte',
      subtitle: 'Rejoignez la communauté qui fait voyager les colis entre l\'Afrique et le monde.',
      content: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppTextField(
              label: 'Nom complet',
              controller: _nameController,
              hint: 'Awa Diop',
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              prefixIcon: Icons.person_outline_rounded,
              validator: (value) => Validators.validateRequired(value, fieldName: 'Le nom'),
              onFieldSubmitted: (_) => _emailFocus.requestFocus(),
            ),
            const SizedBox(height: AppSpacing.xl),
            AppTextField(
              label: 'Adresse email',
              controller: _emailController,
              focusNode: _emailFocus,
              hint: 'vous@exemple.com',
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              prefixIcon: Icons.mail_outline_rounded,
              validator: Validators.validateEmail,
              helper: 'Un code de vérification y sera envoyé.',
              onFieldSubmitted: (_) => _passwordFocus.requestFocus(),
            ),
            const SizedBox(height: AppSpacing.xl),
            AppTextField(
              label: 'Mot de passe',
              controller: _passwordController,
              focusNode: _passwordFocus,
              hint: 'Au moins 8 caractères',
              obscureText: _obscurePassword,
              textInputAction: TextInputAction.done,
              prefixIcon: Icons.lock_outline_rounded,
              validator: Validators.validatePassword,
              onFieldSubmitted: (_) => _handleSignup(),
              suffix: IconButton(
                icon: Icon(
                  _obscurePassword ? Icons.visibility_off_rounded : Icons.visibility_rounded,
                  size: 20,
                ),
                tooltip: _obscurePassword ? 'Afficher le mot de passe' : 'Masquer le mot de passe',
                onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
              ),
            ),
            if (_password.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.md),
              _PasswordStrength(password: _password),
            ],
            const SizedBox(height: AppSpacing.xxl),
            AppButton(
              label: 'Créer mon compte',
              isLoading: isLoading,
              onPressed: _handleSignup,
            ),
          ],
        ),
      ),
      footer: AuthFooterLink(
        question: 'Déjà inscrit ?',
        actionLabel: 'Se connecter',
        onPressed: () => context.go('/login'),
      ),
    );
  }
}

/// Jauge de robustesse du mot de passe.
///
/// Purement indicative : la règle bloquante reste les 8 caractères minimum,
/// vérifiée aussi côté serveur. Elle sert à encourager, pas à empêcher.
class _PasswordStrength extends StatelessWidget {
  const _PasswordStrength({required this.password});

  final String password;

  int get _score {
    var score = 0;
    if (password.length >= 8) score++;
    if (password.length >= 12) score++;
    if (RegExp(r'[A-Z]').hasMatch(password) && RegExp(r'[a-z]').hasMatch(password)) score++;
    if (RegExp(r'[0-9]').hasMatch(password)) score++;
    if (RegExp(r'[^A-Za-z0-9]').hasMatch(password)) score++;
    return score.clamp(0, 4);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final score = _score;

    final (label, color) = switch (score) {
      0 || 1 => ('Trop faible', tokens.danger),
      2 => ('Correct', tokens.warning),
      3 => ('Solide', tokens.success),
      _ => ('Excellent', tokens.success),
    };

    return Row(
      children: [
        for (var i = 0; i < 4; i++) ...[
          Expanded(
            child: AnimatedContainer(
              duration: AppDuration.fast,
              height: 4,
              decoration: BoxDecoration(
                color: i < score ? color : tokens.surfaceMuted,
                borderRadius: AppRadius.pillAll,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
        ],
        const SizedBox(width: AppSpacing.sm),
        SizedBox(
          width: 78,
          child: Text(
            label,
            textAlign: TextAlign.end,
            style: context.texts.labelSmall?.copyWith(color: color),
          ),
        ),
      ],
    );
  }
}
