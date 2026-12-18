# API TardiAfrica

API REST + temps réel du transport collaboratif de colis. Elle remplace
Appwrite pour l'authentification, la base de données et le temps réel.
**Les fichiers restent hébergés sur Appwrite Storage** : le serveur les y
dépose lui-même avec sa clé API, le client mobile n'a plus aucun accès direct
au stockage.

- **Runtime** : Node.js 20+ (ESM)
- **Framework** : Express 4
- **Base** : MongoDB + Mongoose
- **Auth** : JWT (Bearer) + code OTP par email
- **Temps réel** : Socket.IO
- **Fichiers** : Appwrite Storage via `node-appwrite`

## Mise en place

### 1. Créer la base sur MongoDB Atlas

Atlas héberge la base en ligne ; l'offre **M0 est gratuite et sans carte
bancaire**, largement suffisante pour développer.

1. **Compte** — [mongodb.com/cloud/atlas/register](https://www.mongodb.com/cloud/atlas/register).
   Créez un compte, puis un projet (nom libre, par ex. `TardiAfrica`).
2. **Cluster** — *Create a cluster* → offre **M0 (Free)**. Choisissez la région
   la plus proche de vos utilisateurs (`eu-west-1` Irlande ou `eu-central-1`
   Francfort depuis l'Afrique de l'Ouest). Nom par défaut `Cluster0`. La
   création prend 1 à 3 minutes.
3. **Utilisateur de base** — *Database Access* → *Add New Database User*.
   - Méthode : *Password*
   - Nom : `tardiafrica`
   - Mot de passe : utilisez *Autogenerate Secure Password* et **copiez-le**.
     Évitez `@ : / ? #` : ces caractères doivent sinon être encodés dans l'URI.
   - Rôle : *Read and write to any database*
4. **Accès réseau** — *Network Access* → *Add IP Address*.
   - En développement : *Allow access from anywhere* (`0.0.0.0/0`).
   - En production : uniquement l'IP de votre serveur.
   Sans cette étape, la connexion expire sans message explicite.
5. **URI de connexion** — *Clusters* → *Connect* → *Drivers* → *Node.js*.
   Copiez la chaîne, qui ressemble à :

   ```
   mongodb+srv://tardiafrica:<db_password>@cluster0.xxxxx.mongodb.net/?retryWrites=true&w=majority
   ```

   Remplacez `<db_password>` par le mot de passe de l'étape 3.

Vous n'avez **ni collection ni index à créer à la main** : ils sont générés à
partir des schémas (étape 3 ci-dessous).

### 2. Configurer le serveur

```bash
cd server
cp .env.example .env      # puis renseigner les valeurs
npm install
```

Dans `server/.env`, collez l'URI et générez un secret :

```bash
node -e "console.log(require('crypto').randomBytes(48).toString('hex'))"
```

| Variable | Rôle |
| --- | --- |
| `MONGODB_URI` | URI Atlas complète, mot de passe inclus |
| `MONGODB_DB_NAME` | Base à utiliser dans le cluster (`tardiafrica`). Ignoré si l'URI nomme déjà une base |
| `JWT_SECRET` | Signature des tokens — **à changer en production** |
| `APPWRITE_PROJECT_ID`, `APPWRITE_API_KEY` | Dépôt des fichiers dans les buckets (scopes `files.read` / `files.write`) |
| `SMTP_*` | Envoi des codes OTP. Laisser `SMTP_HOST` vide en développement : le code s'affiche dans les logs |
| `MONGODB_MAX_POOL_SIZE` | Connexions MongoDB par instance (20 par défaut) |
| `TRUST_PROXY` | Nombre de proxys devant l'API (1 par défaut) : sert à identifier l'IP réelle |
| `REDIS_URL` | Facultatif — active la synchronisation Socket.IO entre plusieurs instances |

`.env` est ignoré par git : le mot de passe Atlas ne part jamais sur le dépôt.

### 3. Vérifier la connexion et préparer la base

```bash
npm run db:check
```

Le script se connecte, crée les collections et leurs index (dont l'unicité de
l'email et de l'identifiant public), puis affiche le contenu de la base. En cas
d'échec, il indique laquelle des trois causes habituelles est en jeu :
mot de passe incorrect, IP non autorisée, ou URI mal recopiée.

### 4. Lancer

```bash
npm run dev               # rechargement automatique
```

Le serveur écoute sur `http://localhost:4000`. `GET /health` confirme qu'il
tourne.

### 5. Brancher l'application Flutter

L'émulateur Android ne voit pas `localhost` (c'est le sien) : l'application
utilise automatiquement `10.0.2.2`. Sur un **téléphone physique**, indiquez
l'IP de votre machine sur le réseau Wi-Fi :

```bash
flutter run --dart-define=API_BASE_URL=http://192.168.1.20:4000
```

(`ipconfig` sur Windows donne cette adresse.) En production, pointez vers
l'URL publique de l'API déployée.

## Tests

```bash
npm run test:smoke
```

77 vérifications de bout en bout (inscription, OTP, autorisations,
réservation de poids, suivi et code de remise, avis, notifications,
acceptations simultanées, blocage, modération, révocation de sessions,
messagerie) sur une base MongoDB éphémère téléchargée
automatiquement — aucune installation de MongoDB requise. Les uploads ne sont
pas couverts : ils exigent une vraie clé Appwrite.

## Endpoints

Toutes les routes hors `/auth` exigent l'en-tête `Authorization: Bearer <token>`.

### Authentification — `/api/auth`

| Méthode | Route | Effet |
| --- | --- | --- |
| POST | `/signup` | Crée le compte (non vérifié) et envoie un code → `{ userId }` |
| POST | `/verify-otp` | Valide le code → `{ token, user }` |
| POST | `/resend-otp` | Renvoie un code → `{ userId }` |
| POST | `/signin` | `{ token, user }`, ou `{ requiresVerification: true, userId }` si le compte n'est pas vérifié |
| POST | `/signout` | Sans effet serveur (JWT sans état) — le client jette son token |
| GET | `/me` | Compte + profil de l'utilisateur du token |
| POST | `/change-password` | Nouveau mot de passe → `{ token }` ; les autres sessions sont révoquées |
| POST | `/signout-all` | Révoque toutes les sessions, y compris la courante |

### Profils — `/api/profiles`

| Méthode | Route | Effet |
| --- | --- | --- |
| GET | `/me` | Mon profil |
| PATCH | `/me` | Modifie nom, identifiant public, téléphone, pays, ville |
| POST | `/me/avatar` | Upload multipart (`file`) → bucket avatars, renvoie l'URL |
| GET | `/check-public-id?publicId=` | `{ available: bool }` |
| GET | `/public-id/:publicId` | Recherche par identifiant public |
| GET | `/:userId` | Profil d'un membre — sans email ; téléphone seulement si un colis est en cours entre vous |
| GET | `/:userId/relationship` | `{ blockedByMe, blockedMe }` |
| POST / DELETE | `/:userId/block` | Bloquer / débloquer un membre |
| GET | `/me/blocked` | Membres que j'ai bloqués |

### Voyages — `/api/trips`

| Méthode | Route | Effet |
| --- | --- | --- |
| GET | `/` | Prochains départs actifs, paginés (`?limit=&cursor=`) |
| GET | `/mine` | Mes voyages |
| GET | `/search` | Filtres `departureCountry`, `departureCity`, `arrivalCountry`, `arrivalCity`, `date` (AAAA-MM-JJ), `minWeight` ; insensible à la casse et aux accents |
| GET | `/user/:userId` | Voyages publics d'un membre |
| POST | `/` | Publication — le propriétaire vient du token |
| GET | `/:id` | Détail |
| PATCH | `/:id` | Modification — propriétaire uniquement |
| PATCH | `/:id/status` | Changement de statut — propriétaire uniquement |
| DELETE | `/:id` | Suppression — propriétaire uniquement, refusée si un colis est accepté ou livré |

Annuler un voyage refuse ses demandes ouvertes et prévient les expéditeurs.
Une tâche horaire passe en `expired` les voyages partis depuis plus d'un jour.

### Demandes de colis — `/api/requests`

| Méthode | Route | Effet |
| --- | --- | --- |
| GET | `/mine` | Mes demandes envoyées, paginées (`?status=&limit=&cursor=`) |
| GET | `/received` | Demandes reçues sur tous mes voyages, paginées |
| GET | `/trip/:tripId` | Demandes reçues — propriétaire du voyage uniquement |
| GET | `/:id` | Suivi détaillé (historique, montant, code de remise pour l'expéditeur) → `{ request, canReview }` |
| POST | `/` | Nouvelle demande (destinataire facultatif) |
| PATCH | `/:id/status` | `accepted`, `rejected`, `in_transit` (voyageur) ou `cancelled` (expéditeur) |
| POST | `/:id/deliver` | `{ code }` — le voyageur confirme la remise |
| POST | `/:id/delivery-code` | L'expéditeur génère un nouveau code |

Cycle de vie : `pending → accepted → in_transit → completed`, avec
`rejected` et `cancelled` comme sorties.

- Chaque demande reçoit une **référence** (`TA-XXXXXXXX`) et un
  **historique horodaté** de chaque étape, avec son auteur.
- Le **prix est figé** à la création : modifier le tarif du voyage ne change
  pas un colis déjà demandé.
- À l'acceptation, un **code de remise à 6 chiffres** est généré. Seul
  l'expéditeur le voit ; il le transmet au destinataire. La livraison ne peut
  être déclarée qu'avec ce code (5 essais, puis nouveau code obligatoire).
- La réservation du poids et chaque changement de statut sont des écritures
  **atomiques** : deux acceptations simultanées ne peuvent pas surréserver un
  voyage, et une annulation concurrente ne peut pas être écrasée.

### Messagerie — `/api/chat`

| Méthode | Route | Effet |
| --- | --- | --- |
| GET | `/conversations` | Mes conversations, avec participants et non-lus (`?limit=&cursor=`) |
| GET | `/unread-count` | Total des messages non lus |
| POST | `/conversations` | Ouvre ou retrouve la conversation avec un membre |
| GET | `/conversations/:id/messages` | Historique (`?limit=`, `?before=`) → `{ messages, hasMore }` |
| POST | `/conversations/:id/messages` | Envoi — diffusé aussi par la socket |
| PATCH | `/conversations/:id/read` | Marque les messages reçus comme lus |

### Vérification d'identité — `/api/verification`

| Méthode | Route | Effet |
| --- | --- | --- |
| GET | `/me` | Ma dernière demande |
| GET | `/status/:userId` | Statut public d'un membre |
| POST | `/` | Dépôt multipart (`documents[]` + `documentType`) — bucket privé |
| PATCH | `/:id/review` | Modération — rôle `admin` |
| GET | `/pending` | File d'attente — rôle `admin` |
| GET | `/:id/documents/:index` | Pièce d'identité relayée depuis le bucket privé — rôle `admin` |

### Notifications — `/api/notifications`

| Méthode | Route | Effet |
| --- | --- | --- |
| GET | `/` | Mes notifications, paginées (`?unreadOnly=true`) |
| GET | `/unread-count` | `{ count }` |
| PATCH | `/:id/read` | Marque une notification comme lue |
| POST | `/read-all` | Tout marquer comme lu |

Créées à chaque étape d'un colis, à la réception d'un avis, à la décision de
vérification et au changement de mot de passe. Purgées après 90 jours.

### Avis — `/api/reviews`

| Méthode | Route | Effet |
| --- | --- | --- |
| POST | `/` | `{ requestId, rating, comment }` — colis livré, une fois par partie |
| GET | `/user/:userId` | Avis reçus par un membre, paginés |

### Signalements — `/api/reports`

| Méthode | Route | Effet |
| --- | --- | --- |
| POST | `/` | Signaler un membre, un voyage, un colis ou un message |
| GET | `/` | File de modération (`?status=`) — rôle `admin` |
| PATCH | `/:id` | Clôturer — rôle `admin` |

### Tableau de bord — `/api/dashboard`

`GET /` renvoie en une requête les compteurs par statut (expéditeur et
voyageur), les montants des colis livrés, les kilos transportés, les non-lus,
les prochains départs et les colis qui attendent une action.

## Temps réel

```js
const socket = io(baseUrl, { auth: { token } });
socket.emit('conversation:join', conversationId);
socket.on('message:new', (message) => { /* … */ });
```

| Événement | Sens | Contenu |
| --- | --- | --- |
| `conversation:join` / `conversation:leave` | client → serveur | identifiant de conversation |
| `typing` | les deux | `{ conversationId, userId, isTyping }` |
| `message:new` | serveur → client | message |
| `message:read` | serveur → client | `{ conversationId, readerId }` (accusé de lecture) |
| `conversation:updated` | serveur → client | dernier message et non-lus, pour la liste |
| `notification:new` / `notification:read` | serveur → client | notification ou lecture |

Chaque socket rejoint automatiquement la room de son membre (notifications,
compteurs, sur tous ses appareils). Un client ne reçoit que les messages des
conversations qu'il a rejointes, et il ne peut rejoindre que celles dont il
est participant.

## Montée en charge

- **Index** alignés sur les requêtes réelles (recherche, listes paginées,
  non-lus). Le développement les crée au démarrage ; en production
  (`autoIndex` désactivé), lancez `npm run db:indexes` à chaque déploiement
  qui modifie un modèle : le script crée les manquants et supprime les
  obsolètes.
- **Recherche indexée** : les lieux sont stockés sous une forme normalisée
  (minuscules, sans accents) et recherchés par égalité, au lieu d'une regex
  insensible à la casse qui parcourait toute la collection.
- **Pagination par curseur** sur toutes les listes : coût constant quelle que
  soit la profondeur, pas de doublon quand des éléments arrivent.
- **Pas de N+1** : les listes embarquent les résumés des membres et des
  voyages, chargés en deux requêtes groupées.
- **Compteurs dénormalisés** de messages non lus sur chaque conversation.
- **Lectures `lean()`**, **compression gzip**, corps JSON limités à 100 Ko.
- **Limites de débit par membre** (et non par IP, pour ne pas pénaliser les
  utilisateurs d'un même opérateur mobile) sur les écritures, les messages
  et la saisie du code de remise.
- **Plusieurs instances** : l'API est sans état. Placez-la derrière un
  répartiteur de charge, sondez `GET /ready` (503 si MongoDB est perdu) et
  définissez `REDIS_URL` après
  `npm install @socket.io/redis-adapter redis` pour que le temps réel
  fonctionne d'une instance à l'autre. Les limites de débit restent en
  mémoire par instance : pour une limite globale, branchez un store Redis
  sur `express-rate-limit`.
- **Arrêt propre** (SIGTERM) : fin des connexions temps réel, des requêtes en
  cours, puis de MongoDB — compatible avec les déploiements sans coupure.
- Les migrations de données (références de colis, clés de recherche) sont
  idempotentes et s'exécutent au démarrage.

## Notes de sécurité

- Mots de passe hachés avec bcrypt (coût 12) ; le hash n'est jamais sélectionné
  par défaut dans les requêtes.
- Codes OTP hachés, à usage unique, expirant après 10 minutes, limités à
  5 tentatives, avec un index TTL qui purge les documents périmés.
- `helmet`, CORS restreignable par `CORS_ORIGINS`, limitation de débit globale
  et renforcée sur `/auth`.
- Chaque écriture vérifie la propriété de la ressource côté serveur. C'est la
  différence majeure avec la version Appwrite, où les permissions par document
  (`update("users")`) laissaient en pratique tout utilisateur connecté modifier
  n'importe quelle demande.
- Les documents d'identité partent dans un bucket **sans permission de lecture
  publique** : seule la clé serveur peut les relire, et les modérateurs les
  consultent via l'API (`Cache-Control: no-store`).
- Les JWT portent une version de session : changer de mot de passe ou
  « déconnecter tous les appareils » les révoque immédiatement, sockets
  comprises.
- L'email d'un membre n'est jamais exposé aux autres ; son téléphone ne l'est
  qu'à la partie d'un colis en cours.
- Un membre bloqué ne peut plus ouvrir de conversation ni écrire.
