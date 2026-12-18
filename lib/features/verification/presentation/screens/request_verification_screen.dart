// lib/features/verification/presentation/screens/request_verification_screen.dart
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/constants/app_enums.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_feedback.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../../core/widgets/status_pill.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../profile/presentation/providers/profile_providers.dart';
import '../providers/verification_providers.dart';

/// Nombre maximum de documents acceptés par le serveur.
const _maxDocuments = 5;

class RequestVerificationScreen extends ConsumerStatefulWidget {
  const RequestVerificationScreen({super.key});

  @override
  ConsumerState<RequestVerificationScreen> createState() => _RequestVerificationScreenState();
}

class _RequestVerificationScreenState extends ConsumerState<RequestVerificationScreen> {
  VerificationDocumentType _type = VerificationDocumentType.nationalId;
  final List<String> _filePaths = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final user = ref.read(authNotifierProvider).user;
      if (user != null) {
        ref.read(verificationNotifierProvider.notifier).loadMyVerificationStatus(user.id);
      }
    });
  }

  Future<void> _addDocument() async {
    if (_filePaths.length >= _maxDocuments) {
      AppFeedback.info(context, 'Vous pouvez joindre $_maxDocuments documents au maximum.');
      return;
    }

    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Photographier le document'),
              onTap: () => Navigator.pop(sheetContext, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Choisir dans la galerie'),
              onTap: () => Navigator.pop(sheetContext, ImageSource.gallery),
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
        ),
      ),
    );

    if (source == null) return;

    // Qualité un peu plus élevée que pour un avatar : les mentions d'une
    // pièce d'identité doivent rester lisibles à la relecture.
    final picked = await ImagePicker().pickImage(
      source: source,
      imageQuality: 88,
      maxWidth: 1800,
    );
    if (picked == null) return;

    setState(() => _filePaths.add(picked.path));
  }

  Future<void> _submit() async {
    if (_filePaths.isEmpty) {
      AppFeedback.error(context, 'Ajoutez au moins une photo de votre document.');
      return;
    }

    final user = ref.read(authNotifierProvider).user;
    if (user == null) return;

    final success = await ref.read(verificationNotifierProvider.notifier).submitRequest(
          userId: user.id,
          documentFilePaths: _filePaths,
          documentType: _type,
        );

    if (!mounted) return;

    if (!success) {
      AppFeedback.error(
        context,
        ref.read(verificationNotifierProvider).errorMessage ?? "Envoi impossible",
      );
      return;
    }

    // Le profil affiche désormais « vérification en cours ».
    ref.read(myProfileNotifierProvider.notifier).loadProfile(user.id);

    AppFeedback.success(context, 'Demande envoyée — elle sera examinée sous peu.');
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(verificationNotifierProvider);

    // Une demande déjà en cours ou validée n'a pas à être resoumise : on
    // affiche l'état plutôt qu'un formulaire qui serait refusé.
    final isLocked = state.status == VerificationStatus.pending ||
        state.status == VerificationStatus.approved;

    return Scaffold(
      appBar: AppBar(title: const Text('Vérification d\'identité')),
      body: isLocked
          ? _StatusView(status: state.status, reviewNote: state.reviewNote)
          : ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.lg,
                AppSpacing.lg,
                AppSpacing.huge,
              ),
              children: [
                const AppNoticeCard(
                  icon: Icons.lock_outline_rounded,
                  title: 'Vos documents restent privés',
                  message: 'Ils sont transmis de façon chiffrée, stockés dans un espace '
                      'non public et servent uniquement à confirmer votre identité.',
                ),
                if (state.status == VerificationStatus.rejected &&
                    state.reviewNote != null) ...[
                  const SizedBox(height: AppSpacing.lg),
                  AppNoticeCard(
                    tone: AppNoticeTone.danger,
                    icon: Icons.gpp_bad_rounded,
                    title: 'Demande précédente refusée',
                    message: state.reviewNote!,
                  ),
                ],
                const SectionHeader(title: 'Type de document'),
                AppCard(
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  child: Column(
                    children: [
                      for (final type in VerificationDocumentType.values)
                        _TypeOption(
                          type: type,
                          selected: _type == type,
                          onSelect: () => setState(() => _type = type),
                        ),
                    ],
                  ),
                ),
                SectionHeader(
                  title: 'Photos du document',
                  subtitle: _filePaths.isEmpty
                      ? 'Recto et verso si votre document en comporte'
                      : '${_filePaths.length} sur $_maxDocuments',
                ),
                _DocumentGrid(
                  filePaths: _filePaths,
                  onAdd: _addDocument,
                  onRemove: (index) => setState(() => _filePaths.removeAt(index)),
                ),
                const SizedBox(height: AppSpacing.xxl),
                AppButton(
                  label: 'Envoyer ma demande',
                  icon: Icons.verified_user_outlined,
                  isLoading: state.isLoading,
                  onPressed: _filePaths.isEmpty ? null : _submit,
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  'L\'examen prend généralement moins de 48 heures.',
                  textAlign: TextAlign.center,
                  style: context.texts.bodySmall,
                ),
              ],
            ),
    );
  }
}

class _StatusView extends StatelessWidget {
  const _StatusView({required this.status, this.reviewNote});

  final VerificationStatus status;
  final String? reviewNote;

  @override
  Widget build(BuildContext context) {
    final isApproved = status == VerificationStatus.approved;

    return Padding(
      padding: const EdgeInsets.all(AppSpacing.xxl),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 88,
            height: 88,
            decoration: BoxDecoration(
              color: isApproved ? context.tokens.successSurface : context.tokens.warningSurface,
              shape: BoxShape.circle,
            ),
            child: Icon(
              isApproved ? Icons.verified_rounded : Icons.hourglass_top_rounded,
              size: 40,
              color: isApproved ? context.tokens.success : context.tokens.warning,
            ),
          ),
          const SizedBox(height: AppSpacing.xxl),
          Text(
            isApproved ? 'Identité vérifiée' : 'Demande en cours d\'examen',
            textAlign: TextAlign.center,
            style: context.texts.headlineSmall,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            isApproved
                ? 'Votre badge est visible sur votre profil et sur toutes vos annonces.'
                : 'Nous examinons vos documents. Vous serez informé dès qu\'une '
                    'décision sera prise.',
            textAlign: TextAlign.center,
            style: context.texts.bodyMedium?.copyWith(height: 1.5),
          ),
          const SizedBox(height: AppSpacing.xl),
          StatusPill.verification(context, status),
          if (reviewNote != null) ...[
            const SizedBox(height: AppSpacing.xl),
            AppNoticeCard(message: reviewNote!, title: 'Note de l\'équipe'),
          ],
        ],
      ),
    );
  }
}

class _TypeOption extends StatelessWidget {
  const _TypeOption({required this.type, required this.selected, required this.onSelect});

  final VerificationDocumentType type;
  final bool selected;
  final VoidCallback onSelect;

  (IconData, String, String) get _describe => switch (type) {
        VerificationDocumentType.nationalId => (
            Icons.badge_outlined,
            'Carte nationale d\'identité',
            'Recto et verso',
          ),
        VerificationDocumentType.passport => (
            Icons.book_outlined,
            'Passeport',
            'Page avec la photo',
          ),
        VerificationDocumentType.drivingLicense => (
            Icons.directions_car_outlined,
            'Permis de conduire',
            'Recto et verso',
          ),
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

class _DocumentGrid extends StatelessWidget {
  const _DocumentGrid({
    required this.filePaths,
    required this.onAdd,
    required this.onRemove,
  });

  final List<String> filePaths;
  final VoidCallback onAdd;
  final ValueChanged<int> onRemove;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return Wrap(
      spacing: AppSpacing.md,
      runSpacing: AppSpacing.md,
      children: [
        for (var i = 0; i < filePaths.length; i++)
          SizedBox(
            width: 104,
            height: 132,
            child: Stack(
              children: [
                Positioned.fill(
                  child: ClipRRect(
                    borderRadius: AppRadius.mdAll,
                    child: Image.file(
                      File(filePaths[i]),
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(
                        color: tokens.surfaceMuted,
                        child: Icon(Icons.broken_image_outlined, color: tokens.textTertiary),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: 4,
                  right: 4,
                  child: Material(
                    color: Colors.black.withValues(alpha: 0.55),
                    shape: const CircleBorder(),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () => onRemove(i),
                      child: const Padding(
                        padding: EdgeInsets.all(4),
                        child: Icon(Icons.close_rounded, size: 16, color: Colors.white),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        if (filePaths.length < _maxDocuments)
          SizedBox(
            width: 104,
            height: 132,
            child: Material(
              color: tokens.surfaceMuted,
              borderRadius: AppRadius.mdAll,
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: onAdd,
                child: Ink(
                  decoration: BoxDecoration(
                    borderRadius: AppRadius.mdAll,
                    border: Border.all(color: tokens.borderStrong),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.add_a_photo_outlined, size: 24, color: tokens.textSecondary),
                      const SizedBox(height: AppSpacing.sm),
                      Text('Ajouter', style: context.texts.labelSmall),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
