// lib/features/trips/presentation/screens/create_trip_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/app_feedback.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../providers/trip_providers.dart';
import '../widgets/trip_form.dart';

class CreateTripScreen extends ConsumerWidget {
  const CreateTripScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isSubmitting = ref.watch(myTripsNotifierProvider.select((s) => s.isLoading));

    return Scaffold(
      appBar: AppBar(title: const Text('Publier un voyage')),
      body: TripForm(
        submitLabel: 'Publier le voyage',
        isSubmitting: isSubmitting,
        onSubmit: (values) => _submit(context, ref, values),
      ),
    );
  }

  Future<void> _submit(BuildContext context, WidgetRef ref, TripFormValues values) async {
    final user = ref.read(authNotifierProvider).user;
    if (user == null) return;

    final success = await ref.read(myTripsNotifierProvider.notifier).createTrip(
          ownerId: user.id,
          departureCountry: values.departureCountry,
          departureCity: values.departureCity,
          arrivalCountry: values.arrivalCountry,
          arrivalCity: values.arrivalCity,
          departureDate: values.departureDate,
          departureTime: values.departureTime,
          availableWeight: values.availableWeight,
          pricePerKg: values.pricePerKg,
          currency: values.currency,
          description: values.description,
          requestDeadline: values.requestDeadline,
          dropZone: values.dropZone,
          acceptedPackageTypes: values.acceptedPackageTypes,
        );

    if (!context.mounted) return;

    if (!success) {
      AppFeedback.error(
        context,
        ref.read(myTripsNotifierProvider).errorMessage ?? 'Publication impossible',
      );
      return;
    }

    // Le feed d'accueil doit refléter immédiatement la nouvelle annonce.
    ref.invalidate(availableTripsProvider);
    AppFeedback.success(context, 'Voyage publié.');
    Navigator.of(context).pop();
  }
}
