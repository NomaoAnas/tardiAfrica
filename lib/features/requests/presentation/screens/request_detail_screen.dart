// lib/features/requests/presentation/screens/request_detail_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_enums.dart';
import '../../../../core/entities/user_summary.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_avatar.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_feedback.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../../core/widgets/status_pill.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../safety/presentation/widgets/report_sheet.dart';
import '../../domain/entities/package_request_entity.dart';
import '../providers/request_providers.dart';
import '../widgets/delivery_code_dialog.dart';

/// Suivi d'un colis, commun à l'expéditeur et au voyageur.
///
/// Tout ce qui fait foi y figure : référence, montant figé, historique
/// horodaté et, pour l'expéditeur, le code de remise qui prouvera la
/// livraison.
class RequestDetailScreen extends ConsumerWidget {
  const RequestDetailScreen({super.key, required this.requestId});

  final String requestId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detailAsync = ref.watch(requestDetailProvider(requestId));
    final userId = ref.watch(authNotifierProvider).user?.id;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Suivi du colis'),
        actions: [
          IconButton(
            tooltip: 'Signaler un problème',
            icon: const Icon(Icons.flag_outlined),
            onPressed: () => ReportSheet.show(
              context,
              targetType: ReportTargetType.request,
              targetId: requestId,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
        ],
      ),
      body: detailAsync.when(
        // Au rechargement (après une action), on garde l'écran affiché.
        skipLoadingOnRefresh: true,
        loading: () => const LoadingView(),
        error: (error, _) => ErrorStateView(
          message: 'Ce colis est introuvable ou ne vous concerne pas.',
          onRetry: () => ref.invalidate(requestDetailProvider(requestId)),
        ),
        data: (detail) => RefreshIndicator(
          onRefresh: () => ref.refresh(requestDetailProvider(requestId).future),
          child: _DetailBody(detail: detail, userId: userId),
        ),
      ),
    );
  }
}

class _DetailBody extends ConsumerStatefulWidget {
  const _DetailBody({required this.detail, required this.userId});

  final RequestDetail detail;
  final String? userId;

  @override
  ConsumerState<_DetailBody> createState() => _DetailBodyState();
}

class _DetailBodyState extends ConsumerState<_DetailBody> {
  bool _isBusy = false;

  PackageRequestEntity get _request => widget.detail.request;
  bool get _isSender => _request.isSender(widget.userId);
  bool get _isTraveler => _request.isTraveler(widget.userId);

  UserSummary? get _counterpart => _isSender ? _request.traveler : _request.sender;
  String get _counterpartId => _isSender ? _request.tripOwnerId : _request.senderId;

  Future<void> _perform(Future<String?> Function() action, String successMessage) async {
    setState(() => _isBusy = true);
    final error = await action();
    if (!mounted) return;
    setState(() => _isBusy = false);
    error == null ? AppFeedback.success(context, successMessage) : AppFeedback.error(context, error);
  }

  Future<void> _changeStatus(RequestStatus status) async {
    final actions = ref.read(requestActionsProvider);

    final confirmation = switch (status) {
      RequestStatus.rejected => (
          'Refuser ce colis ?',
          _request.status == RequestStatus.accepted
              ? 'Le poids réservé sera libéré et l\'expéditeur prévenu.'
              : 'L\'expéditeur sera prévenu. Vous pourrez lui écrire pour expliquer.',
          'Refuser',
          true,
        ),
      RequestStatus.cancelled => (
          'Annuler l\'envoi ?',
          'Le voyageur sera prévenu et le poids réservé libéré.',
          'Annuler l\'envoi',
          true,
        ),
      RequestStatus.inTransit => (
          'Colis récupéré ?',
          'Confirmez que vous avez le colis en main. L\'expéditeur sera prévenu '
              'qu\'il est en route.',
          'Oui, je l\'ai',
          false,
        ),
      _ => null,
    };

    if (confirmation != null) {
      final (title, message, label, destructive) = confirmation;
      final confirmed = await AppFeedback.confirm(
        context,
        title: title,
        message: message,
        confirmLabel: label,
        cancelLabel: 'Retour',
        isDestructive: destructive,
      );
      if (!confirmed || !mounted) return;
    }

    final success = switch (status) {
      RequestStatus.accepted => 'Colis accepté. Le poids est réservé sur votre voyage.',
      RequestStatus.rejected => 'Colis refusé.',
      RequestStatus.inTransit => 'Colis marqué comme pris en charge.',
      RequestStatus.cancelled => 'Envoi annulé.',
      _ => 'Statut mis à jour.',
    };
    await _perform(() => actions.changeStatus(_request.id, status), success);
  }

  Future<void> _deliver() async {
    final code = await DeliveryCodeDialog.show(context, reference: _request.displayReference);
    if (code == null || !mounted) return;
    await _perform(
      () => ref.read(requestActionsProvider).deliver(_request.id, code),
      'Livraison confirmée. Merci !',
    );
  }

  Future<void> _regenerateCode() async {
    final confirmed = await AppFeedback.confirm(
      context,
      title: 'Nouveau code de remise ?',
      message: 'L\'ancien code ne fonctionnera plus. Transmettez le nouveau au destinataire.',
      confirmLabel: 'Générer',
      icon: Icons.refresh_rounded,
    );
    if (!confirmed || !mounted) return;
    await _perform(
      () => ref.read(requestActionsProvider).regenerateCode(_request.id),
      'Nouveau code généré.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final request = _request;
    final showCode = _isSender &&
        request.deliveryCode != null &&
        (request.status == RequestStatus.accepted || request.status == RequestStatus.inTransit);

    return ListView(
      padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.lg, AppSpacing.lg, AppSpacing.huge),
      children: [
        _HeaderCard(request: request),
        const SizedBox(height: AppSpacing.lg),
        _ProgressTracker(status: request.status),
        if (showCode) ...[
          const SizedBox(height: AppSpacing.lg),
          _DeliveryCodeCard(
            code: request.deliveryCode!,
            onRegenerate: _isBusy ? null : _regenerateCode,
          ),
        ],
        if (_isTraveler &&
            (request.status == RequestStatus.accepted ||
                request.status == RequestStatus.inTransit)) ...[
          const SizedBox(height: AppSpacing.lg),
          const AppNoticeCard(
            tone: AppNoticeTone.info,
            icon: Icons.password_rounded,
            title: 'Remise sécurisée',
            message: 'À la livraison, demandez au destinataire le code à 6 chiffres '
                'que l\'expéditeur lui a transmis. Sans ce code, la livraison ne '
                'peut pas être confirmée.',
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        _Actions(
          request: request,
          isSender: _isSender,
          isTraveler: _isTraveler,
          canReview: widget.detail.canReview,
          isBusy: _isBusy,
          onChangeStatus: _changeStatus,
          onDeliver: _deliver,
          onReview: () => context.push(
            '/review/${request.id}',
            extra: _counterpart?.fullName,
          ),
        ),
        const SectionHeader(title: 'Interlocuteur'),
        _CounterpartCard(
          user: _counterpart,
          userId: _counterpartId,
          roleLabel: _isSender ? 'Voyageur' : 'Expéditeur',
          tripId: request.tripId,
        ),
        const SectionHeader(title: 'Colis'),
        _PackageCard(request: request),
        const SectionHeader(title: 'Historique'),
        _Timeline(request: request, userId: widget.userId),
      ],
    );
  }
}

class _HeaderCard extends StatelessWidget {
  const _HeaderCard({required this.request});

  final PackageRequestEntity request;

  @override
  Widget build(BuildContext context) {
    final trip = request.trip;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: InkWell(
                  borderRadius: AppRadius.smAll,
                  onTap: request.reference == null
                      ? null
                      : () {
                          Clipboard.setData(ClipboardData(text: request.reference!));
                          AppFeedback.info(context, 'Référence copiée.');
                        },
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          request.displayReference,
                          style: context.texts.titleLarge?.copyWith(letterSpacing: 0.6),
                        ),
                      ),
                      if (request.reference != null) ...[
                        const SizedBox(width: AppSpacing.xs),
                        Icon(Icons.copy_rounded, size: 16, color: context.tokens.textTertiary),
                      ],
                    ],
                  ),
                ),
              ),
              StatusPill.request(context, request.status),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Demande du ${Formatters.dateTime(request.createdAt)}',
            style: context.texts.bodySmall,
          ),
          if (trip != null) ...[
            const SizedBox(height: AppSpacing.lg),
            Material(
              color: context.colors.secondaryContainer,
              borderRadius: AppRadius.mdAll,
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => context.push('/trip/${trip.id}'),
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Row(
                    children: [
                      Icon(Icons.flight_takeoff_rounded, size: 20, color: context.colors.secondary),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(trip.route, style: context.texts.titleSmall),
                            if (trip.departureDate != null)
                              Text(
                                'Départ le ${Formatters.date(trip.departureDate!)}'
                                '${trip.departureTime != null ? ' à ${trip.departureTime}' : ''}',
                                style: context.texts.bodySmall,
                              ),
                          ],
                        ),
                      ),
                      Icon(Icons.chevron_right_rounded, color: context.tokens.textTertiary),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Frise des quatre étapes d'un envoi réussi. Un colis refusé ou annulé
/// affiche un bandeau à la place : la frise n'aurait plus de sens.
class _ProgressTracker extends StatelessWidget {
  const _ProgressTracker({required this.status});

  final RequestStatus status;

  static const _steps = [
    (RequestStatus.pending, 'Demandé', Icons.outbox_rounded),
    (RequestStatus.accepted, 'Accepté', Icons.handshake_outlined),
    (RequestStatus.inTransit, 'En route', Icons.local_shipping_outlined),
    (RequestStatus.completed, 'Livré', Icons.task_alt_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    if (status == RequestStatus.rejected || status == RequestStatus.cancelled) {
      return AppNoticeCard(
        tone: AppNoticeTone.danger,
        icon: Icons.block_rounded,
        title: status == RequestStatus.rejected ? 'Colis refusé' : 'Envoi annulé',
        message: 'Cette demande est close. Aucun poids n\'est plus réservé sur le voyage.',
      );
    }

    final tokens = context.tokens;
    final current = _steps.indexWhere((s) => s.$1 == status);

    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.lg),
      child: Row(
        children: [
          for (var i = 0; i < _steps.length; i++) ...[
            Expanded(
              child: Column(
                children: [
                  AnimatedContainer(
                    duration: AppDuration.medium,
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: i <= current ? context.colors.primary : tokens.surfaceMuted,
                    ),
                    child: Icon(
                      _steps[i].$3,
                      size: 18,
                      color: i <= current ? context.colors.onPrimary : tokens.textTertiary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    _steps[i].$2,
                    style: context.texts.labelSmall?.copyWith(
                      color: i <= current ? tokens.textPrimary : tokens.textTertiary,
                      fontWeight: i == current ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            if (i < _steps.length - 1)
              Container(
                width: 18,
                height: 2,
                margin: const EdgeInsets.only(bottom: 22),
                color: i < current ? context.colors.primary : tokens.border,
              ),
          ],
        ],
      ),
    );
  }
}

class _DeliveryCodeCard extends StatelessWidget {
  const _DeliveryCodeCard({required this.code, required this.onRegenerate});

  final String code;
  final VoidCallback? onRegenerate;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colors;

    return AppCard(
      color: scheme.primaryContainer,
      borderColor: scheme.primary.withValues(alpha: 0.25),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.lock_outline_rounded, size: 18, color: scheme.primary),
              const SizedBox(width: AppSpacing.sm),
              Expanded(child: Text('Code de remise', style: context.texts.titleSmall)),
              IconButton(
                tooltip: 'Copier le code',
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.copy_rounded, size: 18),
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: code));
                  AppFeedback.info(context, 'Code copié.');
                },
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                '${code.substring(0, 3)} ${code.substring(3)}',
                semanticsLabel: code.split('').join(' '),
                style: context.texts.displaySmall?.copyWith(
                  color: scheme.primary,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 6,
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Transmettez ce code au destinataire, et à lui seul. Le voyageur '
            'le lui demandera à la remise : c\'est la preuve de livraison.',
            style: context.texts.bodySmall?.copyWith(height: 1.45),
          ),
          const SizedBox(height: AppSpacing.md),
          AppButton.ghost(
            label: 'Générer un nouveau code',
            icon: Icons.refresh_rounded,
            onPressed: onRegenerate,
          ),
        ],
      ),
    );
  }
}

class _Actions extends StatelessWidget {
  const _Actions({
    required this.request,
    required this.isSender,
    required this.isTraveler,
    required this.canReview,
    required this.isBusy,
    required this.onChangeStatus,
    required this.onDeliver,
    required this.onReview,
  });

  final PackageRequestEntity request;
  final bool isSender;
  final bool isTraveler;
  final bool canReview;
  final bool isBusy;
  final ValueChanged<RequestStatus> onChangeStatus;
  final VoidCallback onDeliver;
  final VoidCallback onReview;

  @override
  Widget build(BuildContext context) {
    VoidCallback? guard(VoidCallback action) => isBusy ? null : action;
    final buttons = <Widget>[];

    if (isTraveler) {
      switch (request.status) {
        case RequestStatus.pending:
          buttons.add(Row(
            children: [
              Expanded(
                child: AppButton.danger(
                  label: 'Refuser',
                  size: AppButtonSize.medium,
                  onPressed: guard(() => onChangeStatus(RequestStatus.rejected)),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: AppButton(
                  label: 'Accepter',
                  size: AppButtonSize.medium,
                  isLoading: isBusy,
                  onPressed: guard(() => onChangeStatus(RequestStatus.accepted)),
                ),
              ),
            ],
          ));
        case RequestStatus.accepted:
          buttons
            ..add(AppButton(
              label: 'J\'ai récupéré le colis',
              icon: Icons.local_shipping_outlined,
              isLoading: isBusy,
              onPressed: guard(() => onChangeStatus(RequestStatus.inTransit)),
            ))
            ..add(AppButton.outline(
              label: 'Confirmer la remise',
              icon: Icons.password_rounded,
              onPressed: guard(onDeliver),
            ))
            ..add(AppButton.ghost(
              label: 'Libérer la réservation',
              onPressed: guard(() => onChangeStatus(RequestStatus.rejected)),
            ));
        case RequestStatus.inTransit:
          buttons.add(AppButton(
            label: 'Confirmer la remise',
            icon: Icons.password_rounded,
            isLoading: isBusy,
            onPressed: guard(onDeliver),
          ));
        default:
          break;
      }
    }

    if (isSender &&
        (request.status == RequestStatus.pending || request.status == RequestStatus.accepted)) {
      buttons.add(AppButton.danger(
        label: 'Annuler l\'envoi',
        size: AppButtonSize.medium,
        isLoading: isBusy,
        onPressed: guard(() => onChangeStatus(RequestStatus.cancelled)),
      ));
    }

    if (canReview) {
      buttons.add(AppButton(
        label: 'Laisser un avis',
        icon: Icons.star_outline_rounded,
        onPressed: onReview,
      ));
    }

    if (buttons.isEmpty) return const SizedBox.shrink();

    return Column(
      children: [
        for (var i = 0; i < buttons.length; i++) ...[
          if (i > 0) const SizedBox(height: AppSpacing.sm),
          buttons[i],
        ],
      ],
    );
  }
}

class _CounterpartCard extends StatelessWidget {
  const _CounterpartCard({
    required this.user,
    required this.userId,
    required this.roleLabel,
    required this.tripId,
  });

  final UserSummary? user;
  final String userId;
  final String roleLabel;
  final String tripId;

  @override
  Widget build(BuildContext context) {
    final name = user?.fullName ?? 'Membre TardiAfrica';

    return AppCard(
      onTap: () => context.push('/public-profile/$userId'),
      child: Row(
        children: [
          AppAvatar(
            name: name,
            imageUrl: user?.avatarUrl,
            size: 46,
            isVerified: user?.isVerified ?? false,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: context.texts.titleSmall),
                Text(
                  [
                    roleLabel,
                    if ((user?.ratingCount ?? 0) > 0)
                      '★ ${user!.ratingAvg.toStringAsFixed(1)} (${user!.ratingCount})',
                  ].join(' · '),
                  style: context.texts.bodySmall,
                ),
              ],
            ),
          ),
          IconButton.filledTonal(
            tooltip: 'Écrire',
            icon: const Icon(Icons.forum_outlined),
            onPressed: () => context.push(
              '/start-conversation/$userId',
              extra: {'tripId': tripId},
            ),
          ),
        ],
      ),
    );
  }
}

class _PackageCard extends StatelessWidget {
  const _PackageCard({required this.request});

  final PackageRequestEntity request;

  @override
  Widget build(BuildContext context) {
    final rows = <(IconData, String, String)>[
      (Icons.scale_rounded, 'Poids', Formatters.kg(request.weight)),
      if (request.pricePerKg > 0)
        (
          Icons.sell_outlined,
          'Tarif',
          '${Formatters.money(request.pricePerKg, request.currency)} / kg',
        ),
      if (request.totalPrice > 0)
        (
          Icons.payments_outlined,
          'Montant convenu',
          Formatters.money(request.totalPrice, request.currency),
        ),
      (
        Icons.place_outlined,
        'Récupération',
        [
          if (request.neighborhood?.isNotEmpty ?? false) request.neighborhood!,
          request.city,
          request.country,
        ].join(', '),
      ),
      if (request.recipientName?.isNotEmpty ?? false)
        (Icons.person_pin_circle_outlined, 'Destinataire', request.recipientName!),
      if (request.recipientPhone?.isNotEmpty ?? false)
        (Icons.phone_outlined, 'Téléphone', request.recipientPhone!),
    ];

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0) const SizedBox(height: AppSpacing.md),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(rows[i].$1, size: 18, color: context.tokens.textSecondary),
                const SizedBox(width: AppSpacing.md),
                Text(rows[i].$2, style: context.texts.bodySmall),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text(
                    rows[i].$3,
                    textAlign: TextAlign.end,
                    style: context.texts.titleSmall,
                  ),
                ),
              ],
            ),
          ],
          if (request.description?.trim().isNotEmpty ?? false) ...[
            const SizedBox(height: AppSpacing.lg),
            Text('Contenu déclaré', style: context.texts.labelMedium),
            const SizedBox(height: AppSpacing.xs),
            Text(request.description!, style: context.texts.bodyMedium?.copyWith(height: 1.5)),
          ],
        ],
      ),
    );
  }
}

class _Timeline extends StatelessWidget {
  const _Timeline({required this.request, required this.userId});

  final PackageRequestEntity request;
  final String? userId;

  String _label(RequestEvent event) => switch (event.status) {
        RequestStatus.pending => 'Demande envoyée',
        RequestStatus.accepted => 'Demande acceptée, poids réservé',
        RequestStatus.inTransit => 'Colis pris en charge par le voyageur',
        RequestStatus.completed => 'Colis remis au destinataire',
        RequestStatus.rejected => 'Demande refusée',
        RequestStatus.cancelled => 'Envoi annulé',
      };

  String? _actor(RequestEvent event) {
    if (event.byUserId == null) return null;
    if (event.byUserId == userId) return 'par vous';
    final party = event.byUserId == request.senderId ? request.sender : request.traveler;
    return party != null ? 'par ${party.fullName}' : null;
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    // Le plus récent en haut : c'est ce que l'on vient vérifier.
    final events = request.events.reversed.toList();

    if (events.isEmpty) {
      return const EmptyStateView(
        compact: true,
        icon: Icons.history_rounded,
        title: 'Pas d\'historique',
        message: 'Cette demande a été créée avant la mise en place du suivi.',
      );
    }

    return AppCard(
      child: Column(
        children: [
          for (var i = 0; i < events.length; i++)
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    width: 20,
                    child: Column(
                      children: [
                        Container(
                          width: 12,
                          height: 12,
                          margin: const EdgeInsets.only(top: 4),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: i == 0 ? context.colors.primary : tokens.borderStrong,
                          ),
                        ),
                        if (i < events.length - 1)
                          Expanded(child: Container(width: 2, color: tokens.border)),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(bottom: i < events.length - 1 ? AppSpacing.lg : 0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(_label(events[i]), style: context.texts.titleSmall),
                          const SizedBox(height: 2),
                          Text(
                            [
                              Formatters.dateTime(events[i].at),
                              if (_actor(events[i]) != null) _actor(events[i])!,
                            ].join(' · '),
                            style: context.texts.bodySmall,
                          ),
                          if (events[i].note != null) ...[
                            const SizedBox(height: 2),
                            Text(
                              events[i].note!,
                              style: context.texts.bodySmall?.copyWith(fontStyle: FontStyle.italic),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
