// lib/features/requests/presentation/widgets/request_card.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_enums.dart';
import '../../../../core/entities/user_summary.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_avatar.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/status_pill.dart';
import '../../../profile/presentation/providers/profile_providers.dart';
import '../../domain/entities/package_request_entity.dart';

/// Résumé d'un membre, pour les demandes que l'API n'a pas enrichies.
final requestPartyProvider = FutureProvider.family<UserSummary, String>((ref, userId) async {
  final result = await ref.watch(getProfileUsecaseProvider)(userId);
  return result.fold(
    (failure) => throw Exception(failure.message),
    (profile) => UserSummary(
      id: profile.userId,
      publicId: profile.publicId,
      fullName: profile.fullName,
      avatarUrl: profile.avatarUrl,
      verificationStatus: profile.verificationStatus,
      ratingAvg: profile.ratingAvg,
      ratingCount: profile.ratingCount,
    ),
  );
});

/// Carte d'une demande de colis.
///
/// La même carte sert des deux côtés : côté expéditeur elle montre le
/// voyageur, côté voyageur elle montre l'expéditeur. Seules les actions
/// changent, ce qui garantit une lecture identique du statut.
class RequestCard extends ConsumerWidget {
  const RequestCard({
    super.key,
    required this.request,
    required this.counterpartId,
    this.onTap,
    this.actions,
  });

  final PackageRequestEntity request;

  /// Identifiant de « l'autre » membre de la demande.
  final String counterpartId;

  final VoidCallback? onTap;
  final Widget? actions;

  /// Le résumé embarqué par l'API évite une requête de profil par carte ;
  /// le chargement individuel ne sert qu'en dernier recours.
  UserSummary? get _embeddedParty {
    if (request.sender?.id == counterpartId) return request.sender;
    if (request.traveler?.id == counterpartId) return request.traveler;
    return null;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final embedded = _embeddedParty;
    final partyAsync = embedded != null
        ? AsyncValue<UserSummary>.data(embedded)
        : ref.watch(requestPartyProvider(counterpartId));
    final trip = request.trip;

    return AppCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              partyAsync.when(
                loading: () => const AppAvatar(name: '', size: 42),
                error: (_, __) => const AppAvatar(name: '?', size: 42),
                data: (party) => AppAvatar(
                  name: party.fullName,
                  imageUrl: party.avatarUrl,
                  size: 42,
                  isVerified: party.isVerified,
                  onTap: () => context.push('/public-profile/${party.id}'),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      partyAsync.maybeWhen(
                        data: (party) => party.fullName,
                        orElse: () => 'Membre TardiAfrica',
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.texts.titleSmall,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${request.displayReference} · ${Formatters.date(request.createdAt)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.texts.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              StatusPill.request(context, request.status, compact: true),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: tokens.surfaceMuted,
              borderRadius: AppRadius.mdAll,
            ),
            child: Column(
              children: [
                if (trip != null) ...[
                  _Line(
                    icon: Icons.flight_takeoff_rounded,
                    label: 'Trajet',
                    value: trip.route,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                ],
                _Line(
                  icon: Icons.scale_rounded,
                  label: 'Poids',
                  value: Formatters.kg(request.weight),
                ),
                if (request.totalPrice > 0) ...[
                  const SizedBox(height: AppSpacing.sm),
                  _Line(
                    icon: Icons.payments_outlined,
                    label: 'Montant convenu',
                    value: Formatters.money(request.totalPrice, request.currency),
                  ),
                ],
                const SizedBox(height: AppSpacing.sm),
                _Line(
                  icon: Icons.place_outlined,
                  label: 'Récupération',
                  value: [
                    if (request.neighborhood != null && request.neighborhood!.isNotEmpty)
                      request.neighborhood!,
                    request.city,
                    request.country,
                  ].join(', '),
                ),
              ],
            ),
          ),
          if (request.description != null && request.description!.trim().isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            Text(
              request.description!,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: context.texts.bodyMedium?.copyWith(height: 1.5),
            ),
          ],
          if (actions != null) ...[
            const SizedBox(height: AppSpacing.lg),
            actions!,
          ],
        ],
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({required this.icon, required this.label, required this.value});

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16, color: context.tokens.textSecondary),
        const SizedBox(width: AppSpacing.sm),
        // Avec une police agrandie, le libellé cède la place à la valeur.
        Flexible(
          flex: 2,
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.texts.bodySmall,
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          flex: 3,
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: context.texts.titleSmall,
          ),
        ),
      ],
    );
  }
}

/// Libellés pluriels des statuts, pour les filtres.
String requestStatusFilterLabel(RequestStatus status) => switch (status) {
      RequestStatus.pending => 'En attente',
      RequestStatus.accepted => 'Acceptées',
      RequestStatus.inTransit => 'En transit',
      RequestStatus.rejected => 'Refusées',
      RequestStatus.completed => 'Livrées',
      RequestStatus.cancelled => 'Annulées',
    };
