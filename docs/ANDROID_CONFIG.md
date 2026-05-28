# Configuration Android — LuxDar

Après `flutter create .`, appliquez ces réglages :

## 1. Identifiant et label

`android/app/build.gradle` :

```gradle
defaultConfig {
    applicationId "ma.luxdar.app"
    minSdkVersion 23
    targetSdkVersion 34
    versionCode 1
    versionName "0.1.0"
    multiDexEnabled true
}
```

`android/app/src/main/AndroidManifest.xml` (balise `<application>`):

```xml
<application
    android:label="LuxDar"
    android:name="${applicationName}"
    android:icon="@mipmap/ic_launcher"
    android:usesCleartextTraffic="true">
    ...
</application>
```

## 2. Permissions (réseau, location, caméra, photos)

Toujours dans `AndroidManifest.xml`, avant `<application>` :

```xml
<uses-permission android:name="android.permission.INTERNET"/>
<uses-permission android:name="android.permission.ACCESS_FINE_LOCATION"/>   <!-- Phase 2 -->
<uses-permission android:name="android.permission.CAMERA"/>                 <!-- Phase 3 -->
<uses-permission android:name="android.permission.READ_MEDIA_IMAGES"/>
<uses-permission android:name="android.permission.POST_NOTIFICATIONS"/>     <!-- Phase 4 -->
```

## 3. Icône et splash

- Remplacer `android/app/src/main/res/mipmap-*/ic_launcher.png` par le logo LuxDar (1024×1024 source).
- Recommandation : utiliser le package `flutter_launcher_icons` (à ajouter en Phase 4 publication).

## 4. Génération de la clé de signature (release)

```bash
keytool -genkey -v -keystore ~/luxdar-upload-keystore.jks \
  -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```

Créer `android/key.properties` :

```
storePassword=...
keyPassword=...
keyAlias=upload
storeFile=/Users/.../luxdar-upload-keystore.jks
```

Et dans `android/app/build.gradle`, configurer le `signingConfigs.release`.

## 5. Construire

```bash
flutter build apk --release            # APK
flutter build appbundle --release      # AAB pour Google Play
```
