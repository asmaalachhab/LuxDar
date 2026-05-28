# LuxDar — Assistant IA complété

## Objectif
Compléter LuxDar sans recréer le projet ni supprimer l'architecture existante, en ajoutant un assistant immobilier capable de comprendre une demande naturelle comme :

> Je cherche une villa Casablanca piscine sous 4M DH

## Backend ajouté

### Nouveaux fichiers
- `backend/src/controllers/ai.controller.js`
- `backend/src/routes/ai.routes.js`
- `backend/database/migrations/008_ai_assistant_crm.sql`
- `backend/database/validation/005_check_ai_assistant_phase.sql`

### Fichiers modifiés
- `backend/src/routes/index.js`
- `backend/package.json`

### Fonctionnalités backend
- Endpoint `POST /api/v1/ai/chat`
  - analyse texte libre
  - extrait ville, quartier, type de bien, transaction, budget, chambres, équipements
  - recommande les biens correspondants
  - crée automatiquement un lead CRM
  - attribue le client à un agent si possible

- Endpoint `GET /api/v1/ai/recommendations`
  - recommandations filtrées

- Endpoint `POST /api/v1/ai/leads`
  - création manuelle d'un lead CRM depuis une demande

- Endpoint `GET /api/v1/ai/leads`
  - liste des leads du client ou de l'agent connecté

- Endpoint `PATCH /api/v1/ai/leads/:id/assign`
  - attribution d'un lead à un agent par admin/agent

## Base SQL ajoutée

Migration `008_ai_assistant_crm.sql` :
- `ai_recommendations`
- `crm_leads`
- `client_attributions`
- index JSONB et index relationnels
- triggers `updated_at`

Validation :
- `backend/database/validation/005_check_ai_assistant_phase.sql`

Commande ajoutée :

```bash
npm run db:validate:ai
```

## Flutter ajouté

### Nouveaux fichiers
- `mobile/lib/features/assistant/assistant_repository.dart`
- `mobile/lib/features/assistant/assistant_screen.dart`
- `mobile/lib/features/assistant/leads_screen.dart`

### Fichiers modifiés
- `mobile/lib/core/routing/app_router.dart`
- `mobile/lib/features/home/main_shell.dart`

### Fonctionnalités Flutter
- écran Assistant IA
- champ de chat immobilier
- exemple prérempli : `Je cherche une villa Casablanca piscine sous 4M DH`
- affichage de la réponse assistant
- affichage des biens recommandés
- création lead CRM après demande
- écran CRM Leads
- onglet IA ajouté à la navigation principale

## Tests à lancer localement

### Backend
```bash
cd backend
npm install
npm run db:migrate
npm run db:validate:ai
npm start
```

Tester API :
```bash
curl -X POST http://localhost:4000/api/v1/ai/chat \
  -H "Authorization: Bearer <TOKEN>" \
  -H "Content-Type: application/json" \
  -d '{"message":"Je cherche une villa Casablanca piscine sous 4M DH"}'
```

### Flutter
```bash
cd mobile
flutter clean
flutter pub get
flutter build apk --debug
```

## Vérification effectuée ici
- `node --check backend/src/controllers/ai.controller.js` OK
- `node --check backend/src/routes/ai.routes.js` OK
- `node --check backend/src/routes/index.js` OK

Flutter SDK et PostgreSQL ne sont pas disponibles dans cet environnement, donc la compilation Flutter et les requêtes SQL réelles doivent être testées localement.
