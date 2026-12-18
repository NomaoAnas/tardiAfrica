// lib/features/profile/presentation/screens/edit_profile_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/constants/app_enums.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/app_avatar.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_feedback.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/location_selector.dart';
import '../../../../core/widgets/state_views.dart';
import '../providers/profile_providers.dart';

class EditProfileScreen extends ConsumerStatefulWidget {
  const EditProfileScreen({super.key});

  @override
  ConsumerState<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends ConsumerState<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();

  late final _nameController = TextEditingController();
  late final _publicIdController = TextEditingController();
  late final _phoneController = TextEditingController();

  String? _country;
  String? _city;

  bool _isSaving = false;
  bool _isUploadingAvatar = false;

  @override
  void initState() {
    super.initState();
    final profile = ref.read(myProfileNotifierProvider).profile;
    _nameController.text = profile?.fullName ?? '';
    _publicIdController.text = profile?.publicId ?? '';
    _phoneController.text = profile?.phone ?? '';
    _country = profile?.country;
    _city = profile?.city;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _publicIdController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _pickAvatar() async {
    final profile = ref.read(myProfileNotifierProvider).profile;
    if (profile == null) return;

    final source = await _askImageSource();
    if (source == null || !mounted) return;

    // On compresse et borne la taille dès la prise de vue : un original de
    // 8 Mo dépasserait la limite d'upload du serveur.
    final picked = await ImagePicker().pickImage(
      source: source,
      imageQuality: 80,
      maxWidth: 1024,
      maxHeight: 1024,
    );
    if (picked == null || !mounted) return;

    setState(() => _isUploadingAvatar = true);
    final success = await ref.read(myProfileNotifierProvider.notifier).uploadAvatar(
          userId: profile.userId,
          filePath: picked.path,
        );

    if (!mounted) return;
    setState(() => _isUploadingAvatar = false);

    if (success) {
      AppFeedback.success(context, 'Photo de profil mise à jour.');
    } else {
      AppFeedback.error(
        context,
        ref.read(myProfileNotifierProvider).errorMessage ?? "Envoi de la photo impossible",
      );
    }
  }

  Future<ImageSource?> _askImageSource() {
    return showModalBottomSheet<ImageSource>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Choisir dans la galerie'),
              onTap: () => Navigator.pop(sheetContext, ImageSource.gallery),
            ),
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Prendre une photo'),
              onTap: () => Navigator.pop(sheetContext, ImageSource.camera),
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
        ),
      ),
    );
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    final profile = ref.read(myProfileNotifierProvider).profile;
    if (profile == null) return;

    setState(() => _isSaving = true);

    final publicId = _publicIdController.text.trim().toLowerCase();

    // On vérifie la disponibilité avant d'envoyer : le message est plus clair
    // qu'un 409 renvoyé après coup, et le champ concerné est identifié.
    if (publicId != profile.publicId) {
      final available = await ref
          .read(myProfileNotifierProvider.notifier)
          .checkPublicIdAvailable(publicId, profile.userId);

      if (!mounted) return;
      if (!available) {
        setState(() => _isSaving = false);
        AppFeedback.error(context, 'L\'identifiant « $publicId » est déjà pris.');
        return;
      }
    }

    final success = await ref.read(myProfileNotifierProvider.notifier).updateProfile(
          userId: profile.userId,
          fullName: _nameController.text.trim(),
          publicId: publicId,
          phone: _phoneController.text.trim(),
          country: _country,
          city: _city,
        );

    if (!mounted) return;
    setState(() => _isSaving = false);

    if (!success) {
      AppFeedback.error(
        context,
        ref.read(myProfileNotifierProvider).errorMessage ?? 'Enregistrement impossible',
      );
      return;
    }

    AppFeedback.success(context, 'Profil mis à jour.');
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(myProfileNotifierProvider).profile;

    if (profile == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Modifier mon profil')),
        body: const LoadingView(),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Modifier mon profil')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.lg,
            AppSpacing.lg,
            AppSpacing.huge,
          ),
          children: [
            Center(
              child: _AvatarPicker(
                name: profile.fullName,
                imageUrl: profile.avatarUrl,
                isVerified: profile.verificationStatus == VerificationStatus.approved,
                isUploading: _isUploadingAvatar,
                onTap: _pickAvatar,
              ),
            ),
            const SizedBox(height: AppSpacing.xxl),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Informations', style: context.texts.titleSmall),
                  const SizedBox(height: AppSpacing.lg),
                  AppTextField(
                    label: 'Nom complet',
                    isRequired: true,
                    controller: _nameController,
                    prefixIcon: Icons.person_outline_rounded,
                    textCapitalization: TextCapitalization.words,
                    validator: (value) => Validators.validateRequired(value, fieldName: 'Le nom'),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  AppTextField(
                    label: 'Identifiant public',
                    isRequired: true,
                    controller: _publicIdController,
                    prefixIcon: Icons.alternate_email_rounded,
                    helper: 'Lettres minuscules, chiffres et points uniquement.',
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z0-9.]')),
                      TextInputFormatter.withFunction(
                        (_, next) => next.copyWith(text: next.text.toLowerCase()),
                      ),
                    ],
                    validator: (value) {
                      final trimmed = value?.trim() ?? '';
                      if (trimmed.length < 3) {
                        return "L'identifiant doit contenir au moins 3 caractères";
                      }
                      if (!RegExp(r'^[a-z0-9.]+$').hasMatch(trimmed)) {
                        return 'Caractères autorisés : lettres, chiffres et points';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  AppTextField(
                    label: 'Téléphone',
                    controller: _phoneController,
                    hint: '+221 77 000 00 00',
                    keyboardType: TextInputType.phone,
                    prefixIcon: Icons.phone_outlined,
                    validator: (value) {
                      // Champ facultatif : on ne valide le format que s'il est rempli.
                      if (value == null || value.trim().isEmpty) return null;
                      return Validators.validatePhone(value);
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Localisation', style: context.texts.titleSmall),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Affichée sur votre profil public.',
                    style: context.texts.bodySmall,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  CountrySelector(
                    labelText: 'Pays',
                    value: _country,
                    onChanged: (value) => setState(() {
                      _country = value;
                      _city = null;
                    }),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  CitySelector(
                    labelText: 'Ville',
                    selectedCountry: _country,
                    value: _city,
                    onChanged: (value) => setState(() => _city = value),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xxl),
            AppButton(
              label: 'Enregistrer',
              isLoading: _isSaving,
              onPressed: _save,
            ),
          ],
        ),
      ),
    );
  }
}

class _AvatarPicker extends StatelessWidget {
  const _AvatarPicker({
    required this.name,
    required this.imageUrl,
    required this.isVerified,
    required this.isUploading,
    required this.onTap,
  });

  final String name;
  final String? imageUrl;
  final bool isVerified;
  final bool isUploading;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Stack(
          clipBehavior: Clip.none,
          children: [
            AppAvatar(name: name, imageUrl: imageUrl, size: 104, isVerified: isVerified),
            if (isUploading)
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.45),
                    shape: BoxShape.circle,
                  ),
                  child: const Center(
                    child: SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white),
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        AppButton.ghost(
          label: 'Changer la photo',
          icon: Icons.photo_camera_outlined,
          size: AppButtonSize.small,
          onPressed: isUploading ? null : onTap,
        ),
      ],
    );
  }
}
