// lib/features/requests/presentation/screens/create_request_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/location_selector.dart';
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
  String? _countryReceive;
  String? _cityReceive;
  final _neighborhoodController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _countryReceive = widget.trip.arrivalCountry;
    _cityReceive = widget.trip.arrivalCity;
  }

  @override
  void dispose() {
    _weightController.dispose();
    _descriptionController.dispose();
    _neighborhoodController.dispose();
    super.dispose();
  }

  Future<void> _handleSubmit() async {
    if (!_formKey.currentState!.validate()) return;

    final requestedWeight = double.parse(_weightController.text.trim());
    if (requestedWeight > widget.trip.availableWeight) {
      final colorScheme = Theme.of(context).colorScheme;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Le poids demandé dépasse le poids disponible (${widget.trip.availableWeight} kg)'),
          backgroundColor: colorScheme.error,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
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
          country: _countryReceive ?? '',
          city: _cityReceive ?? '',
          neighborhood: _neighborhoodController.text.trim().isEmpty ? null : _neighborhoodController.text.trim(),
        );

    if (!mounted) return;

    final colorScheme = Theme.of(context).colorScheme;

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('✅ Votre demande a été envoyée au voyageur'),
          backgroundColor: colorScheme.primary,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
      Navigator.of(context).pop();
    } else {
      final error = ref.read(myRequestsNotifierProvider).errorMessage;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error ?? "Erreur lors de l'envoi de la demande"),
          backgroundColor: colorScheme.error,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(myRequestsNotifierProvider);
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        backgroundColor: colorScheme.surface,
        elevation: 0,
        title: Text(
          'Envoyer une demande',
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
                // Info voyage
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: colorScheme.primary.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: colorScheme.primary.withOpacity(0.15),
                      width: 1,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.flight_takeoff_rounded,
                            size: 18,
                            color: colorScheme.primary,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              '${widget.trip.departureCity} → ${widget.trip.arrivalCity}',
                              style: textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w600,
                                color: colorScheme.onSurface,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Icon(
                            Icons.scale_outlined,
                            size: 16,
                            color: colorScheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            '${widget.trip.availableWeight} kg disponible',
                            style: textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Icon(
                            Icons.attach_money_outlined,
                            size: 16,
                            color: colorScheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            '${widget.trip.pricePerKg} ${widget.trip.currency}/kg',
                            style: textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Icon(
                            Icons.calendar_today_outlined,
                            size: 16,
                            color: colorScheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'Départ : ${widget.trip.departureDate.day}/${widget.trip.departureDate.month}/${widget.trip.departureDate.year} à ${widget.trip.departureTime}',
                            style: textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                // Champs du formulaire
                AppTextField(
                  label: 'Poids du colis (kg)',
                  controller: _weightController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  validator: (v) => Validators.validatePositiveNumber(v, fieldName: "Le poids"),
                  prefixIcon: Icon(
                    Icons.scale_outlined,
                    size: 20,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 16),
                // TextArea corrigé - sans barre de scroll visible
                Container(
                  decoration: BoxDecoration(
                    color: colorScheme.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: colorScheme.outlineVariant,
                      width: 1,
                    ),
                  ),
                  child: TextFormField(
                    controller: _descriptionController,
                    maxLines: 3,
                    minLines: 3,
                    validator: (v) => Validators.validateRequired(v, fieldName: "La description"),
                    keyboardType: TextInputType.multiline,
                    textInputAction: TextInputAction.done,
                    scrollPhysics: const ClampingScrollPhysics(), // ✅ Empêche le scroll excessif
                    decoration: InputDecoration(
                      labelText: 'Description du colis *',
                      labelStyle: TextStyle(
                        color: colorScheme.onSurfaceVariant,
                      ),
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      prefixIcon: Icon(
                        Icons.description_outlined,
                        size: 20,
                        color: colorScheme.onSurfaceVariant,
                      ),
                      // ✅ Cache la barre de scroll
                      filled: true,
                      fillColor: colorScheme.surface,
                    ),
                    style: TextStyle(
                      color: colorScheme.onSurface,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                CountrySelector(
                  value: _countryReceive,
                  labelText: 'Pays de réception',
                  onChanged: (value) => setState(() {
                    _countryReceive = value;
                    _cityReceive = null;
                  }),
                ),
                const SizedBox(height: 16),
                CitySelector(
                  selectedCountry: _countryReceive,
                  value: _cityReceive,
                  labelText: 'Ville de réception',
                  onChanged: (value) => setState(() => _cityReceive = value),
                ),
                const SizedBox(height: 16),
                AppTextField(
                  label: 'Quartier (optionnel)',
                  controller: _neighborhoodController,
                  prefixIcon: Icon(
                    Icons.location_on_outlined,
                    size: 20,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 24),
                AppButton(
                  label: 'Envoyer la demande',
                  isLoading: state.isLoading,
                  onPressed: _handleSubmit,
                ),
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: state.isLoading ? null : () => Navigator.of(context).pop(),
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