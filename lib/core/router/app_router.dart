import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../features/auth/presentation/providers/auth_providers.dart';
import '../../features/auth/presentation/screens/login_screen.dart';
import '../../features/auth/presentation/screens/otp_verification_screen.dart';
import '../../features/auth/presentation/screens/signup_screen.dart';
import '../../features/chat/presentation/providers/chat_providers.dart';
import '../../features/chat/presentation/screens/chat_screen.dart';
import '../../features/chat/presentation/screens/conversations_list_screen.dart';
import '../../features/home/presentation/screens/home_screen.dart';
import '../../features/profile/presentation/screens/edit_profile_screen.dart';
import '../../features/profile/presentation/screens/my_profile_screen.dart';
import '../../features/profile/presentation/screens/public_profile_screen.dart';
import '../../features/requests/presentation/screens/create_request_screen.dart';
import '../../features/requests/presentation/screens/my_requests_screen.dart';
import '../../features/requests/presentation/screens/trip_requests_screen.dart';
import '../../features/settings/presentation/screens/settings_screen.dart';
import '../../features/trips/presentation/providers/trip_providers.dart';
import '../../features/trips/presentation/screens/create_trip_screen.dart';
import '../../features/trips/presentation/screens/edit_trip_screen.dart';
import '../../features/trips/presentation/screens/my_trips_screen.dart';
import '../../features/trips/presentation/screens/search_trips_screen.dart';
import '../../features/trips/presentation/screens/trip_detail_screen.dart';
import '../../features/verification/presentation/screens/request_verification_screen.dart';

class GoRouterRefreshNotifier extends ChangeNotifier {
  GoRouterRefreshNotifier(Ref ref) {
    ref.listen<AuthState>(
      authNotifierProvider,
      (previous, next) {
        if (previous == null) {
          notifyListeners();
          return;
        }

        final authChanged = previous.isAuthenticated != next.isAuthenticated;
        final checkingChanged = previous.isCheckingSession != next.isCheckingSession;

        if (authChanged || checkingChanged) {
          notifyListeners();
        }
      },
    );
  }
}

final _goRouterRefreshProvider = Provider<GoRouterRefreshNotifier>((ref) {
  return GoRouterRefreshNotifier(ref);
});

const _protectedRoutes = [
  '/profile',
  '/edit-profile',
  '/my-trips',
  '/create-trip',
  '/my-requests',
  '/conversations',
  '/settings',
  '/request-verification',
];

bool _isProtected(String location) {
  if (_protectedRoutes.contains(location)) return true;
  if (location.startsWith('/create-request/')) return true;
  if (location.startsWith('/trip-requests/')) return true;
  if (location.startsWith('/chat/')) return true;
  if (location.startsWith('/start-conversation/')) return true;
  if (location.startsWith('/edit-trip/')) return true;
  return false;
}

final appRouterProvider = Provider<GoRouter>((ref) {
  final refreshNotifier = ref.watch(_goRouterRefreshProvider);

  return GoRouter(
    initialLocation: '/splash',
    refreshListenable: refreshNotifier,
    redirect: (context, state) {
      final authState = ref.read(authNotifierProvider);
      final location = state.matchedLocation;

      // 🔥 Laisse le splash s'afficher pendant la vérification
      if (authState.isCheckingSession) {
        return location == '/splash' ? null : '/splash';
      }

      // Après la vérification, plus de splash
      if (location == '/splash') {
        return authState.isAuthenticated ? '/home' : '/login';
      }

      // ✅ Routes d'authentification (login, signup, otp)
      final isAuthRoute = ['/login', '/signup', '/otp-verification'].contains(location);

      // Si authentifié et sur une route d'auth → home
      if (authState.isAuthenticated && isAuthRoute) {
        return '/home';
      }

      // Si non authentifié et route protégée → login
      if (!authState.isAuthenticated && _isProtected(location)) {
        return '/login?redirect=$location';
      }

      // Sinon, laisser passer
      return null;
    },
    routes: [
      GoRoute(
        path: '/splash', 
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: '/login',
        builder: (context, state) {
          final redirect = state.uri.queryParameters['redirect'];
          return LoginScreen(redirectTo: redirect);
        },
      ),
      GoRoute(path: '/signup', builder: (context, state) => const SignupScreen()),
      GoRoute(
        path: '/otp-verification',
        builder: (context, state) {
          final data = state.extra as Map<String, dynamic>? ?? {};
          return OtpVerificationScreen(
            email: data['email'] ?? '',
            userId: data['userId'] ?? '',
            isNewAccount: data['isNewAccount'] as bool? ?? false,
          );
        },
      ),
      GoRoute(path: '/home', builder: (context, state) => const HomeScreen()),
      GoRoute(path: '/profile', builder: (context, state) => const MyProfileScreen()),
      GoRoute(path: '/edit-profile', builder: (context, state) => const EditProfileScreen()),
      GoRoute(
        path: '/public-profile/:userId',
        builder: (context, state) {
          final userId = state.pathParameters['userId']!;
          return PublicProfileScreen(userId: userId);
        },
      ),
      GoRoute(path: '/my-trips', builder: (context, state) => const MyTripsScreen()),
      GoRoute(path: '/create-trip', builder: (context, state) => const CreateTripScreen()),
      GoRoute(
        path: '/edit-trip/:tripId',
        builder: (context, state) {
          final tripId = state.pathParameters['tripId']!;
          return Consumer(
            builder: (context, ref, _) {
              final tripAsync = ref.watch(tripDetailProvider(tripId));
              return tripAsync.when(
                loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
                error: (e, _) => Scaffold(body: Center(child: Text('Erreur : $e'))),
                data: (trip) => EditTripScreen(trip: trip),
              );
            },
          );
        },
      ),
      GoRoute(path: '/search', builder: (context, state) => const SearchTripsScreen()),
      GoRoute(
        path: '/trip/:id',
        builder: (context, state) {
          final tripId = state.pathParameters['id']!;
          return TripDetailScreen(tripId: tripId);
        },
      ),
      GoRoute(
        path: '/create-request/:tripId',
        builder: (context, state) {
          final tripId = state.pathParameters['tripId']!;
          return Consumer(
            builder: (context, ref, _) {
              final tripAsync = ref.watch(tripDetailProvider(tripId));
              return tripAsync.when(
                loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
                error: (e, _) => Scaffold(body: Center(child: Text('Erreur : $e'))),
                data: (trip) => CreateRequestScreen(trip: trip),
              );
            },
          );
        },
      ),
      GoRoute(path: '/my-requests', builder: (context, state) => const MyRequestsScreen()),
      GoRoute(
        path: '/trip-requests/:tripId',
        builder: (context, state) {
          final tripId = state.pathParameters['tripId']!;
          return TripRequestsScreen(tripId: tripId);
        },
      ),
      GoRoute(path: '/conversations', builder: (context, state) => const ConversationsListScreen()),
      GoRoute(
        path: '/chat/:conversationId',
        builder: (context, state) {
          final conversationId = state.pathParameters['conversationId']!;
          final otherUserName = state.extra as String?;
          return ChatScreen(conversationId: conversationId, otherUserName: otherUserName);
        },
      ),
      GoRoute(
        path: '/start-conversation/:otherUserId',
        builder: (context, state) {
          final otherUserId = state.pathParameters['otherUserId']!;
          final extra = state.extra as Map<String, dynamic>?;
          final tripId = extra?['tripId'] as String?;

          return Consumer(
            builder: (context, ref, _) {
              final user = ref.watch(authNotifierProvider).user;
              if (user == null) {
                return const Scaffold(body: Center(child: CircularProgressIndicator()));
              }
              final convAsync = ref.watch(
                conversationProvider((userId: user.id, otherUserId: otherUserId, tripId: tripId)),
              );
              return convAsync.when(
                loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
                error: (e, _) => Scaffold(body: Center(child: Text('Erreur : $e'))),
                data: (conversation) {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    context.pushReplacement('/chat/${conversation.id}');
                  });
                  return const Scaffold(body: Center(child: CircularProgressIndicator()));
                },
              );
            },
          );
        },
      ),
      GoRoute(path: '/settings', builder: (context, state) => const SettingsScreen()),
      GoRoute(path: '/request-verification', builder: (context, state) => const RequestVerificationScreen()),
    ],
  );
});

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(seconds: 1),
      vsync: this,
    );
    _animation = CurvedAnimation(parent: _controller, curve: Curves.easeInOut);
    _controller.repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ScaleTransition(
              scale: _animation,
              child: const Icon(
                Icons.flight_takeoff_rounded,
                size: 80,
                color: Colors.blue,
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'TardiAfrica',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            const CircularProgressIndicator(),
          ],
        ),
      ),
    );
  }
}