// lib/features/verification/presentation/screens/request_verification_screen.dart
import 'dart:io'; // ✅ AJOUTÉ pour utiliser File

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../core/constants/app_enums.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../providers/verification_providers.dart';

class RequestVerificationScreen extends ConsumerStatefulWidget {
  const RequestVerificationScreen({super.key});

  @override
  ConsumerState<RequestVerificationScreen> createState() => _RequestVerificationScreenState();
}

class _RequestVerificationScreenState extends ConsumerState<RequestVerificationScreen> {
  VerificationDocumentType _selectedType = VerificationDocumentType.nationalId;
  final List<String> _filePaths = [];

  Future<void> _pickDocument() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery, imageQuality: 85);
    if (picked != null) {
      setState(() => _filePaths.add(picked.path));
    }
  }

  Future<void> _handleSubmit() async {
    if (_filePaths.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ajoutez au moins une photo de votre document')),
      );
      return;
    }

    final user = ref.read(authNotifierProvider).user;
    if (user == null) return;

    final success = await ref.read(verificationNotifierProvider.notifier).submitRequest(
          userId: user.id,
          documentFilePaths: _filePaths,
          documentType: _selectedType,
        );

    if (!mounted) return;

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Votre demande a été envoyée, elle sera examinée par notre équipe')),
      );
      Navigator.of(context).pop();
    } else {
      final error = ref.read(verificationNotifierProvider).errorMessage;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error ?? "Erreur lors de l'envoi")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(verificationNotifierProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Vérification du compte')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Pour obtenir le badge vérifié, fournissez une pièce d\'identité officielle. Votre demande sera examinée par notre équipe sous 48h.',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 24),
              Text('Type de document', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              SegmentedButton<VerificationDocumentType>(
                segments: const [
                  ButtonSegment(value: VerificationDocumentType.nationalId, label: Text('CNI')),
                  ButtonSegment(value: VerificationDocumentType.passport, label: Text('Passeport')),
                  ButtonSegment(value: VerificationDocumentType.drivingLicense, label: Text('Permis')),
                ],
                selected: {_selectedType},
                onSelectionChanged: (selection) => setState(() => _selectedType = selection.first),
              ),
              const SizedBox(height: 24),
              Text('Photos du document', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  for (int i = 0; i < _filePaths.length; i++)
                    Stack(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          // ✅ CORRIGÉ : Image.file au lieu de Image.network
                          child: Image.file(
                            File(_filePaths[i]),
                            width: 100,
                            height: 100,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => Container(
                              width: 100,
                              height: 100,
                              color: Colors.grey.shade200,
                              child: const Icon(Icons.image),
                            ),
                          ),
                        ),
                        Positioned(
                          top: 4,
                          right: 4,
                          child: GestureDetector(
                            onTap: () => setState(() => _filePaths.removeAt(i)),
                            child: const CircleAvatar(
                              radius: 12,
                              backgroundColor: Colors.black54,
                              child: Icon(Icons.close, size: 14, color: Colors.white),
                            ),
                          ),
                        ),
                      ],
                    ),
                  GestureDetector(
                    onTap: _pickDocument,
                    child: Container(
                      width: 100,
                      height: 100,
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey.shade400),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.add_a_photo_outlined),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 32),
              AppButton(
                label: 'Envoyer la demande',
                isLoading: state.isLoading,
                onPressed: _handleSubmit,
              ),
            ],
          ),
        ),
      ),
    );
  }
}