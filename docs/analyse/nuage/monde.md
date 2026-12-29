# Analyse du monde : carte, terrain, eau, lumière, végétation, météo, son, performances

Analyse en lecture seule (aucun fichier de code modifié). Domaine : `src/shared/logic`, `src/shared/data`,
services et contrôleurs concernés, et leurs docs. L'ancien monde de 3 072 studs n'est décrit qu'en ce qui
dépend encore de la refonte.

Légende : **actif** = démarré par le profil ; **dormant** = jamais démarré ou jamais appelé ; **à vérifier** =
doute, pas de preuve suffisante. « Jamais appelé » a été vérifié par grep sur `src`, `tests` et `tools`.
Rien n'a été exécuté (ni Studio, ni tests Lune).

## 0. Qui démarre quoi

Le profil est lu dans `src/shared/data/ServerConfig.lua` (`profiles`, ligne ~205 à 290). Il peut être remplacé
par l'attribut `Profil` sur `ReplicatedStorage.Shared` (ligne 312 à 314).

| Profil | Ce qui tourne (monde) |
|---|---|
| `balade` (défaut) | Drapeaux : `dayNightWeather`, `lightShafts`, `water`, `audioBalade`, `footsteps`, `terrainContinent`, `horizon`, `voyageLibre`, `settingsScreen`. Services serveur : AntiCheat, ErrorTelemetry, TerrainContinent, VoyageLibreService. Contrôleurs : ExplorationController, CarteController, MapAnimController, LightQualityController, MovementController. Cycle de 480 s, jour de 360 s (5 h à 20 h). |
| `val_daube` | Mêmes drapeaux d'ambiance (sans `terrainContinent` ni `voyageLibre`), plus `dialogue`, `story`, `quests`, `death`, `monsterModels`. Contrôleurs : `PLAYER_CONTROLLERS` (Minimap, VegetationController via MapAnim, AmbientParticlesController, QualityController, etc.). Cycle par défaut (2400 s, 40 min). |
| `ancien` | Ancien monde (`profile.oldWorld`). Hors refonte : `AncienMonde.lua` refuse de tourner dans la place de la refonte (`AncienMonde.lua` ~ ligne 27 à 30). |

Le client démarre aussi `QualityController` sans condition (`src/client/init.client.lua:96`), donc avant tout profil.

Drapeaux éteints dans les trois profils : `hazards`, `worldEvents`, `worldState`, `chantiers`, `cityAttacks`,
`caveAmbience`, `music`, `audioMix`, `rifts`. Tout ce qui en dépend est donc dormant dans le jeu actuel.

## 1. Cycle jour/nuit et heure de jeu

- **Sert à** : donner une heure de jeu à partir de l'heure serveur (même ciel pour tous les joueurs d'un serveur).
- **Fichiers** : `src/shared/logic/DayNight.lua`, `src/shared/logic/GameClock.lua`, `src/shared/data/LightingData.lua` (`sunShift`, `BASE_HOUR`), `src/client/controllers/AtmosphereController.lua`.
- **Qui le démarre** : `AtmosphereController` via `startOptional("dayNightWeather", ...)` (`init.client.lua:210`). Le cycle est réglé par `profile.cycleSeconds` (`init.client.lua:27` à 31).
- **Données lues** : `Workspace:GetServerTimeNow()`, `ServerConfig.profiles`.
- **Liens** : `LightingRig` (heure du soleil), `Weather`, `MusicDirector`, `NpcSchedule`, `GameClock` (serveur, pour PNJ et faune).
- **Tests** : `DayNight.spec.lua` (45 blocs `it`), `GameClock.spec.lua`.
- **Défauts** :
  1. Le serveur ne règle jamais le cycle de la balade. `GameClock.lua:28` appelle `DayNight.clockTime(serverNow)` sans configuration, donc `DayNight.DEFAULT_CONFIG` (`DayNight.lua:85`, 2400 s). Le client de la balade utilise 480 s. Latent : les services serveur de l'heure (WorldService, NpcService, MonsterService, GatherShared) ne tournent pas dans la balade. Il deviendrait réel dès qu'un de ces services serait ajouté au profil balade.
  2. Quatre définitions différentes de « nuit » : `DayNight.isNight` (20 h à 5 h, heure de jeu) ; `AudioAmbiance.isNight` et `SfxData.isNight` (heure du soleil < 6 ou ≥ 19) ; `MapAnimController.lua:352` (heure du soleil < 6 ou > 18,5) ; `Faune.lua:67` (21 h à 5 h). Le son et les animations de carte ne suivent donc pas la même nuit que le reste.
  3. Le document `docs/monde_cycle_meteo.md` dit que `SfxController` utilise `DayNight.isNight`. C'est faux : `SfxController.lua:395` utilise `SfxData.isNight(Lighting.ClockTime)`.
  4. Le même document dit que `SceneryStyle` fixe `ClockTime = 15.2`. C'est faux : `SceneryStyle.applyLighting` utilise `LightingData.BASE_HOUR` (16,6). La valeur 15,2 de `ContinentData.lua:61` (`clockTime`) n'est lue nulle part : donnée morte.
  5. `AtmosphereController.lua` (~ ligne 273 à 281) : si `GetServerTimeNow` échoue, il revient à `os.clock()`, qui n'est pas une heure de serveur. Faible, à vérifier.

## 2. Lumière, ciel, brouillard, éclairage du soir

- **Sert à** : régler `Lighting`, l'`Atmosphere`, les effets d'écran et les nuages selon l'heure, la région, la météo et les intérieurs.
- **Fichiers** : `src/shared/logic/LightingRig.lua` (404 lignes), `src/shared/logic/LightingMoods.lua`, `src/shared/data/LightingData.lua`, `src/shared/data/LightingMoodsData.lua`, `src/client/controllers/AtmosphereController.lua` (526 lignes), `src/client/controllers/LightQualityController.lua`, `src/client/ui/MenuLighting.lua`.
- **Qui le démarre** : `AtmosphereController` (drapeau `dayNightWeather`, balade et val_daube) ; `LightQualityController` (profil, dans `controllers`).
- **Côté serveur** : `SceneryStyle.lua` (`applyLighting`) n'est appelé que par `SceneryStyle.apply`, lui-même appelé seulement par `TerrainService.start`, qui n'est appelé que par `AncienMonde.lua:44`. Dans la refonte, le serveur n'applique donc pas l'éclairage statique ni la teinte du terrain : c'est la place (Studio) qui les porte, puis le client (`AtmosphereController.lua:115` à 124). **À vérifier en Studio.**
- **Liens** : `DayNight`, `Weather`, `CaveAmbience` (facteurs de grotte via des attributs), `LightShaftsController` (attribut `SousBoisFacteur`), `ForestGlowsController`, `MusicDirector`.
- **Tests** : `LightingRig.spec.lua`, `LightingMoods.spec.lua`. **Aucun test** pour `AtmosphereController` lui-même.
- **Défauts** :
  1. `AtmosphereController.lua:65` (`type Effects`) et `:82` : `moveSpeed` est calculé, mais aucun appelant ne l'utilise (`AtmosphereController.weatherEffects` n'a aucun appelant hors de son fichier).
  2. `setEnabled`, `isEnabled`, `currentWeather`, `weatherEffects`, `liveParticles` (`AtmosphereController.lua` ~ lignes 492 à 522) n'ont aucun appelant. Le bandeau de météo évoqué dans la doc n'existe pas : le joueur ne voit pas le nom de la météo, et aucun réglage ne coupe l'ambiance.
  3. `AtmosphereController.lua:1-30` et la doc disent que l'appel est « à écrire dans init » : c'est fait (`init.client.lua:210`). Doc périmée.
  4. Le texte d'intégration de `docs/monde_cycle_meteo.md` (section « Intégration ») est périmé pour la même raison.

## 3. Météo par région

- **Sert à** : état météo (clair, nuageux, pluie, orage, brouillard, neige, tempête de sable, cendres) par région, avec fondu de 60 s et intensité.
- **Fichiers** : `src/shared/logic/Weather.lua` (205 lignes), `src/shared/data/WeatherData.lua`.
- **Qui le démarre** : pas de démarrage propre. Appelé par `AtmosphereController.step` (client, actif en balade et val_daube). `PecheService` l'utilise aussi, mais ce service est dormant (voir section 15).
- **Données lues** : `WeatherData.weights` (clés = `ContinentData.regions`, neuf régions, identiques à la doc), `game.JobId` comme graine.
- **Tests** : `Weather.spec.lua` (38 blocs `it`, la doc en annonce 34).
- **Défauts** :
  1. La météo est calculée côté client seulement, donc chaque joueur d'un serveur reçoit le même résultat, mais le serveur (s'il en avait besoin, par exemple pour la pêche) ne la partage pas : **à vérifier** si la pêche doit l'utiliser.
  2. Le ralentissement (`moveSpeed`) n'est appliqué nulle part (voir section 2).
  3. La doc dit « 34 tests » : le fichier en compte 38. Mineur.

## 4. Nuages et lueurs : rayons de soleil, lueurs de forêt, lumières du soir

- **Sert à** : rayons dorés entre les arbres (`LightShafts`), lueurs ambrées du feuillage la nuit (`ForestGlows`), fenêtres et lanternes allumées le soir (`NightLights`).
- **Fichiers** : `src/shared/logic/LightShafts.lua` (433), `src/client/controllers/LightShaftsController.lua` (658), `src/shared/logic/ForestGlows.lua`, `src/client/controllers/ForestGlowsController.lua`, `src/shared/logic/NightLights.lua` (293), `src/client/controllers/NightLightsController.lua` (591), `src/shared/data/LightShaftsData.lua`, `src/shared/data/ForestGlowsData.lua`, `src/shared/data/NightLightsData.lua`.
- **Qui le démarre** : `startOptional` pour `lightShafts` (`init.client.lua:218`), `dayNightWeather` (`init.client.lua:214`, pour NightLights). `ForestGlowsController` est appelé par `LightShaftsController` (`:379`, `:394`) et `AtmosphereController` (`:403`).
- **Données lues** : le dossier `Workspace.Carte` (régions, maisons, attaches `PointCarte`), `Workspace.World`, `Lighting:GetSunDirection()`.
- **Liens** : `AtmosphereController` (attribut `SousBoisFacteur`), `WorldPlaces`, `QualityController` (paliers).
- **Tests** : `LightShafts.spec.lua`, `ForestGlows.spec.lua`, `NightLights.spec.lua`.
- **Défauts** :
  1. `NightLightsController.lua:470` : `root.instance:GetDescendants()` crée d'un seul coup la liste de toutes les pièces de `Workspace.Carte`. L'en-tête dit « découpé en tranches » : seul le parcours est découpé, pas la liste. Risque de saccade au démarrage sur téléphone. **À vérifier** avec la taille réelle de `Carte`.
  2. `LightShaftsController.lua:27` : le commentaire « Branchement (voir le rapport) » est périmé (le branchement est fait).
  3. Aucun réglage ne désactive ces rayons (`LightShaftsController.setEnabled` n'a pas d'appelant ; l'attribut `LightShaftsEnabled` n'est lu nulle part en dehors du fichier).

## 5. Eau

- **Sert à** : nappes d'eau (courant, écume, éclats) posées dans Studio, affichées près de la caméra selon le palier de qualité.
- **Fichiers** : `src/shared/logic/Eau.lua` (73), `src/shared/data/EauData.lua` (6 Ko), `src/client/controllers/EauController.lua` (124), pose : `tools/eau/installer_eau.luau`.
- **Qui le démarre** : `startOptional("water", ...)` (`init.client.lua:224`), drapeau actif en balade et val_daube.
- **Données lues** : étiquette `EauNappe` (CollectionService). Aucune nappe n'est créée par le code : sans pose en Studio, le contrôleur ne fait rien.
- **Liens** : `QualitySafe` (palier), `LightingRig.applyWater` (transparence de l'eau du terrain).
- **Tests** : `Eau.spec.lua`. **Aucun test** pour `EauController`.
- **Défauts** :
  1. `EauController.lua:14` passe par `QualitySafe`, qui renvoie des valeurs neutres si `QualityController` échoue. Cas marginal.
  2. `EauController.start` lance une boucle lente (`task.spawn`, `:104`). Pas de défaut connu, mais pas de test.
  3. Le rendu n'est « non testé dans Studio ».

## 6. Horizon lointain

- **Sert à** : trois plans de crêtes autour du joueur, là où le terrain n'est pas chargé.
- **Fichiers** : `src/shared/logic/Horizon.lua` (127), `src/client/controllers/HorizonController.lua` (240), `src/shared/data/carte/Horizon.lua` (27 Ko, généré).
- **Qui le démarre** : `startOptional("horizon", ...)` (`init.client.lua:291`), balade seulement.
- **Coût** : 72 secteurs × 3 anneaux × 2 pièces = 432 Parts, déplacées avec `BulkMoveTo` à 20 Hz (`HorizonController.lua:200`). Pas de throttle supplémentaire.
- **Tests** : `Horizon.spec.lua` (logique seulement).
- **Défauts** : aucun défaut de code relevé. Coût à mesurer sur téléphone (non testé).

## 7. Terrain du continent (balade)

- **Sert à** : écrire le terrain du continent autour des joueurs, morceau par morceau, dans un temps borné par image.
- **Fichiers** : serveur `src/server/services/TerrainContinent.lua` (500), `src/shared/logic/TerrainContinentFile.lua` (428), `src/shared/logic/TerrainContinentMorceau.lua` (274), `src/shared/logic/CarteRelief.lua` (486), `src/shared/logic/CarteSols.lua` (161), `src/shared/data/TerrainContinentData.lua`, `src/shared/data/carte/*` (grille de hauteurs, environ 0,7 Mo en cinq fichiers `Hauteur1` à `Hauteur5`, plus `Biomes`, `Eaux`, `Routes`).
- **Qui le démarre** : `startFeature("terrainContinent", ...)` (`src/server/init.server.lua:267`), balade seulement. `VoyageLibreService` (`voyageLibre`) l'utilise via `preparer`.
- **Données lues** : `require(Shared.data.carte)` (`TerrainContinent.lua:396`). Ce module charge toute la grille au démarrage du serveur (`carte/init.lua` lignes 11 à 15) : coût mémoire serveur à mesurer.
- **Liens** : `VoyageLibreService`, `CarteController`, `HorizonController`, `VegetationController` (côté client).
- **Tests** : `TerrainContinent.spec.lua`. Pas de test pour `TerrainContinentFile` ou `TerrainContinentMorceau` au nom propre (seulement via le spec du service).
- **Défauts** :
  1. Les matériaux et couleurs du terrain (`LightingRig.applyTerrain`, `TerrainStyle`) ne sont posés par code que dans l'ancien monde. Dans la refonte, rien ne les pose : dépend de la place. **À vérifier**.
  2. `TerrainContinent.lua` charge toute la grille sur le serveur : risque mémoire, à mesurer.

## 8. Carte (grande carte, minicarte, voyage libre)

- **Sert à** : carte du continent (touche M ou roue), minicarte, repères, voyage libre (balade).
- **Fichiers** : `src/client/controllers/CarteController.lua` (43), `src/client/ui/CartePage.lua` (865), `src/client/ui/CartePageMini.lua`, `src/client/ui/CarteVoyage.lua`, `src/client/ui/MapRender.lua` (721), `src/shared/logic/CarteVue.lua`, `src/shared/logic/MapMath.lua` (262), `src/shared/data/carte/CarteImages.lua` et `CarteNoms.lua`, `src/server/services/VoyageLibreService.lua` (128).
- **Qui le démarre** : balade : `controller("CarteController")` (`init.client.lua:199`). val_daube : `Minimap.lua:316` appelle `CarteController.start()`, et `Minimap` est démarré par `init.client.lua:139`.
- **Tests** : `CarteVue.spec.lua`, `MapMath.spec.lua`. `MapAdmin.spec.lua` teste `shared/logic/MapAdmin.lua`, qui n'est appelé nulle part (dormant).
- **Défauts** :
  1. `CarteController.lua:3` : le commentaire dit que « le seul service appelé est le voyage libre ». Faux : ce contrôleur n'appelle aucun service ; c'est `CarteVoyage` (appelé depuis `CartePage`) qui le fait. Doc de fichier à corriger.
  2. `src/shared/logic/MapAdmin.lua` : dormant (seulement dans les tests).
  3. `Minimap.lua` (1 436 lignes) n'est pas démarré en balade (ni `Hud`, ni `Minimap` dans `balade.controllers`). Seul val_daube l'utilise.

## 9. Relief local (minicarte val_daube)

- **Sert à** : échantillonner le relief autour du joueur pour la minicarte.
- **Fichiers** : `src/shared/logic/LocalMapBake.lua` (117), `src/shared/logic/LocalMapGrid.lua` (119), `src/client/ui/LocalTerrainSampler.lua` (244), `src/shared/logic/Relief.lua` (713), `src/shared/logic/LocalZones.lua`.
- **Qui le démarre** : via `Minimap` (val_daube).
- **Tests** : `LocalMapBake.spec.lua`, `LocalMapGrid.spec.lua`, `Relief.spec.lua`.
- **Dormant** : `src/shared/logic/ReliefLocal.lua` (72 lignes), seulement dans les tests et dans `tools/monde_gen`. `LocalZones.lua` n'a pas de test propre (ses usages sont dans des services et des quêtes).

## 10. Végétation

- **Sert à** : arbres, buissons, fleurs, herbe, construits par code autour de la caméra (procédural, sans modèle).
- **Fichiers** : client `src/client/controllers/VegetationController.lua` (712), `src/shared/logic/PlateauDensity.lua`, `src/shared/data/VegetationData.lua`, `src/shared/data/PalettesArbres.lua`. Serveur, **dormant** : `src/server/services/VegetationContinent.lua`, `src/shared/logic/SemisContinent.lua`, `src/shared/data/VegetationContinentData.lua`, `src/shared/logic/PlanVegetation.lua` (712 lignes, utilisé par `tools/` et `tests/` seulement).
- **Qui le démarre** : `MapAnimController` appelle `VegetationController.start` et `step` (`MapAnimController.lua:339`, `:367`). Ce contrôleur est dans la balade et dans val_daube (via le profil).
- **Données lues** : `ContinentData`, `ServerConfig` (`OLD_PLANTS` lit `profile.oldWorld`, ligne 24 à 27).
- **Tests** : `PlanVegetation.spec.lua`, `SemisContinent.spec.lua`. **Aucun test** pour `VegetationController`.
- **Défauts** :
  1. `VegetationContinent` (serveur) n'est démarré par aucun profil ni `init` : dormant. Son test passe mais il ne touche pas au jeu.
  2. `PlateauDensity.lua` commentaire dit que `VegetationController` l'interroge (vrai).
  3. Le coût par image de `VegetationController` (712 lignes, `step` à chaque image via MapAnim) n'a pas de mesure. Non testé.

## 11. Vent

- **Sert à** : balancer les plantes proches (procédural), les os des arbres et arbustes de vrais modèles, et régler `Workspace.GlobalWind`.
- **Fichiers** : `src/shared/logic/Wind.lua` (147), `src/shared/logic/VentVegetation.lua` (120), `src/client/controllers/VentController.lua` (206), `src/shared/data/VegetationData.lua`.
- **Qui le démarre** : `VentController.step` est appelé à chaque image par `MapAnimController.lua:366`. Le vent global (`VentController.lua:182`) s'écrit donc bien.
- **Dormant** : `VentController.inscrire` (`VentController.lua:49`) n'est appelé que par `ArbresLodController`, lui-même dormant. Donc **aucune plante n'est enregistrée** : les os des arbres de vrais modèles ne bougent pas. Les arbres procéduraux ont leur propre balancement (`VegetationController.lua:122`). **Vérifié par grep** (`inscrire` n'apparaît que dans `ArbresLodController.lua:91`).
- **Tests** : `VentVegetation.spec.lua`. Pas de test pour `Wind.lua` ni `VentController`.
- **Défauts** : voir la ligne ci-dessus (balancement des os inactif sans `ArbresLodController`).

## 12. Arbres LOD (échange proche et lointain)

- **Fichiers** : `src/client/controllers/ArbresLodController.lua` (192), `src/shared/logic/ArbresLod.lua`.
- **Statut** : **dormant**. Aucun `require` hors de ses propres fichiers. Seul `tools/studio/installer_arbres.luau` le cite dans un commentaire.
- **Tests** : `ArbresLod.spec.lua` (logique).
- **Lié** : `VentController.inscrire`, `VilleLodController`.

## 13. Son

- **Sert à** : ambiance du Val d'Aube (vent, rivière, forge, nuit, cloche), bruits de pas, mixage des volumes.
- **Fichiers** : `src/client/controllers/AudioBaladeController.lua` (294), `src/shared/logic/AudioAmbiance.lua` (170), `src/shared/logic/AudioEvents.lua` (68), `src/shared/data/AudioAmbianceData.lua`, `src/shared/data/AudioEventsData.lua`, `src/shared/data/AudioRegions.lua`, `src/shared/data/AudioAssets.lua`, `src/client/controllers/FootstepController.lua` (189), `src/shared/logic/FootstepPlan.lua`, `src/shared/logic/Footsteps.lua`.
- **Qui le démarre** : `audioBalade` (`init.client.lua:221`, balade et val_daube), `footsteps` (`init.client.lua:242`, balade et val_daube).
- **Données lues** : `AudioAssets.ids` et `SfxCustom.sounds` (vides : **aucun identifiant de son**, `grep -c` sur `SfxCustom.lua` pour `step_` donne 0 ; `AudioAssets.lua` a dix champs `nil`).
- **Tests** : `AudioAmbiance.spec.lua`, `AudioEvents.spec.lua`, `FootstepPlan.spec.lua`, `Footsteps.spec.lua`. Pas de test pour les contrôleurs.
- **Défauts** :
  1. `AudioBaladeController.lua:7-8` (en-tête) : « tant que AudioAssets.ids est vide, le contrôleur ne crée rien ». Faux : `start()` (`:190` à `:202`) crée le dossier `AudioBalade` dans `SoundService` et un `AudioDeviceOutput` avant de vérifier les sons. Silencieux mais pas « rien ».
  2. `FootstepController.lua:6-7` (en-tête) dit que le drapeau `footsteps` « reste à false ». Faux : il est actif en balade et val_daube (`ServerConfig.lua:215`, `:245`). Le contrôleur ne fait en réalité rien tant qu'il n'y a pas de son (`:160` à `:163`).
  3. `AudioBaladeController` lit `Lighting.ClockTime` (heure du soleil) pour la nuit (`:158`, `:178`) : voir section 1, point 2.
  4. `AudioMixController` (`src/client/controllers/AudioMixController.lua`) n'est démarré que par le drapeau `audioMix`, éteint partout. Le volume passe quand même par les attributs `VolumeEffets` et `VolumeMusique` lus par `AudioBaladeController` (`:45`). Pas de défaut relevé.

## 14. Musique et ambiance de grotte (dormants dans la refonte)

- **`MusicController`** : drapeau `music`, présent seulement dans le profil `ancien`. Dormant dans la refonte. `MusicDirector.lua` (219 lignes) reste utilisé par `AtmosphereController` (`regionPoint`), donc **actif** dans la balade.
- **`CaveAmbienceController`** : drapeau `caveAmbience`, `ancien` seulement. `CaveAmbience.lua` (189) n'a de facteur que si ce contrôleur publie ses attributs. Hors de l'ancien monde : facteurs à 1 (`AtmosphereController.lua:295` à 301). Dormant.
- **Tests** : `MusicDirector.spec.lua`, `CaveAmbience.spec.lua`.

## 15. Dormant : hazards, danger, pêche, chantiers, événements, Ouverture

Chaque point a été vérifié par grep sur `src`, `tests` et `tools`.

| Élément | Statut | Preuve |
|---|---|---|
| `HazardService` / `HazardController` / `Hazard.lua` | Démarré par `init` seulement si `hazards` (éteint partout). `MovementController.lua:67` ne lit qu'un facteur (absent = 1). | `init.server.lua:181`, `init.client.lua:269` |
| `Tides.lua` | Utilisé seulement par `Hazard.lua` | grep |
| `DangerZones.lua` (`assess`) | **Jamais appelé** dans le jeu (seulement `tests/DangerZones.spec.lua`). La doc `monde_cycle_meteo.md` le présente comme un système actif. | grep, aucun `require` dans `src` |
| `PerfBudget.lua` (`partBudget`) | **Jamais appelé** dans le jeu (tests seulement). La doc `performance_mobile.md` dit que les contrôleurs demandent ce budget. | grep |
| `BiomeTint.lua` | **Jamais appelé** (test seulement) | grep |
| `PecheService.lua` (+ `Peche.lua`) | **Jamais référencé** : ni `init`, ni `require`, ni test du service | grep, aucun résultat |
| `OuvertureService.lua`, `CielFenduService.lua`, `CielFenduController.lua` | **Jamais référencés** (seulement dans les données ou dans leurs propres fichiers) | grep |
| `WorldEventService`, `WorldEventController`, `WorldBossSchedule`, `SeasonEvents` | Drapeau `worldEvents`, éteint partout | `init.server.lua:169`, `init.client.lua:301` |
| `WorldStateService`, `WorldState.lua`, `ChantierService`, `CityAttackService`, `CityAttack.lua` | Drapeaux `worldState`, `chantiers`, `cityAttacks`, éteints | `init.server.lua:184` |
| `ReperesMonstresService` | **Jamais démarré** (cité dans `tests/CombatCibles.spec.lua`) | grep |
| `GatherRegionService`, `NpcValDAubeService` | **Jamais référencés** | grep |
| `FauneAmbianceController` | **Jamais référencé** (`FauneAmbiance.lua` est testé, pas utilisé) | grep |
| `VilleLodController` | **Jamais référencé** (seulement un commentaire de `ArbresLodController`) | grep |
| `MapAdmin.lua`, `ReliefLocal.lua`, `PlanArbres.lua` | Tests et `tools` seulement | grep |

Conséquence : sur le jeu actuel, la pêche, les zones de danger (au sens de la doc), les événements mondiaux, les
chantiers, les attaques de villes et l'ouverture du ciel ne tournent pas. Leur code et leurs tests existent.

## 16. Ancien monde : ce qui en dépend encore

- `src/server/AncienMonde.lua` : refuse de tourner dans la place de la refonte (`~27` à `30`). Démarré seulement si `profile.oldWorld` (`init.server.lua:292`).
- `TerrainService.start` (`TerrainService.lua:250`) n'est appelé que par `AncienMonde.lua:44`. Par conséquent `SceneryStyle.apply` (matériaux et couleurs du terrain, éclairage statique côté serveur) et `PlateauService` ne tournent pas dans la refonte.
- `BridgeService`, `MapTeleportService`, `GatherShared` (pour `GatherService`), `TrainingDummyService` (drapeau `training`) passent par `TerrainService.sample`.
- `VegetationController` lit `profile.oldWorld` pour les plantes « ancien monde » (`:24` à `:27`).
- `AtmosphereController.lua:268` : si `Workspace.Carte` est absente, la région vient de `Spawning` et `ContinentData` (ancien continent). **À vérifier** que la refonte a bien `Carte` dans la place.

## 17. Performances et qualité

- **Sert à** : choisir un préréglage (très bas, bas, moyen, haut), mesurer les FPS, ajuster les effets, plafonner les images.
- **Fichiers** : `src/shared/data/QualityPresets.lua`, `src/shared/logic/QualityProfile.lua` (168), `src/shared/logic/PerfBudget.lua` (100), `src/client/controllers/QualityController.lua` (233), `src/client/controllers/QualitySafe.lua`, `src/client/controllers/PerfMonitor.lua` (76), `src/client/controllers/LightQualityController.lua` (145), `src/client/controllers/DiagnosticController.lua`.
- **Qui le démarre** : `QualityController` toujours (`init.client.lua:96`). `LightQualityController` dans la balade et val_daube. `PerfMonitor` par `QualityController` et `DiagnosticController`.
- **Tests** : `QualityProfile.spec.lua`, `PerfBudget.spec.lua`, `BudgetCreatures.spec.lua` (ce dernier sur les plafonds de faune). **Aucun test** pour `QualityController`, `PerfMonitor`, `LightQualityController`.
- **Défauts** :
  1. **Plafond d'images jamais appliqué** : `QualityController.shouldSkipFrame` (`QualityController.lua:220`) n'a aucun appelant. Les `fpsCap` de `QualityPresets.lua:52`, `:67`, `:82` (30, 30, 60) ne sont donc pas respectés. La doc `performance_mobile.md` dit l'inverse.
  2. **Effets simultanés jamais bornés** : `maxVfxSimultaneous` (`QualityPresets.lua:51`, `:66`, `:81`, `:96`) n'est lu par personne.
  3. **Budgets de Parts du plateau jamais appliqués** : `PerfBudget.partBudget` (`PerfBudget.lua:42`) n'a pas d'appelant (voir section 15).
  4. `QualitySafe.lua:4-14` : le substitut ne fournit ni `onChanged`, ni `start`, ni `stop`, ni `preset`, ni `current`. `LightQualityController.lua:110` appelle `QualityController.onChanged` : si le vrai module échoue, la lumière plante. Cas marginal.
  5. Le préréglage de départ (`QualityProfile.detect`) est bien appelé (`QualityController.lua:146`), la boucle d'adaptation aussi (`:127`).

## 18. Carte de tests : ce qui n'est pas couvert

Sans test : `AtmosphereController`, `MapAnimController`, `VegetationController`, `EauController`,
`HorizonController`, `VoyageLibreService`, `LightQualityController`, `QualityController`, `PerfMonitor`,
`VentController`, `Wind.lua`, `AudioBaladeController`, `FootstepController`, `CartePage`, `Minimap`.
Seul un essai dans Studio peut les vérifier.

## 19. Autres points

- **Attribut `Profil` sur `ReplicatedStorage.Shared`** (`ServerConfig.lua:312` à `314`) : il change le profil au démarrage. Si la place publiée le porte à `balade`, le téléport du voyage libre (`VoyageLibreService`) serait actif sur le vrai jeu. **À vérifier** : l'attribut doit être absent de la place publiée.

## 20. Les 10 points les plus utiles à corriger, classés

1. **Plafond d'images et effets simultanés jamais appliqués** (`QualityController.lua:220`, `QualityPresets.lua:51-97`). Sur téléphone, le préréglage ne limite ni la cadence ni le nombre d'effets. Brancher ou retirer, puis corriger la doc.
2. **Quatre définitions de la nuit** (section 1, point 2). Choisir une seule source (`DayNight.isNight`) et la faire utiliser par le son, les animations de carte et la faune.
3. **Cycle serveur et client divergents en balade** (`GameClock.lua:28`, `DayNight.lua:85`). Latent aujourd'hui, à régler avant d'ajouter un service de temps au profil balade.
4. **Vent des os inactif** (`VentController.lua:49`, `ArbresLodController` dormant). Les arbres de vrais modèles ne bougent pas. Décider : brancher `ArbresLodController` ou retirer le balancement des os.
5. **Terrain et éclairage statique non posés par code dans la refonte** (`SceneryStyle.lua`, `TerrainService.lua:250`). À vérifier en Studio : sinon la teinte du terrain dépend uniquement de la place.
6. **Attribut `Profil` susceptible d'activer la balade en production** (`ServerConfig.lua:312-314`). Ajouter un garde (refus si `game.PlaceId` est celui du jeu public) ou vérifier l'absence de l'attribut.
7. **Documents et en-têtes périmés** : `monde_cycle_meteo.md` (intégration, SfxController, 15,2, nombre de tests, `DangerZones` présenté comme actif), `AudioBaladeController.lua:7-8`, `FootstepController.lua:6-7`, `CarteController.lua:3`, `LightShaftsController.lua:27`. Mise à jour simple.
8. **Dormant présenté comme actif** : `PecheService`, `DangerZones`, `PerfBudget`, `OuvertureService`/`CielFendu`, `ReperesMonstresService`, `GatherRegionService`, `NpcValDAubeService`, `FauneAmbianceController`, `VilleLodController`. Décider : brancher ou retirer, et le noter dans la doc.
9. **Météo invisible au joueur et ralentissement non appliqué** (`AtmosphereController.lua` ~ 492-522 ; `Weather.lua:166`). Ajouter un bandeau ou un réglage, ou retirer l'API morte.
10. **Coût non mesuré** : `NightLightsController.lua:470` (liste de descendants d'un coup), `TerrainContinent.lua:396` (grille de 0,7 Mo chargée sur le serveur), `HorizonController` (432 Parts à 20 Hz). À mesurer dans Studio sur téléphone avant de juger.

## Limites de cette analyse

Aucun test relancé, aucune mesure dans Studio. Les rapports de chantier n'ont été lus que par leurs titres.
