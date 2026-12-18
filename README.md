# tardiafrica

A new Flutter project.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.

## Mode démo (données de test)

L'application peut tourner sans Appwrite, avec des voyageurs, trajets, demandes et
conversations fictifs gardés en mémoire (`lib/core/demo/`). Rien n'est enregistré.

```bash
flutter run --dart-define=DEMO_MODE=true
flutter build web --release --dart-define=DEMO_MODE=true --base-href /app/
```

Compte de démonstration : `aminata@demo.tardiafrica.app` / `tardi2026`.
À l'inscription, le code de vérification est `123456`.

Sans `--dart-define=DEMO_MODE=true`, l'application utilise Appwrite comme avant.

## Site web

Le site vitrine est dans `website/` (Astro).

```bash
cd website
npm install
npm run dev
```

Sur Vercel, `vercel.json` lance `website/scripts/vercel-build.sh` : il construit le site,
puis la démo Flutter web, servie sous `/app/`.
