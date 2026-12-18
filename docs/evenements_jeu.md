# Évènements de jeu : branchement de la quête et des succès (W11_T1)

Les services signalent les faits de jeu à `GameEvents.emit(player, nom, charge)`. Ce hub traduit chaque fait
(table pure `shared/logic/GameEventMap`) puis le transmet à `QuestService.notify` (quêtes) et à
`RewardService.notifyStat` (succès).

**Aucun effet tant que les drapeaux sont coupés.** `GameEvents` ne transmet rien si `ServerConfig.features.quests`
(quêtes) ou `ServerConfig.features.rewards` (succès) est à `false`. Les deux sont à `false` aujourd'hui.

## 1. Fichiers

| Fichier | Rôle |
|---|---|
| `src/shared/logic/GameEventMap.lua` | Pur : fait de jeu + charge utile → plan (évènements de quête, succès) ou raison de refus |
| `src/server/services/GameEvents.lua` | Hub : exécute le plan, en `pcall`, drapeaux respectés, services résolus à chaque appel |
| `tests/GameEventMap.spec.lua` | 19 tests |

## 2. Faits émis et leur effet

| Fait (`GameEvents.emit`) | Charge utile | Quêtes | Succès |
|---|---|---|---|
| `monsterKilled` | `target` optionnel (zone) | `kill {target}` si `target` présent | `monsters_killed` +1 |
| `bossKilled` | `target` = identifiant du boss | `kill {target}` | `bosses_killed` +1 ; `boss_killed:<boss>` +1 |
| `resourceGathered` | `target` = matériau, `amount`, `kind` | `gathered` ; `gather {target, amount}` | `materials_gathered` +amount ; `materials_gathered:<catégorie>` +amount |
| `chestOpened` | `target` = identifiant du coffre | `lootPicked` | `chests_opened` +1 |
| `npcConversation` | `target` = identifiant du PNJ | `npcTalked {target}` ; `talk {target}` | `npc_conversations` +1 |
| `itemCrafted` | `target` = objet produit, `amount` (1 par défaut) | `crafted` ; `craft {target, amount}` | `items_crafted` +amount |
| `weaponForged` | aucune | aucune | `weapons_forged` +1 |

Règles de validation : identifiant non vide, 64 caractères au plus ; quantité entière de 1 à 1000 (NaN, décimal
et infini sont refusés). Une charge mal formée est journalisée par `warn`, sans effet.

Correspondance des types de récolte vers les succès : `minerai` vers `mine`, `arbre` vers `coupe`, `herbe` et
`champignon` vers `cueillette`, `champ` vers `champ`. **À valider** : `GatherData` et `AchievementData` ne
partagent pas les mêmes noms.

## 3. Points d'émission (une ligne chacun)

| Service | Fait émis | Condition |
|---|---|---|
| `GatherService.lua` (`onTrigger`) | `resourceGathered` | après `LootService.apply` |
| `ChestService.lua` (`onTrigger`) | `chestOpened` | après le journal `chest_open` |
| `CraftingService.lua` (`CraftRecipe`) | `itemCrafted` | `result.ok` ; cible = sortie de la recette (`output.id`, `output.count`) |
| `ForgeService.lua` (`ForgeFree`) | `weaponForged` | `result.ok` et catégorie non armure (préfixe `armure_`) |
| `NpcService.lua` (`onTalk`) | `npcConversation` | seulement à l'ouverture (une réplique rappelle `NpcTalk` ; le joueur déjà à l'écoute ne recompte pas) |
| `WorldService.lua` (`kill`) | `bossKilled` si boss, sinon `monsterKilled` ; pour un boss, aussi `kill` (W16_T3) | après `ProgressionService.rewardKill` |

Chaque appel est écrit `pcall(GameEvents.emit, player, ...)` et placé après que l'action a réussi.

## 3 bis. Fait « kill » : boss mondial vers WorldEventService (W16_T3)

`GameEvents.emit(player, "kill", { target = bossId })` n'est pas un fait de quête ni de succès : le hub le traite
à part, avant `GameEventMap.plan`, et appelle `WorldEventService.recordKill(bossId, os.time())`. Ainsi la fenêtre du
boss mondial (`docs/evenements_integration.md`) affiche « vaincu ».

- Seul un identifiant présent dans le planning `WorldEventFlow.bosses` est enregistré. Un monstre ordinaire, une
  charge absente ou mal formée, un boss inconnu : rien ne se passe, sans avertissement.
- Ordre des refus (`GameEventMap.worldBossKill`) : `disabled` (drapeau `worldEvents` coupé, qui prime sur tout le
  reste), `no_service` (service absent), `no_boss`, `invalid_payload`, `not_announced`.
- Le service est résolu paresseusement (`script.Parent:FindFirstChild`, `pcall(require)`) seulement si le drapeau est
  activé. L'appel est en `pcall`.
- `WorldService.kill` émet `kill` juste après `bossKilled`, dans la branche boss uniquement (une ligne).
- Drapeau `ServerConfig.features.worldEvents` : toujours `false`. Tant qu'il est coupé, aucun appel n'atteint le service.
- `WorldEventService.recordKill` ignore un identifiant vide ou non textuel, et remplace un instant NaN ou infini par
  l'horloge du service. Une seconde mort enregistrée écrase la première (même créneau : même affichage).

## 4. Non branché (à faire ou à décider)

- **`level`** : non émis. `ProgressionService.grant` a plusieurs appelants (récompenses de quête, succès,
  monstres). Émettre depuis `ProgressionService` créerait le cycle que `docs/quetes_integration.md` §6 interdit.
  Option sans cycle : émettre `level` depuis chaque appelant de `grant` qui reçoit `levelsGained > 0`.
- **`kill` par zone** : les monstres ordinaires n'envoient pas leur zone. L'objectif « abattre dans une zone »
  ne progresse pas tant que `WorldService` ne transmet pas l'identifiant de zone (`spawning.zoneAt`).
- **`zoneEntered` / `reach` / `places_discovered`** : aucun évènement de découverte n'existe dans `PoiService`.
  `MapTeleportService` est réservé aux administrateurs : ce n'est pas une découverte.
- **`GreyboxService`** : tue aussi des monstres, mais n'est pas démarré par `init.server.lua`. Non branché.
- **`potionUsed`, `attacked`, `dodged`, `skillUsed`, `moved`, `itemEquipped`, `deliver`** : hors du périmètre
  de cette tâche (services non listés). `deliver` relève de `NpcService` (débit de l'inventaire) et reste à faire.
- **Identifiant de boss** : `target` = `monster.vfxId`. Le fait `kill` (§3 bis) suppose que `vfxId` vaut un identifiant de `WorldEventFlow.bosses` (`vieux_crabe_roi`, `meunier_fendu`, `cerf_blanc_des_brumes`) : à vérifier en données. Doit correspondre aux identifiants de `AchievementData`
  (`boss_killed:<id>`) et aux cibles de quête. À vérifier en données.
- **Succès de niveau** : `level_reached` n'est pas alimenté (`Achievements.record` additionne, un niveau
  atteint ne s'additionne pas).

## 5. Ce qui reste à valider

- Démarrage : `quests` et `rewards` ne doivent passer à `true` qu'une fois `QuestService` et `RewardService`
  démarrés par `init.server.lua` (lignes de `docs/quetes_integration.md` §4 et `docs/recompenses_integration.md`).
- Non testé en Studio : les `pcall` autour des services, la résolution paresseuse via `require` et les points
  d'émission. Seule la table pure est exécutée sous Lune.
