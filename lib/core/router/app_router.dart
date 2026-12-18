import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/providers/auth_providers.dart';
import '../../features/auth/presentation/screens/login_screen.dart';
import '../../features/auth/presentation/screens/otp_verification_screen.dart';
import '../../features/auth/presentation/screens/security_screen.dart';
import '../../features/auth/presentation/screens/signup_screen.dart';
import '../../features/chat/presentation/providers/chat_providers.dart';
import '../../features/chat/presentation/screens/chat_screen.dart';
import '../../features/chat/presentation/screens/conversations_list_screen.dart';
import '../../features/dashboard/presentation/screens/dashboard_screen.dart';
import '../../features/home/presentation/screens/home_screen.dart';
import '../../features/moderation/presentation/screens/moderation_screen.dart';
import '../../features/notifications/presentation/screens/notifications_screen.dart';
import '../../features/profile/presentation/screens/edit_profile_screen.dart';
import '../../features/profile/presentation/screens/my_profile_screen.dart';
import '../../features/profile/presentation/screens/public_profile_screen.dart';
import '../../features/requests/presentation/screens/create_request_screen.dart';
import '../../features/requests/presentation/screens/my_requests_screen.dart';
import '../../features/requests/presentation/screens/received_requests_screen.dart';
import '../../features/requests/presentation/screens/request_detail_screen.dart';
import '../../features/requests/presentation/screens/trip_requests_screen.dart';
import '../../features/reviews/presentation/screens/leave_review_screen.dart';
import '../../features/safety/presentation/screens/blocked_users_screen.dart';
import '../../features/settings/presentation/screens/settings_screen.dart';
import '../../features/trips/domain/entities/trip_entity.dart';
import '../../features/trips/presentation/providers/trip_providers.dart';
import '../../features/trips/presentation/screens/create_trip_screen.dart';
import '../../features/trips/presentation/screens/edit_trip_screen.dart';
import '../../features/trips/presentation/screens/my_trips_screen.dart';
import '../../features/trips/presentation/screens/search_trips_screen.dart';
import '../../features/trips/presentation/screens/trip_detail_screen.dart';
import '../../features/verification/presentation/screens/request_verification_screen.dart';
import '../theme/app_colors.dart';
import '../theme/app_dimens.dart';
import '../widgets/state_views.dart';
import 'main_shell.dart';

/// Fait re-évaluer les redirections du routeur quand l'état d'authentification
/// change, sans reconstruire le routeur lui-même.
class GoRouterRefreshNotifier extends ChangeNotifier {
  GoRouterRefreshNotifier(Ref ref) {
    ref.listen<AuthState>(authNotifierProvider, (previous, next) {
      if (previous == null) {
        notifyListeners();
        return;
      }

      final authChanged = previous.isAuthenticated != next.isAuthenticated;
      final checkingChanged = previous.isCheckingSession != next.isCheckingSession;

      if (authChanged || checkingChanged) notifyListeners();
    });
  }
}

final _goRouterRefreshProvider = Provider<GoRouterRefreshNotifier>((ref) {
  return GoRouterRefreshNotifier(ref);
});

final _rootNavigatorKey = GlobalKey<NavigatorState>();

const _protectedRoutes = [
  '/profile',
  '/edit-profile',
  '/my-trips',
  '/create-trip',
  '/my-requests',
  '/conversations',
  '/settings',
  '/request-verification',
  '/received-requests',
  '/notifications',
  '/dashboard',
  '/security',
  '/blocked-users',
  '/moderation',
];

const _protectedPrefixes = [
  '/create-request/',
  '/trip-requests/',
  '/chat/',
  '/start-conversation/',
  '/edit-trip/',
  '/request/',
  '/review/',
];

bool _isProtected(String location) {
  if (_protectedRoutes.contains(location)) return true;
  return _protectedPrefixes.any(location.startsWith);
}

final appRouterProvider = Provider<GoRouter>((ref) {
  final refreshNotifier = ref.watch(_goRouterRefreshProvider);

  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: '/splash',
    refreshListenable: refreshNotifier,
    redirect: (context, state) {
      final authState = ref.read(authNotifierProvider);
      final location = state.matchedLocation;

      // Tant que la session n'est pas tranchée, on reste sur le splash : cela
      // évite un aller-retour visible login -> accueil au démarrage.
      if (authState.isCheckingSession) {
        return location == '/splash' ? null : '/splash';
      }

      if (location == '/splash') {
        return authState.isAuthenticated ? '/home' : '/login';
      }

      final isAuthRoute = ['/login', '/signup', '/otp-verification'].contains(location);
      if (authState.isAuthenticated && isAuthRoute) return '/home';

      if (!authState.isAuthenticated && _isProtected(location)) {
        return '/login?redirect=$location';
      }

      // L'API refuserait de toute façon : on évite d'afficher un écran vide.
      if (location == '/moderation' && !(authState.user?.isAdmin ?? false)) {
        return '/home';
      }

      return null;
    },
    routes: [
      GoRoute(path: '/splash', builder: (context, state) => const SplashScreen()),
      GoRoute(
        path: '/login',
        builder: (context, state) => LoginScreen(
          redirectTo: state.uri.queryParameters['redirect'],
        ),
      ),
      GoRoute(path: '/signup', builder: (context, state) => const SignupScreen()),
      GoRoute(
        path: '/otp-verification',
        builder: (context, state) {
          final data = state.extra as Map<String, dynamic>? ?? const {};
          return OtpVerificationScreen(
            email: data['email'] as String? ?? '',
            userId: data['userId'] as String? ?? '',
            isNewAccount: data['isNewAccount'] as bool? ?? false,
          );
        },
      ),

      // Les quatre destinations de la barre de navigation. Chaque branche
      // conserve son état, les écrans secondaires s'empilent par-dessus.
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) => MainShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [GoRoute(path: '/home', builder: (context, state) => const HomeScreen())],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(path: '/search', builder: (context, state) => const SearchTripsScreen()),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/conversations',
                builder: (context, state) => const ConversationsListScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [GoRoute(path: '/profile', builder: (context, state) => const MyProfileScreen())],
          ),
        ],
      ),

      GoRoute(path: '/edit-profile', builder: (context, state) => const EditProfileScreen()),
      GoRoute(
        path: '/public-profile/:userId',
        builder: (context, state) => PublicProfileScreen(
          userId: state.pathParameters['userId']!,
        ),
      ),
      GoRoute(path: '/my-trips', builder: (context, state) => const MyTripsScreen()),
      GoRoute(path: '/create-trip', builder: (context, state) => const CreateTripScreen()),
      GoRoute(
        path: '/edit-trip/:tripId',
        builder: (context, state) => _TripLoader(
          tripId: state.pathParameters['tripId']!,
          builder: (trip) => EditTripScreen(trip: trip),
        ),
      ),
      GoRoute(
        path: '/trip/:id',
        builder: (context, state) => TripDetailScreen(tripId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/create-request/:tripId',
        builder: (context, state) => _TripLoader(
          tripId: state.pathParameters['tripId']!,
          builder: (trip) => CreateRequestScreen(trip: trip),
        ),
      ),
      GoRoute(path: '/my-requests', builder: (context, state) => const MyRequestsScreen()),
      GoRoute(
        path: '/trip-requests/:tripId',
        builder: (context, state) => TripRequestsScreen(
          tripId: state.pathParameters['tripId']!,
        ),
      ),
      GoRoute(
        path: '/request/:id',
        builder: (context, state) => RequestDetailScreen(requestId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/received-requests',
        builder: (context, state) => const ReceivedRequestsScreen(),
      ),
      GoRoute(
        path: '/review/:requestId',
        builder: (context, state) => LeaveReviewScreen(
          requestId: state.pathParameters['requestId']!,
          targetName: state.extra as String?,
        ),
      ),
      GoRoute(path: '/notifications', builder: (context, state) => const NotificationsScreen()),
      GoRoute(path: '/dashboard', builder: (context, state) => const DashboardScreen()),
      GoRoute(path: '/security', builder: (context, state) => const SecurityScreen()),
      GoRoute(path: '/blocked-users', builder: (context, state) => const BlockedUsersScreen()),
      GoRoute(path: '/moderation', builder: (context, state) => const ModerationScreen()),
      GoRoute(
        path: '/chat/:conversationId',
        builder: (context, state) {
          final extra = state.extra;
          return ChatScreen(
            conversationId: state.pathParameters['conversationId']!,
            partner: switch (extra) {
              ChatPartner partner => partner,
              String name => ChatPartner(name: name),
              _ => null,
            },
          );
        },
      ),
      GoRoute(
        path: '/start-conversation/:otherUserId',
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>?;
          return _ConversationOpener(
            otherUserId: state.pathParameters['otherUserId']!,
            tripId: extra?['tripId'] as String?,
          );
        },
      ),
      GoRoute(path: '/settings', builder: (context, state) => const SettingsScreen()),
      GoRoute(
        path: '/request-verification',
        builder: (context, state) => const RequestVerificationScreen(),
      ),
    ],
  );
});

/// Charge un voyage avant d'afficher un écran qui en dépend (édition,
/// nouvelle demande), avec les mêmes états de chargement et d'erreur partout.
class _TripLoader extends ConsumerWidget {
  const _TripLoader({required this.tripId, required this.builder});

  final String tripId;
  final Widget Function(TripEntity trip) builder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ref.watch(tripDetailProvider(tripId)).when(
          loading: () => const Scaffold(body: LoadingView()),
          error: (error, _) => Scaffold(
            appBar: AppBar(),
            body: ErrorStateView(
              message: 'Ce voyage est introuvable ou a été supprimé.',
              onRetry: () => ref.invalidate(tripDetailProvider(tripId)),
            ),
          ),
          data: builder,
        );
  }
}

/// Ouvre (ou crée) la conversation avec un membre, puis bascule sur le chat.
class _ConversationOpener extends ConsumerWidget {
  const _ConversationOpener({required this.otherUserId, this.tripId});

  final String otherUserId;
  final String? tripId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authNotifierProvider).user;
    if (user == null) return const Scaffold(body: LoadingView());

    return ref
        .watch(conversationProvider(
          (userId: user.id, otherUserId: otherUserId, tripId: tripId),
        ))
        .when(
          loading: () => const Scaffold(body: LoadingView(message: 'Ouverture de la discussion…')),
          error: (error, _) => Scaffold(
            appBar: AppBar(),
            body: ErrorStateView(message: error.toString()),
          ),
          data: (conversation) {
            // La redirection doit attendre la fin du build en cours : naviguer
            // pendant la construction de l'arbre lève une exception.
            final partner = conversation.partnerOf(user.id);
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (!context.mounted) return;
              context.pushReplacement(
                '/chat/${conversation.id}',
                extra: ChatPartner(
                  name: partner?.fullName ?? 'Conversation',
                  userId: otherUserId,
                  avatarUrl: partner?.avatarUrl,
                  isVerified: partner?.isVerified ?? false,
                ),
              );
            });
            return const Scaffold(body: LoadingView());
          },
        );
  }
}

/// Écran affiché pendant la vérification de session au démarrage.
///
/// Le logo apparaît en fondu plutôt qu'en clignotant : sur une session déjà
/// valide, l'écran ne dure que quelques centaines de millisecondes et une
/// animation trop marquée donnerait une impression de lenteur.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    duration: AppDuration.slow,
    vsync: this,
  )..forward();

  late final Animation<double> _fade = CurvedAnimation(parent: _controller, curve: Curves.easeOut);

  late final Animation<double> _rise = Tween<double>(begin: 14, end: 0).animate(
    CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic),
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, child) => Opacity(
            opacity: _fade.value,
            child: Transform.translate(offset: Offset(0, _rise.value), child: child),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 88,
                height: 88,
                decoration: const BoxDecoration(
                  gradient: AppColors.brandGradient,
                  borderRadius: AppRadius.xlAll,
                ),
                child: const Icon(Icons.flight_takeoff_rounded, size: 42, color: Colors.white),
              ),
              const SizedBox(height: AppSpacing.xxl),
              Text('TardiAfrica', style: context.texts.headlineMedium),
              const SizedBox(height: AppSpacing.sm),
              Text('Vos colis voyagent avec ceux qui partent', style: context.texts.bodySmall),
              const SizedBox(height: AppSpacing.xxxl),
              SizedBox(
                width: 92,
                child: ClipRRect(
                  borderRadius: AppRadius.pillAll,
                  child: LinearProgressIndicator(
                    minHeight: 3,
                    backgroundColor: context.tokens.surfaceMuted,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
