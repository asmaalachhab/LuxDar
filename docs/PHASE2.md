# LuxDar Phase 2 — Configuration

> Cartes Google Maps, géolocalisation, recherche avancée (filtres + voix +
> auto-complétion + historique), réservation courte durée, demande de visite,
> OAuth Google/Apple.

## Sommaire

1. Clés Google Maps (Android, iOS)
2. Permissions Android / iOS supplémentaires
3. OAuth Google
4. OAuth Apple (iOS uniquement)
5. Migration BDD Phase 2 + seed
6. Endpoints API ajoutés
7. Comptes de démo et lancement

---

## 1. Clés Google Maps

Créer un projet sur Google Cloud Console, activer **Maps SDK for Android** et
**Maps SDK for iOS**, puis créer une clé API.

### Android — `android/app/src/main/AndroidManifest.xml`

Dans `<application>` :

```xml
<meta-data
    android:name="com.google.android.geo.API_KEY"
    android:value="AIzaSy....VOTRE_CLE_GOOGLE_MAPS_ANDROID..." />
```

### iOS — `ios/Runner/AppDelegate.swift`

```swift
import UIKit
import Flutter
import GoogleMaps

@main
@objc class AppDelegate: FlutterAppDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    GMSServices.provideAPIKey("AIzaSy....VOTRE_CLE_GOOGLE_MAPS_IOS...")
    GeneratedPluginRegistrant.register(with: self)
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }
}
```

---

## 2. Permissions supplémentaires Phase 2

### Android — `AndroidManifest.xml`

```xml
<uses-permission android:name="android.permission.ACCESS_FINE_LOCATION"/>
<uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION"/>
<uses-permission android:name="android.permission.RECORD_AUDIO"/>
<uses-permission android:name="android.permission.INTERNET"/>
```

### iOS — `ios/Runner/Info.plist`

```xml
<key>NSLocationWhenInUseUsageDescription</key>
<string>LuxDar utilise votre position pour vous proposer des biens proches.</string>

<key>NSMicrophoneUsageDescription</key>
<string>Recherche vocale dans LuxDar.</string>

<key>NSSpeechRecognitionUsageDescription</key>
<string>Reconnaissance de la voix pour la recherche.</string>
```

---

## 3. OAuth Google

### Google Cloud Console

1. APIs & Services → Credentials → *Create credentials* → *OAuth Client ID*
2. Créer **trois** Client IDs :
   - **Android** (avec SHA-1 du keystore debug : `keytool -list -v -keystore ~/.android/debug.keystore`)
   - **iOS** (Bundle ID `ma.luxdar.app`)
   - **Web** (utilisé côté backend pour vérifier les `id_token` reçus depuis Android)
3. Copier le **Web Client ID** dans `backend/.env` :

```ini
GOOGLE_CLIENT_ID=xxx.apps.googleusercontent.com
```

### Android

`android/app/build.gradle` : ajouter le SHA-1 dans la console Google.
Le plugin `google_sign_in` détecte automatiquement la config via `google-services.json` si présent.

### iOS

`ios/Runner/Info.plist` :

```xml
<key>CFBundleURLTypes</key>
<array>
  <dict>
    <key>CFBundleTypeRole</key><string>Editor</string>
    <key>CFBundleURLSchemes</key>
    <array>
      <string>com.googleusercontent.apps.VOTRE_CLIENT_ID_IOS_INVERSÉ</string>
    </array>
  </dict>
</array>
```

---

## 4. OAuth Apple (iOS)

1. Apple Developer → *Certificates, Identifiers & Profiles*
2. Activer **Sign in with Apple** pour le Bundle ID `ma.luxdar.app`
3. Dans Xcode, *Runner* → *Signing & Capabilities* → ajouter **Sign in with Apple**
4. Renseigner dans `backend/.env` :

```ini
APPLE_CLIENT_ID=ma.luxdar.app
```

Le bouton Apple est masqué automatiquement sur Android (vérification `Platform.isIOS`).

---

## 5. Migration BDD Phase 2 + seed

```bash
cd luxdar/backend
npm run db:migrate          # applique 001 + 002
npm run db:seed             # 220 biens (Phase 1)
npm run db:seed:phase2      # POIs + config courte durée + 60 jours de calendrier
```

**Nouvelles tables (Phase 2)** :
- `search_history` — historique des recherches utilisateur (JSONB)
- `points_of_interest` — POIs (écoles, hôpitaux, mosquées, plages, aéroports…)
- `availability` — calendrier jour par jour des biens courte durée
- `short_rental_config` — règles par bien (min nuits, frais ménage, instant book…)

---

## 6. Endpoints API ajoutés

| Méthode | Endpoint                                            | Auth | Description                                  |
|---------|-----------------------------------------------------|------|----------------------------------------------|
| GET     | `/bookings/properties/:id/calendar`                 | non  | Disponibilités + config + bookings existants |
| POST    | `/bookings/properties/:id/quote`                    | non  | Calcul total (nuits + ménage + service)      |
| POST    | `/bookings/properties/:id/book`                     | oui  | Crée une réservation, lock du calendrier     |
| GET     | `/bookings/me`                                      | oui  | Mes réservations                             |
| POST    | `/bookings/:id/cancel`                              | oui  | Annule (libère les jours)                    |
| POST    | `/visits`                                           | oui  | Demander une visite (vente/longue durée)     |
| GET     | `/visits/me`                                        | oui  | Mes demandes de visite                       |
| POST    | `/visits/:id/cancel`                                | oui  | Annuler une demande                          |
| GET     | `/poi/nearby?lat=&lng=&radiusKm=&types=`            | non  | POIs dans un rayon                           |
| GET     | `/poi/property/:id?types=&radiusKm=`                | non  | POIs autour d'un bien (Haversine SQL)        |
| GET     | `/search/autocomplete?q=`                           | non  | Auto-complétion villes + quartiers           |
| GET     | `/search/history`                                   | oui  | Historique synchronisé                       |
| POST    | `/search/history`                                   | oui  | Ajouter à l'historique                       |
| DELETE  | `/search/history`                                   | oui  | Vider l'historique                           |
| POST    | `/auth/oauth/google`                                | non  | Vérifie un id_token Google → JWT             |
| POST    | `/auth/oauth/apple`                                 | non  | Vérifie un id_token Apple → JWT              |

### Filtres `/properties` enrichis (Phase 2)

Tous les filtres Phase 1, plus :
- `neighborhood=Anfa`
- `maxSurface=200`
- `bathrooms=2`
- `features=pool,wifi,parking` (liste séparée par virgules — code des features)
- `lat=33.57&lng=-7.59&radiusKm=10` (filtre géographique Haversine)

---

## 7. Comptes de démo et lancement

Mêmes comptes Phase 1 :

| Email             | Rôle    | Mot de passe   |
|-------------------|---------|----------------|
| admin@luxdar.ma   | admin   | LuxDar2026!    |
| agent@luxdar.ma   | agent   | LuxDar2026!    |
| client@luxdar.ma  | client  | LuxDar2026!    |

```bash
# Backend
cd luxdar/backend && npm install && npm run db:setup && npm run dev

# App
cd luxdar/mobile
flutter create . --project-name luxdar --org ma.luxdar --platforms=android,ios
git checkout pubspec.yaml || true
flutter pub get
flutter run --dart-define=LUXDAR_API_URL=http://10.0.2.2:4000/api/v1
```

Onglet **Carte** dans la barre de navigation → biens géolocalisés avec marqueurs prix DH.
Sur un bien courte durée → bouton **Réserver** ouvre le calendrier.
Sur un bien vente/longue durée → bouton **Demander une visite** ouvre le formulaire.

---

## Notes Phase 3 / Phase 4 (à venir)

- **Phase 3** : Dashboards (client, agent, admin), paiements Stripe + Apple/Google Pay, factures PDF, chat temps réel Socket.IO, favoris persistants, avis.
- **Phase 4** : Chatbot IA, recommandations, CRM agents, contrats PDF + signature, upload KYC, simulateur de crédit, notifications Firebase, analytics admin, publication Android/iOS.
