# LuxDar Android - commandes de compilation

Projet corrigé pour Flutter/Android :
- `settings.gradle` utilise `dev.flutter.flutter-plugin-loader`.
- `app/build.gradle` utilise `org.jetbrains.kotlin.android` + `dev.flutter.flutter-gradle-plugin`.
- Kotlin mis à jour vers `2.2.20`.
- Android Gradle Plugin mis à jour vers `8.11.1`.
- Desugaring activé.
- `MainActivity.kt` corrigé avec `FlutterActivity`.
- Google Fonts runtime fetching activé pour éviter l'erreur `Inter-SemiBold`.

## Lancer

Dans CMD ou PowerShell :

```bash
cd C:\Users\skylh\Downloads\LuxDar_Final_Publication\mobile
flutter clean
flutter pub get
flutter run -d 79MVDEQW85USYHWS
```

## Si Android Studio demande le SDK Dart

Dart SDK :

```text
C:\flutter\bin\cache\dart-sdk
```

Flutter SDK :

```text
C:\flutter
```

## Si Gradle cache bloque

```bash
taskkill /F /IM java.exe
taskkill /F /IM javaw.exe
taskkill /F /IM gradle.exe
rmdir /s /q C:\Users\skylh\.gradle
flutter clean
flutter pub get
flutter run
```
