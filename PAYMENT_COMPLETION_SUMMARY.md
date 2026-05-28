# LuxDar — Complétion paiements

## Objectif
Compléter le module paiements sans supprimer l'architecture actuelle : Stripe, paiement réservation, reçus PDF et historique paiements.

## Fichiers modifiés

### Backend
- `backend/package.json`
  - ajout dépendance `stripe`
  - ajout script `db:validate:payments`
- `backend/.env.example`
  - ajout variables `STRIPE_SECRET_KEY`, `STRIPE_PUBLISHABLE_KEY`, `STRIPE_WEBHOOK_SECRET`
- `backend/src/controllers/payment.controller.js`
  - création PaymentIntent Stripe/démo
  - blocage double paiement réussi sur une même réservation
  - confirmation paiement
  - confirmation réservation après paiement réussi
  - récupération historique paiements
  - récupération factures/reçus
  - endpoint webhook Stripe simple
- `backend/src/routes/payment.routes.js`
  - ajout `POST /payments/stripe/webhook`
  - ajout `GET /payments/:paymentId/receipt`
- `backend/src/services/stripe.service.js`
  - nouveau service Stripe lazy-loading
  - mode démo si Stripe non configuré
- `backend/src/services/invoice.service.js`
  - génération reçu PDF à partir d'un paiement
  - protection contre double facture pour le même paiement

### SQL
- `backend/database/migrations/008_payments_stripe_receipts.sql`
  - colonnes Stripe sur `payments`
  - index paiements/historique
  - contrainte une seule réussite par réservation
  - extension reçus/factures
- `backend/database/validation/004_check_payments_phase.sql`
  - requêtes de validation paiements/factures

### Flutter
- `mobile/lib/features/payment/payment_repository.dart`
  - création PaymentIntent
  - confirmation paiement Stripe/démo
  - récupération reçu
  - historique paiements/factures
- `mobile/lib/features/payment/payment_screen.dart`
  - libellé Stripe
  - message Stripe configuré / mode démo
  - confirmation paiement réservation
  - affichage reçu PDF généré

## Routes API ajoutées/complétées
- `POST /api/v1/payments/intent`
- `POST /api/v1/payments/confirm`
- `GET /api/v1/payments/me`
- `GET /api/v1/payments/invoices`
- `GET /api/v1/payments/:paymentId/receipt`
- `POST /api/v1/payments/stripe/webhook`

## Tests réalisés dans cet environnement
- Vérification syntaxe backend Node.js : OK

## Tests à lancer localement
```bash
cd backend
npm install
npm run db:migrate
npm run db:validate:payments
npm run start
```

Puis tester API :
```bash
POST /api/v1/payments/intent
POST /api/v1/payments/confirm
GET  /api/v1/payments/me
GET  /api/v1/payments/invoices
```

Flutter :
```bash
cd mobile
flutter clean
flutter pub get
flutter build apk --debug
```

## Notes Stripe
- Sans `STRIPE_SECRET_KEY`, LuxDar fonctionne en mode démo pour les tests.
- Avec `STRIPE_SECRET_KEY` et `STRIPE_PUBLISHABLE_KEY`, le backend crée un vrai PaymentIntent Stripe.
- Pour production, configurer aussi `STRIPE_WEBHOOK_SECRET` et utiliser une vérification webhook signée.
