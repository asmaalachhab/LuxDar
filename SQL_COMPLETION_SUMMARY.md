# LuxDar — Complément SQL

## Objectif
Analyse et complément de la structure SQL existante sans recréer la base et sans supprimer les données existantes.

## Fichiers ajoutés / modifiés

### Ajoutés
- `backend/database/migrations/005_sql_constraints_indexes.sql`
  - Contraintes SQL complémentaires.
  - Index de performance.
  - Relations et protections métier.
  - Recherche textuelle avec `pg_trgm`.
- `backend/database/seeds/001_morocco_demo_data.sql`
  - Données Maroc idempotentes.
  - Utilisateurs, agents, villes, quartiers, propriétés, images, features, réservations, favoris, conversations, messages et avis.
- `backend/database/validation/001_check_relations.sql`
  - Requêtes de vérification des relations et des données principales.
- `backend/src/database/seed_sql.js`
  - Runner Node.js pour exécuter les seeds SQL sans vider les tables.

### Modifié
- `backend/package.json`
  - Ajout script `db:seed:morocco`.
  - Ajout script `db:validate`.
  - Ajout script `db:setup:morocco`.

## Contraintes ajoutées
- Format email utilisateur.
- Langues autorisées `fr`, `ar`, `en`.
- Canaux OTP autorisés `email`, `sms`.
- Usages OTP autorisés `verify_email`, `verify_phone`, `reset_password`, `2fa`.
- Dates OTP et refresh token cohérentes.
- Coordonnées latitude/longitude valides.
- Prix, montants, surfaces et compteurs positifs.
- Notes agents/propriétés/avis limitées entre 0 et 5.
- Réservations avec `check_out > check_in`.
- Messages avec texte ou pièce jointe.
- Unicité des listes de favoris par utilisateur et nom.

## Index ajoutés
- Utilisateurs par rôle/activité et email lower-case.
- OTP actifs et refresh tokens actifs.
- Agents vérifiés par note.
- Propriétés par ville/statut/prix, transaction/statut, agent, owner et publication.
- Images cover par propriété.
- Réservations par propriété/dates et client/statut.
- Favoris, avis, conversations, messages, paiements, notifications et documents.
- Index trigram sur titre et description des propriétés.

## Seeds Maroc ajoutés
Comptes démo avec mot de passe commun : `LuxDar@123`

- `admin@luxdar.ma`
- `client@luxdar.ma`
- `sara.client@luxdar.ma`
- `agent.casablanca@luxdar.ma`
- `agent.marrakech@luxdar.ma`
- `agent.tanger@luxdar.ma`

Données ajoutées :
- villes : Casablanca, Rabat, Marrakech, Tanger, Agadir ;
- quartiers : Anfa, Maarif, Ain Diab, Agdal, Hay Riad, Souissi, Hivernage, Palmeraie, Guéliz, Malabata, Marshan, Founty, Sonaba ;
- propriétés : villa Anfa, appartement Maarif, riad Hivernage, villa Palmeraie, appartement Malabata, studio Founty ;
- réservations démo ;
- favoris démo ;
- conversations et messages démo ;
- avis démo.

## Commandes de test local

```bash
cd backend
npm install
npm run db:migrate
npm run db:seed:morocco
npm run db:validate
```

Commande complète :

```bash
npm run db:setup:morocco
npm run db:validate
```

## Vérification effectuée ici
- Analyse de la structure SQL existante.
- Aucun fichier de schéma existant supprimé.
- Aucune recréation de base.
- Runner Node.js vérifié avec `node --check src/database/seed_sql.js`.

## Limite de vérification
PostgreSQL/psql n’est pas installé dans cet environnement, donc le démarrage réel du serveur PostgreSQL et l’exécution physique des requêtes doivent être faits localement avec les commandes ci-dessus.
