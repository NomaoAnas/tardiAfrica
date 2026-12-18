// lib/features/requests/presentation/screens/create_request_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_feedback.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/location_selector.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../trips/domain/entities/trip_entity.dart';
import '../../../trips/presentation/providers/trip_providers.dart';
import '../providers/request_providers.dart';

class CreateRequestScreen extends ConsumerStatefulWidget {
  const CreateRequestScreen({super.key, required this.trip});

  final TripEntity trip;

  @override
  ConsumerState<CreateRequestScreen> createState() => _CreateRequestScreenState();
}

class _CreateRequestScreenState extends ConsumerState<CreateRequestScreen> {
  final _formKey = GlobalKey<FormState>();
  final _weightController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _neighborhoodController = TextEditingController();
  final _recipientNameController = TextEditingController();
  final _recipientPhoneController = TextEditingController();

  late String? _country = widget.trip.arrivalCountry;
  late String? _city = widget.trip.arrivalCity;

  double _weight = 0;

  @override
  void initState() {
    super.initState();
    _weightController.addListener(() {
      final parsed = double.tryParse(_weightController.text.trim().replaceAll(',', '.')) ?? 0;
      if (parsed != _weight) setState(() => _weight = parsed);
    });
  }

  @override
  void dispose() {
    _weightController.dispose();
    _descriptionController.dispose();
    _neighborhoodController.dispose();
    _recipientNameController.dispose();
    _recipientPhoneController.dispose();
    super.dispose();
  }

  double get _estimatedCost => _weight * widget.trip.pricePerKg;

  Future<void> _handleSubmit() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    if (ref.read(authNotifierProvider).user == null) return;

    final success = await ref.read(myRequestsNotifierProvider.notifier).createRequest(
          tripId: widget.trip.id,
          weight: _weight,
          description: _trimmedOrNull(_descriptionController.text),
          country: _country ?? '',
          city: _city ?? '',
          neighborhood: _trimmedOrNull(_neighborhoodController.text),
          recipientName: _trimmedOrNull(_recipientNameController.text),
          recipientPhone: _trimmedOrNull(_recipientPhoneController.text),
        );

    if (!mounted) return;

    if (!success) {
      AppFeedback.error(
        context,
        ref.read(myRequestsNotifierProvider).errorMessage ?? "Envoi de la demande impossible",
      );
      return;
    }

    // Le voyage affiche un poids disponible qui vient peut-être de changer.
    ref.invalidate(tripDetailProvider(widget.trip.id));

    AppFeedback.success(context, 'Demande envoyée. Suivez-la depuis « Mes demandes ».');
    Navigator.of(context).pop();
  }

  static String? _trimmedOrNull(String value) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  @override
  Widget build(BuildContext context) {
    final trip = widget.trip;
    final isSubmitting = ref.watch(myRequestsNotifierProvider.select((s) => s.isLoading));

    return Scaffold(
      appBar: AppBar(title: const Text('Envoyer un colis')),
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
            _TripSummary(trip: trip),
            const SizedBox(height: AppSpacing.lg),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Votre colis', style: context.texts.titleSmall),
                  const SizedBox(height: AppSpacing.lg),
                  AppTextField(
                    label: 'Poids du colis (kg)',
                    isRequired: true,
                    controller: _weightController,
                    hint: '3',
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
                    prefixIcon: Icons.scale_rounded,
                    helper: 'Maximum ${_format(trip.availableWeight)} kg disponibles sur ce voyage.',
                    validator: (value) {
                      final base = Validators.validatePositiveNumber(
                        value?.replaceAll(',', '.'),
                        fieldName: 'Le poids',
                      );
                      if (base != null) return base;

                      final parsed = double.parse(value!.trim().replaceAll(',', '.'));
                      if (parsed > trip.availableWeight) {
                        return 'Il ne reste que ${_format(trip.availableWeight)} kg disponibles';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  AppTextField(
                    label: 'Contenu du colis',
                    controller: _descriptionController,
                    hint: 'Décrivez ce que vous envoyez : vêtements, documents…',
                    maxLines: 4,
                    minLines: 3,
                    maxLength: 1000,
                    textCapitalization: TextCapitalization.sentences,
                    helper: 'Le voyageur accepte plus facilement une demande détaillée.',
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Lieu de récupération', style: context.texts.titleSmall),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Où le destinataire viendra-t-il chercher le colis ?',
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
                  const SizedBox(height: AppSpacing.lg),
                  AppTextField(
                    label: 'Quartier ou repère',
                    controller: _neighborhoodController,
                    hint: 'Médina, près du marché…',
                    prefixIcon: Icons.place_outlined,
                    textCapitalization: TextCapitalization.words,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Destinataire', style: context.texts.titleSmall),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Visible uniquement par le voyageur, pour organiser la remise. '
                    'Une fois la demande acceptée, vous recevrez un code à lui transmettre.',
                    style: context.texts.bodySmall,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  AppTextField(
                    label: 'Nom du destinataire',
                    controller: _recipientNameController,
                    hint: 'Fatou Sow',
                    prefixIcon: Icons.person_outline_rounded,
                    textCapitalization: TextCapitalization.words,
                    maxLength: 80,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  AppTextField(
                    label: 'Téléphone du destinataire',
                    controller: _recipientPhoneController,
                    hint: '+221 77 000 00 00',
                    prefixIcon: Icons.phone_outlined,
                    keyboardType: TextInputType.phone,
                    inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9+ ().-]'))],
                    maxLength: 30,
                  ),
                ],
              ),
            ),
            if (_weight > 0) ...[
              const SizedBox(height: AppSpacing.lg),
              _CostEstimate(
                weight: _weight,
                pricePerKg: trip.pricePerKg,
                currency: trip.currency,
                total: _estimatedCost,
              ),
            ],
            const SizedBox(height: AppSpacing.xxl),
            AppButton(
              label: 'Envoyer la demande',
              icon: Icons.send_rounded,
              isLoading: isSubmitting,
              onPressed: _handleSubmit,
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'Le voyageur reçoit votre demande et décide de l\'accepter. '
              'Le montant est figé dès l\'envoi ; le paiement se fait directement entre vous.',
              textAlign: TextAlign.center,
              style: context.texts.bodySmall,
            ),
          ],
        ),
      ),
    );
  }

  static String _format(double value) {
    final rounded = (value * 10).round() / 10;
    if (rounded == rounded.roundToDouble()) return rounded.toInt().toString();
    return rounded.toString().replaceAll('.', ',');
  }
}

/// Rappel du voyage concerné, pour que l'expéditeur garde le contexte sous
/// les yeux pendant qu'il remplit le formulaire.
class _TripSummary extends StatelessWidget {
  const _TripSummary({required this.trip});

  final TripEntity trip;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      color: context.colors.secondaryContainer,
      borderColor: context.colors.secondary.withValues(alpha: 0.18),
      child: Row(
        children: [
          Icon(Icons.flight_takeoff_rounded, size: 20, color: context.colors.secondary),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${trip.departureCity} → ${trip.arrivalCity}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.texts.titleSmall,
                ),
                const SizedBox(height: 2),
                Text(
                  'Départ le ${DateFormat('d MMMM', 'fr_FR').format(trip.departureDate)} '
                  'à ${trip.departureTime}',
                  style: context.texts.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Coût indicatif, recalculé à chaque frappe : c'est la première question que
/// se pose un expéditeur, autant y répondre avant l'envoi.
class _CostEstimate extends StatelessWidget {
  const _CostEstimate({
    required this.weight,
    required this.pricePerKg,
    required this.currency,
    required this.total,
  });

  final double weight;
  final double pricePerKg;
  final String currency;
  final double total;

  @override
  Widget build(BuildContext context) {
    final numberFormat = NumberFormat.decimalPattern('fr_FR');

    return AppCard(
      color: context.colors.primaryContainer,
      borderColor: context.colors.primary.withValues(alpha: 0.2),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Coût estimé', style: context.texts.labelMedium),
                const SizedBox(height: 2),
                Text(
                  '${numberFormat.format(weight)} kg × ${numberFormat.format(pricePerKg)} $currency',
                  style: context.texts.bodySmall,
                ),
              ],
            ),
          ),
          Text(
            '${numberFormat.format(total)} $currency',
            style: context.texts.headlineSmall?.copyWith(color: context.colors.primary),
          ),
        ],
      ),
    );
  }
}
