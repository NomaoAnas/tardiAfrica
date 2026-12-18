// Test de fumée : l'application se construit et affiche l'écran de démarrage.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tardiafrica/core/router/app_router.dart';
import 'package:tardiafrica/main.dart';

void main() {
  testWidgets('L\'application démarre sur le splash', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: TardiAfricaApp()));

    // Un seul frame : la vérification de session est encore en cours, donc le
    // routeur doit afficher le splash et pas encore l'écran de connexion.
    await tester.pump();

    expect(find.byType(SplashScreen), findsOneWidget);
    expect(find.text('TardiAfrica'), findsOneWidget);
  });
}
