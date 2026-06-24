import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/constants/app_currencies.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/location_selector.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../providers/trip_providers.dart';

class CreateTripScreen extends ConsumerStatefulWidget {
  const CreateTripScreen({super.key});

  @override
  ConsumerState<CreateTripScreen> createState() => _CreateTripScreenState();
}

class _CreateTripScreenState extends ConsumerState<CreateTripScreen> {
  final _formKey = GlobalKey<FormState>();
  String? _departureCountry;
  String? _departureCity;
  String? _arrivalCountry;
  String? _arrivalCity;
  final _weightController = TextEditingController();
  final _priceController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _dropZoneController = TextEditingController();

  Currency _selectedCurrency = Currency.fcfa;

  DateTime? _departureDate;
  TimeOfDay? _departureTime;
  DateTime? _requestDeadline;

  @override
  void dispose() {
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
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: Theme.of(context).colorScheme,
          ),
          child: child!,
        );
      },
    );
    if (picked != null) setState(() => _departureDate = picked);
  }

  Future<void> _pickDepartureTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: Theme.of(context).colorScheme,
          ),
          child: child!,
        );
      },
    );
    if (picked != null) setState(() => _departureTime = picked);
  }

  Future<void> _pickRequestDeadline() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: _departureDate ?? DateTime.now().add(const Duration(days: 365)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: Theme.of(context).colorScheme,
          ),
          child: child!,
        );
      },
    );
    if (picked != null) setState(() => _requestDeadline = picked);
  }

  void _showError(String message) {
    final colorScheme = Theme.of(context).colorScheme;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: colorScheme.error,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  void _showSuccess(String message) {
    final colorScheme = Theme.of(context).colorScheme;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: colorScheme.primary,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  Future<void> _handleSubmit() async {
    if (!_formKey.currentState!.validate()) return;

    if (_departureCountry == null || _departureCountry!.isEmpty) {
      _showError("Sélectionnez le pays de départ");
      return;
    }
    if (_departureCity == null || _departureCity!.isEmpty) {
      _showError("Sélectionnez la ville de départ");
      return;
    }
    if (_arrivalCountry == null || _arrivalCountry!.isEmpty) {
      _showError("Sélectionnez le pays d'arrivée");
      return;
    }
    if (_arrivalCity == null || _arrivalCity!.isEmpty) {
      _showError("Sélectionnez la ville d'arrivée");
      return;
    }
    if (_departureDate == null) {
      _showError("Renseignez la date de départ");
      return;
    }
    if (_requestDeadline != null && _requestDeadline!.isAfter(_departureDate!)) {
      _showError("La date limite doit être avant la date de départ");
      return;
    }

    final user = ref.read(authNotifierProvider).user;
    if (user == null) return;

    final double? weight = double.tryParse(_weightController.text.trim());
    final double? price = double.tryParse(_priceController.text.trim());

    if (weight == null || weight <= 0) {
      _showError("Le poids doit être un nombre positif");
      return;
    }
    if (price == null || price <= 0) {
      _showError("Le prix doit être un nombre positif");
      return;
    }

    final departureTimeStr = _departureTime != null
        ? '${_departureTime!.hour.toString().padLeft(2, '0')}:${_departureTime!.minute.toString().padLeft(2, '0')}'
        : '';

    final success = await ref.read(myTripsNotifierProvider.notifier).createTrip(
          ownerId: user.id,
          departureCountry: _departureCountry!,
          departureCity: _departureCity!,
          arrivalCountry: _arrivalCountry!,
          arrivalCity: _arrivalCity!,
          departureDate: _departureDate!,
          departureTime: departureTimeStr,
          availableWeight: weight,
          pricePerKg: price,
          currency: _selectedCurrency.value,
          description: _descriptionController.text.trim().isEmpty ? null : _descriptionController.text.trim(),
          requestDeadline: _requestDeadline,
          dropZone: _dropZoneController.text.trim().isEmpty ? null : _dropZoneController.text.trim(),
        );

    if (!mounted) return;

    if (success) {
      _showSuccess('✅ Voyage publié avec succès !');
      Navigator.of(context).pop();
    } else {
      final error = ref.read(myTripsNotifierProvider).errorMessage;
      _showError(error ?? "Erreur lors de la création du voyage");
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(myTripsNotifierProvider);
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        backgroundColor: colorScheme.surface,
        elevation: 0,
        title: Text(
          'Publier un voyage',
          style: GoogleFonts.playfairDisplay(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: colorScheme.onSurface,
          ),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Section Itinéraire
                Text(
                  'Itinéraire',
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 12),
                CountrySelector(
                  value: _departureCountry,
                  labelText: 'Pays de départ *',
                  onChanged: (value) => setState(() {
                    _departureCountry = value;
                    _departureCity = null;
                  }),
                ),
                const SizedBox(height: 12),
                CitySelector(
                  selectedCountry: _departureCountry,
                  value: _departureCity,
                  labelText: 'Ville de départ *',
                  onChanged: (value) => setState(() => _departureCity = value),
                ),
                const SizedBox(height: 12),
                CountrySelector(
                  value: _arrivalCountry,
                  labelText: "Pays d'arrivée *",
                  onChanged: (value) => setState(() {
                    _arrivalCountry = value;
                    _arrivalCity = null;
                  }),
                ),
                const SizedBox(height: 12),
                CitySelector(
                  selectedCountry: _arrivalCountry,
                  value: _arrivalCity,
                  labelText: "Ville d'arrivée *",
                  onChanged: (value) => setState(() => _arrivalCity = value),
                ),
                const SizedBox(height: 24),
                // Section Dates
                Text(
                  'Dates',
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 8),
                _DateTile(
                  label: _departureDate == null
                      ? 'Date de départ *'
                      : '${_departureDate!.day}/${_departureDate!.month}/${_departureDate!.year}',
                  icon: Icons.calendar_today_outlined,
                  isSelected: _departureDate != null,
                  colorScheme: colorScheme,
                  onTap: _pickDepartureDate,
                ),
                _DateTile(
                  label: _departureTime == null ? 'Heure de départ (optionnel)' : _departureTime!.format(context),
                  icon: Icons.access_time,
                  isSelected: _departureTime != null,
                  colorScheme: colorScheme,
                  onTap: _pickDepartureTime,
                  onClear: _departureTime != null
                      ? () => setState(() => _departureTime = null)
                      : null,
                ),
                _DateTile(
                  label: _requestDeadline == null
                      ? 'Date limite des demandes (optionnel)'
                      : '${_requestDeadline!.day}/${_requestDeadline!.month}/${_requestDeadline!.year}',
                  icon: Icons.event_busy_outlined,
                  isSelected: _requestDeadline != null,
                  colorScheme: colorScheme,
                  onTap: _pickRequestDeadline,
                  onClear: _requestDeadline != null
                      ? () => setState(() => _requestDeadline = null)
                      : null,
                ),
                const SizedBox(height: 24),
                // Section Capacité & Prix
                Text(
                  'Capacité & Prix',
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 12),
                AppTextField(
                  label: 'Poids disponible (kg) *',
                  controller: _weightController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  validator: (v) => Validators.validatePositiveNumber(v, fieldName: "Le poids"),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: AppTextField(
                        label: 'Prix par kg *',
                        controller: _priceController,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        validator: (v) => Validators.validatePositiveNumber(v, fieldName: "Le prix"),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: DropdownButtonFormField<Currency>(
                        value: _selectedCurrency,
                        isExpanded: true,
                        onChanged: (value) {
                          if (value != null) setState(() => _selectedCurrency = value);
                        },
                        decoration: InputDecoration(
                          labelText: 'Devise',
                          labelStyle: TextStyle(
                            color: colorScheme.onSurfaceVariant,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide(
                              color: colorScheme.outlineVariant,
                            ),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide(
                              color: colorScheme.outlineVariant,
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide(
                              color: colorScheme.primary,
                              width: 2,
                            ),
                          ),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                        ),
                        dropdownColor: colorScheme.surface,
                        items: Currency.values
                            .map((c) => DropdownMenuItem(
                                  value: c,
                                  child: Text(
                                    c.symbol,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: colorScheme.onSurface,
                                    ),
                                  ),
                                ))
                            .toList(),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                // Section Informations complémentaires
                Text(
                  'Informations complémentaires',
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 12),
                AppTextField(
                  label: 'Quartier de dépôt (optionnel)',
                  controller: _dropZoneController,
                ),
                const SizedBox(height: 12),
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
                    maxLines: 4,
                    decoration: InputDecoration(
                      labelText: 'Description (optionnel)',
                      labelStyle: TextStyle(
                        color: colorScheme.onSurfaceVariant,
                      ),
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    ),
                    style: TextStyle(
                      color: colorScheme.onSurface,
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                AppButton(
                  label: 'Publier le voyage',
                  isLoading: state.isLoading,
                  onPressed: _handleSubmit,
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

class _DateTile extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool isSelected;
  final ColorScheme colorScheme;
  final VoidCallback onTap;
  final VoidCallback? onClear;

  const _DateTile({
    required this.label,
    required this.icon,
    required this.isSelected,
    required this.colorScheme,
    required this.onTap,
    this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      decoration: BoxDecoration(
        color: isSelected
            ? colorScheme.primary.withOpacity(0.05)
            : colorScheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isSelected
              ? colorScheme.primary.withOpacity(0.3)
              : colorScheme.outlineVariant,
          width: 1,
        ),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        title: Text(
          label,
          style: TextStyle(
            color: isSelected ? colorScheme.primary : colorScheme.onSurface,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
          ),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (onClear != null)
              IconButton(
                icon: Icon(
                  Icons.close_rounded,
                  size: 18,
                  color: colorScheme.onSurfaceVariant,
                ),
                onPressed: onClear,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
              ),
            const SizedBox(width: 8),
            Icon(
              icon,
              color: isSelected ? colorScheme.primary : colorScheme.onSurfaceVariant,
            ),
          ],
        ),
        onTap: onTap,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),
    );
  }
}