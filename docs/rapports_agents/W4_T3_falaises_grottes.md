# Rapport W4_T3_falaises_grottes : parois de falaise et ambiance des grottes (suggestions #42, #43)

## 1) Fichiers créés (rien modifié d'existant)

- `src/shared/logic/CliffWall.lua` (pur)
- `tests/CliffWall.spec.lua`
- `src/server/services/CliffWallService.lua`
- `src/shared/logic/CaveAmbience.lua` (pur)
- `tests/CaveAmbience.spec.lua`
- `src/shared/data/CaveAmbienceData.lua`
- `src/client/controllers/CaveAmbienceController.lua`
- `docs/falaises_et_grottes.md`
- `docs/rapports_agents/W4_T3_falaises_grottes.md` (ce fichier)

`sourcemap.json` a été régénéré par `rojo sourcemap` pour l'analyse de types (fichier généré, à ne pas commiter
si vous le régénérez ailleurs).

## 2) Comportement

- **CliffWall.plan(plateauData, seed, options)** : parois de roche verticales posées par-dessus la pente
  (la pente voxel reste inchangée). Trois strates par colonne, de y = 20 (4 studs sous le pied) à y = 144
  (dessus), couvrant toute la falaise. Les colonnes proches des rampes et devant les bouches sont omises en
  entier. Déterministe par graine. `quality` (0,25 à 1) élargit l'espacement ; `maxParts` (défaut 900) est
  garanti par construction, avec un espacement qui grandit jusqu'à tenir dans la limite.
  `CliffWall.chunkSegments` renvoie les blocs d'une boîte, par case de 128 studs.
  `CliffWall.radiusAtHeight` inverse la pente (`PlateauData.cliffHeight`) par bissection.
- **CliffWallService** : construit les blocs par case près des joueurs (chargement à 420 studs, retrait à
  560) dans `Workspace.CliffWalls`. Budget de 40 Parts par image. Parts ancrées, collisions actives.
  Qualité serveur fixée à 0,5 et plafond à 600 blocs (prudence mobile). Tout en `pcall`. N'écrit pas le terrain.
- **CaveAmbience (pur)** : profondeur depuis le bord, type de salle (couloir ou chambre), test de vide via
  `CavePlan.contains`, poids d'entrée en 25 studs (courbe en S), facteurs multiplicatifs ambiance et brouillard,
  réglages de ColorCorrection, pulsation des cristaux, tirage déterministe des échos.
- **CaveAmbienceController** (client, 5 Hz) : ne touche ni à `Lighting.Ambient`, ni à `Atmosphere`, ni au
  brouillard. Pose sa propre `ColorCorrectionEffect` « AmbianceGrotte », publie les facteurs en attributs
  `GrotteFacteurAmbiance` et `GrotteFacteurBrouillard` sur `Lighting`, restaure tout à la sortie.
  `setEnabled(false)` coupe l'ambiance.

## 3) Lignes de branchement à faire par l'orchestrateur (non écrites ici)

1. `src/server/init.server.lua` : après la ligne 37 (`local CaveService = require(script.services.CaveService)`),
   ajouter `local CliffWallService = require(script.services.CliffWallService)`. Appeler
   `CliffWallService.start()` à côté de `CaveService.start()` (ligne 119).
2. `src/client/init.client.lua` : après la ligne 17 (`local SfxController = require(...)`), ajouter
   `local CaveAmbienceController = require(script.controllers.CaveAmbienceController)`. Appeler
   `CaveAmbienceController.start()` après `SfxController.start()` (ligne 63).
3. Optionnel, `AtmosphereController.lua` (fichier d'un autre agent) : lire les attributs
   `GrotteFacteurAmbiance` et `GrotteFacteurBrouillard` (défaut 1) et les multiplier à `Ambient`,
   `OutdoorAmbient` et `FogEnd`.
4. `SfxCustom` : ajouter `cave_drip`, `cave_echo_stone`, `cave_wind_low` quand les assets existent. Sans eux,
   aucun écho ne joue, sans erreur.
5. Décision à prendre : les corniches de `CliffLedges` (PlateauService) restent sur le même anneau. Les parois
   les recouvrent en partie.
6. Pas de remote à déclarer ni de donnée à ajouter à `RemoteDefinitions.lua` ni à `default.project.json`.

## 4) Résultats des commandes

- `lune run tools/lune/run_tests CliffWall` : 25 passés, 0 échoué.
- `lune run tools/lune/run_tests CaveAmbience` : 21 passés, 0 échoué.
- `stylua` sur les 7 fichiers Lua créés : OK (formatage appliqué).
- `selene` sur les 7 fichiers Lua créés : 0 erreur, 0 avertissement.
- `luau-lsp analyze` sur mes fichiers de source (sans les specs) : aucune erreur dans mes fichiers. Les seules
  erreurs restantes concernent `src/shared/logic/CavePlan.lua` (hors périmètre, pré-existantes, lignes 288, 351,
  424, 449). Les specs signalent `UnknownGlobal` pour `expect`/`it`, comme les specs existantes.

## 5) Limites, points fragiles, à valider en Studio

- Aucun test Studio. Le rendu des parois (taille des dalles de 120 à 240 studs d'arc, saillie, raccord au
  pied et au dessus) est à juger en jeu. Les paramètres sont dans `CliffWall.lua` (`BASE_SPACING`, `PROFILE`).
- Densité : à cause du plafond de 900 blocs pour tout le plateau, les dalles sont larges. C'est la contrainte
  principale du rendu.
- `CliffWallService` utilise une qualité fixe (0,5), car le serveur ne connaît pas l'appareil du joueur.
- L'ambiance grotte dépend de `AtmosphereController` pour se composer correctement avec la météo. Sans ce
  branchement, la ColorCorrection s'ajoute seule à l'image, ce qui reste cohérent mais moins fin.
- Les sons d'écho sont à fournir. Les noms sont logiques et n'existent pas encore.
- Le contrôleur de grotte ne tient pas compte de l'écran de menu (`MenuLighting`) : l'effet n'est actif qu'en
  grotte, donc il ne devrait pas gêner le menu, à vérifier.
- `CaveService` pose les cristaux avec une luminosité fixe ; la pulsation ne s'applique qu'aux cristaux nommés
  `CristalGrotte` à moins de 80 studs du joueur.
- Documentation détaillée : `/home/user/RobloxForge/docs/falaises_et_grottes.md`.
