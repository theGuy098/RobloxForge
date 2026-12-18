# Plan de finition : monde, carte et exploration (section E)

Établi le 2026-12-18 (tâche W19_T5_carte_plan) à partir du dépôt, sans Studio. Sources lues : `docs/suggestions_version_finale.md` (section E), `docs/journal.md` (entrées du 2026-12-14 et du 2026-12-17), `docs/carte/*`, `docs/brief_modelisation_carte.md`, `docs/questions_ouvertes.md`, `src/shared/data/ContinentData.lua`, `WorldData.lua`, `PlateauData.lua`, `src/shared/logic/Plateau*.lua`.

Légende : **Fait** = code, données et tests présents, et vérification en jeu notée dans le dépôt. **Partiel** = une partie est présente, le reste manque ou n'est pas vérifié. **Reste** = rien de notable trouvé dans le dépôt. Toute vérification « en Studio » reste à faire : aucune de ces lignes n'a été testée dans Studio pendant cette tâche.

Note de numérotation : la section E du document de suggestions couvre les items **41 à 51**. Les items 52 à 58 appartiennent à la section F (villes, PNJ, histoire). L'item « Finir la refonte de la carte » cité dans la demande ne figure dans aucune liste du dépôt ; l'état de la refonte est donc tiré du journal et des rapports `docs/carte/`.

## Vue d'ensemble de la refonte de la carte (hors section E)

| Étape | État | Preuve dans le dépôt |
|---|---|---|
| 1. Rapport d'échelle | Fait | `docs/carte/rapport_echelle.md`, décision « option A » du créateur le 2026-12-14 |
| 2. Plan des régions | Fait (schématique) | `simulations/carte/plan.py`, `docs/carte/plan_regions.json`, `rapport_plan.md` (84 contrôles) |
| 3. Relief | Fait | `simulations/carte/relief.py`, `docs/carte/rapport_antiplaine.md` |
| 4. Biomes | Fait | `simulations/carte/biomes.py`, `src/shared/data/monde/biomes.lua` (généré, 42 biomes), `tests/Biomes.spec.lua` |
| Modélisation Blender | Partiel | `art/export/carte/` contient 24 dossiers de GLB ; aucune validation en jeu notée |
| 5 à 7. Biomes ponctuels, lieux, voyage | Reste | `docs/carte/rapport_biomes.md` les annonce « à l'étape 5 à 7 » ; `biomes_points.json` déclaré, non posé |
| Intégration dans `src/shared/data/` | Reste | `ContinentData.lua` garde l'ancien découpage (9 régions : rives, champs_de_sel, …) ; le plan de 10 régions n'y est pas branché |
| Validation en Studio | Reste | Journal : « rien n'est encore généré dans Studio ni Blender » (2026-12-14) |

## Items de la section E

| Item | Sujet | État | Preuve et limite |
|---|---|---|---|
| 41 | Valider visuellement le plateau (falaise, rampes, grottes) en Studio | Partiel | Données et tests : `PlateauData.validate()` et `tests/Plateau.spec.lua`, `tests/PlateauContent.spec.lua`. Rampes, secteurs, 7 villages et grottes décrits dans le journal. Aucune validation visuelle en Studio tracée. |
| 42 | Parois de falaise en meshes ou Parts par-dessus le terrain | Partiel | `src/shared/logic/CliffLedges.lua` (corniches en saillie pour grimper) et `PlateauData.cliffWidth = 300`. Aucun module de parois verticales en Parts ou meshes trouvé. |
| 43 | Éclairage des grottes et occlusion | Partiel | Ambiance : `CaveAmbience.lua`, `CaveAmbienceData.lua`, `tests/CaveAmbience.spec.lua`. Occlusion du plateau par les grottes : aucune trace. |
| 44 | Carte du monde complète et minimap fiable | Partiel | Journal du 2026-12-14 : minimap, grande carte (régions, villes, routes, rose des vents) et téléportation serveur vérifiés en Play. Non vérifiés : clic droit admin, coût en cadres sur PC modeste. « Zones découvertes » : aucune trace de suivi de découverte. |
| 45 | Cycle jour/nuit et météo par région, impact sur le jeu | Partiel | `src/shared/logic/Weather.lua` et `WeatherData.weights` indexés par région (couvre les 9 régions actuelles, règle g du contrôle). Impact sur la jouabilité : non trouvé. Rendu : à juger en Studio. |
| 46 | Faune et oiseaux animés, comportements, chasses | Partiel | Données : `WildlifeData.lua`, faune par biome dans `monde/biomes.lua`, `tests/Wildlife.spec.lua`. Intégration visuelle et chasses : non trouvées. |
| 47 | Points d'intérêt (ruines, camps, tours, trésors, donjons) | Fait (code et données), non vérifié en jeu | `PoiData.lua`, `PoiPlan.lua`, `PoiBuilder.lua`, `PoiService`, `PoiExtraData.lua` (22 points, zones contrôlées par la règle f). Journal : rendu, collisions et performances non vérifiés. Tours, camps et donjons : pas d'entrée distincte trouvée. |
| 48 | Voyage : montures, bateaux et ponts, téléporteurs, passeurs | Partiel | Montures : `MountData.lua`, `Mounts.lua`, `MountFlow.lua`. Passeurs et voyage : `Travel.lua`, `NpcData.travel`. Ponts : `BridgeService`. Bateaux : aucune trace. Coût des trajets : à vérifier. |
| 49 | Verticalité : grimpe, planeur, câbles | Partiel | Planeur : `Glider.lua`, `tests/Glider.spec.lua`. Grimpe : `CliffLedges.lua`. Câbles : aucune trace. |
| 50 | Zones de danger et niveaux recommandés lisibles | Partiel | Logique : `DangerZones.lua`, `tests/DangerZones.spec.lua`. Affichage (couleur, nom, avertissement) : non trouvé dans ce dépôt. |
| 51 | Optimisation du terrain : chunks asynchrones, cache, lointain réduit | Partiel | Chunks et budget par frame : `ContinentData` (`chunkSize = 128`, `loadRadius = 960`, `unloadRadius = 1700`, `budgetSeconds`), `SceneryStyle`, `TerrainStyle`. Réduction de résolution lointaine : non trouvée. Mesure sur PC et mobile : à faire. |

Bilan : 0 item entièrement fait et vérifié en jeu. 1 item fait en code, non vérifié (47). 10 items partiels. Aucun item n'est réellement absent du dépôt, mais plusieurs n'ont que des données sans rendu.

## Étapes restantes pour finir la refonte (estimation)

Les tailles reprennent l'échelle du document de suggestions (S, M, L, XL). Ce sont des estimations, à confirmer avec le créateur.

1. **Trancher la question 50 (noms des régions)** : le plan de 10 régions (Val d'Aube, Marches Sylvestres, …) remplace les noms de `ContinentData.regions`. La question est encore « en attente » dans `docs/questions_ouvertes.md`. Taille : S (décision du créateur).
2. **Trancher le statut de la question 46** : la décision « option A » est écrite dans `docs/carte/rapport_echelle.md` et le journal, mais la question 46 de `questions_ouvertes.md` est toujours « en attente ». Taille : S.
3. **Migrer les données vers le nouveau plan** : régénérer `ContinentData` (régions, villes, routes, fleuve) depuis `plan_regions.json` ; puis mettre à jour les identifiants cités ailleurs (`MusicData.exploration`, `WeatherData.weights`, `PoiExtraData` zones, `NpcData` et `MarketData` pour les villes). Le contrôle `tools/lune/check_map_zones.luau` (règles a à g) signalera chaque référence oubliée. Taille : L.
4. **Poser les biomes ponctuels et les lieux de l'étape 5 à 7** : îles flottantes, archipel, grottes cristallines, gouffres, Profondeurs, Îles flottantes (`biomes_points.json`). Taille : L.
5. **Brancher les 42 biomes au terrain et aux manifestes Blender** : `monde/biomes.lua` est généré mais pas lu par le terrain ; vérifier que les slugs de végétation pointent vers des manifestes existants dans `art/export/carte/*/manifeste.json`. Taille : M.
6. **Terminer la modélisation** : les dossiers de `art/export/carte/` existent, mais le contrôle de leur contenu (manifestes, LOD, budget de triangles) n'a pas été fait ici. Taille : M.
7. **Corriger les incohérences de nommage** : `ContinentData` s'annonce « Valdrenne » alors que le brief, `biomes.lua` et les rapports disent « Orrevane ». `MapLayout.lua` affirme être « remplacé par art/blender/world_map.py », mais trois modules l'utilisent encore (`TerrainService`, `HighVillageService`, `Minimap`). Taille : S à décider, M à exécuter.
8. **Items de la section E à finir** (voir tableau) : parois verticales (42), occlusion des grottes (43), bateaux et câbles (48, 49), affichage des zones de danger (50), réduction du lointain (51). Taille : L au total.
9. **Validation en Studio** (obligatoire, rien ne peut la remplacer) : plateau et falaises (41), rendu des points d'intérêt (47), minimap sur PC et mobile (44), météo et faune (45, 46), coût de chargement du terrain (51). Taille : M, à faire par le créateur dans Studio.

## Ce qui exige Studio

- Le rendu, les collisions et les performances de tout ce qui est posé sur le terrain.
- Les mesures d'images par seconde et de temps de chargement (PC et mobile).
- La validation de l'aspect des falaises, des rampes et des grottes.
- Le test du clic droit admin sur la carte.

## Contrôle de cohérence ajouté

- `tools/lune/check_map_zones.luau` : lecture seule, règles a à g (régions, distances entre régions, villes, plateau et villages, routes et fleuve, zones des points d'intérêt, références croisées entre modules).
- `tests/MapZonesConsistency.spec.lua` : 27 tests, dont des fautes injectées qui prouvent que chaque règle se déclenche.
- Résultat sur les données actuelles : 9 régions, 12 villes, 7 villages, 5 tracés, 22 points d'intérêt, 0 anomalie.
- Limite : les points d'intérêt de `PoiData` (placés par `PoiPlan` par case de 1 400 studs) n'ont pas de position statique : ils ne sont pas contrôlés contre le continent ni les villes. Il faudrait exécuter `PoiPlan` pour les vérifier.
