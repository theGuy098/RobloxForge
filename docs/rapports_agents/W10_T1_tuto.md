# Rapport W10_T1_tuto : service serveur du tutoriel, quête principale et journal

## 1. Fichiers créés (aucun fichier existant modifié)

- `src/shared/logic/QuestFlow.lua` (pur)
- `src/shared/data/remotes/Quests.lua`
- `src/server/services/TutorialService.lua`
- `src/server/services/QuestService.lua`
- `src/client/controllers/QuestController.lua`
- `tests/QuestFlow.spec.lua`
- `docs/quetes_integration.md`
- `docs/rapports_agents/W10_T1_tuto.md`

`sourcemap.json` a été régénéré par `rojo sourcemap` pour les vérifications. Il est généré, pas modifié à la main.

## 2. Comportement

- **Entrée unique** : `QuestService.notify(player, eventName, payload)`. Elle lit le profil, applique
  `QuestFlow.apply`, écrit `data.tutorial` et `data.mainQuest` en une seule passe, accorde les
  récompenses, puis pousse `QuestState` au client.
- **Routage** : les noms `talk`, `reach`, `kill`, `gather`, `craft`, `deliver`, `level` vont à
  l'intrigue (`MainQuest.advance`). Les noms fixes du tutoriel et `zoneEntered:<id>` vont à
  `TutorialPlan`. Tout autre nom est refusé (`unknown_event`).
- **Anti-triche** : le client n'envoie que `TutorialSkip` (`step` ou `tutorial`) et `QuestTrack`
  (identifiant de quête, chaîne vide pour ne plus suivre). Les deux sont validés par `RemoteService`,
  puis contrôlés côté serveur. `TutorialSkip` `step` est refusé avant le délai, et `QuestTrack` refuse une
  quête verrouillée ou terminée.
- **Récompenses non doublées** : une récompense ne vient que d'une transition (étape validée ou quête
  terminée). Un événement répété ne donne rien.
- **Sauvegarde** : `TutorialPlan` garde la même instance par joueur (les délais d'indice en dépendent).
  L'intrigue est reconstruite depuis `data.mainQuest` ; un profil neuf (`index = 0`) démarre au premier
  objectif.
- **Journal** : les entrées sont celles du prologue, reconstruites à chaque fois ; seule la quête suivie
  (`questJournal.tracked`) est stockée.

## 3. Lignes de branchement pour l'orchestrateur (exactes)

1. `src/shared/data/RemoteDefinitionsExtra.lua`, table `builders`, après la ligne de `Social` :
   ```lua
   	require("./remotes/Quests") :: any,
   ```
2. `src/shared/data/ServerConfig.lua`, table `features` : `quests = true,`
3. `src/server/init.server.lua`, après `RemoteService.start(...)` et les `startFeature` existants :
   ```lua
   startFeature("quests", "QuestService", function()
   	return require(script.services.QuestService)
   end)
   ```
4. `src/client/init.client.lua`, avec les autres `startOptional` :
   ```lua
   startOptional("quests", "QuestController", function()
   	return require(script.controllers.QuestController)
   end)
   ```
5. Appels `QuestService.notify` à ajouter dans les services, liste complète dans
   `docs/quetes_integration.md` §3. Notamment : `CombatActionService` (`attacked`, `dodged`),
   `GatherService` (`gathered`, `gather`), `CraftingService` (`crafted`, `craft`), `NpcService`
   (`npcTalked`, `talk`, `deliver`), `MapTeleportService` (`zoneEntered:<id>`, `reach`), `CombatService`
   (`kill`), `ChestService` ou `LootService` (`lootPicked`).

## 4. Résultats des commandes

- `lune run tools/lune/run_tests QuestFlow` : **31 tests passés, 0 échoué**.
- `stylua` appliqué aux 6 fichiers Luau. `selene` : **0 erreur, 0 avertissement**.
- `luau-lsp analyze` : aucune erreur dans mes fichiers sources. Les messages `UnknownGlobal` sur
  `tests/QuestFlow.spec.lua` (`describe`, `it`, `expect`) sont le même bruit que sur tous les specs
  existants, par exemple `tests/TutorialPlan.spec.lua` : c'est la convention TestEZ du dépôt.

## 5. Limites, points fragiles, à valider en Studio

- **Consommables** : la récompense `potion_soin` x2 de l'étape « Parler à un habitant » n'est pas
  accordée. Il n'existe aucune API d'attribution de consommables. Elle est journalisée (`reward_pending`).
  Une API est à créer dans un service d'inventaire, puis à brancher ici.
- **Événements client absents** : `cameraMoved`, `inventoryOpened`, `mapOpened` ne sont relayés par aucun
  remote de la liste demandée. Les étapes « Regarder autour de soi », « Ouvrir l'inventaire » et
  « Ouvrir la carte » ne peuvent donc pas se valider. Il faut un remote dédié et borné, avec contrôle de
  plausibilité côté serveur. La passerelle « passer » (180 s) les débloque entre-temps.
- **Cycle à éviter** : `QuestService` dépend de `ProgressionService`. L'événement `level` doit donc être
  émis depuis l'appelant de `grant`, et non depuis `ProgressionService`.
- **Écart avec le cahier des charges** : `TutorialService` n'expose pas de `notify`. L'entrée unique est
  `QuestService.notify`, pour éviter un cycle de dépendances et une double écriture du profil.
  `TutorialService` ne gère que le cache des machines et l'écriture de `data.tutorial`. Il n'a pas de
  `start()` non plus : le démarrage est fait par `QuestService.start()`.
- **Niveau** : `mainQuest.level` n'est pas sauvegardé ; il vient de `data.level`.
- **Périmètre du journal** : seules les quêtes du prologue. Les quêtes secondaires, périodiques et
  l'intrigue en chapitres (`StoryChapters`, `StoryProgress`) ne sont pas reliées.
- **Lecture des données** : `TutorialData`, `MainQuestData`, `QuestJournal`, `MainQuest`, `TutorialPlan`,
  `StoryProgress` et `DataService` ont été lus en entier. Pour `StoryChapters`, les chapitres 1 et 2 ont
  été lus intégralement ; le reste (chapitres 3 à 6) a été lu en version condensée, sans les libellés ni
  les répliques. Ce module n'est pas utilisé par cette tâche.
- **API existantes utilisées, rien ajouté** : `DataService.get`, `ProgressionService.grant`,
  `ForgeService.addMaterial`, `RemoteService.on` et `push`, `AuditLog.record`. Aucune fonction n'a été
  ajoutée à `DataService`.
- **Non testé en Studio** : remotes, services, contrôleur et heartbeat. Seule la logique pure a été
  exécutée (Lune). Le cadencement réel des `task.wait` et la réception des remotes sont à valider.
