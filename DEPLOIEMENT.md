# Guide de déploiement

Ce guide s'adresse à qui veut installer TardiAfrica, le lancer sur sa machine ou le mettre en production. Pour une présentation du projet, voir le [README](README.md).

## Sommaire

1. [Architecture](#architecture)
2. [Organisation du dépôt](#organisation-du-dépôt)
3. [Prérequis](#prérequis)
4. [Lancer en local](#lancer-en-local)
5. [Variables d'environnement](#variables-denvironnement)
6. [Mise en production](#mise-en-production)
7. [Vérifications](#vérifications)

## Architecture

Le projet tient en trois parties qui partagent la même API.

| Partie | Dossier | Technologies |
| --- | --- | --- |
| API | `server/` | Node.js 20, Express 4, MongoDB (Mongoose), JWT + code OTP par email, Socket.IO |
| Application mobile | `lib/` | Flutter, Riverpod, go_router |
| Site et application web | `website/` | Astro (site statique `/`), React (application `/app`) |

Les fichiers (avatars, photos de colis, pièces d'identité) sont hébergés sur **Appwrite Storage**. Les clients les envoient à l'API, qui les dépose dans les buckets avec sa clé serveur : aucun client n'a d'accès direct au stockage.

Sans `PUBLIC_API_URL`, l'application web n'appelle aucun serveur : elle utilise un serveur de démonstration qui reproduit les routes de l'API dans le navigateur, avec des données gardées dans le `localStorage`. C'est le mode du site en ligne.

### Application mobile

Architecture en couches, découpée par fonctionnalité :

```
lib/
├── core/
│   ├── network/      client HTTP, socket temps réel, stockage du jeton
│   ├── theme/        palette, jetons de couleur, thèmes clair et sombre
│   ├── widgets/      système de design (boutons, champs, cartes, états)
│   ├── router/       go_router et barre de navigation principale
│   ├── errors/       exceptions de la couche data, Failure du domaine
│   └── constants/    énumérations, devises
└── features/         auth · trips · requests · chat · profile · dashboard
    │                 notifications · reviews · safety · moderation · verification
    └── <feature>/
        ├── data/         sources de données, modèles, repositories
        ├── domain/       entités, contrats, cas d'usage
        └── presentation/ providers Riverpod, écrans, widgets
```

## Organisation du dépôt

| Dossier | Rôle |
| --- | --- |
| `lib/` | Application Flutter |
| `test/` | Tests Flutter |
| `server/` | API Node.js, documentée dans [`server/README.md`](server/README.md) |
| `website/` | Site public et application web |
| `website/scripts/vercel-build.sh` | Build utilisé par Vercel |
| `vercel.json` | Configuration Vercel (build, réécritures de `/app`, cache) |
| `docs/captures/` | Captures d'écran du README |

## Prérequis

- **Node.js 20** ou plus récent, pour l'API et le site
- **Flutter** (SDK stable récent), pour l'application mobile
- Un cluster **MongoDB Atlas** (l'offre gratuite M0 suffit)
- Un projet **Appwrite** avec trois buckets et une clé API serveur
- Facultatif : un compte SMTP pour envoyer les codes de vérification par email

La création du cluster Atlas et la configuration du serveur sont détaillées pas à pas dans [`server/README.md`](server/README.md).

## Lancer en local

### 1. L'API

```bash
cd server
cp .env.example .env      # puis renseigner MONGODB_URI, JWT_SECRET et les clés Appwrite
npm install
npm run db:check          # vérifie la connexion à MongoDB
npm run db:indexes        # crée les index à partir des schémas
npm run dev               # http://localhost:4000
```

Sans SMTP, le code de vérification s'affiche dans les journaux du serveur (`OTP_DEBUG_LOG=true`).

### 2. L'application mobile

```bash
flutter pub get
flutter run
```

En développement, l'application vise `http://localhost:4000`, ou `http://10.0.2.2:4000` depuis l'émulateur Android. Pour viser une autre adresse :

```bash
flutter run --dart-define=API_BASE_URL=https://api.example.com
```

### 3. Le site et l'application web

```bash
cd website
npm install
npm run dev               # http://localhost:4321 et http://localhost:4321/app
```

Pour brancher l'application web sur l'API locale, créer `website/.env` :

```env
PUBLIC_API_URL=http://localhost:4000
```

Le compte de démonstration est `aminata@demo.tardiafrica.app` / `tardi2026`, avec le code de vérification `123456`. Il n'existe que dans le mode démonstration.

## Variables d'environnement

### API (`server/.env`)

Le modèle complet et commenté est dans [`server/.env.example`](server/.env.example). Ce fichier ne contient que des valeurs vides : les vraies valeurs vont dans `server/.env`, qui est ignoré par Git.

| Variable | Rôle |
| --- | --- |
| `PORT` | Port d'écoute (4000 par défaut) |
| `NODE_ENV` | `development` ou `production` |
| `CORS_ORIGINS` | Origines autorisées, séparées par des virgules |
| `MONGODB_URI`, `MONGODB_DB_NAME` | Connexion à MongoDB Atlas |
| `JWT_SECRET`, `JWT_EXPIRES_IN` | Signature et durée des sessions |
| `OTP_LENGTH`, `OTP_TTL_MINUTES`, `OTP_DEBUG_LOG` | Codes de vérification |
| `SMTP_HOST`, `SMTP_PORT`, `SMTP_SECURE`, `SMTP_USER`, `SMTP_PASSWORD`, `MAIL_FROM` | Envoi des emails |
| `APPWRITE_ENDPOINT`, `APPWRITE_PROJECT_ID`, `APPWRITE_API_KEY` | Accès à Appwrite Storage |
| `APPWRITE_BUCKET_AVATARS`, `APPWRITE_BUCKET_PACKAGES`, `APPWRITE_BUCKET_VERIFICATION` | Identifiants des buckets |
| `TRUST_PROXY`, `REDIS_URL` | Montée en charge derrière un proxy, sur plusieurs instances |

Pour générer `JWT_SECRET` :

```bash
node -e "console.log(require('crypto').randomBytes(48).toString('hex'))"
```

### Application web

| Variable | Rôle |
| --- | --- |
| `PUBLIC_API_URL` | Adresse de l'API. Vide : mode démonstration dans le navigateur. |

### Application mobile

| Option de build | Rôle |
| --- | --- |
| `--dart-define=API_BASE_URL=…` | Adresse de l'API. Absente : `localhost:4000` en développement. |

## Mise en production

### API

L'API est une application Node.js classique : elle tourne sur tout hébergeur qui accepte Node.js 20 et les connexions WebSocket (serveur dédié, VPS, plateforme d'applications).

```bash
cd server
npm ci --omit=dev
NODE_ENV=production npm start
```

Avant la mise en ligne :

- renseigner toutes les variables de `server/.env.example` dans l'hébergeur, avec un `JWT_SECRET` long et aléatoire ;
- mettre `OTP_DEBUG_LOG=false` et configurer le SMTP ;
- remplacer `CORS_ORIGINS=*` par l'adresse du site, par exemple `https://tardiafrica.vercel.app` ;
- dans MongoDB Atlas, n'autoriser que l'adresse IP du serveur ;
- avec plusieurs instances derrière un répartiteur de charge, définir `REDIS_URL` pour synchroniser Socket.IO.

Les détails sont dans les sections « Montée en charge » et « Notes de sécurité » de [`server/README.md`](server/README.md).

### Site et application web (Vercel)

Le dépôt contient déjà la configuration Vercel. Il suffit d'importer le dépôt dans Vercel, sans changer le dossier racine : `vercel.json` s'occupe du reste.

- **Build** : `website/scripts/vercel-build.sh` télécharge les photos libres de Pexels, installe les dépendances et compile le site dans `website/dist`.
- **Réécritures** : toutes les adresses `/app/...` renvoient vers l'application React, pour que les liens directs fonctionnent.
- **Cache** : les fichiers de `/_astro/` sont mis en cache un an, les photos trente jours.
- **Branche** : chaque push sur `main` publie la production, les autres branches donnent des aperçus.

Pour brancher le site sur une vraie API, ajouter `PUBLIC_API_URL` dans les variables d'environnement du projet Vercel, puis ajouter l'adresse du site à `CORS_ORIGINS` côté API.

### Application mobile

```bash
# Android (fichier à publier sur le Play Store)
flutter build appbundle --release --dart-define=API_BASE_URL=https://api.example.com

# Android (APK à installer directement)
flutter build apk --release --dart-define=API_BASE_URL=https://api.example.com

# iOS (depuis un Mac avec Xcode)
flutter build ipa --release --dart-define=API_BASE_URL=https://api.example.com
```

Avant une publication sur les stores, remplacer l'identifiant d'application par défaut (`com.example.tardiafrica` dans `android/app/build.gradle.kts`) et configurer la signature Android et iOS.

## Vérifications

```bash
flutter analyze                    # analyse statique
flutter test                       # tests Flutter
cd server && npm run test:smoke    # tests d'API de bout en bout
cd website && npm run build        # build du site et de l'application web
```

Le test d'API démarre une base MongoDB éphémère : aucune installation locale de MongoDB n'est nécessaire.
