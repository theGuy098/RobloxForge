# Classements : branchement (désactivé par défaut)

Service de classements hebdomadaires (kills de boss, récolte, artisanat). Il est livré **inactif** :
rien ne démarre et aucune écriture n'est possible tant que le drapeau `features.leaderboards` est faux.
Le drapeau reste à `false` jusqu'à validation en Studio.

## Composants

| Fichier | Rôle |
|---|---|
| `src/shared/logic/Leaderboard.lua` | Entrées, fusion, tri, rang, semaine ISO UTC, plafond horaire (W4_T1, inchangé) |
| `src/shared/logic/LeaderboardFlow.lua` | Logique pure : noms de magasins, file d'écriture, délais, cache, noms affichés |
| `src/server/services/LeaderboardService.lua` | Appels `DataStoreService` (OrderedDataStore), remotes, boucle d'écriture |
| `src/shared/data/remotes/Leaderboards.lua` | Remotes `LeaderboardRequest` (fonction) et `LeaderboardData` (serveur vers client) |
| `src/client/controllers/LeaderboardController.lua` | Demande et mémorise le dernier top reçu (sans interface) |

## Règles

- **Magasins** : un OrderedDataStore par classement et par semaine ISO, nommé `RF_Classement_<classement>_<AAAA-Sww>`
  (par exemple `RF_Classement_boss_kills_2026-S51`). Aucun nom ne contient de donnée personnelle.
- **Classements connus** : `LeaderboardFlow.BOARDS` (`boss_kills`, `harvest`, `craft`). Toute autre valeur est refusée.
- **Écritures** : gains regroupés par joueur et par classement ; au plus une écriture par minute et par paire.
  Un gain nul, négatif, décimal, NaN, infini ou supérieur à 10 000 en un appel est refusé.
- **Plafond anti-triche** : `Leaderboard.applyGain` est appliqué dans la fonction `UpdateAsync`, sur la valeur
  la plus récente du magasin. Sans instant précédent connu, la fenêtre d'une heure s'applique.
- **Reprise sur échec** : le gain reste en file ; le délai double à chaque échec (60 s, 120 s, ... 15 min au plus).
  La file est bornée à 500 paires : un nouveau joueur est alors refusé (`queue_full`).
- **Lecture** : top 50, mis en cache 120 s par classement et par semaine. Un magasin indisponible renvoie un
  classement vide, sans erreur, et n'est pas mis en cache.
- **Noms** : le `Player.Name` est affiché seulement s'il a la forme d'un pseudo (3 à 20 caractères, lettres, chiffres
  ou tirets bas) ; sinon « Joueur ».
- **Studio** : aucune écriture (`record` renvoie `studio`). La lecture reste permise.
- **Remotes** : `LeaderboardRequest` est limité à 1 appel par 10 s. Le client ne redemande pas un classement
  plus d'une fois par minute (`Leaderboard.config.minRefreshSeconds`).

## Lignes à brancher (par l'orchestrateur)

Ces lignes ne sont **pas** écrites dans les fichiers partagés. Elles doivent être ajoutées dans l'ordre indiqué.

1. `src/shared/data/ServerConfig.lua`, dans `features`, après la ligne `worldEvents` :

   ```lua
   		-- Classements hebdomadaires (kills de boss, récolte, artisanat) : à valider en Studio avant activation.
   		leaderboards = false,
   ```

2. `src/shared/data/RemoteDefinitionsExtra.lua`, dans la table `builders`, après `require("./remotes/WorldEvents") :: any,` :

   ```lua
   	require("./remotes/Leaderboards") :: any,
   ```

3. `src/server/init.server.lua`, après le bloc `startFeature("worldEvents", "WorldEventService", ...)` :

   ```lua
   startFeature("leaderboards", "LeaderboardService", function()
   	return require(script.services.LeaderboardService)
   end)
   ```

4. `src/client/init.client.lua`, après le second bloc `startOptional("worldEvents", "WorldEventBanner", ...)` :

   ```lua
   	startOptional("leaderboards", "LeaderboardController", function()
   		return require(script.controllers.LeaderboardController)
   	end)
   ```

5. Plus tard, quand les événements de jeu seront branchés (`src/server/services/GameEvents.lua`, hors de ce lot) :

   ```lua
   LeaderboardService.record(player, "boss_kills", 1)  -- kill de boss
   ```

   `record` renvoie `false, "inactive"` tant que le service n'est pas démarré : un appel prématuré est sans effet.

## Vérifications à faire en Studio

- L'accès à DataStoreService est autorisé (le serveur de test ne peut pas le vérifier).
- `GetOrderedDataStore`, `UpdateAsync` et `GetSortedAsync` se comportent comme attendu sur des clés réelles.
- `Players:GetNameByUserIdAsync` renvoie bien le nom pour les joueurs du top.
- Le délai de 5 s de la boucle d'écriture et le cache de 120 s sont acceptables pour le jeu.

## Limites connues

- Le magasin ne donne pas l'instant d'atteinte d'un score : les égalités se départagent par identifiant (et non par
  l'instant, comme dans `Leaderboard.lua`).
- Un arrêt du serveur fait perdre les gains encore en file (une minute de gains par joueur au plus, davantage après un échec d'écriture). Aucun
  `BindToClose` n'est prévu : le classement n'est pas une récompense, et l'arrêt doit rester rapide.
- Un gain reçu pendant une écriture en cours est conservé pour la fois suivante (voir `markWritten`).
