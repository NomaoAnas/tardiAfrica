// lib/features/requests/presentation/screens/create_request_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../trips/domain/entities/trip_entity.dart';
import '../providers/request_providers.dart';

class CreateRequestScreen extends ConsumerStatefulWidget {
  final TripEntity trip;
  const CreateRequestScreen({super.key, required this.trip});

  @override
  ConsumerState<CreateRequestScreen> createState() => _CreateRequestScreenState();
}

class _CreateRequestScreenState extends ConsumerState<CreateRequestScreen> {
  final _formKey = GlobalKey<FormState>();
  final _weightController = TextEditingController();
  final _descriptionController = TextEditingController();
  late final TextEditingController _countryController;
  late final TextEditingController _cityController;
  final _neighborhoodController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _countryController = TextEditingController(text: widget.trip.arrivalCountry);
    _cityController = TextEditingController(text: widget.trip.arrivalCity);
  }

  @override
  void dispose() {
    _weightController.dispose();
    _descriptionController.dispose();
    _countryController.dispose();
    _cityController.dispose();
    _neighborhoodController.dispose();
    super.dispose();
  }

  Future<void> _handleSubmit() async {
    if (!_formKey.currentState!.validate()) return;

    final requestedWeight = double.parse(_weightController.text.trim());
    if (requestedWeight > widget.trip.availableWeight) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Le poids demandé dépasse le poids disponible (${widget.trip.availableWeight} kg)')),
      );
      return;
    }

    final user = ref.read(authNotifierProvider).user;
    if (user == null) return;

    final success = await ref.read(myRequestsNotifierProvider.notifier).createRequest(
          tripId: widget.trip.id,
          tripOwnerId: widget.trip.ownerId,
          senderId: user.id,
          weight: requestedWeight,
          description: _descriptionController.text.trim().isEmpty ? null : _descriptionController.text.trim(),
          country: _countryController.text.trim(),
          city: _cityController.text.trim(),
          neighborhood: _neighborhoodController.text.trim().isEmpty ? null : _neighborhoodController.text.trim(),
        );

    if (!mounted) return;

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Votre demande a été envoyée au voyageur')),
      );
      Navigator.of(context).pop();
    } else {
      final error = ref.read(myRequestsNotifierProvider).errorMessage;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error ?? "Erreur lors de l'envoi de la demande")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(myRequestsNotifierProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Envoyer une demande')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '${widget.trip.departureCity} → ${widget.trip.arrivalCity}\n'
                    'Disponible : ${widget.trip.availableWeight} kg • ${widget.trip.pricePerKg} / kg',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ),
                const SizedBox(height: 24),
                AppTextField(
                  label: 'Poids du colis (kg)',
                  controller: _weightController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  validator: (v) => Validators.validatePositiveNumber(v, fieldName: "Le poids"),
                ),
                const SizedBox(height: 16),
                AppTextField(
                  label: 'Description du colis',
                  controller: _descriptionController,
                  validator: (v) => Validators.validateRequired(v, fieldName: "La description"),
                ),
                const SizedBox(height: 16),
                AppTextField(
                  label: 'Pays de réception',
                  controller: _countryController,
                  validator: (v) => Validators.validateRequired(v, fieldName: "Le pays"),
                ),
                const SizedBox(height: 16),
                AppTextField(
                  label: 'Ville de réception',
                  controller: _cityController,
                  validator: (v) => Validators.validateRequired(v, fieldName: "La ville"),
                ),
                const SizedBox(height: 16),
                AppTextField(label: 'Quartier (optionnel)', controller: _neighborhoodController),
                const SizedBox(height: 24),
                AppButton(
                  label: 'Envoyer la demande',
                  isLoading: state.isLoading,
                  onPressed: _handleSubmit,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}