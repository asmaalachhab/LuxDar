# LuxDar — Complément authentification

## Fichiers modifiés / ajoutés

### Backend
- `backend/src/services/token.service.js`
  - conservation JWT existant
  - ajout rotation refresh token
  - ajout révocation globale des refresh tokens d'un utilisateur
- `backend/src/controllers/auth.controller.js`
  - refresh token retournant maintenant `accessToken`, `refreshToken`, `user`
  - reset password révoque les sessions existantes
  - ajout endpoint renvoi OTP email
- `backend/src/routes/auth.routes.js`
  - ajout `POST /auth/email/send-otp`
- `backend/database/migrations/004_auth_completion.sql`
  - migration idempotente sécurité auth/OTP/refresh

### Flutter
- `mobile/lib/core/network/api_error.dart`
  - messages d'erreur utilisateur propres
- `mobile/lib/core/network/api_client.dart`
  - gestion token expiré avec refresh token rotatif
- `mobile/lib/features/auth/auth_repository.dart`
  - login/register/logout/me/refresh/forgot/reset/send OTP/verify email
  - persistance Flutter Secure Storage conservée
- `mobile/lib/features/auth/auth_controller.dart`
  - état auth, OTP email, validation email, erreurs utilisateur
- `mobile/lib/features/auth/screens/forgot_password_screen.dart`
  - demande OTP + reset password complet
- `mobile/lib/features/auth/screens/verify_email_screen.dart`
  - écran validation email OTP + renvoi code
- `mobile/lib/core/routing/app_router.dart`
  - route `/auth/verify-email`
- `mobile/lib/features/auth/screens/register_screen.dart`
  - après register, redirection vers validation email

## Routes auth disponibles
- `POST /auth/register`
- `POST /auth/login`
- `POST /auth/refresh`
- `POST /auth/logout`
- `GET /auth/me`
- `POST /auth/email/send-otp`
- `POST /auth/verify-email`
- `POST /auth/forgot-password`
- `POST /auth/reset-password`
- `POST /auth/phone/send-otp`
- `POST /auth/verify-phone`

## Tests à faire localement
1. Backend : `npm install && npm run db:migrate && npm run dev`
2. Flutter : `flutter clean && flutter pub get && flutter run`
3. Register OK : créer un compte, vérifier stockage tokens, redirection OTP.
4. OTP OK : entrer le code retourné en développement ou reçu par email/SMS si service configuré.
5. Login OK : connexion avec compte existant.
6. Refresh token OK : attendre expiration access token ou forcer un 401, l'app relance la requête après refresh.
7. Logout OK : token refresh révoqué + stockage sécurisé vidé.
8. Forgot/reset OK : demander OTP, entrer code, nouveau mot de passe, reconnecter.

## Vérification effectuée ici
- Vérification syntaxe Node.js OK sur :
  - `auth.controller.js`
  - `auth.routes.js`
  - `token.service.js`

Flutter SDK n'est pas installé dans cet environnement, donc `flutter clean`, `flutter pub get` et `assembleDebug` doivent être lancés dans Android Studio ou terminal local.
