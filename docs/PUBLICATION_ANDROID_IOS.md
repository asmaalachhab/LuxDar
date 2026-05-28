# LuxDar — Publication Android / iOS

## Android Studio

1. Ouvrir le dossier `mobile/` dans Android Studio.
2. Vérifier que Flutter SDK est configuré.
3. Copier :

```bash
mobile/android/local.properties.example -> mobile/android/local.properties
mobile/android/key.properties.example -> mobile/android/key.properties
```

4. Renseigner :

```properties
flutter.sdk=C:\\src\\flutter
GOOGLE_MAPS_API_KEY=VOTRE_CLE_GOOGLE_MAPS
```

5. Créer une clé release :

```bash
keytool -genkey -v -keystore mobile/android/release/luxdar-release-key.jks -keyalg RSA -keysize 2048 -validity 10000 -alias luxdar
```

6. Renseigner `mobile/android/key.properties`.

## Générer APK

```bash
cd mobile
flutter clean
flutter pub get
flutter build apk --release
```

Sortie :

```text
mobile/build/app/outputs/flutter-apk/app-release.apk
```

## Générer AAB Play Store

```bash
cd mobile
flutter build appbundle --release
```

Sortie :

```text
mobile/build/app/outputs/bundle/release/app-release.aab
```

## iOS

Sur macOS avec Xcode :

```bash
cd mobile
flutter create --platforms=ios .
flutter pub get
flutter build ios --release
```

Configurer ensuite dans Xcode :

- Bundle ID : `com.luxdar.app`
- Team Apple Developer
- Signing & Capabilities
- permissions Localisation / Microphone / Photos
- clé Google Maps iOS si utilisée

