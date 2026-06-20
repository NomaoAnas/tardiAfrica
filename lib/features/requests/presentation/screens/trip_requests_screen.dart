// lib/features/requests/presentation/screens/trip_requests_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_enums.dart';
import '../../domain/entities/package_request_entity.dart';
import '../providers/request_providers.dart';

class TripRequestsScreen extends ConsumerStatefulWidget {
  final String tripId;
  const TripRequestsScreen({super.key, required this.tripId});

  @override
  ConsumerState<TripRequestsScreen> createState() => _TripRequestsScreenState();
}

class _TripRequestsScreenState extends ConsumerState<TripRequestsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(tripRequestsNotifierProvider.notifier).loadTripRequests(widget.tripId);
    });
  }

  Future<void> _respond(PackageRequestEntity request, RequestStatus status) async {
    final success = await ref.read(tripRequestsNotifierProvider.notifier).respond(request.id, status);
    if (!mounted) return;
    if (!success) {
      final error = ref.read(tripRequestsNotifierProvider).errorMessage;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error ?? "Erreur lors de la réponse")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(tripRequestsNotifierProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Demandes reçues')),
      body: state.isLoading && state.requests.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : state.requests.isEmpty
              ? const Center(child: Text("Aucune demande reçue pour ce voyage"))
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: state.requests.length,
                  itemBuilder: (context, index) {
                    final request = state.requests[index];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${request.weight} kg — ${request.city}, ${request.country}',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            if (request.description != null) ...[
                              const SizedBox(height: 4),
                              Text(request.description!, style: Theme.of(context).textTheme.bodyMedium),
                            ],
                            if (request.neighborhood != null) ...[
                              const SizedBox(height: 4),
                              Text('Quartier : ${request.neighborhood}', style: Theme.of(context).textTheme.bodyMedium),
                            ],
                            const SizedBox(height: 12),
                            if (request.status == RequestStatus.pending)
                              Row(
                                children: [
                                  Expanded(
                                    child: OutlinedButton(
                                      onPressed: () => _respond(request, RequestStatus.rejected),
                                      child: const Text('Refuser'),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: ElevatedButton(
                                      onPressed: () => _respond(request, RequestStatus.accepted),
                                      child: const Text('Accepter'),
                                    ),
                                  ),
                                ],
                              )
                            else
                              Chip(
                                label: Text(
                                  request.status == RequestStatus.accepted ? 'Acceptée' : 'Refusée',
                                  style: const TextStyle(color: Colors.white, fontSize: 12),
                                ),
                                backgroundColor:
                                    request.status == RequestStatus.accepted ? Colors.green : Colors.red,
                                visualDensity: VisualDensity.compact,
                              ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}