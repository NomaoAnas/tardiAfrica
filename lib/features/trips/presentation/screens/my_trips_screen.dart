// lib/features/trips/presentation/screens/my_trips_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_enums.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../domain/entities/trip_entity.dart';
import '../providers/trip_providers.dart';

class MyTripsScreen extends ConsumerStatefulWidget {
  const MyTripsScreen({super.key});

  @override
  ConsumerState<MyTripsScreen> createState() => _MyTripsScreenState();
}

class _MyTripsScreenState extends ConsumerState<MyTripsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final user = ref.read(authNotifierProvider).user;
      if (user != null) {
        ref.read(myTripsNotifierProvider.notifier).loadMyTrips(user.id);
      }
    });
  }

  Color _statusColor(TripStatus status) {
    switch (status) {
      case TripStatus.active:
        return Colors.green;
      case TripStatus.full:
        return Colors.orange;
      case TripStatus.completed:
        return Colors.blue;
      case TripStatus.cancelled:
        return Colors.red;
      case TripStatus.expired:
        return Colors.grey;
    }
  }

  String _statusLabel(TripStatus status) {
    switch (status) {
      case TripStatus.active:
        return 'Actif';
      case TripStatus.full:
        return 'Complet';
      case TripStatus.completed:
        return 'Terminé';
      case TripStatus.cancelled:
        return 'Annulé';
      case TripStatus.expired:
        return 'Expiré';
    }
  }

  Future<void> _confirmDelete(TripEntity trip) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Supprimer le voyage'),
        content: const Text('Cette action est irréversible. Confirmer la suppression ?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Annuler')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Supprimer', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await ref.read(myTripsNotifierProvider.notifier).deleteTrip(trip.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(myTripsNotifierProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Mes voyages')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/create-trip'),
        icon: const Icon(Icons.add),
        label: const Text('Publier'),
      ),
      body: state.isLoading && state.trips.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : state.trips.isEmpty
              ? const Center(child: Text("Vous n'avez publié aucun voyage"))
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: state.trips.length,
                  itemBuilder: (context, index) {
                    final trip = state.trips[index];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: ListTile(
                        contentPadding: const EdgeInsets.all(16),
                        title: Text(
                          '${trip.departureCity} → ${trip.arrivalCity}',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        subtitle: Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('${trip.departureDate.day}/${trip.departureDate.month}/${trip.departureDate.year} à ${trip.departureTime}'),
                              Text('${trip.availableWeight} kg disponibles • ${trip.pricePerKg} / kg'),
                              const SizedBox(height: 6),
                              Chip(
                                label: Text(_statusLabel(trip.status), style: const TextStyle(color: Colors.white, fontSize: 12)),
                                backgroundColor: _statusColor(trip.status),
                                visualDensity: VisualDensity.compact,
                                padding: EdgeInsets.zero,
                              ),
                            ],
                          ),
                        ),
                        trailing: PopupMenuButton<String>(
                          onSelected: (value) {
                            if (value == 'delete') _confirmDelete(trip);
                            if (value == 'cancel') {
                              ref.read(myTripsNotifierProvider.notifier).updateTripStatus(trip.id, TripStatus.cancelled);
                            }
                            if (value == 'requests') context.push('/trip-requests/${trip.id}');
                          },
                          itemBuilder: (context) => [
                            const PopupMenuItem(value: 'cancel', child: Text('Annuler le voyage')),
                            const PopupMenuItem(value: 'delete', child: Text('Supprimer')),
                            const PopupMenuItem(value: 'requests', child: Text('Voir les demandes')),
                          ],
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}