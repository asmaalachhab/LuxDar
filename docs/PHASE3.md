# LuxDar Phase 3 — Configuration

> Favoris avancés, avis et notes, dashboards (client / agent / admin),
> messagerie temps réel Socket.IO, paiements simulés, factures PDF.

## Migration

```bash
cd luxdar/backend
npm run db:setup     # applique 001 + 002 + 003 + seed Phase 1 + seed Phase 2
```

**Nouvelle table Phase 3** : `invoices` (numéro, montant, lien PDF).

## Endpoints API ajoutés

### Favoris

| Méthode | Endpoint                        | Description                       |
|---------|---------------------------------|-----------------------------------|
| GET     | `/favorites`                    | Mes favoris (filtre `?listId=`)   |
| GET     | `/favorites/ids`                | IDs des biens favoris             |
| POST    | `/favorites/toggle`             | Toggle favori (avec liste cible)  |
| POST    | `/favorites/move`               | Déplacer un favori dans une liste |
| GET     | `/favorites/lists`              | Mes listes (avec count)           |
| POST    | `/favorites/lists`              | Créer une liste                   |
| PUT     | `/favorites/lists/:id`          | Renommer                          |
| DELETE  | `/favorites/lists/:id`          | Supprimer (sauf défaut)           |

### Avis

| Méthode | Endpoint                  | Description                                 |
|---------|---------------------------|---------------------------------------------|
| GET     | `/reviews/property/:id`   | Avis d'un bien (auteur + critères + reply)  |
| POST    | `/reviews`                | Créer un avis (5 critères 0–5)              |
| PUT     | `/reviews/:id/reply`      | Réponse de l'agent du bien                  |
| DELETE  | `/reviews/:id`            | Supprimer son propre avis                   |

### Agent (rôles agent/owner/admin)

| Méthode | Endpoint                       | Description                                 |
|---------|--------------------------------|---------------------------------------------|
| GET     | `/agent/properties`            | Mes biens (vues, favoris, demandes)         |
| POST    | `/agent/properties`            | Créer un bien (statut `pending`)            |
| PUT     | `/agent/properties/:id`        | Mettre à jour                               |
| DELETE  | `/agent/properties/:id`        | Supprimer                                   |
| GET     | `/agent/stats`                 | KPIs agent (revenus, note moyenne, etc.)    |
| GET     | `/agent/bookings`              | Réservations entrantes                      |
| GET     | `/agent/visits`                | Demandes de visite entrantes                |
| POST    | `/agent/bookings/:id/respond`  | Accepter / refuser (lock du calendrier)     |

### Admin

| Méthode | Endpoint                          | Description                              |
|---------|-----------------------------------|------------------------------------------|
| GET     | `/admin/stats`                    | Stats globales plateforme                |
| GET     | `/admin/users?q=`                 | Liste utilisateurs (recherche)           |
| POST    | `/admin/users/:id/toggle`         | Activer / désactiver                     |
| GET     | `/admin/properties/pending`       | Annonces en attente de validation        |
| POST    | `/admin/properties/:id/validate`  | `approve` ou `reject`                    |
| GET     | `/admin/reports`                  | Signalements                             |
| POST    | `/admin/reports/:id/resolve`      | Marquer résolu                           |
| GET     | `/admin/heatmap`                  | Top villes (vues / biens / réservations) |

### Messages (Socket.IO)

| Méthode | Endpoint                  | Description                                |
|---------|---------------------------|--------------------------------------------|
| GET     | `/messages/threads`       | Mes conversations (peer, dernier message)  |
| GET     | `/messages/:id`           | Messages d'une conversation (marque lu)    |
| POST    | `/messages/open`          | Ouvre conv avec l'agent d'un bien          |
| POST    | `/messages/:id/send`      | Envoie un message (push Socket.IO)         |

**Socket.IO** :
- Le client se connecte à `ws://<host>:4000` avec `auth: { token: <accessToken> }`
- Rejoint automatiquement la room `user:<userId>`
- Reçoit `message` sur push d'un nouveau message
- Émet `typing` (relayé au pair)

### Paiements + factures

| Méthode | Endpoint                | Description                                  |
|---------|-------------------------|----------------------------------------------|
| POST    | `/payments/intent`      | Crée un PaymentIntent (mock / Stripe-ready)  |
| POST    | `/payments/confirm`     | Confirme et génère la facture PDF            |
| GET     | `/payments/me`          | Historique paiements                         |
| GET     | `/payments/invoices`    | Liste factures avec `pdf_url`                |

**Mode démo** : toute carte est acceptée sauf celles finissant par `0000`
(simulation de refus). La facture PDF est générée en pur Node.js (sans dépendance
externe — implémentation PDF 1.4 minimaliste pour l'instant) et servie via
`/uploads/invoices/LUX-2026-NNNNN.pdf`.

## Écrans Flutter ajoutés

- `FavoritesScreen` enrichi (listes, création, suppression long-press)
- `FavoriteButton` réactif animé sur toutes les cartes et page détail
- `ReviewsSection` + `WriteReviewSheet` (5 critères étoiles)
- `ClientDashboardScreen` (`/dashboard`) — onglets Réservations / Visites
- `AgentDashboardScreen` (`/agent`) — Stats / Mes biens / Réservations entrantes
- `AdminDashboardScreen` (`/admin`) — Stats / Validation / Utilisateurs / Heatmap
- `MessagesScreen` + `ChatScreen` (`/chat/:id`) avec Socket.IO temps réel
- `PaymentScreen` (`/booking/:id/pay`) — carte, Apple Pay, Google Pay
- `InvoicesScreen` (`/invoices`) — téléchargement PDF via `url_launcher`

## Comptes de démo

| Email             | Rôle    | Mot de passe   |
|-------------------|---------|----------------|
| admin@luxdar.ma   | admin   | LuxDar2026!    |
| agent@luxdar.ma   | agent   | LuxDar2026!    |
| client@luxdar.ma  | client  | LuxDar2026!    |

## Tests Phase 3 sur l'app

1. Connecter `client@luxdar.ma`
2. Ouvrir un bien courte durée → **Réserver** → paiement → facture PDF générée
3. Ouvrir un bien → cœur → s'ajoute en favori avec animation
4. Aller dans **Favoris** → onglet "+", créer "Vacances 2026" → long-press pour supprimer
5. Page détail → "Laisser un avis" → 5 critères
6. Aller dans Profil → "Messages" (vide au début)
7. Sur agent : Profil → "Espace agent" → KPIs + liste biens
8. Sur admin : Profil → "Espace admin" → heatmap, validation des annonces

## Notes Phase 4 (à venir)

- Chatbot IA + recommandations personnalisées
- CRM agents (pipeline, notes privées, relances)
- Contrats PDF + signature électronique
- Upload KYC (CIN, passeport, justificatifs)
- Simulateur de crédit immobilier
- Notifications Firebase
- Analytics avancés
- Préparation publication Android (AAB) / iOS (TestFlight)
