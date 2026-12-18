# Récompenses : récompense quotidienne, succès, réputation

Ce document décrit le branchement du lot W10_T2. Les modules sont prêts, mais rien n'est encore câblé
dans `init.server.lua` ni `init.client.lua` : l'orchestrateur applique les lignes ci-dessous.

## Fichiers

| Fichier | Rôle |
|---|---|
| `src/shared/logic/RewardFlow.lua` | Logique pure (sans Roblox) : réclamation, aperçu, total des succès, gain de réputation |
| `src/server/services/RewardService.lua` | Applique les résultats au profil et à l'API existante (écus, matériaux) |
| `src/shared/data/remotes/Rewards.lua` | Déclaration des remotes `DailyRewardClaim`, `DailyRewardState`, `AchievementUnlocked` |
| `src/client/controllers/RewardController.lua` | Réception des évènements, callbacks, aucune interface |
| `tests/RewardFlow.spec.lua` | 34 tests (récompense quotidienne, succès, réputation) |

Modules réutilisés sans modification : `DailyReward`, `Achievements`, `AchievementData`, `Reputation`,
`ReputationData`.

## Règles

- Le client n'envoie que l'intention « réclamer » (`DailyRewardClaim`, sans argument). Le serveur choisit le jour,
  le montant et la récompense, à partir de son horloge (`RewardService.clock`, `os.time` par défaut).
- Une seule réclamation par jour UTC. Le minuit UTC est la frontière.
- L'état quotidien est enregistré **avant** l'octroi : une récompense ne peut pas être donnée deux fois.
- Un succès ne se débloque qu'une fois : un palier n'est annoncé que lorsqu'il est franchi pour la première fois.
- La réputation reste plafonnée par ville et par jour (`ReputationData.dailyGainCap`) et bornée à `maxPoints`.

## Lignes de branchement

### 1. `src/shared/data/RemoteDefinitionsExtra.lua`

Dans la table `builders`, après la ligne `require("./remotes/Social") :: any,` :

```lua
	require("./remotes/Rewards") :: any,
```

### 2. `src/server/init.server.lua`

- Après `local ProgressionService = require(script.services.ProgressionService)` :

```lua
local RewardService = require(script.services.RewardService)
```

- Dans `PlayerService.onReady`, après `DestinyService.pushInitial(player)` :

```lua
	RewardService.pushInitial(player)
```

- Dans `PlayerService.onLeaving`, après `SkillService.forget(player)` :

```lua
	RewardService.forget(player)
```

- Après `ShopService.start()` :

```lua
RewardService.start()
```

### 3. `src/client/init.client.lua`

- Après `local ChestController = require(script.controllers.ChestController)` :

```lua
local RewardController = require(script.controllers.RewardController)
```

- Après `ChestController.start()` :

```lua
	RewardController.start()
```

## Appels à brancher par les autres services

Signature : `RewardService.notifyStat(player, statName, delta, key?)`. `statName` est la partie avant le `:`
d'une métrique d'`AchievementData` ; `key` est la partie après (optionnelle).

| `statName` | `key` | Exemple d'émetteur |
|---|---|---|
| `monsters_killed` | — | Mort d'un monstre (CombatService) |
| `bosses_killed` | — | Boss vaincu |
| `boss_killed` | identifiant du boss | Boss vaincu (succès par boss) |
| `boss_solo_kill`, `boss_party_kill`, `boss_final_blow`, `boss_fast_kill`, `boss_loot`, `boss_phases_cleared`, `boss_attempts`, `boss_deaths`, `boss_damage`, `boss_dodges`, `boss_comeback` | identifiant du boss | BossPhaseService |
| `zone_monsters_killed`, `zone_elite_kills`, `zone_night_kills`, `zone_deaths`, `zone_gold_earned`, `zone_materials_gathered`, `zone_wildlife_seen`, `zone_quests_done`, `zone_points_visited`, `zone_discovered`, `zone_chests_opened`, `zone_distance_walked` | identifiant de zone (`zone_sylve_grise`…) | Services de combat, monde, quêtes |
| `damage_dealt`, `damage_taken`, `deaths`, `combo_hits`, `parries`, `perfect_dodges` | — | CombatService |
| `materials_gathered` | `mine`, `coupe`, `cueillette`, `champ` | GatherService |
| `quests_done`, `main_quests_done`, `npc_conversations`, `poi_reached`, `places_discovered`, `towns_visited` | — | Quêtes, PNJ, points d'intérêt |
| `items_crafted`, `consumables_crafted`, `weapons_forged`, `weapons_owned`, `legendary_items`, `forge_level_reached`, `skill_level_reached`, `level_reached` | — | Forge, artisanat, progression |
| `chests_opened`, `books_obtained`, `class_chosen`, `intro_seen`, `party_joined`, `guild_joined` | — | Coffres, classes, groupes |
| `shop_purchases`, `market_sales`, `gold_earned`, `cities_allied`, `destiny_xp`, `armor_pieces_worn`, `species_seen`, `distance_walked` | — | Boutiques, marché, réputation, destin |

Un `statName` qui n'est pas une métrique d'`AchievementData` est ignoré sans bruit (cas normal).
Un montant négatif, décimal ou NaN est journalisé et refusé.

### Progression des succès (W12_T2)

Le remote serveur vers client `AchievementProgress` envoie `{ entries = { { id, current, target, obtained }, … } }` :

- `current` : progression exacte du succès ; `target` : seuil du prochain palier (ou du dernier, si tout est acquis) ;
  `obtained` : au moins un palier franchi.
- Envoi à la connexion (dans `RewardService.pushInitial`), puis après chaque statistique acceptée
  (`RewardService.notifyStat`). La liste est bornée à 300 entrées.
- Cadence : au plus un envoi toutes les 2 secondes par joueur (`QuestFlow.ACHIEVEMENT_PUSH_INTERVAL`). Un changement
  pendant ce délai n'est pas perdu : un envoi unique est programmé à l'échéance et lit l'état à ce moment-là.
- Côté client, `RewardController.getAchievementProgress()` renvoie la table par identifiant, et
  `RewardController.onAchievementProgress(callback)` s'abonne aux envois. Sans ce remote (ancien serveur), la table reste vide.

Le remote `AchievementProgress` est déclaré dans `src/shared/data/remotes/Rewards.lua`, déjà branché via
`RemoteDefinitionsExtra` : aucune ligne de branchement supplémentaire n'est nécessaire pour ce point.

Réputation : `RewardService.addReputation(player, cityId, source)`, avec `source` parmi `quest`, `delivery`,
`monster` (voir `ReputationData.gains`) et `cityId` parmi `ReputationData.cities`.

## Points à valider

- Les titres et les cosmétiques des succès sont notifiés au client, mais **ne sont pas persistés** : aucun champ
  de profil ne les conserve. Il faut un champ (ex. `titles`) dans une migration du schéma, décision à prendre.
- L'octroi des écus passe par `ProgressionService.grant(player, 0, ecus)`, qui pousse déjà `StateChanged`.
- Non validé en Studio : `RemoteService` et l'ordre de démarrage des services. Seule la logique pure est testée sous Lune.
