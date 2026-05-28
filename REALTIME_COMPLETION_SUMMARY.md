# LuxDar — Complétion système temps réel

## Objectif
Compléter le système temps réel sans supprimer l'architecture actuelle : Socket.IO, chat temps réel, notifications, favoris avancés et avis utilisateurs.

## Fichiers backend modifiés
- `backend/src/server.js` : conserve le serveur HTTP + initialisation Socket.IO.
- `backend/src/services/socket.service.js` : authentification JWT socket, rooms utilisateur, rooms conversation, typing, émission utilisateur/conversation, création notification temps réel.
- `backend/src/controllers/message.controller.js` : émission temps réel `message`, `message:sent`, `message:new` + notification destinataire.
- `backend/src/controllers/favorite.controller.js` : notifications lors d'ajout favori, note de favori, suppression directe, mise à jour favori avancée.
- `backend/src/controllers/review.controller.js` : avis utilisateur améliorés, notification agent, liste de mes avis, vérification droit d'avis.
- `backend/src/routes/index.js` : ajout routes notifications.
- `backend/src/routes/favorite.routes.js` : ajout update/delete favori.
- `backend/src/routes/review.routes.js` : ajout `mine` et `can-review`.
- `backend/package.json` : script validation temps réel.

## Fichiers backend ajoutés
- `backend/src/controllers/notification.controller.js`
- `backend/src/routes/notification.routes.js`
- `backend/database/migrations/007_realtime_notifications.sql`
- `backend/database/validation/003_check_realtime_phase.sql`

## Fichiers Flutter modifiés
- `mobile/lib/main.dart` : listener global notifications/socket.
- `mobile/lib/core/routing/app_router.dart` : route `/notifications`.
- `mobile/lib/features/messages/socket_service.dart` : reconnexion, auth JWT, join/leave conversation, typing.
- `mobile/lib/features/messages/chat_screen.dart` : join room conversation + typing temps réel.

## Fichiers Flutter ajoutés
- `mobile/lib/features/notifications/notification_repository.dart`
- `mobile/lib/features/notifications/notification_socket_listener.dart`
- `mobile/lib/features/notifications/notifications_screen.dart`

## Fonctionnalités ajoutées
### Socket.IO
- Connexion sécurisée avec JWT actuel.
- Rooms `user:<id>` pour notifications privées.
- Rooms `conversation:<id>` pour chat.
- Reconnexion côté Flutter.
- Événements typing.

### Chat temps réel
- Nouveau message envoyé en REST puis diffusé par socket.
- Notification du destinataire.
- Support room conversation.
- Rafraîchissement côté Flutter.

### Notifications
- API liste notifications.
- Compteur non lu.
- Marquer une notification lue.
- Marquer tout comme lu.
- Émission temps réel `notification`.
- Écran Flutter notifications.

### Favoris avancés
- Listes conservées.
- Note sur favori.
- Déplacement de favori.
- Suppression directe.
- Index SQL supplémentaires.
- Notification après ajout favori.

### Avis utilisateurs
- Mes avis.
- Vérification si l'utilisateur peut laisser un avis.
- Notification agent lors d'un nouvel avis.
- Index SQL supplémentaires.

## Tests effectués ici
- `node --check backend/src/services/socket.service.js` OK
- `node --check backend/src/controllers/message.controller.js` OK
- `node --check backend/src/controllers/favorite.controller.js` OK
- `node --check backend/src/controllers/review.controller.js` OK
- `node --check backend/src/controllers/notification.controller.js` OK
- `node --check backend/src/routes/index.js` OK

## Tests à lancer localement
```bash
cd backend
npm install
npm run db:migrate
npm run db:validate:realtime
npm run start
```

Dans un autre terminal :
```bash
cd mobile
flutter clean
flutter pub get
flutter build apk --debug
```

## Notes
- L'architecture existante est conservée.
- JWT actuel est conservé.
- Les écrans existants ne sont pas supprimés.
- La base n'est pas recréée : une migration idempotente est ajoutée.
