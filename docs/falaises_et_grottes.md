# Parois de falaise et ambiance des grottes (suggestions #42 et #43)

Ce document décrit les parois de roche posées par-dessus la pente du plateau central (`CliffWall`,
`CliffWallService`) et l'ambiance des grottes (`CaveAmbience`, `CaveAmbienceData`,
`CaveAmbienceController`). Rien n'a été vérifié dans Roblox Studio : tout ce qui touche au rendu est à
valider en jeu (voir « À valider en Studio »).

## Pourquoi des parois

Le terrain est un champ de hauteurs voxel : la falaise de 120 studs est une pente de 300 studs
(`PlateauData.cliffHeight`, pente moyenne 0,4). Le champ de hauteurs ne peut pas faire de mur. Les
parois sont donc des blocs ancrés, posés par-dessus la pente, dont la face extérieure reste verticale.
Le terrain n'est jamais modifié.

## Schéma d'une colonne (coupe radiale, extérieur à droite)

```
  r = 7000 (bord du dessus)                       r = 7300 (pied)
  |                                                              
  |  y=144 ┌──────┐  strate 3 (haut)     face verticale          
  |        │ dalle│ ◄─ saillie 3..12, profondeur 12..22          
  |  y≈102 ├──────┴────┐  strate 2 (surplomb possible : saillie 14..22)
  |        │           │                                           
  |  y≈61  ├───────────┘  strate 1 (pied, « eboulis » possible)     
  |        │ roche voxel (pente 0,4, cachée par les blocs)        
  |  y=20  └─────────────  enterrée de 4 studs sous le pied (24)  
```

Chaque strate est posée à sa mi-hauteur sur la pente (`CliffWall.radiusAtHeight`), puis décalée vers
l'extérieur de sa saillie. La face intérieure ne descend jamais sous `topRadius` : le dessus du plateau
reste libre de tout bloc.

## Paramètres (`CliffWall.plan(plateauData, seed, options)`)

| Paramètre | Valeur | Rôle |
|---|---|---|
| `BANDS` | 3 | strates par colonne, du pied au dessus |
| `BASE_SPACING` | 120 studs d'arc | espacement des colonnes à pleine densité |
| `quality` | 0,25 à 1 (défaut 1) | densité : l'espacement vaut `BASE_SPACING / quality` |
| `maxParts` | 900 (défaut) | plafond de blocs ; l'espacement grandit jusqu'à tenir |
| `JITTER_BOUNDARY` | 5 studs | décalage des frontières de strates, par colonne |
| `RAMP_MARGIN` | 24 studs | dégagement autour du bord de chaque rampe |
| `ENTRANCE_HALF` | 40 studs | ouverture libre autour de l'axe de chaque bouche |
| `BURIED` | 4 studs | la strate basse descend sous le pied, sans jour au raccord |

Types de blocs (`kind`) : `dalle` (défaut), `eboulis` (pied, basculement plus fort), `surplomb` (saillie
forte), `pilier` (plus étroit, 45 % de la largeur). Un bloc a `cx, cy, cz`, `size {x, y, z}` (x tangentiel,
z radial), `yaw` (degrés, direction radiale), `tilt` (degrés, basculement léger), `tone` (0 à 1) et sa
boîte horizontale pour `CliffWall.chunkSegments(plan, minX, minZ, maxX, maxZ)`.

Exclusions : une colonne est omise en entier si l'un de ses trois points (dessus, milieu, pied) tombe sur
une rampe ou devant une bouche. Ainsi les rampes restent libres et chaque bouche garde son ouverture,
sur toute la hauteur de la falaise.

## Service serveur (`CliffWallService`)

- Plan calculé une fois au démarrage, graine `antique_couronne:falaise`, `quality = 0,5`,
  `maxParts = 600` (le serveur ne connaît pas l'appareil du joueur : valeur prudente pour mobile).
- Cases de 128 studs, chargées à moins de 420 studs d'un joueur, retirées au-delà de 560 studs.
- Budget de création : 40 Parts par image, file d'attente FIFO. Une case retirée avant d'avoir été
  construite n'exécute plus ses blocs en attente.
- Parts ancrées, `CanCollide = true`, matériau `Slate` (`Rock` pour `eboulis`), couleur interpolée entre
  `(78, 74, 70)` et `(150, 142, 130)` selon `tone`. Ombres seulement si `quality >= 0,75`.
- Tout est protégé par `pcall`. Dossier : `Workspace.CliffWalls`.

## Ambiance des grottes

### Calcul (`CaveAmbience`, pur)

- `depth(position)` : distance au bord du dessus, vers l'intérieur (0 à la bouche, ~7000 au centre).
- `roomKind(position)` : `chambre` dans un rayon de la chambre plus 30 studs, sinon `couloir`.
- `isInside(position, CavePlan)` : lit `CavePlan.contains`, sans le dupliquer.
- `entranceWeight` : poids qui monte de 0 à la bouche jusqu'à 1 à 25 studs (`TRANSITION_STUDS`), en courbe
  en S. Il évite un saut d'éclairage en franchissant l'entrée.
- `blend(depth, kind, playerPosition, entrances)` : renvoie des **facteurs** (ambiance, brouillard,
  cristaux) et les réglages de la teinte de grotte. Avec `depth = nil` (hors grotte), tout est neutre.
- `crystalPulse(time, position)` : scintillement sinusoïdal dont la phase vient de la position
  (fréquence 0,25 Hz, amplitude 0,2).
- `echoAt(index, kind)` : délai (9 à 22 s) et identifiant logique de son, tirés de la graine.

### Application (`CaveAmbienceController`, client, 5 Hz)

- Ne touche jamais à `Lighting.Ambient`, `Atmosphere` ni au brouillard. Météo et jour/nuit restent à
  `AtmosphereController`.
- Pose une `ColorCorrectionEffect` nommée `AmbianceGrotte` (désactivée hors grotte).
- Publie deux attributs sur `Lighting` : `GrotteFacteurAmbiance` et `GrotteFacteurBrouillard`. Si
  `AtmosphereController` les lit et les multiplie à ses valeurs, l'ambiance devient cohérente avec la
  grotte. Absents, ils valent 1 et ne changent rien.
- Sortie de grotte : effet désactivé, attributs retirés, luminosité des cristaux rétablie.
- Pulsation des cristaux seulement à moins de 80 studs du joueur, et seulement hors qualité `tres_bas`.
- Échos seulement au cœur de la grotte (poids >= 0,5), hors qualité `tres_bas`, via
  `SfxController.custom`.
- `setEnabled(false)` désactive l'ambiance et la restaure tout de suite.

### Sons à fournir

`CaveAmbienceData.kinds[*].echoes` liste des identifiants logiques : `cave_drip`, `cave_echo_stone`,
`cave_wind_low`. Aucun n'existe dans `SfxCustom`. `SfxController.custom` ne joue rien pour un nom inconnu,
donc la liste peut être posée avant les assets. `SfxData` contient `drip` (boucle d'eau
`WellWater_DrippyLoop_01`) : c'est une ambiance continue, pas un écho, elle n'est pas utilisée ici.

## Coût en Parts

- Plan complet à `quality = 1` : au plus 900 blocs (plafond). Une colonne donne au plus 3 blocs.
- Serveur à `quality = 0,5` : au plus 600 blocs au total, chargés par case. Une case proche de la falaise
  en compte quelques dizaines au plus.
- Aucune Part pour l'ambiance grotte : seulement une `ColorCorrectionEffect` et des modifications de
  `PointLight` existantes.

## Branchement (à faire par l'orchestrateur, pas écrit par cette tâche)

1. `src/server/init.server.lua` : après la ligne 37 (`local CaveService = require(...)`), ajouter
   `local CliffWallService = require(script.services.CliffWallService)`, puis appeler
   `CliffWallService.start()` à côté de `CaveService.start()` (ligne 119).
2. `src/client/init.client.lua` : après la ligne 17 (`local SfxController = require(...)`), ajouter
   `local CaveAmbienceController = require(script.controllers.CaveAmbienceController)`, puis appeler
   `CaveAmbienceController.start()` après `SfxController.start()` (ligne 63).
3. `src/client/controllers/AtmosphereController.lua` (optionnel, fichier d'un autre agent) : lire
   `Lighting:GetAttribute("GrotteFacteurAmbiance")` et `"GrotteFacteurBrouillard"` (défaut 1) et les
   multiplier à `Ambient`/`OutdoorAmbient` et `FogEnd`.
4. `SfxCustom` : ajouter les sons `cave_drip`, `cave_echo_stone`, `cave_wind_low` quand les assets existent.
5. `PlateauService` : les corniches de `CliffLedges` restent sur le même anneau (rayon 7000 à 7300). Les
   parois les recouvrent en partie. L'orchestrateur décide s'il faut garder les deux.

## À valider en Studio

- L'aspect réel : les dalles de 120 à 240 studs d'arc peuvent paraître trop grosses ou trop régulières.
  Ajuster `BASE_SPACING`, la saillie et `JITTER_BOUNDARY` après une capture.
- Le raccord avec le terrain voxel au pied (strate enterrée de 4 studs) et au dessus (face intérieure à
  `topRadius`).
- Le passage des bouches : la largeur libre de 80 studs (`ENTRANCE_HALF` de chaque côté) et la hauteur de
  la bouche doivent être vus depuis le dessus et depuis le pied.
- La lisibilité des cristaux (portée 18, luminosité 0,7 posée par `CaveService`) avec la teinte de grotte.
- La compatibilité avec la météo et le jour/nuit une fois `AtmosphereController` branché.
- Le coût réel en Parts et en mémoire sur mobile, pour choisir `quality` côté serveur.
- Aucun test Studio n'a été fait : les tests sont en Lune, sans API Roblox.
