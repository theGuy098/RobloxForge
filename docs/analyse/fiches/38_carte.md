# Fiche lot 38 : carte, lumière, son

Date : 29 décembre 2026. Périmètre : 32 fichiers du lot 38 (source : `docs/analyse/REGISTRE.csv`, lignes `38 carte lumiere son,...`). Tous sont sous `src/shared/logic/`. Méthode : Read en entier, aucune commande, Grep seulement pour vérifier un appel.

Légende : **vu** = ligne lue dans le fichier ; **supposé** = non prouvé, à vérifier.
Colonne « profil » = valeur du registre (`en ligne`, `ancien jeu seulement`, `prepare (val_daube)`, `charge par aucun profil`).

## 1. Une ligne par fichier

| Fichier | Ce qu'il fait vraiment | Profil (registre) | État |
|---|---|---|---|
| `BiomeTint.lua` | Palettes de teinte des arbres par biome, adoucies pour le feuillage (l.24-25, 66-68), mélange d'écotone (`blend` l.84), variation par graine (`jitter` l.106), `apply` recolore les MeshPart par nom (l.117-129). Require des teintes l.16-18. | charge par aucun profil | PRÊT À BRANCHER |
| `BridgeGeometry.lua` | Géométrie pure d'un pont de pierre : tablier (`deckY` l.50), arches (`archY` l.70), pierres (`stones` l.83), dalles de marche (`segments` l.162), calendrier d'assemblage et démontage (`arrival` l.181, `dismantle` l.209), déclencheurs par rive (`triggers` l.254). | en ligne | EN LIGNE (logique), appelant non vérifié |
| `Buildings.lua` | Compose un bâtiment depuis le kit : `stack` empile RDC, étages, toit (l.34-47), `plan` borne les étages et la palette (l.50-79). Retourne des pièces, ne crée rien. | en ligne | EN LIGNE (logique) |
| `CarteRelief.lua` | Lecteur du continent : décodage de la grille (l.94-149), indexation des rivières et routes (l.169-207), `new` (l.209), hauteur, eau, pente, route (`sample` l.316-424), biome (l.457-471). 484 lignes, le plus gros du lot. | en ligne | EN LIGNE |
| `CarteSols.lua` | Matière du sol par biome, pente et distance à l'eau (`pick` l.113-147), routes pavées (`road` l.96-109), case peinte (`slot` l.152-159). 36 biomes dans `SOILS` (l.27-67). | en ligne | EN LIGNE (logique) |
| `CarteVue.lua` | Carte vue de haut : passage monde-écran (`versEcran` l.43, `versMonde` l.47), bornage et zoom (`borner` l.57, `zoomer` l.79), image la plus fine (`tuilePour` l.133), étiquettes sans chevauchement (`disposer` l.201-259), minicarte (`surMinicarte` l.268), éclaircissage des dessins (`eclaircir` l.292). Logique pure. | en ligne | EN LIGNE (logique) |
| `CaveAmbience.lua` | Ambiance des grottes : profondeur (`depth` l.87), type de salle (`roomKind` l.94), poids d'entrée (`entranceWeight` l.111), fondu (`blend` l.137), pulsation des cristaux (`crystalPulse` l.171), échos déterministes (`echoAt` l.180). Renvoie des facteurs, n'applique rien. Données chargées l.13-36. | ancien jeu seulement | DORMANT |
| `CavePlan.lua` | Plan des grottes du plateau : tunnels ondulés (`windingPath` l.117), bouches (`mouth` l.163), dôme de la chambre (`dome` l.174), piliers (`buildPillars` l.191), lumières (`addLights` l.215), requêtes par case (`chunkPrimitives` l.340, `contains` l.413, `floorY` l.441), validation (`isConnected` l.491, `validate` l.545). | ancien jeu seulement | DORMANT |
| `CityPlan.lua` | Plan d'une ville déterministe : îlots et façades (`generate` l.40-92), rues, avenue, croisements, remparts, tours et portes (`surroundings` l.102-184). | en ligne | EN LIGNE (logique) |
| `CliffLedges.lua` | Corniches de la falaise du plateau : colonnes en échelle sur l'anneau de rayon 7150 (`column` l.72-127), tranches de streaming (`slice` l.140). S'appuie sur `relief.sample`. | ancien jeu seulement | DORMANT |
| `CliffWall.lua` | Parois de roche posées par-dessus la pente : colonnes et trois strates (`build` l.195-245), type de strate (`pickKind` l.185), rayon à une hauteur donnée (`radiusAtHeight` l.108), plafond de blocs (`plan` l.272), requête par case (`chunkSegments` l.303). Omet les colonnes près des rampes et des bouches (l.128-172). Aucun Part ici (l.5). | ancien jeu seulement | DORMANT |
| `ColorationArbres.lua` | Couleur des arbres : palette par biome (`palette` l.57), mélange (`melanger` l.63), graine stable (`graine` l.73), nuance par arbre (`varier` l.79), couleur par nom de pièce (`couleur` l.119), recoloration (`appliquer` l.129). | charge par aucun profil | DOUBLON (§5) |
| `DayNight.lua` | Cycle jour/nuit : heure de jeu depuis l'heure serveur (`clockTime` l.218), phase (`phase` l.247), éclairage interpolé en HSV entre images clés (`lighting` l.290), heure du soleil (`sunClock` l.275), luminance du sol (`groundLuma` l.318). | en ligne | EN LIGNE (logique) |
| `Eau.lua` | Eau : lecture du tracé (`lire` l.11), repères tous les pas et sens du courant (`reperes` l.20, `orienter` l.37), largeur de bande (`largeur` l.48), matière du fond (`fond` l.53), affichage selon distance et qualité (`visible` l.63). | en ligne | EN LIGNE (logique) |
| `FootstepPlan.lua` | Cadence des pas : accumule le temps et renvoie le numéro du pas (`advance` l.47-72), premier pas immédiat (`READY` l.33), temps plafonné à 0,25 s (l.29). Requiert `Footsteps` (l.9-16). | en ligne | EN LIGNE (logique) |
| `Footsteps.lua` | Bruits de pas : famille sonore par matériau (`family` l.85, `FAMILY_OF` l.28-58), cadence selon la vitesse (`interval` l.93), identifiant logique `step_<famille>_<n>` (`soundId` l.102), variation déterministe (`variation` l.110), volume selon la distance (l.123-136), plafond de sons simultanés (l.139-146). Les sons ne sont pas branchés (l.6-8). | en ligne | LOGIQUE EN LIGNE ; SONS PRÊTS À BRANCHER |
| `ForestGlows.lua` | Lueurs ambrées du feuillage : grappes autour du joueur à partir des arbres (`clusters` l.57), brins pendants (`strands` l.107), allumage selon le soleil (`level` l.50), opacité du halo (`haloAlpha` l.127). Require à chemin relatif, l.6. | en ligne | EN LIGNE (logique) |
| `Horizon.lua` | Horizon lointain : décodage de la grille réduite (`Horizon.new` l.35-68), crête la plus haute par secteur et par plan (`secteur` l.84-109), tour complet pour tests (`regarder` l.112). Rendu annoncé dans `HorizonController` (l.5, non lu). | en ligne | EN LIGNE (logique) |
| `LightShafts.lua` | Rayons de soleil entre arbres : couvert forestier (`forestCover` l.86), trouées candidates (`candidates` l.229), choix (`select` l.293), géométrie alignée sur le soleil (`geometry` l.354), fondu et respiration (`distanceFade` l.400, `breath` l.409). Require à chemin relatif, l.8. | en ligne | EN LIGNE (logique) |
| `LightingMoods.lua` | Ambiances par-dessus la lumière de l'heure (région, météo, intérieur) : `apply` l.60, `applyAll` l.105, poids qui glissent dans le temps (`approach` l.129), identifiant de région ancien ou nouveau (`regionId` l.114). Require à chemin relatif, l.5. | en ligne | EN LIGNE (logique) |
| `LocalZones.lua` | Zones de chasse de la place : zones rattachées à une ville (`zones` l.18-21, rayon 380 l.15), zone d'un camp d'après son nom (`ofCamp` l.35), zone sous un point (`zoneAt` l.40), région de récolte la plus proche (`regionAt` l.65). Requires à chemin relatif, l.6-7. | prepare (val_daube) | PRÊT À BRANCHER (profil val_daube seulement) |
| `MusicDirector.lua` | Direction musicale : décision selon le contexte et la mémoire (`decide` l.149), priorité des états (`rawState` l.121), silence déterministe entre deux explorations (`silenceFor` l.142), piste par région (`trackFor` l.96). Ne joue aucun son (l.10-11). | en ligne | EN LIGNE (logique) |
| `NightLights.lua` | Lumières du soir : niveau d'allumage selon l'heure (`level` l.43), lanternes et vitres par rôle ou matériau Neon (`classify` l.115), exclusion eau et feu par mot entier (`exclusion` l.175), choix des lampes les plus proches (`pick` l.240). Require à chemin relatif, l.5. | en ligne | EN LIGNE (logique) |
| `PerfBudget.lua` | Budgets de Parts par préréglage et par zone (`partBudget` l.42), plafond d'une demande (`clampCount` l.49), liste des dépassements (`report` l.58), plafonds par modèle de créature (l.88-98). | charge par aucun profil | PRÊT À BRANCHER (rien ne l'appelle dans ce lot) |
| `PlanArbres.lua` | Plan de plantation du monde local : biome par point (`lieu` l.130, ancres l.22-30), essence et modèle (`choisir` l.170), sous-bois dense par région (`sousBois` l.214). La pose est faite ailleurs (l.3-4, non lu). | charge par aucun profil | PRÊT À BRANCHER ; doublon possible, voir §5 |

Lignes du lot 38 non encore lues : voir §7 (mise à jour à chaque tranche).

## 2. Comment ça marche ensemble
**Carte (en ligne, supposé)** : `CarteRelief.new(data)` reçoit la grille et les tracés (`data` : `hauteurs`, `biomes`, `eaux`, `routes`, `figes`, `calmes`, `nomsBiomes`, l.14-36). `sample(x, z)` donne la hauteur, le niveau d'eau, la nature de l'eau, la pente, la distance à la rive, et la route la plus proche (l.41-51). `CarteSols.pick` reçoit ces valeurs et choisit la matière (l.113-124). Le code qui appelle ces fonctions (`TerrainService`, `40_zone_terrain.luau`) est hors de ce lot pour l'instant : à confirmer par grep.

## 3. État
- Teinte des arbres (`BiomeTint`) : **PRÊT À BRANCHER**, aucun profil ne le charge.
- Géométrie du pont (`BridgeGeometry`) : **PRÊT À BRANCHER** côté logique ; appelant à confirmer.
- Bâtiments depuis le kit (`Buildings`) : **EN LIGNE** côté logique (registre : en ligne).
- Lecteur de relief (`CarteRelief`) et sols (`CarteSols`) : **EN LIGNE** (registre : en ligne).

## 4. Pour brancher
- Teinte : appeler `BiomeTint.apply(model, palette, seed, amount)` sur les arbres posés ; données dans `src/shared/data/monde/teintes` (l.16-18, chemin requis `script.Parent.Parent.data.monde.teintes`). Aucun drapeau.
- Carte : données `src/shared/data/carte` (grille, biomes, eaux, routes) injectées dans `CarteRelief.new` ; noms de biomes `nomsBiomes` doivent correspondre aux clés de `CarteSols.SOILS` (`CarteSols.lua:27`). Vérifier cette correspondance avant de brancher.
- Sols : `CarteSols.slot(sols, region, material, onRoad)` attend une table `SolsData` (`CarteSols.lua:152`).

## 5. Pièges et bugs vus (fichier:ligne)
1. **Division par zéro possible, rivière** : `CarteRelief.lua:404` calcule `out / (width / 2)` sans garde sur `width` ; `width` vient de `s.w` (l.397, lu l.173-186 sans contrôle). Si une rivière a une largeur nulle, `u` devient NaN ou infini. Supposé : le tracé ne contient jamais de largeur nulle ; à vérifier dans les données.
2. **Index non gardé** : `CarteSols.lua:158` fait `sols.cases[key].numero` ; si `key` n'existe pas dans `cases`, l'erreur tombe au runtime. Supposé : les clés sont toutes présentes ; à vérifier dans `SolsData`.
3. **Ancre de pont nulle** : `BridgeGeometry.lua:131-132` force `:: number` sur `archY`, qui renvoie nil hors des arches (l.80). Les bornes (6 et `length - 6`, l.65 et l.61) rendent cela improbable, mais un pont plus court que la marge casserait. Supposé.
4. **Longueur nulle** : `BridgeGeometry.lua:242-243` divise par `length` sans garde : deux rives confondues donnent NaN. Supposé : l'appelant ne le fait pas.
5. **Palette incomplète** : `Buildings.lua:66` lit `colors[slot]` sans garde ; une palette qui ne couvre pas un slot donne `color = nil`. Supposé : toutes les palettes sont complètes.
6. **Commentaire faux** : `CarteRelief.lua:299-301` et `CarteSols.lua:2-3` renvoient à des fichiers de génération (`tools/monde_gen/...`) absents de ce lot ; non vérifié.
7. **Fonction inutile** : `CarteRelief.lua:477-479` `height` renvoie seulement `(sample(x, z))`, sans logique propre. Mineur.
8. **require non gardé** : `CliffLedges.lua:13` fait `require("./Seeded")` sans la branche `if game ~= nil` utilisée partout ailleurs (`CaveAmbience.lua:29-36`, `CavePlan.lua:16-23`). Vu : écart de forme. Supposé : le require échoue dans Roblox ; module dormant, donc sans effet aujourd'hui.
9. **Constantes dupliquées** : `CarteVue.lua:37` fixe `ETENDUE = 33000` en dur, alors que `CarteRelief.lua:14-16` lit `etendue` dans les données. Supposé : les deux valeurs sont égales ; à vérifier dans `data/carte`.
10. **Commentaires qui se contredisent** : `CaveAmbience.lua:3` dit que `CaveAmbienceController` applique les facteurs ; `CavePlan.lua:5` dit que `CaveService` éclaire. Aucun de ces deux services n'est dans ce lot : grep à faire.
11. **Tableau vide possible** : `CityPlan.lua:60` lit `kit.models[1 + floor(...)]` sans garde ; un kit sans modèle plante. Supposé : le kit n'est jamais vide.
12. **DOUBLON teinte des arbres** : `ColorationArbres.lua:129` (`appliquer`) et `BiomeTint.lua:117` (`apply`) font le même travail : palette par biome, graine par arbre, recoloration des MeshPart par nom. Données différentes : `data/PalettesArbres` (`ColorationArbres.lua:7-9`) et `data/monde/teintes` (`BiomeTint.lua:16-18`). Aucun des deux n'est chargé par un profil (registre). À trancher : garder un seul.
13. **Constantes recopiées** : `CliffWall.lua:66-69` recopie `MOUTH_OUT_INSET`, `MOUTH_RADIUS` et `CELL` de `CavePlan.lua:58-59, 64` (le texte l.65 et l.69 l'annonce). Une modification d'un côté casse l'autre sans erreur.
14. **Test annoncé, aucun test relevé** : `Eau.lua:3` dit « testée (tests/Eau.spec.lua) ». Le registre donne 0 test qui cite `Eau.lua`. Supposé : le fichier de test n'existe pas ou ne le cite pas ; à vérifier par grep du dossier tests.
15. **require à chemin relatif, sans garde** : `ForestGlows.lua:6`, `LightShafts.lua:8` et `LightingMoods.lua:5` font `require("../data/...")`. Les autres modules du lot passent par `if game ~= nil` (`BiomeTint.lua:16-18`). Vu : écart de forme. Le registre dit « en ligne » pour les trois. À vérifier avant de conclure à un bug : un outil de build réécrit-il ces chemins ? (grep de `tools/` à faire.)
16. **Sons non branchés** : `Footsteps.lua:6-8` dit que les pas restent ceux de Roblox tant que les sons ne sont pas branchés. Le registre dit « en ligne ». État réel : logique prête, sons non branchés. Référence `docs/direction_audio.md` non vérifiée.
17. **Champ absent possible** : `LightingMoods.lua:85` fait `out[field] *= ...` sans garde ; `LIMITS` ne protège qu'après coup (l.96-99). Un `mul` sur un champ absent de la lumière plante. Supposé : les données n'en ont pas.
18. **Coût quadratique** : `LightShafts.lua:245-258` compare chaque grand arbre à tous les autres, puis `LightShafts.lua:269-274` recompte les arbres par trouée. Non mesuré. À vérifier : qui appelle `candidates`, et à quelle fréquence.
19. **Petits doublons de code** : `smooth` ou `clamp01` recopiés dans `CarteRelief.lua:89`, `CaveAmbience.lua:61`, `DayNight.lua:203`, `LightShafts.lua:43`. Sans gravité.
20. **Renvoi à un module non lu** : `MusicDirector.lua:104-106` cite `Spawning.zoneAt` ; à vérifier qu'il existe (grep). Le même fichier annonce des délais (8 s, 12 s, l.6-7) : chiffres à vérifier dans `MusicData` (hors lot).
21. **require à chemin relatif, sans garde** : `NightLights.lua:5` et `LocalZones.lua:6-7`, même cas que le point 15. `LocalZones` est seulement préparé pour le profil `val_daube`.
22. **Doublon possible** : `PlanArbres.lua` (sous-bois et essences du monde local) et `PlanVegetation.lua` (où pousse chaque arbre d'un pays, lu plus tard dans ce lot). Décision à prendre après lecture de `PlanVegetation.lua`.
23. **Renvois non vérifiés** : `PerfBudget.lua:80` dit que `tests/BudgetCreatures.spec.lua` contrôle les manifestes ; `PlanArbres.lua:3-4` dit que `tools/studio/installer_arbres.luau` pose les arbres. À vérifier par grep.
24. **Plafonds sans appelant dans le lot** : `PerfBudget.lua:88-98` définit les plafonds de créatures. Le registre dit « charge par aucun profil ». Supposé : la vérification passe seulement par les tests.

## 6. Écarts avec le plan et le guide
Non vérifiés : `PLAN_DIRECTEUR.md` et `GUIDE_INTERFACES_ET_JEU.md` ne sont pas dans ce lot.

## 7. Non lu ou non vérifié
- Lus à ce jour (25) : `BiomeTint`, `BridgeGeometry`, `Buildings`, `CarteRelief`, `CarteSols`, `CarteVue`, `CaveAmbience`, `CavePlan`, `CityPlan`, `CliffLedges`, `CliffWall`, `ColorationArbres`, `DayNight`, `Eau`, `FootstepPlan`, `Footsteps`, `ForestGlows`, `Horizon`, `LightShafts`, `LightingMoods`, `LocalZones`, `MusicDirector`, `NightLights`, `PerfBudget`, `PlanArbres`.
- Reste à lire (7 fichiers) : `PlanVegetation`, `PlateauDensity`, `PlateauPlan`, `QualityProfile`, `Region`, `Relief`, `ReliefLocal`.
- Non prouvé : qui appelle chacun de ces modules (aucun grep fait à ce stade).
