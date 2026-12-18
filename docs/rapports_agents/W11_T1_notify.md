# Rapport W11_T1_notify : évènements de jeu vers la quête et les succès

Documentation d'intégration : `docs/evenements_jeu.md`.

## 1. Fichiers

Créés :
- `src/shared/logic/GameEventMap.lua` (pur)
- `src/server/services/GameEvents.lua` (hub serveur)
- `tests/GameEventMap.spec.lua` (19 tests)
- `docs/evenements_jeu.md`
- `docs/rapports_agents/W11_T1_notify.md` (ce fichier)

Modifiés (ajouts seulement : une ligne `require` et une ou deux lignes `pcall(GameEvents.emit, ...)`) :

| Fichier | Lignes ajoutées | Point d'émission |
|---|---|---|
| `src/server/services/GatherService.lua` | require `GameEvents` ; emit `resourceGathered` après `LootService.apply` | `onTrigger` |
| `src/server/services/ChestService.lua` | require ; emit `chestOpened` après le journal `chest_open` | `onTrigger` |
| `src/server/services/CraftingService.lua` | require ; fonction locale `outputOf` ; emit `itemCrafted` si `result.ok` | handler `CraftRecipe` |
| `src/server/services/ForgeService.lua` | require ; `forgeFree` capturé dans `result`, emit `weaponForged` si ok et non armure | handler `ForgeFree` |
| `src/server/services/NpcService.lua` | require ; emit `npcConversation` à l'ouverture seulement | `onTalk` |
| `src/server/services/WorldService.lua` | require ; emit `bossKilled` ou `monsterKilled` | `kill` |

Aucun fichier de la liste interdite n'a été touché (`init.*.lua`, `default.project.json`, `RemoteDefinitions.lua`,
`journal.md`). `ProgressionService.lua` n'est pas modifié (voir §5, `level`).

## 2. Comportement

- `GameEventMap.plan(nom, charge)` est pur. Il renvoie les évènements de quête (nom + charge) et les succès
  (statistique, clé optionnelle, delta), ou `nil` avec `unknown_event` / `invalid_payload`.
- `GameEvents.emit(player, nom, charge)` appelle le plan. Il transmet les évènements de quête à
  `QuestService.notify`, puis les succès à `RewardService.notifyStat`, chacun dans son propre `pcall`.
- Drapeaux : rien n'est transmis si `ServerConfig.features.quests` ou `features.rewards` est à `false`. Les deux
  sont à `false` aujourd'hui, donc le hub est sans effet.
- Les services sont résolus à chaque appel (`script.Parent:FindFirstChild` puis `pcall(require)`). Il n'y a donc
  aucun `require` de QuestService ou RewardService au chargement, et aucun cycle de dépendance.
- Chaque appel dans les services est `pcall(GameEvents.emit, ...)`, placé après le succès de l'action. Aucune
  ligne de logique existante n'a changé.

## 3. Lignes de branchement à faire par l'orchestrateur

Aucune ligne dans `init.server.lua` ni `init.client.lua` n'est nécessaire pour GameEvents. Les services l'importent
directement.

Pour activer, dans l'ordre de `docs/quetes_integration.md` §4 et `docs/recompenses_integration.md` :
1. `QuestService` et `RewardService` branchés et démarrés dans `init.server.lua`.
2. `src/shared/data/ServerConfig.lua` : `quests = true,` puis `rewards = true,` (après validation en Studio).

## 4. Résultats des commandes

- `lune run tools/lune/run_tests GameEventMap` : **19 passés, 0 échoué**.
- Filtres de non-régression : `Integration` 122 passés (6 fichiers), `Crafting` 14, `Forge` 21, `Npc` 75 (5 fichiers),
  `GatherPlan` 3, `ChestPlan` 6, `QuestFlow` 31, `RewardFlow` 34. Aucun échec.
- `stylua --check` : OK sur les 9 fichiers touchés (`GameEventMap.lua`, `GameEvents.lua`, le spec, et les 6 services).
  `stylua` n'a reformaté que mes propres lignes.
- `selene` : **0 erreur**. Sur mes fichiers, 0 avertissement pour `GameEvents.lua` et `GameEventMap.lua`.
  Un avertissement préexistant, hors de mon ajout : `GatherService.lua:19`, `ForgeService` importé et inutilisé.
  Un autre avertissement préexistant dans `WorldService.lua` (ombre de `position`), non modifié par moi.
- `luau-lsp analyze` : aucune erreur dans les fichiers touchés (hors bruit `Catalog.lua`).

## 5. Limites, points fragiles, à valider en Studio

- **`level` non émis.** `ProgressionService.grant` a plusieurs appelants. Émettre depuis `ProgressionService` créerait
  le cycle interdit par `docs/quetes_integration.md` §6. Option sans cycle : émettre depuis chaque appelant de `grant`
  qui reçoit `levelsGained > 0`. Non fait, à décider.
- **Objectif « abattre dans une zone »** : les monstres ordinaires n'envoient pas leur zone. Seuls les boss envoient
  `kill` avec un identifiant (`monster.vfxId`), à vérifier contre `AchievementData` et `MainQuestData`.
- **Découverte de lieu (`zoneEntered`, `reach`, `places_discovered`)** : pas de déclencheur de découverte dans `PoiService`.
  `MapTeleportService` est réservé aux administrateurs. Non branché.
- **Craft** : la cible est la sortie de la recette (`recipe.output.id`), ce qui correspond aux objectifs `craft`
  de `MainQuestData` (ex. `lingot_fer`).
- **Récolte** : la correspondance type de récolte vers catégorie de succès (`minerai` vers `mine`, etc.) est une
  hypothèse. À valider.
- **PNJ** : un seul émetteur à l'ouverture. Un joueur qui rouvre la conversation sans quitter la zone d'écoute ne
  recompte pas ; le comportement exact dépend de `listeners` et de la libération (`release`).
- **Deliver** (`NpcService`, débit d'inventaire) et potions non branchés.
- **Non testé en Studio** : résolution paresseuse des services, `pcall`, et tous les points d'émission. Seule la table
  pure est exécutée sous Lune. Les services ne sont vérifiés que par stylua, selene et luau-lsp.
- **Concurrence** : `WorldService.lua` contient des modifications d'un autre agent (`BalanceTuningApply`). Je n'y ai ajouté
  que mes lignes, et je n'ai pas touché au reste.
