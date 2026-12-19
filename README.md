<div align="center">

<img src="website/public/logo.png" alt="TardiAfrica" width="72" />

# TardiAfrica

**Vos colis voyagent avec ceux qui partent.**

Une plateforme de transport collaboratif de colis entre l'Europe, l'Afrique et
l'Amérique du Nord : les voyageurs rentabilisent les kilos libres de leur
valise, les expéditeurs confient un colis à quelqu'un de vérifié, à prix fixé
d'avance.

[**Voir le site**](https://tardiafrica.vercel.app) ·
[**Essayer l'application web**](https://tardiafrica.vercel.app/app/) ·
[API](server/README.md)

</div>

![Page d'accueil du site TardiAfrica](docs/captures/site-hero.jpg)

## En bref

| | |
| --- | --- |
| **Application mobile** | Flutter (Android, iOS), architecture en couches par fonctionnalité, Riverpod |
| **API** | Node.js 20, Express, MongoDB, JWT + code OTP par email, Socket.IO |
| **Site et application web** | Astro + React, déployés sur Vercel |
| **Fichiers** | Appwrite Storage, alimenté uniquement par l'API |

L'application web s'ouvre sans compte : elle tourne sur des données de
démonstration gardées dans le navigateur. Le compte d'exemple est
`aminata@demo.tardiafrica.app` / `tardi2026` (code de vérification `123456`).

## Captures

### Application mobile

<p align="center">
  <img src="docs/captures/mobile-accueil.png" alt="Accueil de l'application mobile" width="260" />
  &nbsp;
  <img src="docs/captures/mobile-voyage.png" alt="Fiche d'un voyage Paris → Dakar" width="260" />
  &nbsp;
  <img src="docs/captures/mobile-suivi.png" alt="Suivi d'un colis avec son code de remise" width="260" />
</p>

### Application web

![Accueil de l'application web](docs/captures/web-accueil.png)

![Recherche des prochains départs](docs/captures/web-explorer.png)

![Suivi d'un colis](docs/captures/web-suivi.png)

## Fonctionnalités

- **Comptes** : inscription, vérification par code à 6 chiffres, connexion,
  session JWT conservée dans le keystore de l'appareil
- **Voyages** : publication, recherche par itinéraire et date, modification,
  changement de statut
- **Colis** : demande d'envoi, acceptation ou refus par le voyageur,
  réservation automatique du poids sur le voyage
- **Suivi de colis** : référence `TA-…`, étapes (demandé, accepté, en route,
  livré), historique horodaté, prix figé, destinataire, et **code de remise à
  6 chiffres** sans lequel la livraison ne peut pas être confirmée
- **Colis reçus** : toutes les demandes sur mes voyages, filtrables par étape
- **Tableau de bord** : colis à traiter, compteurs, kilos transportés, montants
- **Notifications** en temps réel à chaque étape, avec badge
- **Avis** après livraison et note moyenne recalculée
- **Messagerie** : conversations en temps réel, accusés de lecture,
  indicateur de saisie, historique paginé, badge de non-lus
- **Sécurité** : signalements, blocage de membres, changement de mot de
  passe, déconnexion de tous les appareils, email jamais exposé
- **Modération** (rôle admin) : vérifications d'identité et signalements
- **Profils** : identifiant public, photo, localisation, vérification d'identité
- **Thème** : clair, sombre ou automatique
- **Devises** : prix au kilo dans la devise du voyageur (euro, franc CFA,
  dirham, naira, dollar canadien et une vingtaine d'autres)

## Organisation du dépôt

| Dossier | Rôle |
| --- | --- |
| `lib/` | Application Flutter |
| `server/` | API Node.js, voir [`server/README.md`](server/README.md) |
| `website/` | Site public et application web (Astro + React) |
| `test/` | Tests Flutter |
| `docs/captures/` | Captures d'écran de ce README |

## Architecture

**Flutter** : architecture en couches par fonctionnalité.

```
lib/
├── core/
│   ├── network/      client HTTP, socket temps réel, stockage du token
│   ├── theme/        palette, jetons de couleur, thèmes clair et sombre
│   ├── widgets/      système de design (boutons, champs, cartes, états)
│   ├── router/       go_router + barre de navigation principale
│   ├── errors/       exceptions de la couche data, Failure du domaine
│   └── constants/    énumérations, devises
└── features/         auth · trips · requests · chat · profile · dashboard
    │                 notifications · reviews · safety · moderation · verification
    └── <feature>/
        ├── data/         datasources → modèles → repositories
        ├── domain/       entités, contrats, cas d'usage
        └── presentation/ providers Riverpod, écrans, widgets
```

**API** : Express + MongoDB + JWT + Socket.IO. Les fichiers (avatars,
pièces d'identité) restent hébergés sur **Appwrite Storage** : le client les
envoie en multipart à l'API, qui les dépose dans les buckets avec sa clé
serveur.

**Web** : un site statique Astro (`/`) et une application React (`/app`) qui
parle à la même API. Sans `PUBLIC_API_URL`, elle utilise un serveur de
démonstration qui reproduit les routes de l'API dans le navigateur.

## Démarrer

### 1. L'API

```bash
cd server
cp .env.example .env      # renseigner MONGODB_URI, JWT_SECRET, clés Appwrite
npm install
npm run dev
```

### 2. L'application mobile

```bash
flutter pub get
flutter run
```

En développement, l'application vise `http://localhost:4000`
(`http://10.0.2.2:4000` depuis l'émulateur Android). Pour pointer ailleurs :

```bash
flutter run --dart-define=API_BASE_URL=https://api.tardiafrica.com
```

### 3. Le site et l'application web

```bash
cd website
npm install
npm run dev               # http://localhost:4321 et http://localhost:4321/app
```

Pour brancher l'application web sur l'API, définir `PUBLIC_API_URL`
(par exemple dans les variables d'environnement Vercel) et ajouter l'adresse
du site dans `CORS_ORIGINS` côté serveur.

## Vérifications

```bash
flutter analyze                    # analyse statique
flutter test                       # tests Flutter
cd server && npm run test:smoke    # tests d'API de bout en bout
cd website && npm run build        # build du site et de l'application web
```

Le test d'API démarre une base MongoDB éphémère : aucune installation de
MongoDB n'est nécessaire.

## Crédits

Photos du site : [Pexels](https://www.pexels.com), licence libre.

Réalisé par [NomaoAnas](https://github.com/NomaoAnas).
