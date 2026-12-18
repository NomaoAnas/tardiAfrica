// lib/features/requests/presentation/widgets/delivery_code_dialog.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';

/// Saisie du code de remise par le voyageur. Retourne le code à 6 chiffres,
/// ou `null` si l'utilisateur annule.
class DeliveryCodeDialog extends StatefulWidget {
  const DeliveryCodeDialog({super.key, required this.reference});

  final String reference;

  static Future<String?> show(BuildContext context, {required String reference}) {
    return showDialog<String>(
      context: context,
      builder: (_) => DeliveryCodeDialog(reference: reference),
    );
  }

  @override
  State<DeliveryCodeDialog> createState() => _DeliveryCodeDialogState();
}

class _DeliveryCodeDialogState extends State<DeliveryCodeDialog> {
  final _controller = TextEditingController();

  bool get _isComplete => _controller.text.length == 6;

  @override
  void initState() {
    super.initState();
    _controller.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    if (_isComplete) Navigator.of(context).pop(_controller.text);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      icon: Container(
        width: 52,
        height: 52,
        decoration: BoxDecoration(color: context.colors.primaryContainer, shape: BoxShape.circle),
        child: Icon(Icons.password_rounded, color: context.colors.primary, size: 26),
      ),
      title: const Text('Confirmer la remise'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Demandez au destinataire le code à 6 chiffres du colis ${widget.reference}. '
            'Il prouve que le colis a bien été remis.',
            textAlign: TextAlign.center,
            style: context.texts.bodySmall?.copyWith(height: 1.45),
          ),
          const SizedBox(height: AppSpacing.xl),
          TextField(
            controller: _controller,
            autofocus: true,
            keyboardType: TextInputType.number,
            textAlign: TextAlign.center,
            maxLength: 6,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            onSubmitted: (_) => _submit(),
            style: context.texts.headlineMedium?.copyWith(letterSpacing: 10),
            decoration: const InputDecoration(counterText: '', hintText: '••••••'),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Annuler'),
        ),
        FilledButton(
          onPressed: _isComplete ? _submit : null,
          child: const Text('Valider'),
        ),
      ],
    );
  }
}
