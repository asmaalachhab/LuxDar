# LuxDar — Phase 2 complétée

## Règles respectées
- Projet existant conservé.
- Architecture backend/mobile conservée.
- JWT/Auth/SQL existants non modifiés.
- Aucun écran supprimé.
- Modifications limitées aux fichiers nécessaires pour compléter Google Maps, recherche et filtres.

## Google Maps
Ajouts/compléments :
- Marqueurs prix DH déjà présents et conservés.
- Recherche autour de la position GPS conservée et améliorée avec tri `nearest`.
- Recherche dans la zone visible de la carte conservée.
- Ajout du service `MapsLauncherService` pour ouvrir un itinéraire Google Maps externe.
- Ajout du bouton `Itinéraire` sur la carte pour lancer la navigation vers le bien sélectionné.
- Permissions Android GPS déjà présentes et conservées.

## Recherche
Ajouts/compléments :
- Recherche backend enrichie : ville, quartier, adresse, titre, description.
- Ajout du filtre backend `address`.
- Auto-complétion enrichie : villes, quartiers, adresses et biens immobiliers.
- Les suggestions de type `property` ouvrent directement la fiche du bien.
- Historique local + serveur existant conservé.
- Recherche vocale existante conservée.

## Filtres
Ajouts/compléments :
- Champs localisation dans le panneau de filtres : ville, quartier, adresse.
- Filtres prix conservés.
- Filtres chambres/salles de bain conservés.
- Filtres équipements conservés : Wi-Fi, piscine, parking, vue mer, etc.
- Filtres type de bien et transaction conservés.

## Fichiers modifiés
- `backend/src/controllers/property.controller.js`
- `backend/src/controllers/search.controller.js`
- `mobile/lib/features/search/search_repository.dart`
- `mobile/lib/features/search/search_screen.dart`
- `mobile/lib/features/search/search_filters.dart`
- `mobile/lib/features/search/filters_sheet.dart`
- `mobile/lib/features/map/map_screen.dart`

## Fichier ajouté
- `mobile/lib/core/services/maps_launcher_service.dart`

## Vérifications effectuées ici
- `node --check backend/src/controllers/property.controller.js` : OK
- `node --check backend/src/controllers/search.controller.js` : OK

## Vérifications à lancer localement
L’environnement ici ne contient pas Flutter/Dart, donc lance localement :

```bash
cd backend
npm install
npm run dev
```

```bash
cd mobile
flutter clean
flutter pub get
flutter analyze
flutter build apk --debug
```

Pour Google Maps Android, ajouter dans `mobile/android/local.properties` :

```properties
GOOGLE_MAPS_API_KEY=VOTRE_CLE_GOOGLE_MAPS
```
