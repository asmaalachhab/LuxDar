# Configuration iOS LuxDar

Ce dossier contient la configuration iOS de publication. Pour générer le projet iOS complet localement :

```bash
cd mobile
flutter create --platforms=ios .
flutter pub get
flutter build ios --release
```

À configurer dans Xcode :
- Bundle Identifier : `com.luxdar.app`
- Team Apple Developer
- Signing & Capabilities
- Google Maps API Key dans AppDelegate si nécessaire
