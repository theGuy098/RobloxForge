# Synchronisation Studio / dépôt (contrôle du 2026-12-13)

Comparaison des scripts de la place Studio « Orrevane » (en Play, datamodel Server, lecture seule) avec les fichiers de `src/` (source de vérité de Rojo, `default.project.json`). Méthode : taille en octets et hash djb2 (`h = h*33 + octet` modulo 2^32, départ 5381) calculés côté Studio (`Script.Source`) et côté dépôt (fichiers lus en binaire, CRLF converti en LF).

## Résultat

- Scripts Studio contrôlés : **208** (Shared 128, Server 30 dont le Script `Server`, Client 50 dont le LocalScript `Client`).
- **Identiques : 203**
- **Différents : 4** (`RemoteDefinitions`, `Server`, `NpcService`, `Client`) : dans les 4 cas **le dépôt est le plus récent** (voir ci-dessous).
- **Studio seulement : 1** (`StarterPlayerScripts.Client.ui.Minimap`).
- **Dépôt seulement : 2** (`src/shared/logic/MapAdmin.lua`, `src/server/services/MapTeleportService.lua`) : à pousser vers Studio, rien à sauver.

`MovementController` (l'esquive posée seulement dans Studio, d'après le journal) est désormais **identique** au dépôt : rien à sauver.

## Exports de sauvegarde

Rien dans `src/` n'a été écrasé. Les versions Studio qui n'ont pas d'équivalent à jour dans le dépôt sont copiées sous `backups/studio_export/` (même chemin relatif que dans `src/`). Chaque copie a été vérifiée : taille et hash identiques à ceux relevés dans Studio.

| Copie | Contenu Studio | Hash Studio |
|---|---|---|
| `backups/studio_export/src/client/ui/Minimap.lua` | Minimap complète (19 613 octets), **absente du dépôt** | 2211032141 |
| `backups/studio_export/src/shared/data/RemoteDefinitions.lua` | version Studio (commentaire de `MapTeleport` plus court) | 1321782142 |
| `backups/studio_export/src/server/init.server.lua` | version Studio (sans `MapTeleportService`) | 3569171347 |
| `backups/studio_export/src/client/init.client.lua` | version Studio (**avec** `require(script.ui.Minimap)` et `Minimap.start()`) | 715610334 |
| `backups/studio_export/src/server/services/NpcService.lua` | version Studio (avec le gestionnaire `onMapTeleport` intégré) | 1508267770 |

## Scripts différents

| Script | Différence | Le plus récent |
|---|---|---|
| `Shared.data.RemoteDefinitions` | une ligne de commentaire (remote `MapTeleport` : le dépôt ajoute « vérifié côté serveur ») | dépôt (trivial) |
| `Server` (`init.server.lua`) | le dépôt ajoute `require(script.services.MapTeleportService)` et `MapTeleportService.start()` | dépôt |
| `Server.services.NpcService` | Studio contient 23 lignes en plus : `MAP_ADMIN = "rip_azeri098"`, `onMapTeleport` et `RemoteService.on("MapTeleport", onMapTeleport)`. Le dépôt a déplacé cette logique dans `MapTeleportService` (même remote, un seul gestionnaire) | dépôt |
| `Client` (`init.client.lua`) | Studio contient `local Minimap = require(script.ui.Minimap)` et `Minimap.start()`, absents du dépôt | **Studio** (le dépôt n'a pas encore la Minimap) |

Attention : si les deux gestionnaires `MapTeleport` coexistaient (ancien dans `NpcService`, nouveau dans `MapTeleportService`), `RemoteService.on` serait appelé deux fois pour le même remote. Le dépôt n'a que le nouveau : c'est correct.

## Studio seulement

- `StarterPlayer.StarterPlayerScripts.Client.ui.Minimap` : carte circulaire, vue aérienne du continent, zoom, glisser, téléportation admin par clic droit (appelle le remote `MapTeleport`, nom d'administrateur codé en dur dans le client aussi). Copie dans `backups/studio_export/src/client/ui/Minimap.lua`. Le fichier `src/client/ui/Minimap.lua` est réservé à un autre agent : à créer à partir de cette copie ou de sa propre version, avec les deux lignes correspondantes dans `src/client/init.client.lua`.

## Dépôt seulement

- `src/shared/logic/MapAdmin.lua`
- `src/server/services/MapTeleportService.lua`

## Contrôles demandés

**(a) Cooldown d'esquive.** `MovementController` ne contient plus de `DASH_COOLDOWN` (il ne gère que sprint 26 et marche 16 ; l'esquive est dans `controllers/combat/CombatController`, côté serveur dans `CombatActionService`). Le cooldown réel est `Balance.dodge.cooldown = 1.2` s (`src/shared/data/combat/Balance.lua` ligne 146, identique dans Studio), contre **0,7 s** dans la feuille de route : **écart de 0,5 s**, à trancher (changer `Balance.dodge.cooldown` ou la feuille de route).

**(b) `ServerStorage.AssistantWork`** (8 modules, rien supprimé) : `MaterialDataDraft`, `WeaponCatalogDraft`, `RecipeDataDraft`, `CraftRecipeDataDraft`, `ConsumableDataDraft`, `MonsterDataDraft`, `StringsDraft`, `Journal`. Hors Rojo, donc perdus seulement si la place est remplacée ; ce sont des brouillons.
**`ServerStorage.Tests`** (40 specs + `support.Loader`) : géré par Rojo (`tests/`). Le dépôt a en plus `MapAdmin.spec` ; contrôle fin non fait.
Autres enfants de `ServerStorage` hors Rojo : `Brechemoulin` (Model, 1 294 descendants), `Assets` (Folder, 644), `06_plan_artistique_et_monde` (StringValue), `Baseplate`, `SpawnLocation`. `Docs` (20) et `DevPackages` (19) sont gérés par Rojo.

**(c) Instances non-script sans source dans le dépôt** (hors Rojo, à ne pas perdre ; la place est la seule source) :

- `ReplicatedStorage.WeaponVisuals` (2 209 descendants, 324 armes, modèles Blender importés) et `ReplicatedStorage.MonsterVisuals` (391, 66 monstres) : aucun fichier source dans le dépôt (les modèles viennent de `art/blender/` via import).
- `ReplicatedStorage.Remotes` (50 remotes) : créés au démarrage par `RemoteService` d'après `RemoteDefinitions` ; `FinisherGhosts` (vide).
- `Workspace.World` (10 885 descendants, continent et villes) et `Workspace.ArsenalReserve` (2 209) : `World` est lu par `init.server.lua` ; à vérifier s'il est généré par script ou posé à la main. `Workspace.Greybox`, `Cities`, `Continent`, `HighVillages`, `Bridges`, `Npcs`, `MarcheVilles` sont probablement créés à l'exécution par les services (Studio était en Play), donc non fiables comme inventaire.
- `Workspace.Terrain` : terrain sculpté, non versionné.

## Risques

1. **`rojo serve` / synchronisation vers Studio supprimerait la Minimap** de Studio (script absent de `src/`) et ses deux lignes dans `Client`. Sauvegardée ici, mais il faut la remettre dans `src/` avant.
2. Le dépôt contient du travail récent non encore dans Studio (journal : combat M1/charge/cône, monstres, PNJ, marche des PNJ, arbres), noté « non vérifié, interrompu ». Une synchronisation vers Studio l'y pousse sans contrôle (stylua, selene, luau-lsp, tests).
3. `MapTeleportService` et `MapAdmin` n'existent pas dans Studio : si seul `NpcService` (version dépôt) est poussé sans `MapTeleportService`, le remote `MapTeleport` n'a plus de gestionnaire.
4. Les modèles `WeaponVisuals`, `MonsterVisuals`, `Brechemoulin`, `Assets`, le terrain et `Workspace.World` n'ont pas de source dans le dépôt : ne jamais faire « Écraser la place » ; la place publiée (version 61) est la seule copie.
5. `docs_studio/` est synchronisé par Rojo vers `ServerStorage.Docs` : les `.lua` de `backups/studio_export/` deviendront des ModuleScripts sous `ServerStorage.Docs.studio_export` (inoffensifs, jamais requis, mais ils ajoutent du bruit). Déplacer ou ignorer ce dossier avant la prochaine synchronisation si ce n'est pas voulu. `tools/sync_docs.py` ne supprime que les `*.txt` de premier niveau et n'y touche pas.
6. Nom d'administrateur `rip_azeri098` codé en dur dans la Minimap Studio et l'ancien `NpcService` (la version dépôt passe par `MapAdmin`).

## Marche à suivre recommandée avant de relancer Rojo

1. Sauvegarder la place telle quelle (`save_place` ou copie locale du `.rbxl`) avant toute synchronisation.
2. Créer `src/client/ui/Minimap.lua` depuis `backups/studio_export/src/client/ui/Minimap.lua` (ou la version de l'autre agent), puis ajouter `local Minimap = require(script.ui.Minimap)` et `Minimap.start()` (après `Hud.start()`) dans `src/client/init.client.lua`.
3. Aligner l'administrateur de la Minimap sur `MapAdmin` (plus de nom codé en dur côté client si possible).
4. Lancer stylua, selene, luau-lsp et les tests (`tests/`) ; corriger les 2 échecs PNJ connus.
5. Décider du cooldown d'esquive (1,2 s ou 0,7 s).
6. Relancer ce contrôle (même méthode de hash) : il ne doit rester que des « identiques ».
7. Seulement alors lancer `rojo serve` et connecter Studio ; en cas de doute, utiliser le mode « sync one-way depuis Studio » ou ne connecter qu'une place copie.

## Tableau complet des scripts Studio

| Script Studio | Type | Taille | État | Fichier du dépôt |
|---|---|---|---|---|
| `ReplicatedStorage.Shared.types` | ModuleScript | 79 | identique | `src/shared/types/init.lua` |
| `ReplicatedStorage.Shared.data.ProjectStatus` | ModuleScript | 2192 | identique | `src/shared/data/ProjectStatus.lua` |
| `ReplicatedStorage.Shared.data.PlayerDefaults` | ModuleScript | 1212 | identique | `src/shared/data/PlayerDefaults.lua` |
| `ReplicatedStorage.Shared.data.ServerConfig` | ModuleScript | 2122 | identique | `src/shared/data/ServerConfig.lua` |
| `ReplicatedStorage.Shared.data.RemoteDefinitions` | ModuleScript | 11013 | **différent** | `src/shared/data/RemoteDefinitions.lua` |
| `ReplicatedStorage.Shared.data.ProgressionData` | ModuleScript | 2369 | identique | `src/shared/data/ProgressionData.lua` |
| `ReplicatedStorage.Shared.data.Strings` | ModuleScript | 17234 | identique | `src/shared/data/Strings.lua` |
| `ReplicatedStorage.Shared.data.ClassData` | ModuleScript | 11371 | identique | `src/shared/data/ClassData.lua` |
| `ReplicatedStorage.Shared.data.CombatConfig` | ModuleScript | 1736 | identique | `src/shared/data/CombatConfig.lua` |
| `ReplicatedStorage.Shared.data.EquipmentData` | ModuleScript | 2021 | identique | `src/shared/data/EquipmentData.lua` |
| `ReplicatedStorage.Shared.data.RecipeData` | ModuleScript | 2742 | identique | `src/shared/data/RecipeData.lua` |
| `ReplicatedStorage.Shared.data.WeaponCatalog` | ModuleScript | 15476 | identique | `src/shared/data/WeaponCatalog.lua` |
| `ReplicatedStorage.Shared.data.MaterialData` | ModuleScript | 829 | identique | `src/shared/data/MaterialData.lua` |
| `ReplicatedStorage.Shared.data.ConsumableData` | ModuleScript | 954 | identique | `src/shared/data/ConsumableData.lua` |
| `ReplicatedStorage.Shared.data.CraftRecipeData` | ModuleScript | 3185 | identique | `src/shared/data/CraftRecipeData.lua` |
| `ReplicatedStorage.Shared.data.CraftingData` | ModuleScript | 919 | identique | `src/shared/data/CraftingData.lua` |
| `ReplicatedStorage.Shared.data.WorldData` | ModuleScript | 806 | identique | `src/shared/data/WorldData.lua` |
| `ReplicatedStorage.Shared.data.ContinentData` | ModuleScript | 5177 | identique | `src/shared/data/ContinentData.lua` |
| `ReplicatedStorage.Shared.data.BuildingKit` | ModuleScript | 41425 | identique | `src/shared/data/BuildingKit.lua` |
| `ReplicatedStorage.Shared.data.MarketData` | ModuleScript | 2913 | identique | `src/shared/data/MarketData.lua` |
| `ReplicatedStorage.Shared.data.NpcData` | ModuleScript | 16436 | identique | `src/shared/data/NpcData.lua` |
| `ReplicatedStorage.Shared.data.SkillData` | ModuleScript | 21958 | identique | `src/shared/data/SkillData.lua` |
| `ReplicatedStorage.Shared.data.Bestiary` | ModuleScript | 35438 | identique | `src/shared/data/Bestiary.lua` |
| `ReplicatedStorage.Shared.data.SideQuestData` | ModuleScript | 7209 | identique | `src/shared/data/SideQuestData.lua` |
| `ReplicatedStorage.Shared.data.MonsterAIData` | ModuleScript | 1973 | identique | `src/shared/data/MonsterAIData.lua` |
| `ReplicatedStorage.Shared.data.MarketStrings` | ModuleScript | 3654 | identique | `src/shared/data/MarketStrings.lua` |
| `ReplicatedStorage.Shared.data.NpcLines` | ModuleScript | 50694 | identique | `src/shared/data/NpcLines.lua` |
| `ReplicatedStorage.Shared.data.ArmorVfx` | ModuleScript | 7518 | identique | `src/shared/data/ArmorVfx.lua` |
| `ReplicatedStorage.Shared.data.SkillVfx` | ModuleScript | 15194 | identique | `src/shared/data/SkillVfx.lua` |
| `ReplicatedStorage.Shared.data.WeaponVfx` | ModuleScript | 26024 | identique | `src/shared/data/WeaponVfx.lua` |
| `ReplicatedStorage.Shared.data.MonsterVfx` | ModuleScript | 12678 | identique | `src/shared/data/MonsterVfx.lua` |
| `ReplicatedStorage.Shared.data.NpcModules` | ModuleScript | 20101 | identique | `src/shared/data/NpcModules.lua` |
| `ReplicatedStorage.Shared.data.FinisherData` | ModuleScript | 1808 | identique | `src/shared/data/FinisherData.lua` |
| `ReplicatedStorage.Shared.data.BridgeData` | ModuleScript | 566 | identique | `src/shared/data/BridgeData.lua` |
| `ReplicatedStorage.Shared.data.SfxData` | ModuleScript | 14622 | identique | `src/shared/data/SfxData.lua` |
| `ReplicatedStorage.Shared.data.MapLayout` | ModuleScript | 7811 | identique | `src/shared/data/MapLayout.lua` |
| `ReplicatedStorage.Shared.data.ShopfrontData` | ModuleScript | 10776 | identique | `src/shared/data/ShopfrontData.lua` |
| `ReplicatedStorage.Shared.data.TerrainStyle` | ModuleScript | 1768 | identique | `src/shared/data/TerrainStyle.lua` |
| `ReplicatedStorage.Shared.data.NpcMarcheData` | ModuleScript | 5349 | identique | `src/shared/data/NpcMarcheData.lua` |
| `ReplicatedStorage.Shared.data.combat.Rig` | ModuleScript | 2983 | identique | `src/shared/data/combat/Rig.lua` |
| `ReplicatedStorage.Shared.data.combat.Keys` | ModuleScript | 745 | identique | `src/shared/data/combat/Keys.lua` |
| `ReplicatedStorage.Shared.data.combat.Balance` | ModuleScript | 6635 | identique | `src/shared/data/combat/Balance.lua` |
| `ReplicatedStorage.Shared.data.combat.Themes` | ModuleScript | 5849 | identique | `src/shared/data/combat/Themes.lua` |
| `ReplicatedStorage.Shared.data.combat.Categories` | ModuleScript | 3169 | identique | `src/shared/data/combat/Categories.lua` |
| `ReplicatedStorage.Shared.data.combat.Bricks` | ModuleScript | 21298 | identique | `src/shared/data/combat/Bricks.lua` |
| `ReplicatedStorage.Shared.data.combat.moves.epees` | ModuleScript | 8403 | identique | `src/shared/data/combat/moves/epees.lua` |
| `ReplicatedStorage.Shared.data.combat.moves.dagues` | ModuleScript | 8510 | identique | `src/shared/data/combat/moves/dagues.lua` |
| `ReplicatedStorage.Shared.data.combat.moves.lances` | ModuleScript | 7334 | identique | `src/shared/data/combat/moves/lances.lua` |
| `ReplicatedStorage.Shared.data.combat.moves.haches` | ModuleScript | 6036 | identique | `src/shared/data/combat/moves/haches.lua` |
| `ReplicatedStorage.Shared.data.combat.moves.arcs` | ModuleScript | 5153 | identique | `src/shared/data/combat/moves/arcs.lua` |
| `ReplicatedStorage.Shared.data.combat.moves.common` | ModuleScript | 9842 | identique | `src/shared/data/combat/moves/common.lua` |
| `ReplicatedStorage.Shared.data.combat.moves.batons` | ModuleScript | 7275 | identique | `src/shared/data/combat/moves/batons.lua` |
| `ReplicatedStorage.Shared.data.combat.moves.masses` | ModuleScript | 6470 | identique | `src/shared/data/combat/moves/masses.lua` |
| `ReplicatedStorage.Shared.data.combat.moves.fleaux` | ModuleScript | 8636 | identique | `src/shared/data/combat/moves/fleaux.lua` |
| `ReplicatedStorage.Shared.data.combat.moves.arbaletes` | ModuleScript | 4975 | identique | `src/shared/data/combat/moves/arbaletes.lua` |
| `ReplicatedStorage.Shared.data.monstres.apparence` | ModuleScript | 1056 | identique | `src/shared/data/monstres/apparence.lua` |
| `ReplicatedStorage.Shared.data.monstres.catalogue` | ModuleScript | 29314 | identique | `src/shared/data/monstres/catalogue.lua` |
| `ReplicatedStorage.Shared.data.monstres.equilibrage` | ModuleScript | 2583 | identique | `src/shared/data/monstres/equilibrage.lua` |
| `ReplicatedStorage.Shared.data.monstres.performance` | ModuleScript | 1300 | identique | `src/shared/data/monstres/performance.lua` |
| `ReplicatedStorage.Shared.data.monstres.rigs` | ModuleScript | 25215 | identique | `src/shared/data/monstres/rigs.lua` |
| `ReplicatedStorage.Shared.data.monstres.squelettes` | ModuleScript | 3115 | identique | `src/shared/data/monstres/squelettes.lua` |
| `ReplicatedStorage.Shared.data.monstres.types` | ModuleScript | 3982 | identique | `src/shared/data/monstres/types.lua` |
| `ReplicatedStorage.Shared.data.monstres.apparences.antique_couronne` | ModuleScript | 4118 | identique | `src/shared/data/monstres/apparences/antique_couronne.lua` |
| `ReplicatedStorage.Shared.data.monstres.apparences.brume_noire` | ModuleScript | 2820 | identique | `src/shared/data/monstres/apparences/brume_noire.lua` |
| `ReplicatedStorage.Shared.data.monstres.apparences.cendres_vives` | ModuleScript | 3764 | identique | `src/shared/data/monstres/apparences/cendres_vives.lua` |
| `ReplicatedStorage.Shared.data.monstres.apparences.champs_de_sel` | ModuleScript | 3004 | identique | `src/shared/data/monstres/apparences/champs_de_sel.lua` |
| `ReplicatedStorage.Shared.data.monstres.apparences.col_noir` | ModuleScript | 3571 | identique | `src/shared/data/monstres/apparences/col_noir.lua` |
| `ReplicatedStorage.Shared.data.monstres.apparences.couronne_blanche` | ModuleScript | 3312 | identique | `src/shared/data/monstres/apparences/couronne_blanche.lua` |
| `ReplicatedStorage.Shared.data.monstres.apparences.rives` | ModuleScript | 3074 | identique | `src/shared/data/monstres/apparences/rives.lua` |
| `ReplicatedStorage.Shared.data.monstres.apparences.sablerune` | ModuleScript | 3028 | identique | `src/shared/data/monstres/apparences/sablerune.lua` |
| `ReplicatedStorage.Shared.data.monstres.apparences.sylve_grise` | ModuleScript | 2674 | identique | `src/shared/data/monstres/apparences/sylve_grise.lua` |
| `ReplicatedStorage.Shared.logic.StatusReport` | ModuleScript | 668 | identique | `src/shared/logic/StatusReport.lua` |
| `ReplicatedStorage.Shared.logic.Validators` | ModuleScript | 2653 | identique | `src/shared/logic/Validators.lua` |
| `ReplicatedStorage.Shared.logic.RateLimiter` | ModuleScript | 1057 | identique | `src/shared/logic/RateLimiter.lua` |
| `ReplicatedStorage.Shared.logic.RemoteGuard` | ModuleScript | 3542 | identique | `src/shared/logic/RemoteGuard.lua` |
| `ReplicatedStorage.Shared.logic.DataSchema` | ModuleScript | 13887 | identique | `src/shared/logic/DataSchema.lua` |
| `ReplicatedStorage.Shared.logic.ServerAssignment` | ModuleScript | 3843 | identique | `src/shared/logic/ServerAssignment.lua` |
| `ReplicatedStorage.Shared.logic.SessionRegistry` | ModuleScript | 1587 | identique | `src/shared/logic/SessionRegistry.lua` |
| `ReplicatedStorage.Shared.logic.Progression` | ModuleScript | 3677 | identique | `src/shared/logic/Progression.lua` |
| `ReplicatedStorage.Shared.logic.Stats` | ModuleScript | 6756 | identique | `src/shared/logic/Stats.lua` |
| `ReplicatedStorage.Shared.logic.Classes` | ModuleScript | 5063 | identique | `src/shared/logic/Classes.lua` |
| `ReplicatedStorage.Shared.logic.Books` | ModuleScript | 4358 | identique | `src/shared/logic/Books.lua` |
| `ReplicatedStorage.Shared.logic.Forge` | ModuleScript | 7008 | identique | `src/shared/logic/Forge.lua` |
| `ReplicatedStorage.Shared.logic.Catalog` | ModuleScript | 2604 | identique | `src/shared/logic/Catalog.lua` |
| `ReplicatedStorage.Shared.logic.Crafting` | ModuleScript | 6983 | identique | `src/shared/logic/Crafting.lua` |
| `ReplicatedStorage.Shared.logic.Buildings` | ModuleScript | 2180 | identique | `src/shared/logic/Buildings.lua` |
| `ReplicatedStorage.Shared.logic.CityPlan` | ModuleScript | 5348 | identique | `src/shared/logic/CityPlan.lua` |
| `ReplicatedStorage.Shared.logic.Transport` | ModuleScript | 3603 | identique | `src/shared/logic/Transport.lua` |
| `ReplicatedStorage.Shared.logic.Spawning` | ModuleScript | 5799 | identique | `src/shared/logic/Spawning.lua` |
| `ReplicatedStorage.Shared.logic.Market` | ModuleScript | 20202 | identique | `src/shared/logic/Market.lua` |
| `ReplicatedStorage.Shared.logic.Dialogue` | ModuleScript | 1374 | identique | `src/shared/logic/Dialogue.lua` |
| `ReplicatedStorage.Shared.logic.SideQuests` | ModuleScript | 6267 | identique | `src/shared/logic/SideQuests.lua` |
| `ReplicatedStorage.Shared.logic.Skills` | ModuleScript | 16027 | identique | `src/shared/logic/Skills.lua` |
| `ReplicatedStorage.Shared.logic.Travel` | ModuleScript | 2962 | identique | `src/shared/logic/Travel.lua` |
| `ReplicatedStorage.Shared.logic.MarketLedger` | ModuleScript | 5113 | identique | `src/shared/logic/MarketLedger.lua` |
| `ReplicatedStorage.Shared.logic.MonsterAI` | ModuleScript | 7881 | identique | `src/shared/logic/MonsterAI.lua` |
| `ReplicatedStorage.Shared.logic.NpcRoster` | ModuleScript | 20069 | identique | `src/shared/logic/NpcRoster.lua` |
| `ReplicatedStorage.Shared.logic.NpcGrid` | ModuleScript | 2783 | identique | `src/shared/logic/NpcGrid.lua` |
| `ReplicatedStorage.Shared.logic.Vfx` | ModuleScript | 5794 | identique | `src/shared/logic/Vfx.lua` |
| `ReplicatedStorage.Shared.logic.NpcLook` | ModuleScript | 36053 | identique | `src/shared/logic/NpcLook.lua` |
| `ReplicatedStorage.Shared.logic.VfxRules` | ModuleScript | 6150 | identique | `src/shared/logic/VfxRules.lua` |
| `ReplicatedStorage.Shared.logic.SkillTargeting` | ModuleScript | 4523 | identique | `src/shared/logic/SkillTargeting.lua` |
| `ReplicatedStorage.Shared.logic.NpcComposer` | ModuleScript | 7725 | identique | `src/shared/logic/NpcComposer.lua` |
| `ReplicatedStorage.Shared.logic.Finisher` | ModuleScript | 1672 | identique | `src/shared/logic/Finisher.lua` |
| `ReplicatedStorage.Shared.logic.VfxZone` | ModuleScript | 4845 | identique | `src/shared/logic/VfxZone.lua` |
| `ReplicatedStorage.Shared.logic.BridgeGeometry` | ModuleScript | 8246 | identique | `src/shared/logic/BridgeGeometry.lua` |
| `ReplicatedStorage.Shared.logic.Relief` | ModuleScript | 11821 | identique | `src/shared/logic/Relief.lua` |
| `ReplicatedStorage.Shared.logic.WeaponColor` | ModuleScript | 1750 | identique | `src/shared/logic/WeaponColor.lua` |
| `ReplicatedStorage.Shared.logic.Smithing` | ModuleScript | 2734 | identique | `src/shared/logic/Smithing.lua` |
| `ReplicatedStorage.Shared.logic.ModelPoses` | ModuleScript | 2541 | identique | `src/shared/logic/ModelPoses.lua` |
| `ReplicatedStorage.Shared.logic.WeaponAccess` | ModuleScript | 10651 | identique | `src/shared/logic/WeaponAccess.lua` |
| `ReplicatedStorage.Shared.logic.combat.Vec` | ModuleScript | 3374 | identique | `src/shared/logic/combat/Vec.lua` |
| `ReplicatedStorage.Shared.logic.combat.Ik` | ModuleScript | 9326 | identique | `src/shared/logic/combat/Ik.lua` |
| `ReplicatedStorage.Shared.logic.combat.AnimDef` | ModuleScript | 6055 | identique | `src/shared/logic/combat/AnimDef.lua` |
| `ReplicatedStorage.Shared.logic.combat.Choreo` | ModuleScript | 11335 | identique | `src/shared/logic/combat/Choreo.lua` |
| `ReplicatedStorage.Shared.logic.combat.Hitbox` | ModuleScript | 2205 | identique | `src/shared/logic/combat/Hitbox.lua` |
| `ReplicatedStorage.Shared.logic.combat.ComboMachine` | ModuleScript | 1311 | identique | `src/shared/logic/combat/ComboMachine.lua` |
| `ReplicatedStorage.Shared.logic.combat.Moveset` | ModuleScript | 9083 | identique | `src/shared/logic/combat/Moveset.lua` |
| `ReplicatedStorage.Shared.logic.combat.Profiles` | ModuleScript | 9739 | identique | `src/shared/logic/combat/Profiles.lua` |
| `ReplicatedStorage.Shared.logic.monstres.Apparence` | ModuleScript | 8614 | identique | `src/shared/logic/monstres/Apparence.lua` |
| `ReplicatedStorage.Shared.logic.monstres.Attaques` | ModuleScript | 12960 | identique | `src/shared/logic/monstres/Attaques.lua` |
| `ReplicatedStorage.Shared.logic.monstres.Poses` | ModuleScript | 2144 | identique | `src/shared/logic/monstres/Poses.lua` |
| `ReplicatedStorage.Shared.logic.monstres.poses.Amorphe` | ModuleScript | 10186 | identique | `src/shared/logic/monstres/poses/Amorphe.lua` |
| `ReplicatedStorage.Shared.logic.monstres.poses.Flottant` | ModuleScript | 10126 | identique | `src/shared/logic/monstres/poses/Flottant.lua` |
| `ReplicatedStorage.Shared.logic.monstres.poses.Generique` | ModuleScript | 7595 | identique | `src/shared/logic/monstres/poses/Generique.lua` |
| `ReplicatedStorage.Shared.logic.monstres.poses.Quadrupede` | ModuleScript | 21648 | identique | `src/shared/logic/monstres/poses/Quadrupede.lua` |
| `ReplicatedStorage.Shared.logic.monstres.poses.Volant` | ModuleScript | 8572 | identique | `src/shared/logic/monstres/poses/Volant.lua` |
| `ReplicatedStorage.Shared.logic.npc.Marche` | ModuleScript | 15665 | identique | `src/shared/logic/npc/Marche.lua` |
| `ServerScriptService.Server` | Script | 3407 | **différent** | `src/server/init.server.lua` |
| `ServerScriptService.Server.persistence.DataService` | ModuleScript | 4313 | identique | `src/server/persistence/DataService.lua` |
| `ServerScriptService.Server.remotes.RemoteService` | ModuleScript | 6626 | identique | `src/server/remotes/RemoteService.lua` |
| `ServerScriptService.Server.services.AuditLog` | ModuleScript | 1519 | identique | `src/server/services/AuditLog.lua` |
| `ServerScriptService.Server.services.PlayerService` | ModuleScript | 1709 | identique | `src/server/services/PlayerService.lua` |
| `ServerScriptService.Server.services.ServerCategoryService` | ModuleScript | 5069 | identique | `src/server/services/ServerCategoryService.lua` |
| `ServerScriptService.Server.services.GreyboxService` | ModuleScript | 10041 | identique | `src/server/services/GreyboxService.lua` |
| `ServerScriptService.Server.services.ProgressionService` | ModuleScript | 7224 | identique | `src/server/services/ProgressionService.lua` |
| `ServerScriptService.Server.services.ClassService` | ModuleScript | 6956 | identique | `src/server/services/ClassService.lua` |
| `ServerScriptService.Server.services.ForgeService` | ModuleScript | 12384 | identique | `src/server/services/ForgeService.lua` |
| `ServerScriptService.Server.services.CraftingService` | ModuleScript | 6594 | identique | `src/server/services/CraftingService.lua` |
| `ServerScriptService.Server.services.WorldService` | ModuleScript | 17083 | identique | `src/server/services/WorldService.lua` |
| `ServerScriptService.Server.services.TerrainService` | ModuleScript | 6571 | identique | `src/server/services/TerrainService.lua` |
| `ServerScriptService.Server.services.CityService` | ModuleScript | 10300 | identique | `src/server/services/CityService.lua` |
| `ServerScriptService.Server.services.NpcService` | ModuleScript | 27166 | **différent** | `src/server/services/NpcService.lua` |
| `ServerScriptService.Server.services.MonsterService` | ModuleScript | 23113 | identique | `src/server/services/MonsterService.lua` |
| `ServerScriptService.Server.services.MarketService` | ModuleScript | 20270 | identique | `src/server/services/MarketService.lua` |
| `ServerScriptService.Server.services.SkillService` | ModuleScript | 6741 | identique | `src/server/services/SkillService.lua` |
| `ServerScriptService.Server.services.CombatService` | ModuleScript | 7108 | identique | `src/server/services/CombatService.lua` |
| `ServerScriptService.Server.services.VfxService` | ModuleScript | 895 | identique | `src/server/services/VfxService.lua` |
| `ServerScriptService.Server.services.NpcOutfit` | ModuleScript | 6105 | identique | `src/server/services/NpcOutfit.lua` |
| `ServerScriptService.Server.services.LoadoutService` | ModuleScript | 20214 | identique | `src/server/services/LoadoutService.lua` |
| `ServerScriptService.Server.services.NpcAssembler` | ModuleScript | 9309 | identique | `src/server/services/NpcAssembler.lua` |
| `ServerScriptService.Server.services.FinisherService` | ModuleScript | 4396 | identique | `src/server/services/FinisherService.lua` |
| `ServerScriptService.Server.services.BridgeService` | ModuleScript | 5062 | identique | `src/server/services/BridgeService.lua` |
| `ServerScriptService.Server.services.CityDecor` | ModuleScript | 3355 | identique | `src/server/services/CityDecor.lua` |
| `ServerScriptService.Server.services.SceneryStyle` | ModuleScript | 3575 | identique | `src/server/services/SceneryStyle.lua` |
| `ServerScriptService.Server.services.HighVillageService` | ModuleScript | 11143 | identique | `src/server/services/HighVillageService.lua` |
| `ServerScriptService.Server.services.CombatActionService` | ModuleScript | 19547 | identique | `src/server/services/CombatActionService.lua` |
| `ServerScriptService.Server.tools.SequenceGenerator` | ModuleScript | 4795 | identique | `src/server/tools/SequenceGenerator.lua` |
| `StarterPlayer.StarterPlayerScripts.Client` | LocalScript | 2230 | **différent** | `src/client/init.client.lua` |
| `StarterPlayer.StarterPlayerScripts.Client.controllers.RemoteClient` | ModuleScript | 1536 | identique | `src/client/controllers/RemoteClient.lua` |
| `StarterPlayer.StarterPlayerScripts.Client.controllers.State` | ModuleScript | 1752 | identique | `src/client/controllers/State.lua` |
| `StarterPlayer.StarterPlayerScripts.Client.controllers.VfxPlayer` | ModuleScript | 36729 | identique | `src/client/controllers/VfxPlayer.lua` |
| `StarterPlayer.StarterPlayerScripts.Client.controllers.NpcIdleController` | ModuleScript | 3246 | identique | `src/client/controllers/NpcIdleController.lua` |
| `StarterPlayer.StarterPlayerScripts.Client.controllers.VfxController` | ModuleScript | 11288 | identique | `src/client/controllers/VfxController.lua` |
| `StarterPlayer.StarterPlayerScripts.Client.controllers.SfxController` | ModuleScript | 14201 | identique | `src/client/controllers/SfxController.lua` |
| `StarterPlayer.StarterPlayerScripts.Client.controllers.FinisherPlayer` | ModuleScript | 5816 | identique | `src/client/controllers/FinisherPlayer.lua` |
| `StarterPlayer.StarterPlayerScripts.Client.controllers.MapAnimController` | ModuleScript | 12833 | identique | `src/client/controllers/MapAnimController.lua` |
| `StarterPlayer.StarterPlayerScripts.Client.controllers.VfxIndicator` | ModuleScript | 5473 | identique | `src/client/controllers/VfxIndicator.lua` |
| `StarterPlayer.StarterPlayerScripts.Client.controllers.VfxPool` | ModuleScript | 4745 | identique | `src/client/controllers/VfxPool.lua` |
| `StarterPlayer.StarterPlayerScripts.Client.controllers.MonsterVisuals` | ModuleScript | 7110 | identique | `src/client/controllers/MonsterVisuals.lua` |
| `StarterPlayer.StarterPlayerScripts.Client.controllers.FinisherEffects` | ModuleScript | 32124 | identique | `src/client/controllers/FinisherEffects.lua` |
| `StarterPlayer.StarterPlayerScripts.Client.controllers.BridgeAnimator` | ModuleScript | 6340 | identique | `src/client/controllers/BridgeAnimator.lua` |
| `StarterPlayer.StarterPlayerScripts.Client.controllers.VfxMotifs` | ModuleScript | 47206 | identique | `src/client/controllers/VfxMotifs.lua` |
| `StarterPlayer.StarterPlayerScripts.Client.controllers.VegetationController` | ModuleScript | 16985 | identique | `src/client/controllers/VegetationController.lua` |
| `StarterPlayer.StarterPlayerScripts.Client.controllers.LightQualityController` | ModuleScript | 1526 | identique | `src/client/controllers/LightQualityController.lua` |
| `StarterPlayer.StarterPlayerScripts.Client.controllers.MouseLockController` | ModuleScript | 3365 | identique | `src/client/controllers/MouseLockController.lua` |
| `StarterPlayer.StarterPlayerScripts.Client.controllers.ModelAnimator` | ModuleScript | 8401 | identique | `src/client/controllers/ModelAnimator.lua` |
| `StarterPlayer.StarterPlayerScripts.Client.controllers.MovementController` | ModuleScript | 2067 | identique | `src/client/controllers/MovementController.lua` |
| `StarterPlayer.StarterPlayerScripts.Client.controllers.NpcMarcheController` | ModuleScript | 4722 | identique | `src/client/controllers/NpcMarcheController.lua` |
| `StarterPlayer.StarterPlayerScripts.Client.controllers.combat.AnimPlayer` | ModuleScript | 13742 | identique | `src/client/controllers/combat/AnimPlayer.lua` |
| `StarterPlayer.StarterPlayerScripts.Client.controllers.combat.CombatFx` | ModuleScript | 57410 | identique | `src/client/controllers/combat/CombatFx.lua` |
| `StarterPlayer.StarterPlayerScripts.Client.controllers.combat.Performer` | ModuleScript | 18761 | identique | `src/client/controllers/combat/Performer.lua` |
| `StarterPlayer.StarterPlayerScripts.Client.controllers.combat.CombatController` | ModuleScript | 28014 | identique | `src/client/controllers/combat/CombatController.lua` |
| `StarterPlayer.StarterPlayerScripts.Client.controllers.combat.FxParticles` | ModuleScript | 10312 | identique | `src/client/controllers/combat/FxParticles.lua` |
| `StarterPlayer.StarterPlayerScripts.Client.controllers.monstres.Lecteur` | ModuleScript | 2504 | identique | `src/client/controllers/monstres/Lecteur.lua` |
| `StarterPlayer.StarterPlayerScripts.Client.ui.PageManager` | ModuleScript | 4240 | identique | `src/client/ui/PageManager.lua` |
| `StarterPlayer.StarterPlayerScripts.Client.ui.Theme` | ModuleScript | 5231 | identique | `src/client/ui/Theme.lua` |
| `StarterPlayer.StarterPlayerScripts.Client.ui.Hud` | ModuleScript | 8885 | identique | `src/client/ui/Hud.lua` |
| `StarterPlayer.StarterPlayerScripts.Client.ui.Cinematic` | ModuleScript | 8409 | identique | `src/client/ui/Cinematic.lua` |
| `StarterPlayer.StarterPlayerScripts.Client.ui.DialoguePanel` | ModuleScript | 11493 | identique | `src/client/ui/DialoguePanel.lua` |
| `StarterPlayer.StarterPlayerScripts.Client.ui.SkillBar` | ModuleScript | 7673 | identique | `src/client/ui/SkillBar.lua` |
| `StarterPlayer.StarterPlayerScripts.Client.ui.VfxPreview` | ModuleScript | 4374 | identique | `src/client/ui/VfxPreview.lua` |
| `StarterPlayer.StarterPlayerScripts.Client.ui.MainMenu` | ModuleScript | 8156 | identique | `src/client/ui/MainMenu.lua` |
| `StarterPlayer.StarterPlayerScripts.Client.ui.MenuLighting` | ModuleScript | 2943 | identique | `src/client/ui/MenuLighting.lua` |
| `StarterPlayer.StarterPlayerScripts.Client.ui.MenuCharacter` | ModuleScript | 7248 | identique | `src/client/ui/MenuCharacter.lua` |
| `StarterPlayer.StarterPlayerScripts.Client.ui.MenuScene` | ModuleScript | 18754 | identique | `src/client/ui/MenuScene.lua` |
| `StarterPlayer.StarterPlayerScripts.Client.ui.MenuView` | ModuleScript | 13984 | identique | `src/client/ui/MenuView.lua` |
| `StarterPlayer.StarterPlayerScripts.Client.ui.CombatHud` | ModuleScript | 10811 | identique | `src/client/ui/CombatHud.lua` |
| `StarterPlayer.StarterPlayerScripts.Client.ui.WeaponPreview` | ModuleScript | 3711 | identique | `src/client/ui/WeaponPreview.lua` |
| `StarterPlayer.StarterPlayerScripts.Client.ui.pages.CharacterPage` | ModuleScript | 6560 | identique | `src/client/ui/pages/CharacterPage.lua` |
| `StarterPlayer.StarterPlayerScripts.Client.ui.pages.InventoryPage` | ModuleScript | 10257 | identique | `src/client/ui/pages/InventoryPage.lua` |
| `StarterPlayer.StarterPlayerScripts.Client.ui.pages.ClassesPage` | ModuleScript | 4019 | identique | `src/client/ui/pages/ClassesPage.lua` |
| `StarterPlayer.StarterPlayerScripts.Client.ui.pages.TestPage` | ModuleScript | 9878 | identique | `src/client/ui/pages/TestPage.lua` |
| `StarterPlayer.StarterPlayerScripts.Client.ui.pages.ForgePage` | ModuleScript | 6099 | identique | `src/client/ui/pages/ForgePage.lua` |
| `StarterPlayer.StarterPlayerScripts.Client.ui.pages.WorkshopPage` | ModuleScript | 4442 | identique | `src/client/ui/pages/WorkshopPage.lua` |
| `StarterPlayer.StarterPlayerScripts.Client.ui.pages.MarketPage` | ModuleScript | 21621 | identique | `src/client/ui/pages/MarketPage.lua` |
| `StarterPlayer.StarterPlayerScripts.Client.ui.pages.ArsenalPage` | ModuleScript | 10910 | identique | `src/client/ui/pages/ArsenalPage.lua` |
| `StarterPlayer.StarterPlayerScripts.Client.ui.Minimap` | ModuleScript | 19613 | **Studio seulement** | `(absent du dépôt)` |
