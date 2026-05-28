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
# LuxDar – Application Immobilière Premium

LuxDar est une application mobile moderne développée pour transformer l’expérience immobilière au Maroc grâce à une interface élégante, une recherche intelligente et des fonctionnalités premium inspirées des meilleures plateformes internationales.

L’application permet aux utilisateurs de rechercher, réserver et visiter des biens immobiliers de luxe tout en bénéficiant d’une expérience fluide et moderne.

---

# Fonctionnalités principales

## Authentification & rôles

* Création de compte
* Connexion sécurisée
* Gestion des rôles :

  * Client
  * Agent
  * Propriétaire

---

# Recherche immobilière avancée

* Recherche par :

  * Ville
  * Quartier
  * Adresse
  * Type de bien
  * Transaction
* Filtres dynamiques
* Recherche rapide intelligente

---

# Gestion des propriétés

* Liste des biens immobiliers
* Détails complets des propriétés
* Galerie d’images
* Prix et informations détaillées
* Équipements disponibles
* Ajout aux favoris

---

# Réservation & visites

* Réservation de biens
* Calendrier de disponibilité
* Sélection du nombre de voyageurs
* Demande de visite
* Prise de rendez-vous avec agent

---

# Assistant IA LuxDar

Assistant intelligent intégré permettant :

* Recommandation de biens
* Suggestions personnalisées
* Recherche intelligente par besoin utilisateur
* Génération automatique de recommandations

---

# Profil utilisateur

* Gestion du profil
* Vérification KYC
* Gestion des réservations
* Historique des visites
* Messagerie
* Gestion des factures

---

# UI/UX Moderne

* Interface premium sombre
* Responsive design mobile
* Navigation fluide
* Expérience utilisateur moderne
* Design inspiré des applications luxe

---

# Technologies utilisées

## Frontend

* React Native
* Expo
* JavaScript

## Backend

* Spring Boot
* Spring Security
* JWT
* Hibernate / JPA

## Base de données

* MySQL

---

# Installation du projet

## Backend

### 1. Lancer MySQL avec XAMPP

Créer la base :

```sql id="r2j8q6"
CREATE DATABASE luxdar_db CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
```

### 2. Lancer le backend

Ouvrir le dossier backend dans IntelliJ puis lancer :

```text id="g7p2v1"
LuxDarApplication.java
```

Backend :

```text id="v4x9n2"
http://localhost:8080
```

---

## Mobile App

Dans un terminal :

```bash id="d6k3t9"
npm install
npx expo start
```

---

# Fonctionnalités techniques

* API REST sécurisée
* Architecture full-stack moderne
* JWT Authentication
* Gestion des états
* Navigation mobile
* Responsive mobile
* Recherche intelligente
* Intégration IA

---

# Captures d’écran

## Création de compte

<img width="376" height="783" alt="Screenshot 2026-05-28 161939" src="https://github.com/user-attachments/assets/cd3883ab-1415-4b74-8965-143106cf3582" />


## Accueil

<img width="378" height="786" alt="Screenshot 2026-05-28 161954" src="https://github.com/user-attachments/assets/2126e1c1-4858-4eea-8feb-10ae492be607" />


## Recherche avancée

<img width="377" height="783" alt="Screenshot 2026-05-28 162005" src="https://github.com/user-attachments/assets/948bfcc1-605d-46b5-8d17-0339cbc0a681" />

## Détails d’une propriété

<img width="379" height="743" alt="Screenshot 2026-05-28 162018" src="https://github.com/user-attachments/assets/7fb5f285-b60b-4433-896a-951d4d7ad5b7" />

## Réservation

<img width="368" height="787" alt="Screenshot 2026-05-28 162029" src="https://github.com/user-attachments/assets/2487024c-ca52-4e9e-a278-d831eee1fe4f" />

## Demande de visite

<img width="149" height="164" alt="Screenshot 2026-05-28 162038" src="https://github.com/user-attachments/assets/1d2aba36-473c-4784-b3f4-e3fa4a34435c" />
<img width="372" height="778" alt="Screenshot 2026-05-28 162044" src="https://github.com/user-attachments/assets/43ad2cb5-40df-4fc6-b3ea-40e93796f7bc" />


## Assistant IA LuxDar

<img width="375" height="795" alt="Screenshot 2026-05-28 162054" src="https://github.com/user-attachments/assets/435d3621-e231-4082-b17d-70a1e7150c80" />

## Profil utilisateur

<img width="377" height="792" alt="Screenshot 2026-05-28 162104" src="https://github.com/user-attachments/assets/0a943c98-117f-4563-947b-134143640bda" />

---

# Auteur

Développé par Asmaa Lachhab.


© 2026 LuxDar — Projet privé.
