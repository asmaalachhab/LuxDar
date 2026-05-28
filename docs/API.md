# API REST LuxDar — v0.1 (Phase 1)

Base URL : `http://localhost:4000/api/v1` (configurable via `.env`).

Authentification : `Authorization: Bearer <accessToken>` (JWT 15 min, refresh 30 j).

## Auth

| Méthode | Endpoint                | Description                                | Auth |
|---------|-------------------------|--------------------------------------------|------|
| POST    | `/auth/register`        | Inscription                                | non  |
| POST    | `/auth/login`           | Connexion email/password                   | non  |
| POST    | `/auth/refresh`         | Renouveler l'access token                  | non  |
| POST    | `/auth/logout`          | Révoquer un refresh token                  | non  |
| GET     | `/auth/me`              | Profil courant                             | oui  |
| POST    | `/auth/forgot-password` | Envoyer un OTP de réinitialisation         | non  |
| POST    | `/auth/reset-password`  | Réinitialiser avec OTP                     | non  |
| POST    | `/auth/verify-email`    | Vérifier l'email avec OTP                  | oui  |
| POST    | `/auth/phone/send-otp`  | Envoyer un OTP par SMS                     | oui  |
| POST    | `/auth/verify-phone`    | Vérifier le téléphone avec OTP             | oui  |
| POST    | `/auth/oauth/google`    | (Phase 2) connexion Google                 | non  |
| POST    | `/auth/oauth/apple`     | (Phase 2) connexion Apple                  | non  |

### Exemple register

```bash
curl -X POST http://localhost:4000/api/v1/auth/register \
  -H "Content-Type: application/json" \
  -d '{"email":"y@example.com","password":"motdepasse1","firstName":"Y","role":"client"}'
```

Réponse :
```json
{
  "user": { "id":"…","email":"y@example.com","role":"client", … },
  "accessToken": "eyJhbGciOi…",
  "refreshToken": "…",
  "otp": { "code":"123456","expiresAt":"…" }   // dev uniquement
}
```

## Utilisateurs

| Méthode | Endpoint           | Description              | Auth |
|---------|--------------------|--------------------------|------|
| PUT     | `/users/me`        | Mise à jour profil       | oui  |
| PUT     | `/users/me/password` | Changement mot de passe | oui  |
| DELETE  | `/users/me`        | Suppression du compte    | oui  |

## Biens

| Méthode | Endpoint                | Description                                           | Auth |
|---------|-------------------------|-------------------------------------------------------|------|
| GET     | `/properties`           | Liste paginée + filtres                               | non  |
| GET     | `/properties/featured`  | Sélection "À la une" (luxe)                           | non  |
| GET     | `/properties/popular`   | Plus vus / favoris                                    | non  |
| GET     | `/properties/recent`    | Plus récents                                          | non  |
| GET     | `/properties/:id`       | Détail (images + features + agent)                    | non  |

### Filtres `/properties`

| Param        | Exemple                          | Notes                                       |
|--------------|----------------------------------|---------------------------------------------|
| `q`          | `?q=villa`                       | Recherche plein-texte titre+desc            |
| `city`       | `?city=Casablanca`               | ILIKE                                       |
| `type`       | `?type=villa`                    | apartment/villa/house/riad/studio/land/…    |
| `transaction`| `?transaction=sale`              | sale, short_rental, long_rental             |
| `minPrice`   | `?minPrice=500000`               | en DH                                       |
| `maxPrice`   | `?maxPrice=5000000`              | en DH                                       |
| `minSurface` | `?minSurface=80`                 | en m²                                       |
| `bedrooms`   | `?bedrooms=3`                    | nombre minimum                              |
| `luxury`     | `?luxury=true`                   | filtre LUXE                                 |
| `sort`       | `price_asc|price_desc|newest|popular` | tri                                    |
| `page`,`limit` | `?page=2&limit=20`             | pagination                                  |

## Villes

| Méthode | Endpoint              | Description                                |
|---------|-----------------------|--------------------------------------------|
| GET     | `/cities`             | Toutes les villes + nombre de biens        |
| GET     | `/cities/popular`     | Villes "is_popular" avec cover_url         |

## Endpoints planifiés

- `POST /bookings` (Phase 2)
- `POST /visits` (Phase 2)
- `POST /favorites` (Phase 3)
- `GET  /messages/threads` (Phase 3)
- `POST /payments/intents` (Phase 3)
- `POST /ai/chat` (Phase 4)
