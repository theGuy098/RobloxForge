# Fiche lot 36 : carte, lumière, son

Date : 29 décembre 2026. Périmètre : 31 fichiers du lot 36 (source : `docs/analyse/REGISTRE.csv`, lignes 1001 à 1031, préfixe `36 carte lumiere son`). État de cette fiche : **lecture terminée**, tables générées en structure seule (voir §7). Aucune commande lancée : lecture par Read et Grep seuls.

Légende : **vu** = ligne lue dans le fichier, cité fichier:ligne ; **supposé** = non prouvé, à vérifier.

## 1. Une ligne par fichier

### Serveur (services du lot)
| Fichier | Ce qu'il fait vraiment | Appelé par | État |
|---|---|---|---|
| `src/server/services/HighVillageService.lua` (326 l.) | Villages perchés et ponts de corde. `start(relief)` l.289 construit tous les ponts une fois (l.293-295), puis boucle toutes les 1,5 s pour bâtir ou effacer villages et tronçons de garde-corps selon la distance aux joueurs (l.299-322). | `TerrainService.lua:256` seul (vu) ; `TerrainService` n'est lancé que par `AncienMonde.lua:44` (vu) | DORMANT (profil `ancien` seulement) |
| `src/server/services/PlateauService.lua` (630 l.) | Décor du plateau : champs, enclos, bâtiments, chemins, corniches de falaise, rampes en lacets avec sanctuaire. `start()` l.554 crée des unités streamées (villages, segments de rampe, tranches de falaise). | `AncienMonde.lua:48` (vu) | DORMANT (profil `ancien` seulement) |
| `src/server/services/SceneryStyle.lua` (58 l.) | Lumière, ciel, atmosphère et slots de matériau du terrain. `apply(_style)` l.30 écrit terrain et lumière ; `applyLighting` l.20 seul. Le commentaire l.17-18 dit qu'il reproduit `tools/monde_gen/05_lumiere.lua` (vu, hors lot). | `TerrainService.lua:255` (vu) | DORMANT (même chaîne que TerrainService) |
| `src/server/services/TerrainService.lua` (312 l.) | Terrain de l'ancien continent : `sample` l.107 (relief), `writeChunk` l.113 (écrit des voxels de 4 studs par tronçon de 128), `start(options)` l.250 : streaming par distance, déchargement l.288-298. | `AncienMonde.lua:44` (vu) ; `BridgeService.lua:32`, `TrainingDummyService.lua:148` appellent `sample` (vu) | DORMANT pour `start` (profil `ancien`) ; `sample` utilisé ailleurs (supposé : service de pont et mannequin lancés) |
| `src/server/services/TerrainContinent.lua` (501 l.) | Terrain du continent écrit morceau par morceau à partir de la carte dessinée (`require(Shared.data.carte)` l.396). `start` l.392 (Heartbeat l.419), `stop` l.422, `preparer` l.447 (attend le sol avant un voyage), `annuler` l.481. | `init.server.lua:267-268` via `startFeature("terrainContinent")` (vu) ; `VoyageLibreService.lua:66-89` (vu) | EN LIGNE en profil `balade` seulement (`ServerConfig.lua:216`, vu) |
| `src/server/services/VoyageLibreService.lua` (129 l.) | Téléportation depuis la carte. Appelle `TerrainContinent.preparer` (l.66) avant de déplacer le joueur, `annuler` en cas d'échec. | `init.server.lua:270-271` (vu) ; profil `balade` (`ServerConfig.lua:218`, vu) | EN LIGNE en profil `balade` seulement |
| `src/server/services/VegetationContinent.lua` (300 l.) | Arbres et plantes semés autour des joueurs sur le terrain écrit par TerrainContinent. `start` l.226 lit `ServerStorage.BibliothequeVegetation` (l.230, sinon `warn` et sortie) ; `stop` l.279. | aucun appelant : `init.server.lua` ne le lance pas (grep `VegetationContinent` dans `src` : seulement le fichier et sa donnée) | DORMANT (drapeau `vegetationContinent` cité en l.6, absent de `ServerConfig.lua`, vu) |
| `src/server/services/WorldService.lua` (1140 l.) | Monde construit `Workspace.World` : étiquettes et invites des lieux (`setupPlaces` l.120), récolte (`setupHarvest` l.146), camps de monstres (`setupMonsters` l.314), faune par case (`fillCell` l.469, `fillLocalCell` l.663), comportement (`updateBehavior` l.840), mort et butin (`kill` l.927). `start(world)` l.1071 ; `spawnSpecial` l.901 et `removeMonster` l.919 pour les lieux à explorer. | `AncienMonde.lua:19, 40` seul pour `start` (vu) ; `spawnSpecial` appelé par `CaveService.lua:102` et `PoiService.lua:90,107` (vu), et `removeMonster` par `PoiService.lua:149` | DORMANT (profil `ancien` seulement). Pièges §5.9 |

### Données partagées (`src/shared/data/`)
| Fichier | Ce qu'il fait vraiment | État |
|---|---|---|
| `AmbientParticlesData.lua` (463 l.) | Réglages des particules d'ambiance (fumée, braises, lucioles...). Mentionne l'étiquette `OrreChimney` posée par `HighVillageService` (l.123, vu). | EN LIGNE (balade) |
| `AudioAmbianceData.lua` (51 l.) | Données de l'ambiance sonore du Val d'Aube. | EN LIGNE (balade, feature `audioBalade`) |
| `AudioAssets.lua` (83 l.) | Identifiants de sons, tous `nil` tant que non renseignés (registre). | PRÊT À BRANCHER (sans sons) |
| `AudioEventsData.lua` (216 l.) | Table des événements sonores nommés. | EN LIGNE (supposé : consommée par un contrôleur audio, non vérifié) |
| `AudioRegions.lua` (43 l.) | GÉNÉRÉ par `art/audio/outils/bandes_val.py` (en-tête, vu). Ne pas éditer. | EN LIGNE (données) |
| `BridgeData.lua` (24 l.) | Ponts qui se construisent seuls (hauteurs prises au terrain). Lu par `HighVillageService.lua:293` via `relief.bridges()`. | DORMANT (ancien) |
| `BuildingKit.lua` (714 l., structure) | FICHIER GÉNÉRÉ par `art/blender/kit.py` (en-tête, vu). Non lu en entier. | non lu en entier |
| `CarteCouleurs.lua` (3623 l.) | GÉNÉRÉ depuis `art/export/carte/*/manifeste.json` (en-tête, vu). Table de couleurs. | structure seule, voir §7 |
| `CarteModelIds.lua` (34 l.) | GÉNÉRÉ depuis `art/export/carte_lots_model_ids.json` : lots GLB de décor. | charge par aucun profil (registre) |
| `CaveAmbienceData.lua` (70 l.) | Réglages de l'ambiance des grottes. Données pures. | DORMANT (`caveAmbience` seulement dans `ancien`, `ServerConfig.lua:265`) |
| `ContinentData.lua` (227 l.) | Valdrenne : 60 km de rayon, 1 stud = 1 m, nord = -Z (l.1-2 en-tête, vu). Fournit `groundOffset` (lu par 6 services du lot), `style` (l.46). | EN LIGNE (référence partagée) |
| `EauData.lua` (213 l.) | Apparence de l'eau par type (rivière, lac, mer, marais). | EN LIGNE (feature `water`) |
| `ForestGlowsData.lua` (75 l.) | Réglages des lueurs ambrées du feuillage la nuit. | EN LIGNE (feature `lightShafts` : supposé) |
| `LightShaftsData.lua` (186 l.) | Réglages des rayons de soleil (logique hors lot). | EN LIGNE (`lightShafts`, balade et val_daube) |
| `LightingData.lua` (669 l.) | Réglage unique de la lumière du monde, lu par `SceneryStyle` (en-tête l.5, vu) et `AtmosphereController`. | EN LIGNE |
| `LightingMoodsData.lua` (459 l.) | Ambiances par-dessus la lumière de l'heure. | EN LIGNE |
| `LocalWorldData.lua` (19 l.) | Monde construit dans la place (3072 studs). Lu via `tools/monde_gen` (en-tête, vu). Ne pas confondre avec l'ancien monde. | non vérifié (supposé : ancien) |
| `MusicData.lua` (207 l.) | Direction musicale par état et région (données seules). | EN LIGNE (`music` est éteint dans balade, `ServerConfig.lua:67`, supposé : non lancé) |
| `NightLightsData.lua` (116 l.) | Réglages des fenêtres et lanternes du soir. | EN LIGNE (`dayNightWeather`) |
| `PlantationData.lua` (93 l.) | Pays à planter, par région. | charge par aucun profil (registre) |
| `PlateauData.lua` (461 l.) | Plateau central de Valdrenne (région `antique_couronne`, capitale Aureval) : villages, rampes, falaise. Lu par `PlateauService.lua:13`. | DORMANT (ancien) |
| `QualityPresets.lua` (103 l.) | Préréglages de qualité graphique. | EN LIGNE (supposé : `LightQualityController`) |
| `RegionMap.lua` (1127 l., structure) | FICHIER GÉNÉRÉ par `tools/gen/gen_regions.py` (en-tête l.2, vu). Liste `regions` l.15-25 : dix régions avec `oldId` (ancien continent). Structure lue (en-tête, 25 premières lignes). | structure seule |
| `AmbientParticlesData.lua` (463 l.) | Dix types de particules (cheminée `OrreChimney` l.126, forge `Forge` l.153, poussière l.196, pollen l.227, fontaine, éclaboussures, lucioles désactivées l.314 `enabled = false`, lueurs du soir `OrreLueurs` l.347, embruns, brume l.403). Ancres de ville `places` l.436-460. | EN LIGNE (balade, `AmbientParticlesController`) |
| `LightingData.lua` (669 l.) | Source unique de la lumière : saturation `saturationMonde = 1.18` (l.69), `BASE_HOUR = 16.6` (l.78), `sunShift` (l.127), `static` (l.143), terrain et eau (l.188-216), dix-huit images clés `keyframes` (l.223-666). Lu par `SceneryStyle` et `AtmosphereController`. | EN LIGNE |
| `LightingMoodsData.lua` (459 l.) | Ambiances par région (dix plus `cruxmont`, l.45-179), correspondance `legacy` (l.182-192), climats (l.195-207), météo (l.210-281), arrière-pluie (l.284), intérieurs (l.300-456). | EN LIGNE (`LightingRig.goals` et `AtmosphereController`, supposé : non vérifié) |
| `PlateauData.lua` (461 l.) | Géométrie du plateau (topY 144, footY 24, l.36-40), quatre rampes `ramp()` (l.80-104), sept villages (l.154-176), huit entrées de grottes et tunnels (l.180-293), chambre boss `souvenir_du_premier_forgeron` (l.295-302), `validate()` (l.327-458). | DORMANT (ancien) ; `validate` : aucun appelant dans `src` (supposé : outil) |

## 2. Comment ça marche ensemble (état vu)

**Chaîne de l'ancien monde (dormante)** : `init.server.lua:291-296` lance `AncienMonde` seulement si `profile.oldWorld`. `AncienMonde.lua:17-18, 44, 48` appelle `TerrainService.start` puis `PlateauService.start`. `TerrainService.start` (l.255-256) appelle `SceneryStyle.apply` et `HighVillageService.start`. Aucun profil de `ServerConfig.lua` n'est lancé avec `oldWorld = true` dans le profil `balade` (l.235) ni `val_daube` (l.259). Le profil `ancien` est refusé à Orrevane (`ServerConfig.lua:261`, vu).

**Chaîne de la carte (en ligne en balade)** : `init.server.lua:267-272` lance `TerrainContinent` et `VoyageLibreService`, qui sont dans le profil `balade` (`ServerConfig.lua:216-218`, vu). `VoyageLibreService` demande `TerrainContinent.preparer` avant chaque voyage (l.66).

## 3. État, un seul mot par système
- Continent écrit par la carte (`TerrainContinent`) : **EN LIGNE** (balade seulement).
- Téléportation carte (`VoyageLibreService`) : **EN LIGNE** (balade seulement).
- Ancien terrain et décor (`TerrainService`, `SceneryStyle`, `HighVillageService`, `PlateauService`) : **DORMANT** (seulement via `AncienMonde`, refusé à Orrevane).
- Végétation du continent (`VegetationContinent`) : **DORMANT** (supposé, registre : aucun profil).
- Sons, particules, lumière : données **EN LIGNE** pour balade ; sons sans identifiants (`AudioAssets.lua`) : **PRÊT À BRANCHER**.

## 4. Pour brancher (sans rien faire ici)
- Le lot n'est pas à brancher pour Orrevane : l'ancien décor exige `oldWorld`, refusé. Pour un décor de plateau dans la refonte, il faudrait sortir `PlateauService` de la chaîne `AncienMonde` (décision du créateur).
- Drapeaux `ServerConfig.features` : `terrainContinent` (l.115), `voyageLibre` (l.117), `lightShafts` (l.113), `water` (l.120), `audioBalade` (l.119). Par défaut à `false` ; allumés par le profil `balade` (`ServerConfig.lua:208-219`).
- Champs à relire pour la sauvegarde : aucun (le lot ne lit ni n'écrit de sauvegarde ; à confirmer pour `VoyageLibreService`, non lu en entier).

## 5. Pièges et bugs vus (fichier:ligne)
1. **Dégagement jamais fait** : `TerrainService.lua:273` connecte `RunService.Heartbeat` et ne garde pas la connexion. Il n'y a pas de `stop` dans ce service (vu : aucune fonction `stop` dans le fichier). Un second `start` empilerait une boucle.
2. **API morte** : `TerrainService.lua:221` (`preload`), `:225` (`releasePreload`), `:241` (`isReady`) n'ont aucun appelant dans `src` (grep `TerrainService\.preload|isReady` dans `src` : seule la définition). Supposé : à retirer ou à relier.
3. **Paramètre ignoré** : `TerrainService.lua:255` passe `Data.style` à `SceneryStyle.apply`, qui le reçoit en `_style` (`SceneryStyle.lua:30`) et ne le lit pas. Son commentaire (`SceneryStyle.lua:28-29`) dit le même.
4. **Condition redondante** : `TerrainContinent.lua:312` : `p.Y < sol - SOUS_LE_SOL or p.Y < sol + ENTREE_MARGE / 2`. Avec `SOUS_LE_SOL` = 12 et `ENTREE_MARGE / 2` = 3, la première clause est toujours incluse dans la seconde. Sans effet, mais le texte ne dit pas ce qui est voulu.
5. **Double source de lumière** : `SceneryStyle.lua:17-19` dit reproduire `tools/monde_gen/05_lumiere.lua`. Deux chemins pour la même lumière (le second est hors lot, non lu). À trancher.
6. **Donnée de carte : présente** : `TerrainContinent.lua:396`, `VegetationContinent.lua:240` et `VoyageLibreService.lua:10` exigent `Shared.data.carte`. C'est un dossier : `src/shared/data/carte/init.lua` et ses fichiers (`LieuxVisite`, `Routes`, `Hauteur1-5`, `Couloirs`, `Eaux`, `Biomes`, `ModelesCarte`...). Glob vu. Non lus en entier.
7. **Coût non mesuré** : `TerrainService.lua:120` appelle `sample` pour chaque voxel (32 x 32 par tronçon de 128 studs). Coût réel non mesuré ici.
8. **Pont jamais retiré** : `HighVillageService.lua:293-295` construit tous les ponts au démarrage et ne les efface jamais (commentaire l.242 : « Toujours présent » : choix voulu).
9. **Monstres posés hors du système** : `WorldService.lua:901-917` (`spawnSpecial`) ajoute un monstre sans `MonsterService.start` ni `CombatService.registerFoes`. Ces deux appels ne sont faits que dans `start` (l.1082, l.1135). Un monstre posé par `spawnSpecial` ne serait ni combattable ni animé. Aujourd'hui sans effet : les appelants (`PoiService`, `CaveService`) sont dormants (`PoiService` seulement dans le profil `ancien`, `ServerConfig.lua:277` ; `CaveService` dans aucune liste, grep vu).
10. **Contrat non tenu (client)** : `VoyageLibreService.lua:4` dit « le serveur choisit le point d'arrivée ; le client ne donne qu'une intention ». Or `VoyageLibreService.lua:112-116` accepte, quand `id` est vide, des coordonnées `x`, `z` brutes du client. Seul `TerrainContinentFile.plausible` (appelé via `preparer`, `TerrainContinent.lua:452`) borne la position. Le type n'est vérifié qu'à `nil`, pas au nombre (NaN non filtré ici ; supposé : filtré par `RemoteService`, non lu).
11. **Effet de bord global** : `VoyageLibreService.lua:104-105` écrit `SafeGround.CONFIG.castTop` et `castLength` au démarrage du service. C'est une table partagée (`SafeGround.lua:15`). Les autres usages de `SafeGround` ne sont pas vérifiés.
12. **Attributs de camp sans garde** : `WorldService.lua:327-330` lit `Level`, `Count`, `Radius`, `NameKey` sans contrôle ; un camp mal posé fait échouer `for i = 1, count` (l.331). Dormant (ancien).
13. **Nom de table cité à tort** : `src/shared/data/monstres/camps_supplementaires.lua:7` dit que le serveur connaît `WorldService.CAMP_VFX`. Or `CAMP_VFX` est local (`WorldService.lua:47`) et `WorldService` n'exporte rien de tel (grep vu). Commentaire faux.
14. **Drapeau fantôme** : `VegetationContinent.lua:6` dit « drapeau `vegetationContinent`, éteint par défaut ». Le drapeau n'existe pas dans `ServerConfig.lua` (grep vu : seul `terrainContinent` existe). Le service n'a aucun appelant : il est mort en l'état.
15. **Données de décor sans consommateur** : `PlantationData.lua` (aucun `require` dans `src`, grep vu) et `CarteModelIds.lua` (aucun `require`, grep vu) ne sont lus par rien. `CaveAmbienceData.lua` n'est lu que par `logic/CaveAmbience.lua` (grep vu), dormant (`caveAmbience` seulement dans `ancien`, `ServerConfig.lua:265`).
16. **Son de pêche** : `AudioEventsData.lua:117` donne au `recolte.ferrer` le fichier `amb_goutte_1` (une goutte d'eau). Choix à confirmer, pas un bug.
17. **Repli de son** : `AudioEventsData.lua:86-91` et `:201-206` : `ouverture.craquement` tombe sur `explosion` (repli). Rendu à vérifier en jeu.
18. **Chaîne de require par chaîne** : `AudioAssets.lua:9` fait `require("./AudioRegions")`, de même `ForestGlows.lua:6` (`../data/ForestGlowsData`) et `WorldPlaces.lua:7` (`../data/LocalWorldData`). Ce n'est pas la forme `require(Shared.data.X)` du reste du dépôt. Le module `WorldPlaces` est actif en balade : la forme doit donc être résolue par l'outil d'installation (supposé, non vérifié ici).
19. **Musique muette par conception** : `MusicData.lua:4-6` et `:26-28` : `assetId = nil` pour toutes les pistes. Le contrôleur ignore ces pistes (commentaire vu). Aucun son ne sort tant que le créateur n'envoie pas de fichiers.
20. **Fonction sans effet** : `EauData.lua:49-51` (`couche`) renvoie son argument. Cosmétique.
21. **Matériaux du terrain couverts** : `TerrainStyle.lua` contient `Basalt`, `CrackedLava`, `Glacier`, `Sandstone`, `LeafyGrass`, `Mud` (grep vu, l.14-25). Les régions de `ContinentData.lua:72-162` ne lèvent donc pas l'erreur `TerrainService.lua:124` (« Matériau de relief sans slot »), du moins pour ces matériaux.

## 6. Écarts avec le plan et le guide
- Non lus ici : `PLAN_DIRECTEUR.md`, `GUIDE_INTERFACES_ET_JEU.md`. Écart non prouvé.
- Le registre dit « ancien jeu seulement » pour `TerrainService`, `SceneryStyle`, `HighVillageService`, `PlateauService` : la lecture confirme (§2).

22. **Deux correspondances d'anciens identifiants qui se contredisent** : `LightingMoodsData.lua:187` range `col_noir` vers `couronne_blanche`, alors que `RegionMap.lua:24` range `verte_demesure` (oldId) sous `col_noir`. `LightingMoodsData.lua:182-192` (`legacy`) et `RegionMap.lua:16-25` (`oldId`) ne disent pas la même chose. Choix à trancher avant d'activer la carte.
23. **Commentaire périmé** : `LightingData.lua:5-6` cite `tools/monde_gen/05_lumiere.lua` (Studio) comme lecteur ; même source que `SceneryStyle.lua:17-19`. Double chemin, voir point 5.

## 7. Non lu ou non vérifié
- **Lus en entier** (31 fichiers du registre, sauf ce qui suit) : `HighVillageService`, `PlateauService`, `SceneryStyle`, `TerrainContinent`, `TerrainService`, `VegetationContinent`, `VoyageLibreService`, `WorldService` (1140 l.), `BridgeData`, `LocalWorldData`, `AudioRegions`, `CarteModelIds`, `AudioAmbianceData`, `AudioAssets`, `CaveAmbienceData`, `ForestGlowsData`, `QualityPresets`, `PlantationData`, `ContinentData`, `NightLightsData`, `LightShaftsData`, `EauData`, `MusicData`, `AudioEventsData`, `LightingData`, `PlateauData`, `AmbientParticlesData`, `LightingMoodsData`.
- **Structure seule** (tables générées, en-tête et premières lignes seulement) : `CarteCouleurs.lua` (3623 l.), `RegionMap.lua` (1127 l.), `BuildingKit.lua` (714 l.). Non lu : le reste des tables.
- **Lu en partie** : `carte/` (dossier : seulement `init.lua` et `LieuxVisite.lua` vus par leur `require` ; les autres fichiers du dossier non ouverts).
- **Hors lot, cité seulement** : `ContinentData`, `MapLayout`, `TerrainStyle`, `TerrainContinentData`, `CarteRelief`, `CarteSols`, `Relief`, `CliffLedges`, `PlateauPlan`, `LightingRig`, `DayNight`, `TerrainContinentFile`, `TerrainContinentMorceau`, `BridgeService`, `TrainingDummyService`, `ServerConfig` (l.60-121, 200-270 lus), `init.server.lua` (l.255-300 lus).
- Non prouvé : que `relief.bridges()` et `relief.pathEdge` existent dans `Relief` (hors lot) ; que `Shared.data.carte` existe (voir §5.6).
