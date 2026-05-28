# LuxDar — Guide installation démonstration finale

## Structure finale

```text
backend/   API Node.js + Express + Socket.IO + Stripe + PostgreSQL
database/  copie des migrations, seeds et validations SQL
mobile/    application Flutter Android/iOS
docs/      documentation installation, API et publication
```

## 1. Backend

```bash
cd backend
npm install
cp .env.example .env
npm run db:migrate
npm run db:seed:morocco
npm run start
```

API par défaut :

```text
http://localhost:4000/api/v1
```

## 2. PostgreSQL

Créer la base :

```sql
CREATE DATABASE luxdar;
```

Puis lancer :

```bash
cd backend
npm run db:migrate
npm run db:seed:morocco
npm run db:validate
npm run db:validate:bookings
npm run db:validate:realtime
npm run db:validate:payments
npm run db:validate:ai
npm run db:validate:legal
npm run db:validate:analytics
```

## 3. Flutter

```bash
cd mobile
flutter clean
flutter pub get
flutter run
```

Pour téléphone réel, modifier l’URL API dans :

```text
mobile/lib/core/constants/app_constants.dart
```

Utiliser l’IP locale du PC, par exemple :

```text
http://192.168.1.10:4000/api/v1
```

## 4. Build release

Voir : `docs/PUBLICATION_ANDROID_IOS.md`.

## 5. Démonstration recommandée

Ordre de test :

1. inscription / login / OTP
2. recherche + carte + filtres
3. réservation + disponibilité
4. favoris + messages temps réel
5. paiement Stripe test + reçu PDF
6. assistant IA + CRM leads
7. KYC + contrats PDF + signature QR
8. analytics + dashboards

