// lib/features/profile/presentation/screens/edit_profile_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../providers/profile_providers.dart';

class EditProfileScreen extends ConsumerStatefulWidget {
  const EditProfileScreen({super.key});

  @override
  ConsumerState<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends ConsumerState<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _publicIdController;
  late TextEditingController _phoneController;
  late TextEditingController _countryController;
  late TextEditingController _cityController;

  @override
  void initState() {
    super.initState();
    final profile = ref.read(myProfileNotifierProvider).profile;
    _nameController = TextEditingController(text: profile?.fullName ?? '');
    _publicIdController = TextEditingController(text: profile?.publicId ?? '');
    _phoneController = TextEditingController(text: profile?.phone ?? '');
    _countryController = TextEditingController(text: profile?.country ?? '');
    _cityController = TextEditingController(text: profile?.city ?? '');
  }

  @override
  void dispose() {
    _nameController.dispose();
    _publicIdController.dispose();
    _phoneController.dispose();
    _countryController.dispose();
    _cityController.dispose();
    super.dispose();
  }

  Future<void> _pickAndUploadAvatar() async {
    final profile = ref.read(myProfileNotifierProvider).profile;
    if (profile == null) return;

    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery, imageQuality: 80);
    if (picked == null) return;

    final success = await ref.read(myProfileNotifierProvider.notifier).uploadAvatar(
          userId: profile.userId,
          filePath: picked.path,
        );

    if (!mounted) return;
    if (!success) {
      final error = ref.read(myProfileNotifierProvider).errorMessage;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error ?? "Erreur lors de l'upload")),
      );
    }
  }

  Future<void> _handleSave() async {
    if (!_formKey.currentState!.validate()) return;

    final profile = ref.read(myProfileNotifierProvider).profile;
    if (profile == null) return;

    final newPublicId = _publicIdController.text.trim();
    if (newPublicId != profile.publicId) {
      final available = await ref
          .read(myProfileNotifierProvider.notifier)
          .checkPublicIdAvailable(newPublicId, profile.userId);
      if (!available) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Cet identifiant public est déjà pris")),
        );
        return;
      }
    }

    final success = await ref.read(myProfileNotifierProvider.notifier).updateProfile(
          userId: profile.userId,
          fullName: _nameController.text.trim(),
          publicId: newPublicId,
          phone: _phoneController.text.trim(),
          country: _countryController.text.trim(),
          city: _cityController.text.trim(),
        );

    if (!mounted) return;

    if (success) {
      Navigator.of(context).pop();
    } else {
      final error = ref.read(myProfileNotifierProvider).errorMessage;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error ?? "Erreur lors de la mise à jour")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final profileState = ref.watch(myProfileNotifierProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Modifier le profil')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: GestureDetector(
                    onTap: _pickAndUploadAvatar,
                    child: Stack(
                      children: [
                        CircleAvatar(
                          radius: 50,
                          backgroundColor: Colors.grey.shade200,
                          backgroundImage: profileState.profile?.avatarUrl != null
                              ? NetworkImage(profileState.profile!.avatarUrl!)
                              : null,
                          child: profileState.profile?.avatarUrl == null
                              ? const Icon(Icons.person, size: 40)
                              : null,
                        ),
                        Positioned(
                          bottom: 0,
                          right: 0,
                          child: CircleAvatar(
                            radius: 16,
                            backgroundColor: Theme.of(context).colorScheme.primary,
                            child: const Icon(Icons.camera_alt, size: 16, color: Colors.white),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 32),
                AppTextField(
                  label: 'Nom complet',
                  controller: _nameController,
                  validator: (v) => Validators.validateRequired(v, fieldName: "Le nom"),
                ),
                const SizedBox(height: 16),
                AppTextField(
                  label: 'Identifiant public',
                  controller: _publicIdController,
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) return "L'identifiant est requis";
                    if (!RegExp(r'^[a-zA-Z0-9._]{3,30}$').hasMatch(v.trim())) {
                      return "3 à 30 caractères : lettres, chiffres, points, underscores";
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                AppTextField(
                  label: 'Téléphone',
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                  validator: Validators.validatePhone,
                ),
                const SizedBox(height: 16),
                AppTextField(label: 'Pays', controller: _countryController),
                const SizedBox(height: 16),
                AppTextField(label: 'Ville', controller: _cityController),
                const SizedBox(height: 24),
                AppButton(
                  label: 'Enregistrer',
                  isLoading: profileState.isLoading,
                  onPressed: _handleSave,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}