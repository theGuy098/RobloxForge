# Rapport W10_T2_recompenses (récompense quotidienne, succès, réputation)

Documentation d'intégration : `docs/recompenses_integration.md`.

## 1. Fichiers créés (aucun fichier existant modifié)

- `src/shared/logic/RewardFlow.lua` (pur)
- `tests/RewardFlow.spec.lua`
- `src/server/services/RewardService.lua`
- `src/shared/data/remotes/Rewards.lua`
- `src/client/controllers/RewardController.lua`
- `docs/recompenses_integration.md`
- `docs/rapports_agents/W10_T2_recompenses.md` (ce fichier)

`sourcemap.json` a été régénéré par `rojo sourcemap` (commande prévue par la consigne commune).

## 2. Comportement

- Récompense quotidienne : une réclamation par jour UTC, minuit UTC comme frontière. Un jour manqué fait reculer la série d'un cran sans la remettre à zéro. Le cycle de 7 récompenses reboucle. Une horloge qui recule ou un instant invalide est refusé sans rien modifier. Le serveur seul décide (horloge `RewardService.clock`, par défaut `os.time`).
- L'état quotidien est écrit dans le profil avant l'octroi des écus et des matériaux : une récompense ne peut pas être donnée deux fois.
- Succès : `RewardService.notifyStat(player, statName, delta, key?)` délègue à `Achievements`. Un palier n'est annoncé qu'à son premier franchissement. Un montant négatif, décimal ou NaN est refusé et journalisé. Une métrique inconnue est ignorée sans bruit. Les écus sont accordés via `ProgressionService.grant(player, 0, ecus)`. Chaque palier est poussé au client par `AchievementUnlocked`.
- Réputation : `RewardService.addReputation(player, cityId, source)` délègue à `Reputation` (plafonds journaliers, maximum de points, rang avant/après).
- Client : `RewardController` expose `start`, `getDailyState`, `claimDaily`, `onDailyState`, `onAchievementUnlocked`. Aucune interface. Tous les appels aux remotes et aux callbacks sont protégés par `pcall`.
- Remotes déclarés dans `Rewards.lua` : `DailyRewardClaim` (client vers serveur, sans argument), `DailyRewardState` et `AchievementUnlocked` (serveur vers client).

## 3. Lignes de branchement à faire par l'orchestrateur

Les lignes exactes sont dans `docs/recompenses_integration.md`, sections 1 à 3 :

1. `src/shared/data/RemoteDefinitionsExtra.lua` : ajouter `require("./remotes/Rewards") :: any,` dans `builders`, après Social.
2. `src/server/init.server.lua` :
   - `local RewardService = require(script.services.RewardService)` après l'import de ProgressionService ;
   - `RewardService.pushInitial(player)` dans `PlayerService.onReady` ;
   - `RewardService.forget(player)` dans `PlayerService.onLeaving` ;
   - `RewardService.start()` après `ShopService.start()`.
3. `src/client/init.client.lua` : `local RewardController = require(script.controllers.RewardController)` après ChestController, puis `RewardController.start()` après `ChestController.start()`.

Événements à notifier par les autres services (`statName` et `key`) : tableau complet dans `docs/recompenses_integration.md`, section « Appels à brancher ». Ce sont les métriques de `AchievementData` (294 succès).

## 4. Résultats des commandes

- `lune run tools/lune/run_tests RewardFlow` : 34 passés, 0 échoué (cas couverts : jour manqué, série cassée, double réclamation le même jour, minuit UTC, horloge reculée, plafonds de réputation, succès déjà obtenu non redonné, succès après rechargement de la sauvegarde).
- `stylua --check` : OK sur les 5 fichiers Lua.
- `selene` : 0 erreur, 0 avertissement.
- `luau-lsp analyze` : aucune erreur dans les fichiers source. Les messages `UnknownGlobal` sur `describe`, `it` et `expect` dans la spec viennent du schéma `--!nocheck` partagé, comme le signale déjà le rapport W4. Les messages sur `CraftRecipeCatalog.lua` ne sont pas de mon lot.

## 5. Limites et points fragiles

- Titres et cosmétiques des succès : notifiés au client, mais non persistés. Aucun champ de profil ne les conserve, donc ils sont perdus à la reconnexion. Il faut un champ (ex. `titles`) et une migration du schéma : décision à prendre par l'orchestrateur.
- Réputation : aucun remote client. Le client ne voit pas la réputation tant qu'un remote n'est pas ajouté.
- Atomicité : l'état est écrit avant l'octroi. Si un octroi échoue en cours de route, la récompense est perdue (journalisée), jamais dupliquée. Un matériau refusé n'annule pas les écus déjà accordés.
- Non validé en Studio : `RemoteService`, l'ordre de démarrage des services et les écritures du profil. Seule la logique pure est testée sous Lune.
- Les fichiers `init.server.lua`, `init.client.lua`, `RemoteDefinitionsExtra.lua` et `docs/journal.md` n'ont pas été touchés, conformément à la consigne.
