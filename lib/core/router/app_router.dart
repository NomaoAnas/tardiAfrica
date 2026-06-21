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
import '../../features/requests/presentation/screens/create_request_screen.dart';
import '../../features/requests/presentation/screens/my_requests_screen.dart';
import '../../features/requests/presentation/screens/trip_requests_screen.dart';
import '../../features/trips/presentation/providers/trip_providers.dart';
import '../../features/trips/presentation/screens/create_trip_screen.dart';
import '../../features/trips/presentation/screens/my_trips_screen.dart';
import '../../features/trips/presentation/screens/search_trips_screen.dart';
import '../../features/trips/presentation/screens/trip_detail_screen.dart';
// ✅ AJOUT DE L'IMPORT
import '../../features/verification/presentation/screens/request_verification_screen.dart';

class GoRouterRefreshNotifier extends ChangeNotifier {
  GoRouterRefreshNotifier(Ref ref) {
    ref.listen<bool>(
      authNotifierProvider.select((state) => state.isAuthenticated),
      (previous, next) {
        if (previous != next) notifyListeners();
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
  // ✅ AJOUT DE LA ROUTE PROTÉGÉE
  '/request-verification',
];

bool _isProtected(String location) {
  if (_protectedRoutes.contains(location)) return true;
  if (location.startsWith('/create-request/')) return true;
  if (location.startsWith('/trip-requests/')) return true;
  if (location.startsWith('/chat/')) return true;
  if (location.startsWith('/start-conversation/')) return true;
  return false;
}

final appRouterProvider = Provider<GoRouter>((ref) {
  final refreshNotifier = ref.watch(_goRouterRefreshProvider);

  return GoRouter(
    initialLocation: '/home',
    refreshListenable: refreshNotifier,
    redirect: (context, state) {
      final authState = ref.read(authNotifierProvider);
      final isAuthenticated = authState.isAuthenticated;
      final location = state.matchedLocation;

      final isAuthScreen = ['/login', '/signup', '/otp-verification'].contains(location);

      if (isAuthenticated && isAuthScreen) return '/home';

      if (!isAuthenticated && _isProtected(location)) {
        return '/login?redirect=$location';
      }

      return null;
    },
    routes: [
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
          final data = state.extra as Map<String, String>? ?? {};
          return OtpVerificationScreen(
            email: data['email'] ?? '',
            userId: data['userId'] ?? '',
          );
        },
      ),
      GoRoute(path: '/home', builder: (context, state) => const HomeScreen()),
      GoRoute(path: '/profile', builder: (context, state) => const MyProfileScreen()),
      GoRoute(path: '/edit-profile', builder: (context, state) => const EditProfileScreen()),
      GoRoute(path: '/my-trips', builder: (context, state) => const MyTripsScreen()),
      GoRoute(path: '/create-trip', builder: (context, state) => const CreateTripScreen()),
      GoRoute(path: '/search', builder: (context, state) => const SearchTripsScreen()),
      // ✅ AJOUT DE LA ROUTE
      GoRoute(
        path: '/request-verification',
        builder: (context, state) => const RequestVerificationScreen(),
      ),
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
    ],
  );
});