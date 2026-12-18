// Vérifie que chaque écran se rend sans erreur, sémantique activée.
//
// Deux problèmes que l'usage courant ne révèle pas sont couverts ici :
//
//  - La **sémantique** n'est compilée que lorsqu'un service d'accessibilité
//    tourne (TalkBack). Un écran peut donc planter sur un téléphone où il est
//    actif, sans rien montrer ailleurs. `tester.ensureSemantics()` force cette
//    compilation à chaque frame.
//  - Les **débordements** de mise en page n'apparaissent qu'en dessous d'une
//    certaine largeur, ou au-dessus d'une certaine taille de police. Chaque
//    écran est donc monté au format téléphone, puis avec la police agrandie.
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'package:tardiafrica/core/constants/app_enums.dart';
import 'package:tardiafrica/core/entities/user_summary.dart';
import 'package:tardiafrica/core/errors/failures.dart';
import 'package:tardiafrica/core/network/api_config.dart';
import 'package:tardiafrica/core/router/app_router.dart';
import 'package:tardiafrica/core/theme/app_theme.dart';
import 'package:tardiafrica/core/widgets/app_avatar.dart';
import 'package:tardiafrica/core/widgets/app_button.dart';
import 'package:tardiafrica/core/widgets/app_card.dart';
import 'package:tardiafrica/core/widgets/app_skeleton.dart';
import 'package:tardiafrica/core/widgets/app_text_field.dart';
import 'package:tardiafrica/core/widgets/location_selector.dart';
import 'package:tardiafrica/core/widgets/state_views.dart';
import 'package:tardiafrica/core/widgets/status_pill.dart';
import 'package:tardiafrica/features/auth/domain/entities/user_entity.dart';
import 'package:tardiafrica/features/auth/domain/repositories/auth_repository.dart';
import 'package:tardiafrica/features/auth/presentation/providers/auth_providers.dart';
import 'package:tardiafrica/features/auth/presentation/screens/login_screen.dart';
import 'package:tardiafrica/features/auth/presentation/screens/otp_verification_screen.dart';
import 'package:tardiafrica/features/auth/presentation/screens/security_screen.dart';
import 'package:tardiafrica/features/auth/presentation/screens/signup_screen.dart';
import 'package:tardiafrica/features/chat/presentation/screens/chat_screen.dart';
import 'package:tardiafrica/features/chat/presentation/screens/conversations_list_screen.dart';
import 'package:tardiafrica/features/dashboard/domain/entities/dashboard_data.dart';
import 'package:tardiafrica/features/dashboard/presentation/providers/dashboard_providers.dart';
import 'package:tardiafrica/features/dashboard/presentation/screens/dashboard_screen.dart';
import 'package:tardiafrica/features/home/presentation/screens/home_screen.dart';
import 'package:tardiafrica/features/moderation/presentation/screens/moderation_screen.dart';
import 'package:tardiafrica/features/notifications/presentation/screens/notifications_screen.dart';
import 'package:tardiafrica/features/profile/presentation/screens/edit_profile_screen.dart';
import 'package:tardiafrica/features/profile/presentation/screens/my_profile_screen.dart';
import 'package:tardiafrica/features/profile/presentation/screens/public_profile_screen.dart';
import 'package:tardiafrica/features/requests/presentation/screens/create_request_screen.dart';
import 'package:tardiafrica/features/requests/domain/entities/package_request_entity.dart';
import 'package:tardiafrica/features/requests/presentation/providers/request_providers.dart';
import 'package:tardiafrica/features/requests/presentation/screens/my_requests_screen.dart';
import 'package:tardiafrica/features/requests/presentation/screens/received_requests_screen.dart';
import 'package:tardiafrica/features/requests/presentation/screens/request_detail_screen.dart';
import 'package:tardiafrica/features/requests/presentation/screens/trip_requests_screen.dart';
import 'package:tardiafrica/features/reviews/presentation/screens/leave_review_screen.dart';
import 'package:tardiafrica/features/safety/presentation/screens/blocked_users_screen.dart';
import 'package:tardiafrica/features/safety/presentation/widgets/report_sheet.dart';
import 'package:tardiafrica/features/settings/presentation/screens/settings_screen.dart';
import 'package:tardiafrica/features/trips/domain/entities/trip_entity.dart';
import 'package:tardiafrica/features/trips/presentation/screens/create_trip_screen.dart';
import 'package:tardiafrica/features/trips/presentation/screens/edit_trip_screen.dart';
import 'package:tardiafrica/features/trips/presentation/screens/my_trips_screen.dart';
import 'package:tardiafrica/features/trips/presentation/screens/search_trips_screen.dart';
import 'package:tardiafrica/features/trips/presentation/screens/trip_detail_screen.dart';
import 'package:tardiafrica/features/trips/presentation/widgets/trip_card.dart';
import 'package:tardiafrica/features/trips/presentation/widgets/trip_form.dart';
import 'package:tardiafrica/features/verification/presentation/screens/request_verification_screen.dart';

/// Petit téléphone courant : la largeur la plus contraignante du parc Android.
const _phone = Size(360, 800);

final _trip = TripEntity(
  id: '6a91d10cf7e972d8c4e8d636',
  ownerId: '6a91d109f7e972d8c4e8d5fc',
  departureCountry: 'Sénégal',
  departureCity: 'Dakar',
  arrivalCountry: 'France',
  arrivalCity: 'Paris',
  departureDate: DateTime(2027, 3, 15),
  departureTime: '14:30',
  availableWeight: 20,
  pricePerKg: 3000,
  currency: 'FCFA',
  description: 'Je pars avec une valise à moitié vide, colis fragiles acceptés.',
  dropZone: 'Médina, près du marché',
  acceptedPackageTypes: const ['Vêtements', 'Documents'],
  createdAt: DateTime(2027, 1, 1),
);

const _sender = UserSummary(
  id: '6a91d10ff7e972d8c4e8d650',
  publicId: 'kofi.mensah',
  fullName: 'Kofi Mensah Adjoumani-Kouassi',
  verificationStatus: VerificationStatus.approved,
  ratingAvg: 4.6,
  ratingCount: 12,
);

const _traveler = UserSummary(
  id: '6a91d109f7e972d8c4e8d5fc',
  publicId: 'awa.diop',
  fullName: 'Awa Diop',
  ratingAvg: 4.8,
  ratingCount: 31,
);

PackageRequestEntity _request(RequestStatus status, {String? code}) => PackageRequestEntity(
      id: '6a91d112f7e972d8c4e8d6aa',
      reference: 'TA-K7PM2QXA',
      tripId: _trip.id,
      tripOwnerId: _traveler.id,
      senderId: _sender.id,
      weight: 12.5,
      description: 'Vêtements, deux paires de chaussures et des documents administratifs '
          'à remettre en main propre.',
      country: 'France',
      city: 'Saint-Denis',
      neighborhood: 'Quartier de la gare, près de la basilique',
      recipientName: 'Fatoumata Bintou Sow-Diallo',
      recipientPhone: '+33 6 12 34 56 78',
      pricePerKg: 3500,
      currency: 'FCFA',
      totalPrice: 43750,
      status: status,
      events: [
        RequestEvent(status: RequestStatus.pending, at: DateTime(2027, 3, 1, 9), byUserId: _sender.id),
        if (status != RequestStatus.pending)
          RequestEvent(
            status: RequestStatus.accepted,
            at: DateTime(2027, 3, 2, 18, 30),
            byUserId: _traveler.id,
          ),
        if (status == RequestStatus.inTransit || status == RequestStatus.completed)
          RequestEvent(
            status: RequestStatus.inTransit,
            at: DateTime(2027, 3, 15, 11),
            byUserId: _traveler.id,
            note: 'Récupéré au point de rendez-vous',
          ),
      ],
      deliveryCode: code,
      trip: RequestTripSummary(
        id: _trip.id,
        departureCity: 'Dakar',
        departureCountry: 'Sénégal',
        arrivalCity: 'Paris',
        arrivalCountry: 'France',
        departureDate: DateTime(2027, 3, 15),
        departureTime: '14:30',
      ),
      sender: _sender,
      traveler: _traveler,
      createdAt: DateTime(2027, 3, 1, 9),
    );

/// Session simulée : seul getCurrentUser est utilisé par le démarrage.
class _SignedInAuthRepository implements AuthRepository {
  _SignedInAuthRepository(this.userId);

  final String userId;

  @override
  Future<Either<Failure, UserEntity?>> getCurrentUser() async => Right(
        UserEntity(id: userId, fullName: 'Membre', email: 'membre@example.com', phone: ''),
      );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Widget _host(Widget child, {double textScale = 1.0, List<Override> overrides = const []}) {
  return ProviderScope(
    overrides: overrides,
    child: MaterialApp(
      theme: AppTheme.lightTheme,
      locale: const Locale('fr', 'FR'),
      supportedLocales: const [Locale('fr', 'FR')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      builder: (context, inner) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
        child: inner!,
      ),
      home: child,
    ),
  );
}

void main() {
  setUpAll(() => initializeDateFormatting('fr_FR'));

  /// Monte le widget au format téléphone, sémantique activée, et échoue à la
  /// moindre exception de rendu.
  Future<void> check(
    WidgetTester tester,
    String label,
    Widget widget, {
    double textScale = 1.0,
    List<Override> overrides = const [],
  }) async {
    tester.view.physicalSize = _phone * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final handle = tester.ensureSemantics();

    // On intercepte les erreurs nous-mêmes plutôt que via `takeException` :
    // celui-ci ne rend que l'exception nue, alors que `FlutterErrorDetails`
    // porte aussi le widget fautif et son emplacement dans le code.
    final errors = <FlutterErrorDetails>[];
    final previousHandler = FlutterError.onError;
    FlutterError.onError = errors.add;

    try {
      await tester.pumpWidget(_host(widget, textScale: textScale, overrides: overrides));

      // Plusieurs frames : les animations, les squelettes et les états
      // asynchrones ne se stabilisent pas au premier rendu.
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 80));
      }

      // Les écrans qui appellent l'API laissent un timer de délai d'attente en
      // vol. On avance le temps simulé au-delà pour qu'il expire, sinon le
      // framework signale un « pending timer » sans rapport avec le rendu.
      await tester.pump(ApiConfig.timeout + const Duration(seconds: 1));
    } finally {
      FlutterError.onError = previousHandler;
      handle.dispose();
    }

    if (errors.isEmpty) return;

    final report = StringBuffer('$label (échelle $textScale) : ${errors.length} erreur(s)');
    for (final details in errors.take(2)) {
      report.writeln('\n\n${details.exceptionAsString()}');
      final info = details.informationCollector?.call().toList() ?? const <DiagnosticsNode>[];
      for (final node in info.take(4)) {
        report.writeln('  ${node.toString().split('\n').take(3).join('\n  ')}');
      }
    }
    fail(report.toString());
  }

  /// Chaque écran est verifié deux fois : taille de police normale, puis
  /// agrandie au maximum autorisé par l'application (1.35).
  void screenTest(String label, Widget Function() build) {
    testWidgets(label, (tester) async {
      await check(tester, label, build());
    });

    testWidgets('$label — police agrandie', (tester) async {
      await check(tester, label, build(), textScale: 1.35);
    });
  }

  /// Comme [screenTest], avec des données simulées à la place de l'API.
  void dataTest(String label, Widget Function() build, List<Override> Function() overrides) {
    testWidgets(label, (tester) async {
      await check(tester, label, build(), overrides: overrides());
    });

    testWidgets('$label — police agrandie', (tester) async {
      await check(tester, label, build(), textScale: 1.35, overrides: overrides());
    });
  }

  group('Écrans avec données', () {
    List<Override> detail(String viewerId, PackageRequestEntity request, {bool canReview = false}) => [
          authRepositoryProvider.overrideWithValue(_SignedInAuthRepository(viewerId)),
          requestDetailProvider.overrideWith(
            (ref, id) async => RequestDetail(request: request, canReview: canReview),
          ),
        ];

    for (final status in RequestStatus.values) {
      dataTest(
        'Suivi du colis (expéditeur, ${status.name})',
        () => const RequestDetailScreen(requestId: 'r1'),
        () => detail(
          _sender.id,
          _request(status, code: '482913'),
          canReview: status == RequestStatus.completed,
        ),
      );
      dataTest(
        'Suivi du colis (voyageur, ${status.name})',
        () => const RequestDetailScreen(requestId: 'r1'),
        () => detail(_traveler.id, _request(status)),
      );
    }

    dataTest(
      'Tableau de bord',
      () => const DashboardScreen(),
      () => [
        authRepositoryProvider.overrideWithValue(_SignedInAuthRepository(_traveler.id)),
        dashboardProvider.overrideWith(
          (ref) async => DashboardData(
            sender: const ActivitySide(
              counts: {RequestStatus.pending: 2, RequestStatus.completed: 14},
              money: [MoneyAmount('FCFA', 1250000), MoneyAmount('EUR', 340)],
            ),
            traveler: const ActivitySide(
              counts: {
                RequestStatus.pending: 3,
                RequestStatus.accepted: 1,
                RequestStatus.inTransit: 2,
                RequestStatus.completed: 128,
              },
              money: [MoneyAmount('FCFA', 18450000)],
            ),
            kgTransported: 1284.5,
            unreadMessages: 128,
            unreadNotifications: 7,
            upcomingTrips: [_trip],
            actionRequired: [
              _request(RequestStatus.pending),
              _request(RequestStatus.inTransit),
            ],
          ),
        ),
      ],
    );
  });

  group('Composants', () {
    screenTest(
      'AppButton',
      () => Scaffold(
        body: Column(
          children: [
            AppButton(label: 'Publier le voyage', onPressed: () {}),
            AppButton.outline(label: 'Parcourir sans compte', onPressed: () {}),
            AppButton.ghost(label: 'Discret', onPressed: () {}),
            const AppButton(label: 'Chargement', onPressed: null, isLoading: true),
            Row(
              children: [
                Expanded(child: AppButton.danger(label: 'Refuser', onPressed: () {})),
                const SizedBox(width: 8),
                Expanded(child: AppButton(label: 'Accepter', onPressed: () {})),
              ],
            ),
          ],
        ),
      ),
    );

    screenTest(
      'Champs de formulaire',
      () => Scaffold(
        body: ListView(
          children: [
            AppTextField(label: 'Adresse email', isRequired: true, controller: TextEditingController()),
            AppTextField(label: 'Message', maxLines: 3, controller: TextEditingController()),
            AppPickerField(
              label: 'Date limite des demandes',
              isRequired: true,
              value: 'lundi 15 mars 2027',
              onTap: () {},
              onClear: () {},
            ),
            CountrySelector(value: 'Sénégal', onChanged: (_) {}),
            CitySelector(selectedCountry: 'Sénégal', value: 'Dakar', onChanged: (_) {}),
          ],
        ),
      ),
    );

    screenTest(
      'Avatars et pastilles',
      () => Scaffold(
        body: Builder(
          builder: (context) => ListView(
            children: [
              const Row(
                children: [
                  AppAvatar(name: 'Awa Diop'),
                  AppAvatar(name: 'Kofi Mensah', size: 84, isVerified: true),
                ],
              ),
              Wrap(
                children: [
                  for (final status in TripStatus.values) StatusPill.trip(context, status),
                  for (final status in RequestStatus.values) StatusPill.request(context, status),
                  for (final status in VerificationStatus.values)
                    StatusPill.verification(context, status),
                ],
              ),
            ],
          ),
        ),
      ),
    );

    screenTest(
      'Cartes et états',
      () => Scaffold(
        body: ListView(
          children: [
            const AppCard(child: Text('Contenu')),
            const AppNoticeCard(
              message: 'Ils sont transmis de façon chiffrée et servent uniquement '
                  'à confirmer votre identité.',
              title: 'Vos documents restent privés',
            ),
            const SizedBox(height: 260, child: LoadingView(message: 'Chargement')),
            SizedBox(
              height: 620,
              child: EmptyStateView(
                icon: Icons.inbox_outlined,
                title: 'Aucune demande envoyée',
                message: 'Trouvez un voyageur sur votre trajet et confiez-lui votre colis.',
                actionLabel: 'Chercher un voyage',
                onAction: () {},
              ),
            ),
            SizedBox(
              height: 620,
              child: ErrorStateView(message: 'Les voyages n\'ont pas pu être chargés.', onRetry: () {}),
            ),
          ],
        ),
      ),
    );

    screenTest('Squelettes', () => const Scaffold(body: TripListSkeleton(count: 2)));

    screenTest(
      'TripCard',
      () => Scaffold(
        body: ListView(
          children: [
            TripCard(trip: _trip, onTap: () {}),
            TripCard(
              trip: _trip.copyWith(status: TripStatus.full),
              trailing: AppButton.ghost(label: 'Gérer', onPressed: () {}),
            ),
          ],
        ),
      ),
    );

    screenTest(
      'TripForm',
      () => Scaffold(
        body: TripForm(submitLabel: 'Publier', isSubmitting: false, onSubmit: (_) async {}),
      ),
    );
  });

  group('Écrans', () {
    screenTest('SplashScreen', () => const SplashScreen());
    screenTest('LoginScreen', () => const LoginScreen());
    screenTest('SignupScreen', () => const SignupScreen());
    screenTest(
      'OtpVerificationScreen',
      () => const OtpVerificationScreen(email: 'awa.diop@example.com', userId: 'u1'),
    );
    screenTest('HomeScreen', () => const HomeScreen());
    screenTest('SearchTripsScreen', () => const SearchTripsScreen());
    screenTest('MyTripsScreen', () => const MyTripsScreen());
    screenTest('CreateTripScreen', () => const CreateTripScreen());
    screenTest('EditTripScreen', () => EditTripScreen(trip: _trip));
    screenTest('TripDetailScreen', () => TripDetailScreen(tripId: _trip.id));
    screenTest('CreateRequestScreen', () => CreateRequestScreen(trip: _trip));
    screenTest('MyRequestsScreen', () => const MyRequestsScreen());
    screenTest('TripRequestsScreen', () => TripRequestsScreen(tripId: _trip.id));
    screenTest('ConversationsListScreen', () => const ConversationsListScreen());
    screenTest(
      'ChatScreen',
      () => const ChatScreen(conversationId: 'c1', partner: ChatPartner(name: 'Awa Diop')),
    );
    screenTest('MyProfileScreen', () => const MyProfileScreen());
    screenTest('EditProfileScreen', () => const EditProfileScreen());
    screenTest('PublicProfileScreen', () => PublicProfileScreen(userId: _trip.ownerId));
    screenTest('SettingsScreen', () => const SettingsScreen());
    screenTest('RequestVerificationScreen', () => const RequestVerificationScreen());
    screenTest('RequestDetailScreen', () => const RequestDetailScreen(requestId: 'r1'));
    screenTest('ReceivedRequestsScreen', () => const ReceivedRequestsScreen());
    screenTest('NotificationsScreen', () => const NotificationsScreen());
    screenTest('DashboardScreen', () => const DashboardScreen());
    screenTest(
      'LeaveReviewScreen',
      () => const LeaveReviewScreen(requestId: 'r1', targetName: 'Awa Diop'),
    );
    screenTest('SecurityScreen', () => const SecurityScreen());
    screenTest('BlockedUsersScreen', () => const BlockedUsersScreen());
    screenTest('ModerationScreen', () => const ModerationScreen());
    screenTest(
      'ReportSheet',
      () => const Scaffold(
        body: ReportSheet(targetType: ReportTargetType.user, targetId: 'u1'),
      ),
    );
  });
}
