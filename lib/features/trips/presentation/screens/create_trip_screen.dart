// lib/features/trips/presentation/screens/create_trip_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../providers/trip_providers.dart';

class CreateTripScreen extends ConsumerStatefulWidget {
  const CreateTripScreen({super.key});

  @override
  ConsumerState<CreateTripScreen> createState() => _CreateTripScreenState();
}

class _CreateTripScreenState extends ConsumerState<CreateTripScreen> {
  final _formKey = GlobalKey<FormState>();
  final _departureCountryController = TextEditingController();
  final _departureCityController = TextEditingController();
  final _arrivalCountryController = TextEditingController();
  final _arrivalCityController = TextEditingController();
  final _weightController = TextEditingController();
  final _priceController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _dropZoneController = TextEditingController();

  DateTime? _departureDate;
  TimeOfDay? _departureTime;
  DateTime? _requestDeadline;

  @override
  void dispose() {
    _departureCountryController.dispose();
    _departureCityController.dispose();
    _arrivalCountryController.dispose();
    _arrivalCityController.dispose();
    _weightController.dispose();
    _priceController.dispose();
    _descriptionController.dispose();
    _dropZoneController.dispose();
    super.dispose();
  }

  Future<void> _pickDepartureDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(days: 1)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) setState(() => _departureDate = picked);
  }

  Future<void> _pickDepartureTime() async {
    final picked = await showTimePicker(context: context, initialTime: TimeOfDay.now());
    if (picked != null) setState(() => _departureTime = picked);
  }

  Future<void> _pickRequestDeadline() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: _departureDate ?? DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) setState(() => _requestDeadline = picked);
  }

  Future<void> _handleSubmit() async {
    if (!_formKey.currentState!.validate()) return;

    if (_departureDate == null || _departureTime == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Merci de renseigner la date et l'heure de départ")),
      );
      return;
    }

    if (_requestDeadline != null && _requestDeadline!.isAfter(_departureDate!)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("La date limite des demandes doit être avant la date de départ")),
      );
      return;
    }

    final user = ref.read(authNotifierProvider).user;
    if (user == null) return;

    final success = await ref.read(myTripsNotifierProvider.notifier).createTrip(
          ownerId: user.id,
          departureCountry: _departureCountryController.text.trim(),
          departureCity: _departureCityController.text.trim(),
          arrivalCountry: _arrivalCountryController.text.trim(),
          arrivalCity: _arrivalCityController.text.trim(),
          departureDate: _departureDate!,
          departureTime: '${_departureTime!.hour.toString().padLeft(2, '0')}:${_departureTime!.minute.toString().padLeft(2, '0')}',
          availableWeight: double.parse(_weightController.text.trim()),
          pricePerKg: double.parse(_priceController.text.trim()),
          description: _descriptionController.text.trim().isEmpty ? null : _descriptionController.text.trim(),
          requestDeadline: _requestDeadline,
          dropZone: _dropZoneController.text.trim().isEmpty ? null : _dropZoneController.text.trim(),
        );

    if (!mounted) return;

    if (success) {
      Navigator.of(context).pop();
    } else {
      final error = ref.read(myTripsNotifierProvider).errorMessage;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error ?? "Erreur lors de la création du voyage")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(myTripsNotifierProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Publier un voyage')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Itinéraire', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 12),
                AppTextField(
                  label: 'Pays de départ',
                  controller: _departureCountryController,
                  validator: (v) => Validators.validateRequired(v, fieldName: "Le pays de départ"),
                ),
                const SizedBox(height: 12),
                AppTextField(
                  label: 'Ville de départ',
                  controller: _departureCityController,
                  validator: (v) => Validators.validateRequired(v, fieldName: "La ville de départ"),
                ),
                const SizedBox(height: 12),
                AppTextField(
                  label: "Pays d'arrivée",
                  controller: _arrivalCountryController,
                  validator: (v) => Validators.validateRequired(v, fieldName: "Le pays d'arrivée"),
                ),
                const SizedBox(height: 12),
                AppTextField(
                  label: "Ville d'arrivée",
                  controller: _arrivalCityController,
                  validator: (v) => Validators.validateRequired(v, fieldName: "La ville d'arrivée"),
                ),
                const SizedBox(height: 24),
                Text('Dates', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 12),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(_departureDate == null
                      ? 'Date de départ'
                      : '${_departureDate!.day}/${_departureDate!.month}/${_departureDate!.year}'),
                  trailing: const Icon(Icons.calendar_today_outlined),
                  onTap: _pickDepartureDate,
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(_departureTime == null
                      ? 'Heure de départ'
                      : _departureTime!.format(context)),
                  trailing: const Icon(Icons.access_time),
                  onTap: _pickDepartureTime,
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(_requestDeadline == null
                      ? 'Date limite des demandes (optionnel)'
                      : '${_requestDeadline!.day}/${_requestDeadline!.month}/${_requestDeadline!.year}'),
                  trailing: const Icon(Icons.event_busy_outlined),
                  onTap: _pickRequestDeadline,
                ),
                const SizedBox(height: 24),
                Text('Capacité', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 12),
                AppTextField(
                  label: 'Poids disponible (kg)',
                  controller: _weightController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  validator: (v) => Validators.validatePositiveNumber(v, fieldName: "Le poids disponible"),
                ),
                const SizedBox(height: 12),
                AppTextField(
                  label: 'Prix par kg',
                  controller: _priceController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  validator: (v) => Validators.validatePositiveNumber(v, fieldName: "Le prix par kg"),
                ),
                const SizedBox(height: 24),
                Text('Informations complémentaires', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 12),
                AppTextField(label: 'Quartier de dépôt du colis', controller: _dropZoneController),
                const SizedBox(height: 12),
                AppTextField(label: 'Description', controller: _descriptionController),
                const SizedBox(height: 24),
                AppButton(
                  label: 'Publier le voyage',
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