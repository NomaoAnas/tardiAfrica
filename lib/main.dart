// lib/main.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/demo/demo_mode.dart';
import 'core/demo/demo_repositories.dart';
import 'core/theme/app_theme.dart';
import 'core/router/app_router.dart';
import 'features/auth/presentation/providers/auth_providers.dart';
import 'features/chat/presentation/providers/chat_providers.dart';
import 'features/profile/presentation/providers/profile_providers.dart';
import 'features/requests/presentation/providers/request_providers.dart';
import 'features/settings/presentation/providers/theme_provider.dart';
import 'features/trips/presentation/providers/trip_providers.dart';
import 'features/verification/presentation/providers/verification_providers.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    ProviderScope(
      // En mode démo, les dépôts Appwrite sont remplacés par des données en mémoire.
      overrides: kDemoMode
          ? [
              authRepositoryProvider.overrideWithValue(DemoAuthRepository()),
              tripRepositoryProvider.overrideWithValue(DemoTripRepository()),
              requestRepositoryProvider.overrideWithValue(DemoRequestRepository()),
              chatRepositoryProvider.overrideWithValue(DemoChatRepository()),
              profileRepositoryProvider.overrideWithValue(DemoProfileRepository()),
              verificationRepositoryProvider.overrideWithValue(DemoVerificationRepository()),
            ]
          : const [],
      child: const TardiAfricaApp(),
    ),
  );
}

class TardiAfricaApp extends ConsumerWidget {
  const TardiAfricaApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);
    final themeMode = ref.watch(themeModeProvider);

    return MaterialApp.router(
      title: 'TardiAfrica',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: themeMode,
      routerConfig: router,
      builder: kDemoMode ? (context, child) => _DemoBanner(child: child) : null,
    );
  }
}

/// Bandeau discret rappelant qu'on est sur des données fictives.
class _DemoBanner extends StatelessWidget {
  const _DemoBanner({required this.child});
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return Banner(
      message: 'DÉMO',
      location: BannerLocation.topEnd,
      color: const Color(0xFF1B4965),
      child: child ?? const SizedBox.shrink(),
    );
  }
}
