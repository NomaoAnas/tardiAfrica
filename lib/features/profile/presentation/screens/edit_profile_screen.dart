// lib/features/profile/presentation/screens/edit_profile_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/location_selector.dart';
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
  String? _selectedCountry;
  String? _selectedCity;

  @override
  void initState() {
    super.initState();
    final profile = ref.read(myProfileNotifierProvider).profile;
    _nameController = TextEditingController(text: profile?.fullName ?? '');
    _publicIdController = TextEditingController(text: profile?.publicId ?? '');
    _phoneController = TextEditingController(text: profile?.phone ?? '');
    _selectedCountry = profile?.country;
    _selectedCity = profile?.city;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _publicIdController.dispose();
    _phoneController.dispose();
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
    
    final colorScheme = Theme.of(context).colorScheme;
    
    if (!success) {
      final error = ref.read(myProfileNotifierProvider).errorMessage;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error ?? "Erreur lors de l'upload"),
          backgroundColor: colorScheme.error,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('✅ Photo de profil mise à jour'),
          backgroundColor: colorScheme.primary,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
    }
  }

  Future<void> _handleSave() async {
    if (!_formKey.currentState!.validate()) return;

    final profile = ref.read(myProfileNotifierProvider).profile;
    if (profile == null) return;

    final colorScheme = Theme.of(context).colorScheme;

    final newPublicId = _publicIdController.text.trim();
    if (newPublicId != profile.publicId) {
      final available = await ref
          .read(myProfileNotifierProvider.notifier)
          .checkPublicIdAvailable(newPublicId, profile.userId);
      if (!available) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text("Cet identifiant public est déjà pris"),
            backgroundColor: colorScheme.error,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
        return;
      }
    }

    final success = await ref.read(myProfileNotifierProvider.notifier).updateProfile(
          userId: profile.userId,
          fullName: _nameController.text.trim(),
          publicId: newPublicId,
          phone: _phoneController.text.trim(),
          country: _selectedCountry,
          city: _selectedCity,
        );

    if (!mounted) return;

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('✅ Profil mis à jour avec succès'),
          backgroundColor: colorScheme.primary,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
      Navigator.of(context).pop();
    } else {
      final error = ref.read(myProfileNotifierProvider).errorMessage;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error ?? "Erreur lors de la mise à jour"),
          backgroundColor: colorScheme.error,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final profileState = ref.watch(myProfileNotifierProvider);
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        backgroundColor: colorScheme.surface,
        elevation: 0,
        title: Text(
          'Modifier le profil',
          style: GoogleFonts.playfairDisplay(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: colorScheme.onSurface,
          ),
        ),
        centerTitle: true,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_rounded,
            color: colorScheme.onSurface,
          ),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Avatar
                Center(
                  child: GestureDetector(
                    onTap: _pickAndUploadAvatar,
                    child: Stack(
                      children: [
                        CircleAvatar(
                          radius: 56,
                          backgroundColor: colorScheme.primary.withOpacity(0.1),
                          backgroundImage: profileState.profile?.avatarUrl != null
                              ? NetworkImage(profileState.profile!.avatarUrl!)
                              : null,
                          child: profileState.profile?.avatarUrl == null
                              ? Icon(
                                  Icons.person_rounded,
                                  size: 48,
                                  color: colorScheme.primary,
                                )
                              : null,
                        ),
                        Positioned(
                          bottom: 0,
                          right: 0,
                          child: Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: colorScheme.primary,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: colorScheme.surface,
                                width: 2,
                              ),
                            ),
                            child: Icon(
                              Icons.camera_alt_rounded,
                              size: 16,
                              color: colorScheme.onPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Center(
                  child: Text(
                    'Appuyez pour changer la photo',
                    style: textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                const SizedBox(height: 32),
                // Champs du formulaire
                AppTextField(
                  label: 'Nom complet',
                  controller: _nameController,
                  validator: (v) => Validators.validateRequired(v, fieldName: "Le nom"),
                  prefixIcon: Icon(
                    Icons.person_outline_rounded,
                    size: 20,
                    color: colorScheme.onSurfaceVariant,
                  ),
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
                  prefixIcon: Icon(
                    Icons.alternate_email_rounded,
                    size: 20,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                // ✅ Texte d'aide ajouté en dessous du champ
                Padding(
                  padding: const EdgeInsets.only(top: 4, left: 4),
                  child: Text(
                    '3 à 30 caractères : lettres, chiffres, points, underscores',
                    style: TextStyle(
                      fontSize: 12,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                AppTextField(
                  label: 'Téléphone',
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                  validator: Validators.validatePhone,
                  prefixIcon: Icon(
                    Icons.phone_outlined,
                    size: 20,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 16),
                CountrySelector(
                  value: _selectedCountry,
                  labelText: 'Pays',
                  onChanged: (value) => setState(() {
                    _selectedCountry = value;
                    _selectedCity = null;
                  }),
                ),
                const SizedBox(height: 16),
                CitySelector(
                  selectedCountry: _selectedCountry,
                  value: _selectedCity,
                  labelText: 'Ville',
                  onChanged: (value) => setState(() => _selectedCity = value),
                ),
                const SizedBox(height: 24),
                AppButton(
                  label: 'Enregistrer',
                  isLoading: profileState.isLoading,
                  onPressed: _handleSave,
                ),
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: profileState.isLoading ? null : () => Navigator.of(context).pop(),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(double.infinity, 50),
                    side: BorderSide(
                      color: colorScheme.outlineVariant,
                      width: 1.5,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    foregroundColor: colorScheme.onSurfaceVariant,
                  ),
                  child: Text(
                    'Annuler',
                    style: GoogleFonts.inter(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }
}