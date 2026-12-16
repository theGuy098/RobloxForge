# Serveurs, sessions et persistance (phase 3)

## Principes
- Le serveur décide de tout. Le client n'envoie que des intentions, validées une à une.
- Les données joueur vivent dans un profil ProfileStore (verrou de session entre serveurs, sauvegarde automatique, sauvegarde finale à la fermeture).
- Les clés `Player_<UserId>` du store `PlayerData_v1` ne sont jamais écrites depuis Studio : un store simulé est utilisé (`useLiveStoreInStudio = false`).

## Cycle de vie d'un joueur
1. `PlayerAdded` : `SessionRegistry` réserve la session locale (refuse un double chargement).
2. `ProfileStore:StartSessionAsync` : prend le verrou. Échec : expulsion avec message, aucune donnée touchée.
3. `DataSchema.migrate` puis `DataSchema.validate`. Données invalides ou plus récentes que le jeu : la session est terminée **sans écriture**, le joueur est expulsé, l'événement est audité.
4. `PlayerReady` : le serveur évalue la catégorie du joueur (`ServerCategoryService.assess`).
5. `PlayerRemoving` : `EndSession` (sauvegarde finale), libération du registre.
6. Si un autre serveur reprend la session (`OnSessionEnd`) : le joueur est expulsé ici.

## Schéma de profil (version 6 au 2026-12-13)
`schemaVersion`, `createdAt`, `lastSeen`, `level`, `xp`, `unspentPoints`, `stats` (6 stats), `classId`, `ecus`, `vip { active, expiresAt }`, `matchmaking { equipmentScore, questScore, category }`.
Invariants validés : points dépensés + non dépensés = 3 × niveau ; une stat ne dépasse jamais 60 % du total de points ; tous les nombres entiers et positifs.
Migration v0 -> v1 : prototype `{ Level, Gold, LastSeen }` converti sans perte.
Pour ajouter une version : incrémenter `CURRENT_VERSION` et ajouter `migrations[n]` dans `DataSchema.lua`, avec un test.

## Remotes
Déclarés dans `shared/data/RemoteDefinitions.lua` (nom, type, validateurs d'arguments, cadence). `RemoteGuard` contrôle : remote connu, cadence (seau à jetons par joueur), nombre d'arguments, type et bornes de chaque argument. Une requête rejetée est journalisée ; 8 rejets en 60 s expulsent le joueur.
Remotes actuels : `GetServerInfo` (public), `DebugEcho` (Studio uniquement).

## Serveurs par catégorie (Cercles)
- Indice de puissance caché (0 à 100) = 0,5 niveau + 0,3 équipement + 0,2 quêtes ; jamais affiché.
- Catégories : cendre (0), fer (25), argent (50), aube (75), hystérésis de 5 pour éviter les aller-retours.
- Le premier joueur fixe la catégorie du serveur. Un joueur d'une autre catégorie est dirigé vers un serveur de sa catégorie (annuaire MemoryStore `ServerListings`, TTL 90 s, rafraîchi toutes les 30 s) ou vers un serveur réservé neuf.
- Toute erreur MemoryStore ou téléportation laisse le joueur sur place : on ne perd jamais un joueur.
- Taille de serveur 40 : **proposition**, à valider.

## Tests
- `lune run tools/lune/run_tests` : 46 tests de logique pure (schéma, migration, validateurs, cadence, garde des remotes, affectation, registre de sessions), dont une charge légère de 20 000 requêtes.
- Non testé hors Studio (protocole manuel ci-dessous).

## Protocole manuel (Studio, à exécuter par le créateur)
1. Jouer, gagner un niveau de test, quitter, rejouer : les données sont conservées (avec `useLiveStoreInStudio = true` pour un vrai store, sinon store simulé non persistant entre sessions Studio).
2. Test de double connexion : deux serveurs de test, même compte ; le premier doit être expulsé.
3. Appeler `GetServerInfo` 20 fois d'affilée depuis la console client : les appels au-delà de la cadence sont rejetés et audités.
4. Appeler `DebugEcho` avec un texte de 500 caractères : rejet audité.
5. Couper les DataStores (Game Settings, API Services désactivés) : le joueur est expulsé proprement, rien n'est écrit.