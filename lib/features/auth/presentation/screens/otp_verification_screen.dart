// lib/features/auth/presentation/screens/otp_verification_screen.dart
import '../../../../core/demo/demo_mode.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_feedback.dart';
import '../providers/auth_providers.dart';
import '../widgets/auth_layout.dart';

const _codeLength = 6;

class OtpVerificationScreen extends ConsumerStatefulWidget {
  const OtpVerificationScreen({
    super.key,
    required this.email,
    required this.userId,
    this.isNewAccount = false,
  });

  final String email;
  final String userId;
  final bool isNewAccount;

  @override
  ConsumerState<OtpVerificationScreen> createState() => _OtpVerificationScreenState();
}

class _OtpVerificationScreenState extends ConsumerState<OtpVerificationScreen> {
  final _controller = TextEditingController();
  final _focusNode = FocusNode();

  Timer? _resendTimer;
  int _secondsLeft = 0;

  /// Identifiant courant : un renvoi de code peut en produire un nouveau.
  late String _userId = widget.userId;

  bool get _canResend => _secondsLeft == 0;
  String get _code => _controller.text;

  @override
  void initState() {
    super.initState();

    _controller.addListener(() {
      setState(() {});
      // Dès que les 6 chiffres sont saisis (ou collés), on valide : inutile de
      // demander un appui supplémentaire sur un bouton.
      if (_code.length == _codeLength) _handleVerify();
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (_userId.isEmpty) {
        AppFeedback.error(context, 'Session de vérification invalide, recommencez la connexion.');
        context.go('/login');
        return;
      }
      _focusNode.requestFocus();
    });
  }

  @override
  void dispose() {
    _resendTimer?.cancel();
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _startCooldown() {
    _resendTimer?.cancel();
    setState(() => _secondsLeft = 60);
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return timer.cancel();
      setState(() => _secondsLeft--);
      if (_secondsLeft <= 0) timer.cancel();
    });
  }

  Future<void> _handleVerify() async {
    if (_code.length != _codeLength) {
      AppFeedback.error(context, 'Le code doit contenir $_codeLength chiffres.');
      return;
    }

    final success = await ref.read(authNotifierProvider.notifier).verifyOtp(
          userId: _userId,
          secret: _code,
        );

    if (!mounted) return;

    if (!success) {
      // Le code est faux : on vide le champ pour que l'utilisateur puisse
      // ressaisir directement, sans avoir à tout effacer.
      _controller.clear();
      _focusNode.requestFocus();
      AppFeedback.error(
        context,
        ref.read(authNotifierProvider).errorMessage ?? 'Code invalide ou expiré',
      );
      return;
    }

    _controller.clear();
    if (widget.isNewAccount) {
      AppFeedback.success(context, 'Compte créé — bienvenue sur TardiAfrica !');
    }
    context.go('/home');
  }

  Future<void> _handleResend() async {
    if (!_canResend) return;

    // Le code est renvoyé d'abord, le compte à rebours ne démarre qu'ensuite :
    // il mesure le délai avant un nouveau renvoi, pas avant celui-ci.
    final newUserId = await ref.read(authNotifierProvider.notifier).resendOtp(email: widget.email);

    if (!mounted) return;

    if (newUserId == null) {
      AppFeedback.error(
        context,
        ref.read(authNotifierProvider).errorMessage ?? "Impossible d'envoyer le code",
      );
      return;
    }

    setState(() => _userId = newUserId);
    _startCooldown();
    AppFeedback.success(context, 'Nouveau code envoyé à ${widget.email}');
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = ref.watch(authNotifierProvider).isLoading;

    return AuthLayout(
      showBack: true,
      icon: Icons.mark_email_read_outlined,
      title: 'Vérifiez votre email',
      subtitle: 'Nous avons envoyé un code à $_codeLength chiffres à ${widget.email}. '
          '${kDemoMode ? 'Dans la démo, le code est $kDemoOtp.' : 'Il expire dans 10 minutes.'}',
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _CodeInput(
            controller: _controller,
            focusNode: _focusNode,
            onCompleted: _handleVerify,
          ),
          const SizedBox(height: AppSpacing.xxl),
          AppButton(
            label: 'Vérifier',
            isLoading: isLoading,
            onPressed: _code.length == _codeLength ? _handleVerify : null,
          ),
          const SizedBox(height: AppSpacing.lg),
          Center(
            child: _canResend
                ? TextButton.icon(
                    onPressed: _handleResend,
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    label: const Text('Renvoyer le code'),
                  )
                : Text(
                    'Nouveau code disponible dans ${_secondsLeft}s',
                    style: context.texts.bodySmall,
                  ),
          ),
        ],
      ),
      footer: Center(
        child: Text(
          'Pensez à vérifier vos spams si le message tarde à arriver.',
          textAlign: TextAlign.center,
          style: context.texts.bodySmall,
        ),
      ),
    );
  }
}

/// Saisie du code à 6 chiffres.
///
/// Un unique `TextField` invisible porte la saisie : le collage depuis l'email
/// et les claviers à suggestions fonctionnent, là où six champs séparés les
/// cassent souvent. Les cases affichées ne sont que la représentation.
class _CodeInput extends StatelessWidget {
  const _CodeInput({
    required this.controller,
    required this.focusNode,
    required this.onCompleted,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final VoidCallback onCompleted;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final code = controller.text;

    return Stack(
      alignment: Alignment.center,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: List.generate(_codeLength, (index) {
            final hasValue = index < code.length;
            final isNext = index == code.length && focusNode.hasFocus;

            return AnimatedContainer(
              duration: AppDuration.fast,
              width: 48,
              height: 60,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: tokens.surfaceMuted,
                borderRadius: AppRadius.mdAll,
                border: Border.all(
                  color: isNext
                      ? context.colors.primary
                      : hasValue
                          ? tokens.borderStrong
                          : tokens.border,
                  width: isNext ? 1.8 : 1,
                ),
              ),
              child: Text(
                hasValue ? code[index] : '',
                style: context.texts.headlineSmall,
              ),
            );
          }),
        ),
        // Champ réel, rendu invisible mais bien présent dans l'arbre pour
        // conserver le clavier système et l'autofill du code reçu par email.
        Positioned.fill(
          child: Opacity(
            opacity: 0,
            child: TextField(
              controller: controller,
              focusNode: focusNode,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(_codeLength),
              ],
              autofillHints: const [AutofillHints.oneTimeCode],
              showCursor: false,
              enableInteractiveSelection: false,
              onSubmitted: (_) => onCompleted(),
            ),
          ),
        ),
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onTap: focusNode.requestFocus,
          ),
        ),
      ],
    );
  }
}
