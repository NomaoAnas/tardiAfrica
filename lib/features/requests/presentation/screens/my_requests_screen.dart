// lib/features/requests/presentation/screens/my_requests_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_enums.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../domain/entities/package_request_entity.dart';
import '../providers/request_providers.dart';

class MyRequestsScreen extends ConsumerStatefulWidget {
  const MyRequestsScreen({super.key});

  @override
  ConsumerState<MyRequestsScreen> createState() => _MyRequestsScreenState();
}

class _MyRequestsScreenState extends ConsumerState<MyRequestsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final user = ref.read(authNotifierProvider).user;
      if (user != null) {
        ref.read(myRequestsNotifierProvider.notifier).loadMyRequests(user.id);
      }
    });
  }

  Color _statusColor(RequestStatus status) {
    switch (status) {
      case RequestStatus.pending:
        return Colors.orange;
      case RequestStatus.accepted:
        return Colors.green;
      case RequestStatus.rejected:
        return Colors.red;
      case RequestStatus.completed:
        return Colors.blue;
      case RequestStatus.cancelled:
        return Colors.grey;
    }
  }

  String _statusLabel(RequestStatus status) {
    switch (status) {
      case RequestStatus.pending:
        return 'En attente';
      case RequestStatus.accepted:
        return 'Acceptée';
      case RequestStatus.rejected:
        return 'Refusée';
      case RequestStatus.completed:
        return 'Terminée';
      case RequestStatus.cancelled:
        return 'Annulée';
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(myRequestsNotifierProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Mes demandes')),
      body: state.isLoading && state.requests.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : state.requests.isEmpty
              ? const Center(child: Text("Vous n'avez envoyé aucune demande"))
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: state.requests.length,
                  itemBuilder: (context, index) {
                    final PackageRequestEntity request = state.requests[index];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: ListTile(
                        contentPadding: const EdgeInsets.all(16),
                        title: Text('${request.weight} kg — ${request.city}, ${request.country}'),
                        subtitle: Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (request.description != null) Text(request.description!),
                              const SizedBox(height: 6),
                              Chip(
                                label: Text(_statusLabel(request.status), style: const TextStyle(color: Colors.white, fontSize: 12)),
                                backgroundColor: _statusColor(request.status),
                                visualDensity: VisualDensity.compact,
                                padding: EdgeInsets.zero,
                              ),
                            ],
                          ),
                        ),
                        trailing: request.status == RequestStatus.pending
                            ? IconButton(
                                icon: const Icon(Icons.close, color: Colors.red),
                                tooltip: 'Annuler la demande',
                                onPressed: () =>
                                    ref.read(myRequestsNotifierProvider.notifier).cancelRequest(request.id),
                              )
                            : null,
                      ),
                    );
                  },
                ),
    );
  }
}