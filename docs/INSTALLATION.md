# Installation et exécution — LuxDar (Phase 1)

> Stack : **Flutter 3.x · Node.js 20 · PostgreSQL 15**.
> Phase 1 livre un projet **compilable dans Android Studio**, une **base de données
> peuplée (220 biens marocains)** et une **authentification complète**.

---

## 1. Pré-requis

| Outil           | Version    | Vérifier                |
|-----------------|------------|-------------------------|
| Node.js         | ≥ 20       | `node -v`               |
| PostgreSQL      | ≥ 14       | `psql --version`        |
| Flutter SDK     | ≥ 3.19     | `flutter --version`     |
| Android Studio  | Hedgehog+  | + SDK 34, NDK installés |
| Xcode (iOS)     | 15+        | `xcode-select -p`       |

```bash
flutter doctor      # doit être vert pour Android (et iOS sur macOS)
```

---

## 2. Backend Node.js

### 2.1 Préparer la base PostgreSQL

```bash
# créer la base
createdb luxdar
# ou en SQL :
psql -U postgres -c "CREATE DATABASE luxdar;"
```

### 2.2 Installer le backend

```bash
cd luxdar/backend
cp .env.example .env       # éditer DB_USER / DB_PASSWORD si besoin
npm install
npm run db:setup           # crée le schéma + insère 220 biens
npm run dev                # démarre sur http://localhost:4000
```

Vérification :

```bash
curl http://localhost:4000/api/v1/health
# {"status":"ok","time":"..."}

curl http://localhost:4000/api/v1/properties/featured | jq '.data | length'
```

Comptes de démo créés par le seed :

| Email                | Rôle    | Mot de passe   |
|----------------------|---------|----------------|
| admin@luxdar.ma      | admin   | LuxDar2026!    |
| agent@luxdar.ma      | agent   | LuxDar2026!    |
| client@luxdar.ma     | client  | LuxDar2026!    |

---

## 3. Application mobile (Flutter)

### 3.1 Première installation

Le dossier `mobile/` contient le code Dart, le `pubspec.yaml` et les helpers,
mais pas encore les plateformes Android/iOS (générées par Flutter). Lancer :

```bash
cd luxdar/mobile
flutter create . --project-name luxdar --org ma.luxdar --platforms=android,ios
flutter pub get
```

> Cela génère les dossiers `android/`, `ios/`, et écrase le `pubspec.yaml`
> par celui par défaut. **Conservez le `pubspec.yaml` du repo** (dépendances
> déjà déclarées) :
>
> ```bash
> git checkout pubspec.yaml          # si vous utilisez git
> flutter pub get
> ```

### 3.2 Ouvrir dans Android Studio

1. **File → Open** → sélectionner `luxdar/mobile`.
2. Android Studio détecte un projet Flutter (icône bleue).
3. Choisir un émulateur Android (Pixel 6 API 34 recommandé) ou un appareil
   physique en mode développeur.
4. Cliquer **Run ▶** (ou `flutter run`).

### 3.3 Configurer l'URL de l'API

Par défaut, l'app utilise `http://10.0.2.2:4000/api/v1` (IP de l'hôte vue
depuis l'émulateur Android). Pour un appareil physique :

```bash
# Trouver l'IP de votre PC sur le réseau local :
ipconfig   # Windows
ifconfig | grep inet   # macOS/Linux

# Lancer en passant l'URL :
flutter run --dart-define=LUXDAR_API_URL=http://192.168.1.42:4000/api/v1
```

### 3.4 Autoriser HTTP en clair (dev)

Pour qu'Android accepte les appels HTTP non-chiffrés vers le PC, ajouter
dans `android/app/src/main/AndroidManifest.xml` (déjà documenté dans
`docs/ANDROID_CONFIG.md`) :

```xml
<application
    android:usesCleartextTraffic="true"
    android:label="LuxDar"
    ...>
```

Pour iOS, ajouter dans `ios/Runner/Info.plist` :

```xml
<key>NSAppTransportSecurity</key>
<dict>
  <key>NSAllowsArbitraryLoads</key>
  <true/>
</dict>
```

---

## 4. Générer un APK / AAB

```bash
# APK (test rapide)
cd luxdar/mobile
flutter build apk --release
# → build/app/outputs/flutter-apk/app-release.apk

# AAB (Google Play)
flutter build appbundle --release
# → build/app/outputs/bundle/release/app-release.aab
```

Pour publier sur Google Play, configurer la signature dans
`android/key.properties` (généré via `keytool`, doc complète en Phase 4).

---

## 5. iOS / TestFlight

```bash
cd luxdar/mobile/ios
pod install
cd ..
open ios/Runner.xcworkspace   # signer dans Xcode → Archive → TestFlight
```

---

## 6. Dépannage rapide

| Symptôme                                              | Solution                                              |
|-------------------------------------------------------|-------------------------------------------------------|
| `ECONNREFUSED` côté app                               | Backend non démarré, ou URL API incorrecte            |
| Écran de connexion vide / pas d'images                | Vérifier `flutter pub get`, connexion internet (CDN) |
| `relation "users" does not exist`                     | Relancer `npm run db:setup`                           |
| `Cleartext HTTP traffic not permitted`                | Voir 3.4 (usesCleartextTraffic)                       |
| `flutter doctor` rouge sur Android                    | Installer le SDK Android via Android Studio           |

---

## 7. Prochaines phases

- **Phase 2** : carte interactive, recherche avancée, réservation, vente/location.
- **Phase 3** : favoris persistants, messagerie temps réel, paiements Stripe.
- **Phase 4** : IA (chatbot, scoring photos), CRM agents, contrats électroniques, analytics.
