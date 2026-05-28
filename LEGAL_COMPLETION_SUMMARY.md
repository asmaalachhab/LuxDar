# LuxDar — Partie légale complétée

## Objectif
Compléter la partie légale sans supprimer l'architecture actuelle : upload CIN/passeport, KYC, contrats PDF, signature électronique et QR code.

## Fichiers backend modifiés

- `backend/src/controllers/document.controller.js`
  - Upload documents légaux : CIN, passeport, justificatif, titre, contrat, signature.
  - Métadonnées fichier conservées : nom original, type MIME, taille.
  - Statut document ajouté : `pending`, `submitted`, `approved`, `rejected`, `signed`.
  - Soumission KYC ajoutée via `/documents/kyc/submit`.
  - Statut KYC enrichi : CIN, passeport, revenu, état du dossier.

- `backend/src/routes/document.routes.js`
  - Route ajoutée : `POST /api/v1/documents/kyc/submit`.

- `backend/src/services/contract.service.js`
  - Contrats PDF enrichis avec code de vérification.
  - Signature électronique par hash SHA-256.
  - Génération d'un QR visuel SVG lié au contrat.
  - Enregistrement des signatures dans `contract_signatures`.
  - Vérification d'un contrat par code.

- `backend/src/controllers/contract.controller.js`
  - Liste des contrats signés de l'utilisateur.
  - Vérification publique d'un contrat via code QR.

- `backend/src/routes/contract.routes.js`
  - `GET /api/v1/contracts/verify/:code`
  - `GET /api/v1/contracts/mine`
  - Routes existantes conservées : signature réservation et location longue durée.

- `backend/package.json`
  - Script ajouté : `db:validate:legal`.

## Fichiers SQL ajoutés

- `backend/database/migrations/009_legal_kyc_contracts.sql`
  - Colonnes légales ajoutées à `documents`.
  - Table `kyc_requests`.
  - Table `contract_signatures`.
  - Index KYC, documents et signatures.

- `backend/database/validation/006_check_legal_phase.sql`
  - Vérification colonnes documents.
  - Vérification tables KYC et signatures.

## Fichiers Flutter ajoutés/modifiés

- `mobile/lib/features/kyc/document_repository.dart`
  - Méthode `submitKyc()` ajoutée.

- `mobile/lib/features/kyc/kyc_screen.dart`
  - Bouton de soumission KYC.
  - Affichage du statut des documents.
  - Upload CIN/passeport déjà conservé et renforcé.

- `mobile/lib/features/legal/contract_repository.dart`
  - Repository contrats : liste, signature réservation, signature location longue durée, vérification.

- `mobile/lib/features/legal/contracts_screen.dart`
  - Écran contrats et signatures.
  - Ouverture PDF.
  - Ouverture QR code.

- `mobile/lib/core/routing/app_router.dart`
  - Route ajoutée : `/contracts`.

- `mobile/lib/features/profile/profile_screen.dart`
  - Entrée ajoutée : `Contrats & signatures`.

## Tests effectués ici

- Syntaxe Node.js OK :
  - `document.controller.js`
  - `contract.controller.js`
  - `contract.service.js`
  - `document.routes.js`
  - `contract.routes.js`
- `package.json` valide.

## Tests à lancer localement

```bash
cd backend
npm install
npm run db:migrate
npm run db:validate:legal
npm start
```

Tester API :

```bash
# Upload CIN/passeport avec token JWT
POST /api/v1/documents

# Soumettre KYC
POST /api/v1/documents/kyc/submit

# Statut KYC
GET /api/v1/documents/kyc/status

# Signer contrat réservation
POST /api/v1/contracts/booking

# Mes contrats
GET /api/v1/contracts/mine

# Vérifier contrat depuis QR/code
GET /api/v1/contracts/verify/:code
```

Tester Flutter :

```bash
cd mobile
flutter clean
flutter pub get
flutter build apk --debug
```

## Remarque
Le QR code est généré comme fichier SVG de vérification associé au contrat. Le contrat PDF contient aussi le code de vérification et l'empreinte de signature électronique.
