# LuxDar — audit et corrections de compilation

## Audit réalisé

- Architecture conservée : monorepo `backend/`, `mobile/`, `database/`, `docs/`.
- Backend : API Node.js/Express, routes présentes dans `backend/src/routes`, contrôleurs et services présents.
- Base SQL : migrations présentes dans `backend/database/migrations`.
- Mobile Flutter : `lib/` présent avec `core`, `features`, `shared`, GoRouter, Riverpod providers, modèles et écrans.
- Problème majeur constaté : le dossier `mobile/android/` était absent, donc Android Studio / `flutter run` ne pouvait pas reconnaître le projet comme application Android.

## Corrections appliquées

1. `mobile/pubspec.yaml`
   - `intl: ^0.19.0` remplacé par `intl: ^0.20.2`.

2. `mobile/lib/main.dart`
   - Ajout de `GoogleFonts.config.allowRuntimeFetching = false;` pour éviter les erreurs runtime liées au téléchargement dynamique des polices GoogleFonts.

3. `mobile/lib/core/theme/app_theme.dart`
   - `CardTheme` remplacé par `CardThemeData` pour compatibilité Flutter récent.

4. `mobile/android/`
   - Ajout du dossier Android complet minimal compatible Flutter récent.
   - Ajout de Gradle Android Plugin `8.6.1`.
   - Ajout de Kotlin `2.1.0`.
   - `compileSdk 35`, `targetSdk 35`, `minSdk 23`.
   - Ajout de `MainActivity.kt`.
   - Ajout de `AndroidManifest.xml` avec permissions nécessaires : Internet, réseau, localisation, micro, fichiers/images.
   - Ajout du placeholder `GOOGLE_MAPS_API_KEY` pour Google Maps.
   - Ajout des styles Android et icônes launcher minimales.

## Vérifications possibles sur votre machine

Depuis `mobile/` :

```bash
flutter clean
flutter pub get
flutter build apk --debug
```

Ou :

```bash
flutter clean
flutter pub get
flutter run
```

Si vous ouvrez avec Android Studio, ouvrez le dossier `mobile/`.

## Vérification effectuée ici

- Vérification statique des fichiers backend JavaScript avec `node --check` : OK.
- Vérification syntaxe `pubspec.yaml` et `package.json` : OK.
- Compilation Flutter non exécutée ici car Flutter SDK n'est pas installé dans l'environnement sandbox.
