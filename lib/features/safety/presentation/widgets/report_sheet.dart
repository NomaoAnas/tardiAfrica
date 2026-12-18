// lib/features/safety/presentation/widgets/report_sheet.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_enums.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_feedback.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../providers/safety_providers.dart';

/// Feuille de signalement, réutilisée pour un membre, un voyage, un colis ou
/// un message.
class ReportSheet extends ConsumerStatefulWidget {
  const ReportSheet({super.key, required this.targetType, required this.targetId});

  final ReportTargetType targetType;
  final String targetId;

  static Future<void> show(
    BuildContext context, {
    required ReportTargetType targetType,
    required String targetId,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(borderRadius: AppRadius.sheet),
      builder: (_) => ReportSheet(targetType: targetType, targetId: targetId),
    );
  }

  @override
  ConsumerState<ReportSheet> createState() => _ReportSheetState();
}

class _ReportSheetState extends ConsumerState<ReportSheet> {
  final _detailsController = TextEditingController();
  ReportReason? _reason;
  bool _isSending = false;

  @override
  void dispose() {
    _detailsController.dispose();
    super.dispose();
  }

  String get _subject => switch (widget.targetType) {
        ReportTargetType.user => 'ce membre',
        ReportTargetType.trip => 'ce voyage',
        ReportTargetType.request => 'ce colis',
        ReportTargetType.message => 'ce message',
      };

  Future<void> _submit() async {
    final reason = _reason;
    if (reason == null) return;

    setState(() => _isSending = true);
    final details = _detailsController.text.trim();
    final error = await ref.read(safetyActionsProvider).report(
          targetType: widget.targetType,
          targetId: widget.targetId,
          reason: reason,
          details: details.isEmpty ? null : details,
        );
    if (!mounted) return;
    setState(() => _isSending = false);

    if (error != null) {
      AppFeedback.error(context, error);
      return;
    }
    AppFeedback.success(context, 'Signalement envoyé. Notre équipe va l\'examiner.');
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(AppSpacing.lg, 0, AppSpacing.lg, AppSpacing.lg + bottomInset),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Signaler $_subject', style: context.texts.titleLarge),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Votre signalement reste confidentiel : la personne concernée '
              'ne saura pas qu\'il vient de vous.',
              style: context.texts.bodySmall,
            ),
            const SizedBox(height: AppSpacing.lg),
            RadioGroup<ReportReason>(
              groupValue: _reason,
              onChanged: (value) => setState(() => _reason = value),
              child: Column(
                children: [
                  for (final reason in ReportReason.values)
                    RadioListTile<ReportReason>(
                      value: reason,
                      title: Text(reason.label, style: context.texts.bodyLarge),
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                    ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            AppTextField(
              label: 'Précisions (facultatif)',
              controller: _detailsController,
              hint: 'Que s\'est-il passé ?',
              maxLines: 4,
              minLines: 2,
              maxLength: 2000,
              textCapitalization: TextCapitalization.sentences,
            ),
            const SizedBox(height: AppSpacing.lg),
            AppButton.danger(
              label: 'Envoyer le signalement',
              icon: Icons.flag_outlined,
              isLoading: _isSending,
              onPressed: _reason == null ? null : _submit,
            ),
          ],
        ),
      ),
    );
  }
}
