// lib/features/reviews/presentation/screens/leave_review_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_feedback.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../providers/review_providers.dart';

class LeaveReviewScreen extends ConsumerStatefulWidget {
  const LeaveReviewScreen({super.key, required this.requestId, this.targetName});

  final String requestId;
  final String? targetName;

  @override
  ConsumerState<LeaveReviewScreen> createState() => _LeaveReviewScreenState();
}

class _LeaveReviewScreenState extends ConsumerState<LeaveReviewScreen> {
  final _commentController = TextEditingController();
  int _rating = 0;
  bool _isSending = false;

  static const _hints = ['', 'Très décevant', 'Décevant', 'Correct', 'Bien', 'Excellent'];

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _isSending = true);
    final comment = _commentController.text.trim();
    final error = await submitReview(
      ref,
      requestId: widget.requestId,
      rating: _rating,
      comment: comment.isEmpty ? null : comment,
    );
    if (!mounted) return;
    setState(() => _isSending = false);

    if (error != null) {
      AppFeedback.error(context, error);
      return;
    }
    AppFeedback.success(context, 'Merci ! Votre avis aide toute la communauté.');
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final name = widget.targetName ?? 'votre interlocuteur';

    return Scaffold(
      appBar: AppBar(title: const Text('Laisser un avis')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          AppCard(
            child: Column(
              children: [
                Text(
                  'Comment s\'est passé l\'échange avec $name ?',
                  textAlign: TextAlign.center,
                  style: context.texts.titleMedium,
                ),
                const SizedBox(height: AppSpacing.lg),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var star = 1; star <= 5; star++)
                      IconButton(
                        tooltip: '$star sur 5',
                        iconSize: 40,
                        onPressed: () => setState(() => _rating = star),
                        icon: Icon(
                          star <= _rating ? Icons.star_rounded : Icons.star_outline_rounded,
                          color: star <= _rating
                              ? context.tokens.warning
                              : context.tokens.borderStrong,
                        ),
                      ),
                  ],
                ),
                AnimatedSwitcher(
                  duration: AppDuration.fast,
                  child: Text(
                    _hints[_rating],
                    key: ValueKey(_rating),
                    style: context.texts.labelLarge,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          AppTextField(
            label: 'Votre commentaire (facultatif)',
            controller: _commentController,
            hint: 'Ponctualité, soin du colis, communication…',
            maxLines: 5,
            minLines: 3,
            maxLength: 1000,
            textCapitalization: TextCapitalization.sentences,
            helper: 'Votre avis sera public sur le profil de $name.',
          ),
          const SizedBox(height: AppSpacing.xl),
          AppButton(
            label: 'Publier l\'avis',
            icon: Icons.send_rounded,
            isLoading: _isSending,
            onPressed: _rating == 0 ? null : _submit,
          ),
        ],
      ),
    );
  }
}
