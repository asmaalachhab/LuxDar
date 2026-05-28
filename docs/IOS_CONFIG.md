# Configuration iOS — LuxDar

> Nécessite un Mac avec Xcode 15+.

## 1. Identifiant

`ios/Runner.xcodeproj/project.pbxproj` (ou via Xcode → onglet *General*) :
- Bundle identifier : `ma.luxdar.app`
- Display name : `LuxDar`

## 2. Permissions (`ios/Runner/Info.plist`)

```xml
<key>NSLocationWhenInUseUsageDescription</key>
<string>LuxDar utilise votre position pour vous proposer des biens proches.</string>

<key>NSCameraUsageDescription</key>
<string>LuxDar utilise l'appareil photo pour ajouter des photos à vos annonces.</string>

<key>NSPhotoLibraryUsageDescription</key>
<string>LuxDar a besoin d'accéder à vos photos pour les associer à vos annonces.</string>

<key>NSMicrophoneUsageDescription</key>
<string>Pour la recherche vocale.</string>

<!-- Dev uniquement (HTTP en clair vers votre Mac) -->
<key>NSAppTransportSecurity</key>
<dict>
  <key>NSAllowsArbitraryLoads</key>
  <true/>
</dict>
```

## 3. Pods

```bash
cd ios && pod install
```

## 4. Tester sur simulateur

```bash
flutter run -d ios
```

## 5. Publier sur TestFlight

1. Xcode → *Runner* → *Signing & Capabilities* → activer Automatic signing avec votre Apple Developer Team.
2. Product → Archive.
3. Window → Organizer → Distribute App → App Store Connect → Upload.
4. App Store Connect → Build → TestFlight → ajouter testeurs.
