# Rapport W17_T3_classements (service de classements, drapeau désactivé)

Documentation d'intégration : `docs/classements_integration.md`. Référence : `docs/rapports_agents/W4_T1_succes_classements.md`.

## 1. Fichiers créés (aucun fichier existant modifié)

- `src/shared/logic/LeaderboardFlow.lua` : logique pure (noms de magasins, file d'écriture, délais, cache, noms affichés).
- `tests/LeaderboardFlow.spec.lua` : 52 tests.
- `src/server/services/LeaderboardService.lua` : OrderedDataStore par classement et semaine ISO, remotes, boucle d'écriture.
- `src/shared/data/remotes/Leaderboards.lua` : remotes `LeaderboardRequest` (fonction, 1/10 s) et `LeaderboardData` (serveur vers client).
- `src/client/controllers/LeaderboardController.lua` : demande et mémorise le dernier top reçu, sans interface.
- `docs/classements_integration.md` : règles, lignes de branchement, points à valider en Studio.
- `docs/rapports_agents/W17_T3_classements.md` : ce rapport.

`src/shared/logic/Leaderboard.lua` (W4_T1) est réutilisé tel quel : `entry`, `top`, `weekKey`, `applyGain`, `shouldRefresh`.

## 2. Comportement

- Drapeau : rien ne démarre sans `features.leaderboards = true`. `LeaderboardService.record` renvoie `inactive` tant que `start()` n'a pas été appelé, donc aucune écriture n'est possible avec le drapeau faux.
- Studio : `record` renvoie `studio` ; la boucle d'écriture ne fait rien ; la lecture reste permise.
- Magasins : `RF_Classement_<classement>_<AAAA-Sww>`, classements `boss_kills`, `harvest`, `craft`.
- Écritures : gains regroupés par paire (joueur, classement) ; au plus une écriture par minute et par paire. Le plafond horaire `Leaderboard.applyGain` est appliqué dans `UpdateAsync`.
- Refus : gain négatif, décimal, NaN, infini, nul ou supérieur à 10 000 ; classement inconnu ; identifiant invalide ; file pleine (500 paires) pour un nouveau joueur.
- Échecs d'écriture : le gain reste en file ; délai de 60 s, puis double, plafonné à 900 s.
- Lecture : top 50, cache 120 s par classement et par semaine. Un magasin indisponible donne un classement vide sans erreur, non mis en cache.
- Noms : `Player.Name` seulement si c'est un pseudo valide (3 à 20 caractères, alphanumériques ou `_`), sinon « Joueur ».
- Remote `LeaderboardRequest(board)` : valide (liste fixe), limité à 1 appel / 10 s, réponse `{ ok, reason? }`. Les lignes arrivent par `LeaderboardData` : `{ board, period, rows = { { rank, name, score } } }`.

## 3. Lignes de branchement à faire par l'orchestrateur

Aucune de ces lignes n'est écrite. L'ordre compte : chaque ligne est indépendante des autres.

1. `src/shared/data/ServerConfig.lua`, dans `features`, après la ligne `worldEvents = false,` :

```lua
		-- Classements hebdomadaires (kills de boss, récolte, artisanat) : à valider en Studio avant activation.
		leaderboards = false,
```

2. `src/shared/data/RemoteDefinitionsExtra.lua`, dans `builders`, après `require("./remotes/WorldEvents") :: any,` :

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

5. Hors de ce lot (`src/server/services/GameEvents.lua`), quand les événements seront branchés : appeler `LeaderboardService.record(player, "boss_kills", 1)`, ou `"harvest"` / `"craft"` selon le cas. Sans effet tant que le drapeau est faux.

Aucune autre modification n'est nécessaire. `DataService.lua` n'est pas modifié (lecture seule : `DataService.get` est utilisé pour vérifier que le profil est chargé).

## 4. Résultats des commandes

- `lune run tools/lune/run_tests LeaderboardFlow` : 52 passés, 0 échoué.
- `luau-lsp analyze` sur les 4 fichiers de source : aucune erreur (le sourcemap a été généré dans le dossier scratchpad, pas dans le dépôt). Sur le spec, seuls les `UnknownGlobal` de TestEZ apparaissent, comme pour tous les specs `--!nocheck`.
- `selene` : 0 erreur, 0 avertissement sur les 5 fichiers.
- `stylua --check` : OK sur les 5 fichiers.

## 5. Limites et points fragiles

- Non validé en Studio : `DataStoreService:GetOrderedDataStore`, `UpdateAsync`, `GetSortedAsync` et `Players:GetNameByUserIdAsync` n'ont pas été exécutés. Le comportement hors ligne (API désactivée en Studio) repose sur un `pcall` et un classement vide.
- Le magasin ne donne pas l'instant d'atteinte d'un score : les égalités se départagent par identifiant, et non par instant comme dans `Leaderboard.lua`.
- Pas de `BindToClose` : un arrêt du serveur fait perdre les gains encore en file (au plus une minute de gains, davantage après un échec d'écriture). Choix délibéré, à confirmer.
- Après un redémarrage, le plafond horaire d'un joueur est appliqué sur la fenêtre complète d'une heure (`UNKNOWN_ELAPSED_SECONDS`), car la date de la dernière écriture n'est pas persistée.
- La boucle d'écriture tourne toutes les 5 s ; une écriture réelle n'a lieu qu'au plus une fois par minute et par paire.
- Le cache des noms est vidé au-delà de 1000 entrées ; le cache des magasins ouverts n'est pas borné et grossit de 3 entrées par semaine (une par classement).
- Aucun écran : `LeaderboardController.latest()` renvoie la dernière liste, à afficher plus tard.
