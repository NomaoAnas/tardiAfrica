// lib/features/trips/presentation/widgets/trip_form.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../../../../core/constants/app_currencies.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/location_selector.dart';

/// Valeurs saisies dans le formulaire de voyage.
class TripFormValues {
  const TripFormValues({
    required this.departureCountry,
    required this.departureCity,
    required this.arrivalCountry,
    required this.arrivalCity,
    required this.departureDate,
    required this.departureTime,
    required this.availableWeight,
    required this.pricePerKg,
    required this.currency,
    this.description,
    this.requestDeadline,
    this.dropZone,
    this.acceptedPackageTypes = const [],
  });

  final String departureCountry;
  final String departureCity;
  final String arrivalCountry;
  final String arrivalCity;
  final DateTime departureDate;
  final String departureTime;
  final double availableWeight;
  final double pricePerKg;
  final String currency;
  final String? description;
  final DateTime? requestDeadline;
  final String? dropZone;
  final List<String> acceptedPackageTypes;
}

/// Valeurs de départ pour l'édition d'un voyage existant.
class TripFormInitialValues {
  const TripFormInitialValues({
    this.departureCountry,
    this.departureCity,
    this.arrivalCountry,
    this.arrivalCity,
    this.departureDate,
    this.departureTime,
    this.availableWeight,
    this.pricePerKg,
    this.currency,
    this.description,
    this.requestDeadline,
    this.dropZone,
    this.acceptedPackageTypes = const [],
  });

  final String? departureCountry;
  final String? departureCity;
  final String? arrivalCountry;
  final String? arrivalCity;
  final DateTime? departureDate;
  final String? departureTime;
  final double? availableWeight;
  final double? pricePerKg;
  final String? currency;
  final String? description;
  final DateTime? requestDeadline;
  final String? dropZone;
  final List<String> acceptedPackageTypes;
}

/// Formulaire partagé par la création et la modification d'un voyage.
///
/// Les deux écrans posaient les mêmes questions dans un ordre différent, avec
/// des validations divergentes ; les regrouper garantit qu'un voyage modifié
/// obéit exactement aux mêmes règles qu'un voyage créé.
class TripForm extends StatefulWidget {
  const TripForm({
    super.key,
    required this.submitLabel,
    required this.onSubmit,
    required this.isSubmitting,
    this.initial = const TripFormInitialValues(),
  });

  final String submitLabel;
  final Future<void> Function(TripFormValues values) onSubmit;
  final bool isSubmitting;
  final TripFormInitialValues initial;

  @override
  State<TripForm> createState() => _TripFormState();
}

class _TripFormState extends State<TripForm> {
  static const _packageTypes = [
    'Vêtements',
    'Documents',
    'Électronique',
    'Alimentaire',
    'Cosmétiques',
    'Médicaments',
    'Livres',
    'Pièces détachées',
  ];

  final _formKey = GlobalKey<FormState>();

  late String? _departureCountry = widget.initial.departureCountry;
  late String? _departureCity = widget.initial.departureCity;
  late String? _arrivalCountry = widget.initial.arrivalCountry;
  late String? _arrivalCity = widget.initial.arrivalCity;

  late DateTime? _departureDate = widget.initial.departureDate;
  late TimeOfDay? _departureTime = _parseTime(widget.initial.departureTime);
  late DateTime? _requestDeadline = widget.initial.requestDeadline;

  late final _weightController =
      TextEditingController(text: _numberText(widget.initial.availableWeight));
  late final _priceController = TextEditingController(text: _numberText(widget.initial.pricePerKg));
  late final _descriptionController = TextEditingController(text: widget.initial.description ?? '');
  late final _dropZoneController = TextEditingController(text: widget.initial.dropZone ?? '');

  late Currency _currency = widget.initial.currency == null
      ? Currency.fcfa
      : CurrencyX.fromString(widget.initial.currency!);

  late final Set<String> _selectedTypes = {...widget.initial.acceptedPackageTypes};

  /// Erreurs des champs non gérés par `Form` (sélecteurs de date et d'heure).
  String? _dateError;
  String? _timeError;

  @override
  void dispose() {
    _weightController.dispose();
    _priceController.dispose();
    _descriptionController.dispose();
    _dropZoneController.dispose();
    super.dispose();
  }

  static String? _numberText(double? value) {
    if (value == null) return null;
    if (value == value.roundToDouble()) return value.toInt().toString();
    return value.toString();
  }

  static TimeOfDay? _parseTime(String? value) {
    if (value == null || !value.contains(':')) return null;
    final parts = value.split(':');
    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);
    if (hour == null || minute == null) return null;
    return TimeOfDay(hour: hour, minute: minute);
  }

  String _formatTime(TimeOfDay time) =>
      '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';

  Future<void> _pickDepartureDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _departureDate ?? now.add(const Duration(days: 1)),
      firstDate: now,
      lastDate: now.add(const Duration(days: 365)),
      helpText: 'Date de départ',
    );
    if (picked == null) return;

    setState(() {
      _departureDate = picked;
      _dateError = null;
      // Une date limite postérieure au départ n'a plus de sens : on la retire
      // plutôt que de laisser le formulaire dans un état invalide silencieux.
      if (_requestDeadline != null && _requestDeadline!.isAfter(picked)) {
        _requestDeadline = null;
      }
    });
  }

  Future<void> _pickDepartureTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _departureTime ?? const TimeOfDay(hour: 9, minute: 0),
      helpText: 'Heure de départ',
    );
    if (picked == null) return;
    setState(() {
      _departureTime = picked;
      _timeError = null;
    });
  }

  Future<void> _pickDeadline() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _requestDeadline ?? now,
      firstDate: now,
      lastDate: _departureDate ?? now.add(const Duration(days: 365)),
      helpText: 'Dernier jour pour envoyer une demande',
    );
    if (picked != null) setState(() => _requestDeadline = picked);
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();

    final formValid = _formKey.currentState!.validate();

    setState(() {
      _dateError = _departureDate == null ? 'Renseignez la date de départ' : null;
      _timeError = _departureTime == null ? "Renseignez l'heure de départ" : null;
    });

    if (!formValid || _dateError != null || _timeError != null) return;

    await widget.onSubmit(TripFormValues(
      departureCountry: _departureCountry!,
      departureCity: _departureCity!,
      arrivalCountry: _arrivalCountry!,
      arrivalCity: _arrivalCity!,
      departureDate: _departureDate!,
      departureTime: _formatTime(_departureTime!),
      availableWeight: double.parse(_weightController.text.trim().replaceAll(',', '.')),
      pricePerKg: double.parse(_priceController.text.trim().replaceAll(',', '.')),
      currency: _currency.value,
      description: _trimmedOrNull(_descriptionController.text),
      requestDeadline: _requestDeadline,
      dropZone: _trimmedOrNull(_dropZoneController.text),
      acceptedPackageTypes: _selectedTypes.toList(),
    ));
  }

  static String? _trimmedOrNull(String value) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  @override
  Widget build(BuildContext context) {
    final dateFormat = DateFormat('EEEE d MMMM yyyy', 'fr_FR');

    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.lg,
          AppSpacing.lg,
          AppSpacing.huge,
        ),
        children: [
          _Section(
            title: 'Itinéraire',
            icon: Icons.route_rounded,
            children: [
              CountrySelector(
                labelText: 'Pays de départ',
                value: _departureCountry,
                onChanged: (value) => setState(() {
                  _departureCountry = value;
                  _departureCity = null;
                }),
              ),
              const SizedBox(height: AppSpacing.lg),
              CitySelector(
                labelText: 'Ville de départ',
                selectedCountry: _departureCountry,
                value: _departureCity,
                onChanged: (value) => setState(() => _departureCity = value),
              ),
              const SizedBox(height: AppSpacing.xl),
              CountrySelector(
                labelText: "Pays d'arrivée",
                value: _arrivalCountry,
                onChanged: (value) => setState(() {
                  _arrivalCountry = value;
                  _arrivalCity = null;
                }),
              ),
              const SizedBox(height: AppSpacing.lg),
              CitySelector(
                labelText: "Ville d'arrivée",
                selectedCountry: _arrivalCountry,
                value: _arrivalCity,
                onChanged: (value) => setState(() => _arrivalCity = value),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          _Section(
            title: 'Départ',
            icon: Icons.event_rounded,
            children: [
              AppPickerField(
                label: 'Date de départ',
                isRequired: true,
                icon: Icons.calendar_today_rounded,
                value: _departureDate == null ? null : dateFormat.format(_departureDate!),
                errorText: _dateError,
                onTap: _pickDepartureDate,
              ),
              const SizedBox(height: AppSpacing.lg),
              AppPickerField(
                label: 'Heure de départ',
                isRequired: true,
                icon: Icons.schedule_rounded,
                value: _departureTime == null ? null : _formatTime(_departureTime!),
                errorText: _timeError,
                onTap: _pickDepartureTime,
              ),
              const SizedBox(height: AppSpacing.lg),
              AppPickerField(
                label: 'Date limite des demandes',
                icon: Icons.hourglass_bottom_rounded,
                helper: 'Facultatif — au-delà, votre annonce n\'accepte plus de demandes.',
                value: _requestDeadline == null
                    ? null
                    : DateFormat('d MMMM yyyy', 'fr_FR').format(_requestDeadline!),
                onTap: _pickDeadline,
                onClear: () => setState(() => _requestDeadline = null),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          _Section(
            title: 'Capacité et tarif',
            icon: Icons.scale_rounded,
            children: [
              AppTextField(
                label: 'Poids disponible (kg)',
                isRequired: true,
                controller: _weightController,
                hint: '15',
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
                prefixIcon: Icons.luggage_outlined,
                validator: (value) => Validators.validatePositiveNumber(
                  value?.replaceAll(',', '.'),
                  fieldName: 'Le poids',
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 3,
                    child: AppTextField(
                      label: 'Prix par kilo',
                      isRequired: true,
                      controller: _priceController,
                      hint: '3000',
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
                      prefixIcon: Icons.sell_outlined,
                      validator: (value) => Validators.validatePositiveNumber(
                        value?.replaceAll(',', '.'),
                        fieldName: 'Le prix',
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    flex: 2,
                    child: _CurrencyField(
                      value: _currency,
                      onChanged: (value) => setState(() => _currency = value),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          _Section(
            title: 'Détails',
            icon: Icons.notes_rounded,
            children: [
              Text('Types de colis acceptés', style: context.texts.labelMedium),
              const SizedBox(height: AppSpacing.md),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  for (final type in _packageTypes)
                    FilterChip(
                      label: Text(type),
                      selected: _selectedTypes.contains(type),
                      onSelected: (selected) => setState(() {
                        if (selected) {
                          _selectedTypes.add(type);
                        } else {
                          _selectedTypes.remove(type);
                        }
                      }),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.xl),
              AppTextField(
                label: 'Point de dépôt',
                controller: _dropZoneController,
                hint: 'Quartier, repère ou adresse de remise',
                prefixIcon: Icons.place_outlined,
                textCapitalization: TextCapitalization.sentences,
              ),
              const SizedBox(height: AppSpacing.lg),
              AppTextField(
                label: 'Message aux expéditeurs',
                controller: _descriptionController,
                hint: 'Conditions particulières, horaires de remise…',
                maxLines: 4,
                minLines: 3,
                maxLength: 1000,
                textCapitalization: TextCapitalization.sentences,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xxl),
          AppButton(
            label: widget.submitLabel,
            isLoading: widget.isSubmitting,
            onPressed: _submit,
          ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.icon, required this.children});

  final String title;
  final IconData icon;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: context.colors.primary),
              const SizedBox(width: AppSpacing.sm),
              Text(title, style: context.texts.titleSmall),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          ...children,
        ],
      ),
    );
  }
}

class _CurrencyField extends StatelessWidget {
  const _CurrencyField({required this.value, required this.onChanged});

  final Currency value;
  final ValueChanged<Currency> onChanged;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.sm, left: AppSpacing.xs),
          child: Text(
            'Devise',
            style: context.texts.labelMedium?.copyWith(color: tokens.textSecondary),
          ),
        ),
        DropdownButtonFormField<Currency>(
          initialValue: value,
          isExpanded: true,
          borderRadius: AppRadius.mdAll,
          dropdownColor: tokens.surfaceRaised,
          style: context.texts.bodyLarge,
          icon: Icon(Icons.expand_more_rounded, color: tokens.textSecondary),
          onChanged: (selected) {
            if (selected != null) onChanged(selected);
          },
          items: [
            for (final currency in Currency.values)
              DropdownMenuItem(
                value: currency,
                child: Text(currency.symbol, overflow: TextOverflow.ellipsis),
              ),
          ],
        ),
      ],
    );
  }
}
