# Fiche lot 35 : carte, lumière, son

Date : 29 décembre 2026. Périmètre : 32 fichiers du lot 35 (source : `docs/analyse/REGISTRE.csv`, lignes `35 carte lumiere son,...`, 3e colonne = chemin). Les 32 fichiers ont été lus en entier avec Read. Aucune commande lancée. Hors lot : Grep ciblé ou Read d'un extrait, précisé à chaque fois.

Légende : **vu** = ligne lue (fichier:ligne) ; **supposé** = non prouvé, à vérifier.

**Profils** (lus : `src/shared/data/ServerConfig.lua`, l.206-287) : `balade` (défaut, l.61), `val_daube` (l.238), `ancien` (l.262). Les drapeaux de chaque profil sont dans leur liste `features` (balade l.209-219, val_daube l.239-254, ancien l.263-271). `oldWorld` : balade l.235 false, val_daube l.259 false, ancien l.285 true.

## 1. Une ligne par fichier

### Client : lumière, ciel, son, végétation (24)
| Fichier | Ce qu'il fait vraiment | Appelé par | État |
|---|---|---|---|
| `src/client/controllers/AmbientParticlesController.lua` | Émetteurs d'ambiance (braises, poussière, pollen) qui suivent le joueur, rafraîchis toutes les `Data.REFRESH` s (l.54, 417). Réserve dans `VfxPool` (l.305). `start` l.440, `stop` l.469. | `init.client.lua:178` ; profil `val_daube` seul (`ServerConfig.lua:190`, absent de balade l.221-227) | EN LIGNE (val_daube), DORMANT (balade) |
| `src/client/controllers/ArbresLodController.lua` | Échange les arbres premium (`ArbrePremium`, l.18) entre copie proche et version lointaine, 3 échanges au plus toutes les 0,25 s (l.19-21, 134-139). Modèles lus dans `ReplicatedStorage.ModelesArbres` (l.19). | personne hors fichier (grep sur `src`) | PRÊT À BRANCHER (rien ne l'appelle) |
| `src/client/controllers/AtmosphereController.lua` | Cycle jour/nuit, brouillard, météo par région : boucle 4 Hz (l.43-45, 458-469), applique `Lighting` via `LightingRig`, émetteur de pluie (l.184-215). Essais par attributs `Essai*` (l.16-17). | `init.client.lua:210` (drapeau `dayNightWeather`, actif balade l.210 et val_daube l.240) | EN LIGNE |
| `src/client/controllers/AudioBaladeController.lua` | Ambiance sonore du profil balade : vent, rivière, forge, nuit, cloche, couches `AudioPlayer` (l.84-100), sonnerie 3D (l.103-142), événements nommés (l.229-292). | `init.client.lua:221` (drapeau `audioBalade`, actif balade l.214 et val_daube l.244) | INCOMPLET : silencieux, `AudioAssets.ids = {}` (`src/shared/data/AudioAssets.lua:43`, vu) |
| `src/client/controllers/AudioMixController.lua` | Crée les `SoundGroup` sous `SoundService` (l.45-60), applique le volume effectif (l.82-91), baisse la musique pendant une réplique (`duckForVoice` l.125), coupe au focus perdu (l.163-170). | `init.client.lua:227` (drapeau `audioMix`, **éteint dans les trois profils**) ; appelé aussi par `FootstepController.lua:60,106` et par l'interface (`SettingsScreen.lua:125,251`, `SettingsPage.lua:164-191`, grep) | DORMANT |
| `src/client/controllers/BridgeAnimator.lua` | Pierres des ponts : elles volent et s'assemblent, près de la caméra (`SHOW_RANGE` l.12). Tag `OrreBridge`, attributs `Origin`, `Target`, `StartA`… (l.11, 202-204). `refresh` l.195, `step` l.216. | `MapAnimController.lua:359, 371` (grep) | TOURNE À VIDE : `BridgeService` est dormant (voir §1 serveur) |
| `src/client/controllers/CarteController.lua` | Démarre la carte : minicarte (`CartePageMini.start`, l.23), grande carte au toucher ou touche M (l.14, 25-40), menu d'arrivée protégé (l.31-34). | `init.client.lua:199` (`controller`, profil balade seulement : l.222-223 ; absent de `PLAYER_CONTROLLERS`) | EN LIGNE (balade) |
| `src/client/controllers/CaveAmbienceController.lua` | Ambiance des grottes : détecte l'entrée (`CavePlan`), teinte, cristaux qui pulsent (l.96-113), publie les facteurs `GrotteFacteur*` lus par `AtmosphereController` (l.46-48). | `init.client.lua:204` (drapeau `caveAmbience`, **ancien seulement** : `ServerConfig.lua:265`) | DORMANT |
| `src/client/controllers/EauController.lua` | Nappes d'eau (étiquette `EauNappe`) : affiche les Beam près de la caméra selon le palier (l.71-75), règle la transparence de l'eau du terrain (l.79-86). Boucle `task.spawn` (l.104-109). | `init.client.lua:225` (drapeau `water`, balade l.212 et val_daube l.242) | EN LIGNE si des nappes sont posées (supposé : étiquette non vérifiée dans la place) |
| `src/client/controllers/FootstepController.lua` | Bruits de pas du personnage. `start` sort sans boucle si aucun son `step_*` n'existe (l.45-55, 160-163). Son joué en `Sound` attaché à la racine (l.82-128). | `init.client.lua:243` (drapeau `footsteps`, balade l.215 et val_daube l.245) | PRÊT, SILENCIEUX (drapeau allumé, aucun son) |
| `src/client/controllers/ForestGlowsController.lua` | Lueurs ambrées dans le feuillage la nuit : réserve de grappes, halos Beam, lumière par grappe (l.81-138, 167-232). | `LightShaftsController.lua:379, 394, 518, 598` (lui-même démarré par `init.client.lua:218`) | EN LIGNE (via LightShafts) |
| `src/client/controllers/HorizonController.lua` | Horizon lointain : trois anneaux de crêtes, blocs et coins ancrés, sans collision (l.23-39, 56-104). Données `src/shared/data/carte/Horizon.lua` présentes (Glob). | `init.client.lua:291` (drapeau `horizon`, **balade seulement** : l.217) | EN LIGNE (balade) |
| `src/client/controllers/LightQualityController.lua` | Palier de lumière (rayons, bloom, flou, nuages) selon le préréglage et l'attribut `QualiteEffets` (l.34-48). Donne le palier à `AtmosphereController` (`setDriven` l.95-100). | `init.client.lua:187` (`controller`, balade l.225 et val_daube l.193) | EN LIGNE |
| `src/client/controllers/LightShaftsController.lua` | Rayons de soleil entre les arbres : deux `Beam` par rayon (l.2-5, 44-54), choix des trouées 1 fois par seconde (l.370-443), recensement des arbres dans `Workspace.Carte` et `World` (l.152-220). Publie `SousBoisFacteur` (l.71, 449-458). | `init.client.lua:218` (drapeau `lightShafts`, balade l.211 et val_daube l.241) | EN LIGNE |
| `src/client/controllers/MusicController.lua` | Musique par région et situation (en-tête l.2-6), décision toutes les 0,5 s (l.35, 256-267), fondu croisé (l.184-199). Pistes dans `MusicData`, silence si `assetId` absent (l.228). | `init.client.lua:207` (drapeau `music`, **ancien seulement** : l.67 éteint, l.265) | DORMANT |
| `src/client/controllers/MusicDuck.lua` | Gain d'atténuation de la musique pendant les dialogues (attribut `MusicDuck`, l.21, 47-50), lissage `DuckLogic` toutes les 0,1 s (l.62-68). | personne (grep ; `MusicController.lua` lu en entier : aucune référence) | DORMANT, sans consommateur (l.7-8 le dit) |
| `src/client/controllers/NightLightsController.lua` | Fenêtres (rôle `Glass`) et lanternes (rôle `Glow`, attaches `PointCarte`) qui s'allument du couchant au matin, 8 lumières au plus (en-tête l.2-7). Mise à jour 4 Hz, purge toutes les 20 ticks (l.266). | `init.client.lua:214` (drapeau `dayNightWeather`, balade et val_daube) | EN LIGNE |
| `src/client/controllers/PerfMonitor.lua` | Images par seconde sur 90 images (l.9-46, 69-74). | `QualityController.lua:19, 145` ; `DiagnosticController.lua:17, 220, 269` | EN LIGNE |
| `src/client/controllers/QualityController.lua` | Préréglage de qualité : détection, adaptation par FPS (l.116-134), ombres (l.105), attribut `QualiteEffets` (l.87-96), `shouldSkipFrame` (l.220-231). | `init.client.lua:96` (`launcher.run`, sans drapeau : tous les profils) | EN LIGNE |
| `src/client/controllers/QualitySafe.lua` | Accès protégé à `QualityController` : valeurs neutres si le module échoue (l.17-24). Utilisé par AmbientParticles (l.22), ArbresLod (l.15), Eau (l.14), LightQuality (l.19), LightShafts (l.40), NightLights (l.27), Vent (l.13), Vegetation (l.15), VilleLod (l.12). | Modules ci-contre | EN LIGNE (outil) |
| `src/client/controllers/SfxController.lua` | Bruitages (événements `PlayVfx`, l.175-199), interface (clics, pages, l.204-234), progression (l.243-262), ambiances et musique d'ambiance (l.370-434). Réglages `VolumeEffets` et `VolumeMusique` (l.45-47). | `init.client.lua:172` (`controller`, val_daube seul : `PLAYER_CONTROLLERS` l.188 ; absent de balade l.221-227) | EN LIGNE (val_daube), DORMANT (balade) |
| `src/client/controllers/VegetationController.lua` | Végétation stylisée construite par code autour de la caméra (arbres, fleurs, herbe, champignons), palier de densité (l.50-51, 558-619). | `MapAnimController.lua:339` (`start`), `:367` (`step`) ; `start` sort si `OLD_PLANTS` est faux (l.20, 687-689) | DORMANT : `OLD_PLANTS` = `oldWorld`, faux en balade et val_daube |
| `src/client/controllers/VentController.lua` | Vent partagé : souffle commun, `Workspace.GlobalWind` (l.176-195), os des plantes proches, 0,5 s entre les choix (l.15-16, 109-138). | `MapAnimController.lua:366` (`step`) ; `ArbresLodController` (`inscrire`, `retirer`) | EN LIGNE (balade et val_daube, via MapAnim) |
| `src/client/controllers/VilleLodController.lua` | Échange les îlots de ville (tag `VilleIlot`) entre version proche et lointaine, 4 échanges au plus par passage (l.14-20, 70-100). | personne (grep) | PRÊT À BRANCHER (rien ne l'appelle ; tag non vérifié dans la place) |

### Serveur : ancien monde, en réserve (8)
| Fichier | Ce qu'il fait vraiment | Appelé par | État |
|---|---|---|---|
| `src/server/AncienMonde.lua` | Démarre l'ancien monde (terrain, plateau, grottes, villes, ponts, falaises). `start` refuse la place Orrevane par `assert` sur l'identifiant (l.22, 26-29). | `init.server.lua:292-296`, seulement si `profile.oldWorld` (profil `ancien`) | DÉPASSÉ (réserve) |
| `src/server/services/BootstrapService.lua` | Crée `Workspace.World` (l.30-40), pose un point d'apparition et retient le joueur le temps de la génération (l.43-96). | `AncienMonde.lua:34, 45-47` | DÉPASSÉ |
| `src/server/services/BridgeService.lua` | Ponts construits à l'approche : modèles `OrreBridge` (l.91-93), collisions par tranche (l.126-137), boucle 0,1 s (l.140-156). | `AncienMonde.lua:60` | DÉPASSÉ |
| `src/server/services/CaveService.lua` | Cristaux `CristalGrotte` chargés par case de 128 studs autour des joueurs (l.57-68, 126-162), boss de la chambre (l.91-114). Dossier `Workspace.Caves` (l.117-119). | `AncienMonde.lua:49` | DÉPASSÉ |
| `src/server/services/CityDecor.lua` | Réverbères, bannières, cheminées, pièces étiquetées `OrreLamp`, `OrreBanner`, `OrreChimney` (l.25-60, 63-101). | `CityService.lua:184, 291` | DÉPASSÉ |
| `src/server/services/CityService.lua` | Construit les villes à l'approche et les retire au-delà de `UNLOAD_MARGIN` (l.19-21, 312-336). Mesh d'un kit (`ServerStorage.Assets.Kit`, l.34-40), volumes provisoires sinon. | `AncienMonde.lua:58` | DÉPASSÉ |
| `src/server/services/CliffWallService.lua` | Parois de roche du plateau par case de 128 studs, au plus 40 pièces par image (l.18-26, 60-69, 136-162). | `AncienMonde.lua:50-57`, si `features.cliffWalls` (ancien seulement, `ServerConfig.lua:265`) | DÉPASSÉ |
| `src/server/services/GreyboxService.lua` | Prototype gris phase G : sol, point d'apparition, trois camps de slimes, PNJ, enclume `Forge`, ateliers (l.96-237). `start` l.303. | `AncienMonde.lua:15, 37` seulement, quand il n'y a pas de `World` (l.36-38) | DÉPASSÉ (prototype). Ne tourne pas dans Orrevane : `AncienMonde` refuse la place (voir §5, point 15) |

## 2. Comment ça marche ensemble
**Lumière et ciel (balade et val_daube)** : `init.client.lua` démarre `QualityController` (l.96), qui règle les ombres et le palier (`QualityController.lua:98-113`). `LightQualityController` (l.187) reçoit le palier par `onChanged` (l.109-113). `AtmosphereController` (l.210) prend la main (`setDriven(true)`, l.457) : toutes les 0,25 s, `step` (l.377-434) lit l'heure serveur, la météo (`Weather.at`), les ambiances (`currentMoods`, l.337-375), puis applique `LightingRig.apply` (l.425). `NightLightsController` (l.214) et `LightShaftsController` (l.218) lisent la même heure via `Lighting.ClockTime`. `LightShaftsController` recense les arbres (`record` l.124-150) et publie `SousBoisFacteur` ; il pilote `ForestGlowsController` (l.379, 394, 518, 598).

**Végétation et ponts (balade)** : `init.client.lua:175` démarre `MapAnimController`. Il appelle `VegetationController.start` (l.339), qui sort aussitôt (l.687-689). Il appelle `BridgeAnimator.refresh` (l.359) et `step` (l.371), `VentController.step` (l.366) et `VegetationController.step` (l.367). Le vent bouge les os des plantes proches (`VentController.lua:109-195`).

**Son (val_daube)** : `SfxController` (l.172) joue les événements `PlayVfx` (l.175-199), les clics d'interface (l.204-234) et les ambiances en boucle (l.370-421). `AudioBaladeController` (l.221) et `FootstepController` (l.242) sont démarrés dans les deux profils, mais sans son : `AudioAssets.ids` est vide (`AudioAssets.lua:43`). `AudioMixController` n'est démarré dans aucun profil.

**Carte (balade)** : `CarteController` (l.199) démarre la minicarte et la grande carte (`CarteController.lua:18-41`). `HorizonController` (l.291) pose les crêtes autour du joueur (`HorizonController.lua:203-224`).

**Dormant** : `MusicController`, `CaveAmbienceController`, `AudioMixController` (drapeaux éteints ou ancien seulement), tous les services serveur de ce lot (`AncienMonde` n'est lancé que par `ancien`).

## 3. État, un seul mot par système
- Lumière, ciel, météo (`AtmosphereController`, `LightQualityController`, `NightLightsController`) : **EN LIGNE** (balade, val_daube).
- Rayons et lueurs de forêt (`LightShaftsController`, `ForestGlowsController`) : **EN LIGNE** (balade, val_daube).
- Qualité et FPS (`QualityController`, `QualitySafe`, `PerfMonitor`) : **EN LIGNE** (tous).
- Vent des plantes et ponts (`VentController`, `MapAnimController`, `BridgeAnimator`) : vent **EN LIGNE** ; ponts **TOURNENT À VIDE** (aucun pont posé par le code actif).
- Végétation stylisée (`VegetationController`) : **DORMANT** (ancien seulement). Le registre dit « en ligne » : écart.
- Carte (`CarteController`, `HorizonController`) : **EN LIGNE** (balade).
- Particules d'ambiance (`AmbientParticlesController`) et sons de combat et d'interface (`SfxController`) : **EN LIGNE** (val_daube seul).
- Eau (`EauController`) : **EN LIGNE** si les nappes sont posées (supposé).
- Pas et ambiance sonore balade (`FootstepController`, `AudioBaladeController`) : **INCOMPLET** : le code tourne, aucun son.
- Mixage des volumes (`AudioMixController`) : **DORMANT** (drapeau `audioMix` éteint partout).
- Musique (`MusicController`) : **DORMANT** (ancien seulement).
- Atténuation de musique (`MusicDuck`) : **DORMANT**, pas de consommateur.
- Grottes (`CaveAmbienceController`, `CaveService`) : **DORMANT**.
- Arbres premium (`ArbresLodController`), îlots de ville (`VilleLodController`) : **PRÊTS À BRANCHER**, aucun appel.
- Ancien monde serveur (`AncienMonde` et ses 7 services) : **DÉPASSÉ**.

## 4. Pour brancher
- **Mixage** (`AudioMixController`) : drapeau `audioMix = true` dans un profil (`ServerConfig.lua:69`) et `startOptional("audioMix", ...)` (déjà présent, `init.client.lua:227`). Les réglages sont posés par l'interface (`SettingsPage.lua:164`), mais rien ne les applique tant que le mixeur ne tourne pas.
- **Îlots de ville** (`VilleLodController`) : une ligne `startOptional` ou `controller` dans `init.client.lua`, et l'appel `start` depuis `MapAnimController`. Tag `VilleIlot` à vérifier dans la place (supposé : posé par `tools/monde_gen/30_villes.luau`).
- **Arbres premium** (`ArbresLodController`) : `start` à appeler, et le dossier `ReplicatedStorage.ModelesArbres` doit exister dans la place (non vérifié). Étiquette `ArbrePremium` posée par `tools/studio/installer_arbres.luau` (cité dans l'en-tête l.5).
- **Pas** : un son `step_<famille>_<1..4>` dans `SfxCustom.sounds` ou `AudioAssets.ids` suffit ; sans cela, rien ne joue (`FootstepController.lua:45-55`).
- **Audio balade** : remplir `AudioAssets.ids` (`AudioAssets.lua:43`). Tant que la table est vide, rien ne joue.
- **Musique** : `MusicController` ne tourne qu'avec le drapeau `music` (ancien) ; pour la balade, il faudrait l'ajouter à un profil et des `assetId` dans `MusicData`. `MusicDuck` exige en plus que `MusicController` lise son gain.
- **Grottes** : aucune cible hors `AncienMonde` (`CaveService` dépend du `World` et du plateau de l'ancien monde).

## 5. Pièges et bugs vus (fichier:ligne)
1. **Redémarrage impossible après stop** : `MusicController.lua:304-311` (`stop` ne remet pas `started` à faux, `start` sort si `started`). Même schéma : `QualityController.lua:137-173`. Latent : aucun appelant de `stop` dans `src` (grep).
2. **Connexion jamais coupée** : `CaveAmbienceController.lua:187-196` (Heartbeat non stocké, pas de `stop`). Module dormant.
3. **Dépendance directe** : `CaveAmbienceController.lua:24` requiert `QualityController` et non `QualitySafe` ; `:97, :167` appellent `current()` sans garde. Dormant.
4. **Rescan lourd** : `CaveAmbienceController.lua:32, 66-84` parcourt `Workspace.Caves` entier toutes les 2 s. Le coût grandit avec `LOAD_RADIUS = 700` (`CaveService.lua:23`). Coût non mesuré.
5. **Réglages sans effet** : `AudioMixController.lua:82-91` (`apply`) ne parcourt que `soundGroups`, vide tant que `start` (l.153-160) ou `routeSound` (l.131-140) n'a pas tourné. Le mixeur ne tourne dans aucun profil (drapeau éteint). Les curseurs de volume de l'interface (`SettingsPage.lua:164-191`) ne font donc rien pour la musique et les ambiances. Supposé pour l'interface, prouvé pour le mixeur.
6. **Effets hors mixeur** : `SfxController.lua` ne contient aucune référence à `SoundGroup` ni à `routeSound` ; ses sons ne passent pas par `AudioMixController` (en-tête `AudioMixController.lua:8-9` le confirme : les curseurs historiques restent la référence). Réglage réel : `VolumeEffets` seul (`SfxController.lua:45-46, 71`).
7. **Deux systèmes de musique** : `SfxController.lua:375-421` joue des pistes d'ambiance (`SfxData.music`) ; `MusicController.lua:226-254` joue `MusicData`. Un seul tourne à la fois dans les profils actuels (`SfxController` en val_daube, `MusicController` en ancien), mais la redondance est réelle.
8. **Commentaire périmé** : `FootstepController.lua:9` dit que le drapeau `footsteps` reste à faux ; `ServerConfig.lua:215` et `:245` le mettent à vrai dans balade et val_daube.
9. **Commentaire périmé** : `LightShaftsController.lua:22-25` donne un branchement sur le drapeau `dayNightWeather` ; `init.client.lua:218` utilise `lightShafts`.
10. **Commentaire faux** : `AncienMonde.lua:3-4` dit que `start` refuse selon le profil `ancien` ; le code refuse sur l'identifiant de la place seulement (l.26-29). Le profil est filtré plus haut (`init.server.lua:292`).
11. **Écart registre** : `VegetationController.lua:18-20, 687-689` ne tourne que si `oldWorld` ; `ServerConfig.lua:235, 259` le mettent à faux pour balade et val_daube. Le registre dit « en ligne ».
12. **Profil absent** : `.claude/CLAUDE.md` parle du profil `tranche`. `ServerConfig.profiles` ne définit que `balade`, `val_daube`, `ancien` (`ServerConfig.lua:208, 238, 262`). `apply` (l.290-294) garde le profil courant si le nom est inconnu.
13. **Garde absente** : `AtmosphereController.lua:403` lit `LightingMoodsData.regions[moodRegion].glow` sans contrôle. Une erreur tombe dans le `pcall` de `step` (l.464) et s'imprime à chaque tick de 0,25 s. Supposé : `LightingMoods.regionId` renvoie toujours une région valide (non lu : `src/shared/logic/LightingMoods.lua`).
14. **Lot 15 dépend d'un module dormant** : `GreyboxService.lua:161` (cité dans la fiche du lot 15) pose le tag `Forge` ; ce service ne démarre que par `AncienMonde.lua:37`, refusé dans Orrevane (l.27-29). Les enclumes et ateliers de la place viennent donc de la place elle-même, pas de ce code. À vérifier dans la place (hors lot).
15. **Boucles sans arrêt** : `CityService.lua:312-336`, `CliffWallService.lua:151`, `CaveService.lua:127`, `BridgeService.lua:148` (dormants) ; `VegetationController.lua:696-709` et `MusicDuck.lua:62-68` (actifs ou dormants) n'ont pas de `stop`.
16. **File O(n)** : `CliffWallService.lua:63` retire le premier élément d'une `table` à chaque pièce (`table.remove(pending, 1)`). Mineur, dormant.
17. **Musique de menu** : `MusicController.lua:274` lit `MusicData.tracks.musique_menu.fadeOut` sans garde (supposé : clé présente dans `MusicData`, non lu).

## 6. Écarts avec le plan directeur et le guide
- Non vérifiés : `docs/refonte/PLAN_DIRECTEUR.md` et `docs/reprise/GUIDE_INTERFACES_ET_JEU.md` ne font pas partie du lot. Le registre et `07_ANALYSE.md` les situent hors de la fiche.
- Écart avec le registre : `VegetationController` (« en ligne » dans le registre, dormant dans le code, voir §5.11).
- Écart avec les documents d'équipe : `.claude/CLAUDE.md` cite le profil `tranche` (absent de `ServerConfig.lua`, voir §5.12).

## 7. Non lu ou non vérifié
- Lus en entier : les 32 fichiers du lot.
- Lus en partie seulement : `src/shared/data/ServerConfig.lua` (l.55-84 et l.196-302 ; l.85-195 non lus) ; `src/client/init.client.lua` (grep et l.36-57 ; le reste non lu).
- Cités sans être lus (hors lot) : `VfxPool`, `RemoteClient`, `State`, `WorldMode`, `CartePage`, `CartePageMini`, `CombatController`, `LightingMoods`, `LightingRig`, `DayNight`, `Weather`, `Spawning`, `WorldPlaces`, `MusicData`, `SfxData`, `SfxCustom`, `AudioAssets` (l.43, 57-79 vus par grep), `AmbientParticlesData`, `ForestGlowsData`, `EauData`, `NightLightsData`, `VegetationData`, `carte/Horizon.lua` (présence vue par Glob), `TerrainService`, `WorldService`, `PlateauService`, `NpcService`, `MapAnimController` (lu seulement l.333-375 et grep).
- Non vérifié dans la place Orrevane : présence des étiquettes `EauNappe`, `OrreBridge`, `VilleIlot`, `ArbrePremium`, `OrreLamp` ; dossier `ModelesArbres` ; contenu des pistes `MusicData`.
- Non mesuré : coût réel sur téléphone (`LightShafts`, `NightLights`, `VegetationController`), fluidité des rescans de `CaveAmbienceController`.
