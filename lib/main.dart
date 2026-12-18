// lib/main.dart
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'core/demo/demo_bridge.dart';
import 'core/demo/demo_mode.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'features/settings/presentation/providers/theme_provider.dart';

const _locale = Locale('fr', 'FR');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Les dates sont formatées en français partout dans l'app : sans ce
  // chargement, `DateFormat('d MMM yyyy', 'fr_FR')` lève une exception.
  await initializeDateFormatting(_locale.toString());

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      systemNavigationBarColor: Colors.transparent,
    ),
  );

  if (kDemoMode) {
    // Diagnostic temporaire de la démo web.
    final previous = FlutterError.onError;
    FlutterError.onError = (details) {
      DemoBridge.log('erreur Flutter : ${details.exceptionAsString()}'.split('\n').first);
      previous?.call(details);
    };
    PlatformDispatcher.instance.onError = (error, stack) {
      DemoBridge.log('erreur : $error'.split('\n').first);
      DemoBridge.log(stack.toString().split('\n').take(4).join(' | '));
      return false;
    };
  }

  runApp(const ProviderScope(child: TardiAfricaApp()));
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
      locale: _locale,
      supportedLocales: const [_locale, Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      builder: (context, child) {
        // Un réglage système de police extrême casse les mises en page denses
        // (cartes de voyage, en-têtes) : on borne l'agrandissement sans le
        // désactiver, pour rester lisible et accessible.
        final scaler = MediaQuery.textScalerOf(context).clamp(
          minScaleFactor: 0.9,
          maxScaleFactor: 1.35,
        );
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: scaler),
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
  }
}
