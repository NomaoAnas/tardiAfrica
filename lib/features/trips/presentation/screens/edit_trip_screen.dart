// lib/features/trips/presentation/screens/edit_trip_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/app_feedback.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../domain/entities/trip_entity.dart';
import '../providers/trip_providers.dart';
import '../widgets/trip_form.dart';

class EditTripScreen extends ConsumerStatefulWidget {
  const EditTripScreen({super.key, required this.trip});

  final TripEntity trip;

  @override
  ConsumerState<EditTripScreen> createState() => _EditTripScreenState();
}

class _EditTripScreenState extends ConsumerState<EditTripScreen> {
  bool _isSaving = false;

  Future<void> _save(TripFormValues values) async {
    setState(() => _isSaving = true);

    final result = await ref.read(updateTripUsecaseProvider)(
      tripId: widget.trip.id,
      departureCountry: values.departureCountry,
      departureCity: values.departureCity,
      arrivalCountry: values.arrivalCountry,
      arrivalCity: values.arrivalCity,
      departureDate: values.departureDate,
      departureTime: values.departureTime,
      availableWeight: values.availableWeight,
      pricePerKg: values.pricePerKg,
      description: values.description,
      requestDeadline: values.requestDeadline,
      dropZone: values.dropZone,
      acceptedPackageTypes: values.acceptedPackageTypes,
    );

    if (!mounted) return;
    setState(() => _isSaving = false);

    result.fold(
      (failure) => AppFeedback.error(context, failure.message),
      (_) {
        // Le détail et la liste « Mes voyages » affichent des données
        // désormais périmées : on les force à se recharger.
        ref.invalidate(tripDetailProvider(widget.trip.id));
        ref.invalidate(availableTripsProvider);

        final user = ref.read(authNotifierProvider).user;
        if (user != null) {
          ref.read(myTripsNotifierProvider.notifier).loadMyTrips(user.id);
        }

        AppFeedback.success(context, 'Voyage mis à jour.');
        Navigator.of(context).pop();
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final trip = widget.trip;

    return Scaffold(
      appBar: AppBar(title: const Text('Modifier le voyage')),
      body: TripForm(
        submitLabel: 'Enregistrer les modifications',
        isSubmitting: _isSaving,
        onSubmit: _save,
        initial: TripFormInitialValues(
          departureCountry: trip.departureCountry,
          departureCity: trip.departureCity,
          arrivalCountry: trip.arrivalCountry,
          arrivalCity: trip.arrivalCity,
          departureDate: trip.departureDate,
          departureTime: trip.departureTime,
          availableWeight: trip.availableWeight,
          pricePerKg: trip.pricePerKg,
          currency: trip.currency,
          description: trip.description,
          requestDeadline: trip.requestDeadline,
          dropZone: trip.dropZone,
          acceptedPackageTypes: trip.acceptedPackageTypes,
        ),
      ),
    );
  }
}
