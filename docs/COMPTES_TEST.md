# Comptes de Test - LuxDar

Voici les identifiants pour tester les différentes fonctionnalités de la plateforme. 
Le mot de passe pour tous les comptes est **`12345678`**.

## 1. Visiteur (Non connecté)
- Ouvrez simplement l'application (pas besoin de se connecter).
- Vous pouvez parcourir les maisons, chercher, voir la carte et le détail des biens.
- Cliquer sur "Réserver" ou "Demander une visite" vous demandera de vous connecter.

## 2. Client
- **Email** : `client@luxdar.ma`
- **Mot de passe** : `12345678`
- **Rôle** : Client
- **Tests possibles** : Réservation de courte durée, demande de visite (longue durée), accès au `/dashboard` client, visualisation des factures, messages et favoris.

## 3. Agent / Propriétaire
- **Email** : `agent@luxdar.ma`
- **Mot de passe** : `12345678`
- **Rôle** : Agent
- **Tests possibles** : Accès au dashboard agent (`/agent`), gestion des annonces, vue sur les réservations et visites des clients.

## 4. Administrateur
- **Email** : `admin@luxdar.ma`
- **Mot de passe** : `12345678`
- **Rôle** : Administrateur
- **Tests possibles** : Accès au dashboard admin (`/admin`), vue sur tous les utilisateurs, biens, et statistiques de la plateforme.

## Notes pour la démonstration
- Après le login, l'application vous redirige automatiquement selon votre rôle.
- L'application préserve les données en base, ne vide pas la base au rechargement (idempotent).
- Si une requête échoue, l'application est conçue pour afficher un message discret au lieu d'un écran rouge bloquant.
