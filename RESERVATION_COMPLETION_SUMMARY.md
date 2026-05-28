# LuxDar — Complément réservation Phase 2

## Objectif
Compléter la réservation sans supprimer l'existant et sans recréer la base.

## Fonctionnalités ajoutées

### Backend API réservation
- Calendrier étendu à 180 jours.
- Vérification réelle de disponibilité par période.
- Détection des conflits avec réservations `pending` et `confirmed`.
- Calcul de prix dynamique :
  - tarif manuel depuis `availability.nightly_price` si présent ;
  - tarif week-end avec multiplicateur ;
  - tarif de base depuis le prix du bien.
- Support réservation instantanée : statut `confirmed`.
- Support réservation sur demande : statut `pending`.
- Stockage du détail prix dans `bookings.price_breakdown`.
- Blocage automatique des dates après réservation instantanée.
- Libération des dates après annulation d'une réservation instantanée.

### Rendez-vous agent / demande visite
- Création d'un rendez-vous agent lié à chaque demande de visite.
- Contrôle des conflits de créneau agent.
- Durée par défaut du rendez-vous : 45 minutes.
- Endpoint agent pour lister ses rendez-vous.

### SQL
- Migration ajoutée : `backend/database/migrations/006_booking_completion.sql`
- Seed ajouté : `backend/database/seeds/002_booking_demo_data.sql`
- Validation ajoutée : `backend/database/validation/002_check_booking_phase2.sql`

### Flutter
- Écran réservation conservé et enrichi.
- Calendrier conservé avec dates indisponibles.
- Affichage disponibilité/prix dynamique.
- Choix entre réservation instantanée et réservation sur demande.
- Message spécial client.
- Redirection paiement seulement pour réservation confirmée.
- Confirmation simple pour réservation sur demande.
- Message visite enrichi pour rendez-vous agent.

## Fichiers modifiés

### Backend
- `backend/src/controllers/booking.controller.js`
- `backend/src/routes/booking.routes.js`
- `backend/src/controllers/visit.controller.js`
- `backend/src/routes/visit.routes.js`
- `backend/package.json`

### SQL
- `backend/database/migrations/006_booking_completion.sql`
- `backend/database/seeds/002_booking_demo_data.sql`
- `backend/database/validation/002_check_booking_phase2.sql`

### Flutter
- `mobile/lib/features/booking/booking_repository.dart`
- `mobile/lib/features/booking/booking_screen.dart`
- `mobile/lib/features/visits/visit_repository.dart`
- `mobile/lib/features/visits/visit_request_screen.dart`

## Tests effectués ici
- Syntaxe Node.js OK :
  - `booking.controller.js`
  - `visit.controller.js`
  - `booking.routes.js`
  - `visit.routes.js`

## Tests à lancer localement

### Backend
```bash
cd backend
npm run db:migrate
npm run db:seed:bookings
npm run db:validate:bookings
npm start
```

### API réservation
```bash
GET  /api/bookings/properties/:id/calendar
GET  /api/bookings/properties/:id/availability?checkIn=YYYY-MM-DD&checkOut=YYYY-MM-DD&guests=2
POST /api/bookings/properties/:id/quote
POST /api/bookings/properties/:id/book
GET  /api/bookings/me
POST /api/bookings/:id/cancel
```

### API visite / rendez-vous
```bash
POST /api/visits
GET  /api/visits/me
GET  /api/visits/agent/appointments
POST /api/visits/:id/cancel
```

### Flutter
```bash
cd mobile
flutter clean
flutter pub get
flutter build apk --debug
```

## Remarque
Flutter SDK et PostgreSQL ne sont pas installés dans cet environnement, donc les tests réels `flutter build` et PostgreSQL doivent être lancés sur votre machine locale.
