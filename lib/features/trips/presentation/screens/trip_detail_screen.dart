import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../profile/presentation/providers/profile_providers.dart';
import '../providers/trip_providers.dart';

class TripDetailScreen extends ConsumerWidget {
  final String tripId;
  const TripDetailScreen({super.key, required this.tripId});

  static const _months = [
    '', 'janvier', 'février', 'mars', 'avril', 'mai', 'juin',
    'juillet', 'août', 'septembre', 'octobre', 'novembre', 'décembre',
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tripAsync = ref.watch(tripDetailProvider(tripId));
    final authState = ref.watch(authNotifierProvider);
    final isAuthenticated = authState.isAuthenticated;
    final currentUserId = authState.user?.id;

    return Scaffold(
      body: tripAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(child: Text('Erreur : ${error.toString()}')),
        data: (trip) {
          final ownerAsync = ref.watch(_ownerProfileProvider(trip.ownerId));
          
          // Vérifier si l'utilisateur connecté est le propriétaire du voyage
          final isOwner = isAuthenticated && currentUserId == trip.ownerId;

          return CustomScrollView(
            slivers: [
              SliverAppBar(
                pinned: true,
                expandedHeight: 160,
                flexibleSpace: FlexibleSpaceBar(
                  background: Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [AppColors.primary, AppColors.primaryDark],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                    ),
                    padding: const EdgeInsets.fromLTRB(20, 60, 20, 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                trip.departureCity,
                                style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const Padding(
                              padding: EdgeInsets.symmetric(horizontal: 8),
                              child: Icon(Icons.flight_takeoff_rounded, color: Colors.white),
                            ),
                            Expanded(
                              child: Text(
                                trip.arrivalCity,
                                style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
                                textAlign: TextAlign.end,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${trip.departureCountry} → ${trip.arrivalCountry}',
                          style: const TextStyle(color: Colors.white70, fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.all(20),
                sliver: SliverList.list(children: [
                  ownerAsync.when(
                    loading: () => const SizedBox(height: 60, child: Center(child: CircularProgressIndicator())),
                    error: (_, __) => const SizedBox.shrink(),
                    data: (owner) => Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.grey.shade200),
                      ),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 26,
                            backgroundColor: AppColors.primary.withValues(alpha: 0.15),
                            backgroundImage: owner.avatarUrl != null ? NetworkImage(owner.avatarUrl!) : null,
                            child: owner.avatarUrl == null
                                ? Text(owner.fullName.isNotEmpty ? owner.fullName[0].toUpperCase() : '?')
                                : null,
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Text(owner.fullName, style: Theme.of(context).textTheme.titleMedium),
                                    if (owner.isVerified) ...[
                                      const SizedBox(width: 4),
                                      const Icon(Icons.verified, size: 16, color: Colors.green),
                                    ],
                                    // Afficher un badge "Propriétaire" si c'est l'utilisateur connecté
                                    if (isOwner) ...[
                                      const SizedBox(width: 8),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: AppColors.primary.withValues(alpha: 0.15),
                                          borderRadius: BorderRadius.circular(12),
                                        ),
                                        child: const Text(
                                          'Vous',
                                          style: TextStyle(
                                            fontSize: 11,
                                            color: AppColors.primary,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                                Row(
                                  children: [
                                    const Icon(Icons.star, size: 14, color: Colors.amber),
                                    const SizedBox(width: 4),
                                    Text(
                                      '${owner.ratingAvg.toStringAsFixed(1)} (${owner.ratingCount} avis)',
                                      style: Theme.of(context).textTheme.bodyMedium,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text('Détails du voyage', style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 12),
                  _DetailRow(
                    icon: Icons.calendar_today_outlined,
                    label: 'Date de départ',
                    value:
                        '${trip.departureDate.day} ${_months[trip.departureDate.month]} ${trip.departureDate.year} à ${trip.departureTime}',
                  ),
                  _DetailRow(
                    icon: Icons.scale_outlined,
                    label: 'Poids disponible',
                    value: '${trip.availableWeight} kg',
                  ),
                  _DetailRow(
                    icon: Icons.attach_money_outlined,
                    label: 'Prix par kg',
                    value: '${trip.pricePerKg} / kg',
                  ),
                  if (trip.dropZone != null)
                    _DetailRow(
                      icon: Icons.location_on_outlined,
                      label: 'Quartier de dépôt',
                      value: trip.dropZone!,
                    ),
                  if (trip.requestDeadline != null)
                    _DetailRow(
                      icon: Icons.event_busy_outlined,
                      label: 'Date limite des demandes',
                      value:
                          '${trip.requestDeadline!.day}/${trip.requestDeadline!.month}/${trip.requestDeadline!.year}',
                    ),
                  if (trip.description != null && trip.description!.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    Text('Description', style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 8),
                    Text(trip.description!, style: Theme.of(context).textTheme.bodyLarge),
                  ],
                  
                  // === ACTIONS : Afficher les boutons seulement si l'utilisateur n'est PAS le propriétaire ===
                  if (!isOwner) ...[
                    const SizedBox(height: 24),
                    
                    // BOUTON : Envoyer une demande
                    ElevatedButton(
                      onPressed: () {
                        if (isAuthenticated) {
                          context.push('/create-request/${trip.id}');
                        } else {
                          context.push('/login?redirect=/create-request/${trip.id}');
                        }
                      },
                      style: ElevatedButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                      child: Text(isAuthenticated ? 'Envoyer une demande' : 'Se connecter pour envoyer une demande'),
                    ),
                    
                    // BOUTON : Contacter le voyageur
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: () {
                        // Vérifier si l'utilisateur est authentifié
                        if (!isAuthenticated) {
                          context.push('/login');
                          return;
                        }
                        
                        // Récupérer l'ID de l'utilisateur connecté
                        final user = ref.read(authNotifierProvider).user;
                        if (user == null) {
                          context.push('/login');
                          return;
                        }
                        
                        // Naviguer vers la conversation avec le propriétaire du voyage
                        context.push(
                          '/start-conversation/${trip.ownerId}',
                          extra: {'tripId': trip.id},
                        );
                      },
                      icon: const Icon(Icons.chat_bubble_outline_rounded),
                      label: const Text('Contacter le voyageur'),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(52),
                        side: const BorderSide(color: AppColors.primary),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ),
                  ] else ...[
                    // Si c'est le propriétaire, afficher un message ou des actions de gestion
                    const SizedBox(height: 24),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.info_outline, color: AppColors.primary),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'Vous êtes le propriétaire de ce voyage. Vous pouvez gérer les demandes dans "Mes voyages".',
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: () => context.push('/my-trips'),
                      icon: const Icon(Icons.list_alt_rounded),
                      label: const Text('Voir mes voyages'),
                      style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                    ),
                  ],
                  
                  const SizedBox(height: 8),
                ]),
              ),
            ],
          );
        },
      ),
    );
  }
}

final _ownerProfileProvider = FutureProvider.family((ref, String ownerId) async {
  final usecase = ref.watch(getProfileUsecaseProvider);
  final result = await usecase(ownerId);
  return result.fold(
    (failure) => throw Exception(failure.message),
    (profile) => profile,
  );
});

class _DetailRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _DetailRow({required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: AppColors.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: Theme.of(context).textTheme.bodyMedium),
                Text(value, style: Theme.of(context).textTheme.bodyLarge),
              ],
            ),
          ),
        ],
      ),
    );
  }
}