# LuxDar — Plateforme immobilière de luxe

**LuxDar** est une application mobile premium dédiée à l'immobilier au Maroc :
location courte durée, location longue durée et vente immobilière.

> Statut : **Phase 1 / 4 — Architecture, base de données, authentification, écrans principaux**

---

## Architecture

```
luxdar/
├── backend/        Node.js + Express + PostgreSQL (API REST + JWT + Socket.IO)
├── mobile/         Application Flutter (Android + iOS)
├── database/       Schéma SQL + seeds (200+ biens marocains)
└── docs/           Documentation technique et guides
```

## Stack technique

| Couche       | Technologie                                              |
|--------------|----------------------------------------------------------|
| Mobile       | Flutter 3.x (Dart), Riverpod, GoRouter, Dio              |
| Backend      | Node.js 20, Express 4, JWT, bcrypt, Socket.IO            |
| Base données | PostgreSQL 15 (+ PostGIS pour la géolocalisation)        |
| Stockage     | Local / S3-compatible pour les images de biens           |
| Paiements    | Stripe (intégration prévue en Phase 3)                   |
| Cartes       | Google Maps SDK / Mapbox (Phase 2)                       |
| Push         | Firebase Cloud Messaging (Phase 4)                       |

## Identité visuelle

- Palette : **noir profond `#0B0B0D`**, **or `#D4A24C`**, **blanc cassé `#F7F4ED`**
- Typographies : *Playfair Display* (titres) + *Inter* (corps)
- Devise : **Dirham marocain (DH)**
- Langues prévues : Français, العربية, English

## Phases de développement

- **Phase 1** ✅ Architecture · BDD · Auth · Écrans principaux
- **Phase 2** ⏳ Recherche avancée · Carte interactive · Réservation · Vente/Location
- **Phase 3** ⏳ Dashboards · Paiements · Favoris · Messagerie temps réel
- **Phase 4** ⏳ IA · CRM · Contrats électroniques · Analytics

## Démarrage rapide

Voir [`docs/INSTALLATION.md`](docs/INSTALLATION.md).

```bash
# Backend
cd backend
cp .env.example .env
npm install
npm run db:setup    # crée la base, exécute migrations + seed
npm run dev

# Mobile (Flutter)
cd mobile
flutter pub get
flutter run         # Android Studio / VS Code
```

## Licence

© 2026 LuxDar — Projet privé.
