# TardiAfrica

**Vos colis voyagent avec ceux qui partent.**

Plateforme de transport collaboratif de colis entre l'Europe, l'Afrique et l'Amérique du Nord : les voyageurs rentabilisent les kilos libres de leur valise, et les expéditeurs confient un colis à quelqu'un de vérifié, à un prix fixé d'avance. Disponible en **application mobile** (Android et iPhone) et en **application web**.

Projet personnel, conçu et développé par **Hamissou Nomao Anas** · Site en ligne : [tardiafrica.vercel.app](https://tardiafrica.vercel.app) · Application web : [tardiafrica.vercel.app/app](https://tardiafrica.vercel.app/app/)

![Page d'accueil du site TardiAfrica](docs/captures/site-hero.jpg)

## Aperçu

### Application mobile

| Accueil | Fiche d'un voyage |
| --- | --- |
| <img src="docs/captures/mobile-accueil.png" alt="Accueil de l'application mobile" width="260"> | <img src="docs/captures/mobile-voyage.png" alt="Fiche d'un voyage Paris → Dakar" width="260"> |

### Application web

![Recherche des prochains départs dans l'application web](docs/captures/web-explorer.png)

L'application web s'ouvre sans rien installer, avec des données de démonstration. Il suffit de cliquer sur « Entrer dans la démo ».

## Fonctionnalités

- **Voyages** : le voyageur publie son trajet, la date, les kilos libres et son prix au kilo, dans sa devise
- **Recherche** : les prochains départs par pays, ville, date et poids
- **Demandes de colis** : l'expéditeur envoie sa demande, le voyageur l'accepte ou la refuse, le prix reste figé
- **Suivi** : chaque colis a sa référence et ses étapes, de la demande à la remise
- **Code de remise** : six chiffres connus du seul destinataire, sans lesquels la livraison ne peut pas être confirmée
- **Messagerie en temps réel** et notifications à chaque étape
- **Confiance** : identité vérifiée, avis après chaque livraison, signalement et blocage de membres
- **Tableau de bord** : colis à traiter, kilos transportés et montants gagnés
- **Thème** clair ou sombre, et plus de 70 pays au départ et à l'arrivée

## Stack technique

| | |
| --- | --- |
| Application mobile | Flutter, Riverpod |
| Site et application web | Astro, React, TypeScript |
| API | Node.js, Express, MongoDB, Socket.IO |
| Hébergement | Vercel (site), Appwrite Storage (fichiers) |

Pour installer le projet, le lancer en local ou le mettre en production, voir le [guide de déploiement](DEPLOIEMENT.md).

## Crédits

Photos du site : [Pexels](https://www.pexels.com), licence libre.

## Auteur

**Hamissou Nomao Anas** · [LinkedIn](https://www.linkedin.com/in/hamissou-anas) · [GitHub](https://github.com/NomaoAnas) · [Site personnel](https://nomao.vercel.app)
