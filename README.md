# TardiAfrica

Application de transport collaboratif de colis : les voyageurs proposent les
kilos libres de leur bagage, les expéditeurs y confient leurs colis.

Le dépôt contient deux projets :

| Dossier | Rôle |
| --- | --- |
| `lib/` | Application Flutter (Android, iOS, web, desktop) |
| `server/` | API Node.js — voir [`server/README.md`](server/README.md) |

## Architecture

**Flutter** — architecture en couches par fonctionnalité :

```
lib/
├── core/
│   ├── network/      client HTTP, socket temps réel, stockage du token
│   ├── theme/        palette, jetons de couleur, thèmes clair et sombre
│   ├── widgets/      système de design (boutons, champs, cartes, états)
│   ├── router/       go_router + barre de navigation principale
│   ├── errors/       exceptions de la couche data, Failure du domaine
│   └── constants/    énumérations, devises
└── features/         auth · trips · requests · chat · profile · verification
    └── <feature>/
        ├── data/         datasources → modèles → repositories
        ├── domain/       entités, contrats, cas d'usage
        └── presentation/ providers Riverpod, écrans, widgets
```

**Backend** — Express + MongoDB + JWT + Socket.IO. Les fichiers (avatars,
pièces d'identité) restent hébergés sur **Appwrite Storage** : le client les
envoie en multipart à l'API, qui les dépose dans les buckets avec sa clé
serveur.

## Démarrer

### 1. L'API

```bash
cd server
cp .env.example .env      # renseigner MONGODB_URI, JWT_SECRET, clés Appwrite
npm install
npm run dev
```

### 2. L'application

```bash
flutter pub get
flutter run
```

En développement, l'application vise `http://localhost:4000`
(`http://10.0.2.2:4000` depuis l'émulateur Android). Pour pointer ailleurs :

```bash
flutter run --dart-define=API_BASE_URL=https://api.tardiafrica.com
```

## Vérifications

```bash
flutter analyze          # analyse statique
flutter test             # tests Flutter
cd server && npm run test:smoke   # 77 tests d'API de bout en bout
```

Le test d'API démarre une base MongoDB éphémère : aucune installation de
MongoDB n'est nécessaire.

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
