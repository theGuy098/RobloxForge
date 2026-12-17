# Rapport W1_T4_qualite_mobile : profil de qualité graphique et budgets mobiles

Suggestions couvertes : #5 (rapport de budget), #15 (profil de qualité), #16 (plafond de Parts du plateau), #19 (cadence et mesure des FPS).

## 1) Fichiers créés (aucun fichier existant modifié)

- `/home/user/RobloxForge/src/shared/data/QualityPresets.lua` : quatre préréglages (`tres_bas`, `bas`, `moyen`, `haut`) et leur ordre.
- `/home/user/RobloxForge/src/shared/logic/QualityProfile.lua` : `detect`, `adapt`, `newState`, `isPreset`, `threshold` (pur).
- `/home/user/RobloxForge/tests/QualityProfile.spec.lua` : 40 tests.
- `/home/user/RobloxForge/src/shared/logic/PerfBudget.lua` : `partBudget`, `clampCount`, `report` (pur).
- `/home/user/RobloxForge/tests/PerfBudget.spec.lua` : 23 tests.
- `/home/user/RobloxForge/src/client/controllers/PerfMonitor.lua` : FPS sur fenêtre glissante de 90 images, sans allocation par image.
- `/home/user/RobloxForge/src/client/controllers/QualityController.lua` : détection, application, adaptation chaque seconde, accesseurs.
- `/home/user/RobloxForge/docs/performance_mobile.md` : cibles, budgets, procédure Studio, StreamingEnabled.
- `/home/user/RobloxForge/docs/rapports_agents/W1_T4_qualite_mobile.md` : ce rapport.

La sourcemap de contrôle a été générée hors dépôt, dans `/tmp/claude-0/s/968063736133/scratchpad/sourcemap_w1t4.json`, pour ne pas toucher `sourcemap.json`.

## 2) Comportement

- `QualityProfile.detect(info)` : un choix explicite (`userChoice` autre que « auto » et valide) gagne. Sinon PC = « haut », tactile = « bas ». Mémoire < 2048 Mo = un cran plus bas. Écran dont la plus petite dimension est < 500 px et FPS moyens < 20 = « tres_bas ».
- `QualityProfile.adapt(id, fpsSamples, now, state)` : `fpsSamples` = une mesure par seconde, la plus récente en dernier ; la moyenne porte sur les 5 dernières. Seuil 24 (mobile) ou 40 (PC). En dessous : descente d'un cran. Au-dessus de seuil + 12 pendant 30 s : remontée d'un cran. Un changement au plus toutes les 20 s. Zone morte entre seuil et seuil + 12 : aucun changement, et la période stable repart de zéro. Pure, `now` injecté, les arguments ne sont jamais modifiés.
- `PerfBudget.partBudget(presetId, zoneKind)` = plafond du préréglage × part de la zone (forêt dense 0,4 ; forêt claire 0,25 ; prairie 0,2 ; capitale 0,2 ; champs 0,1 ; inconnu 0,1). `clampCount(wanted, budget)` borne un nombre, NaN/infini/négatif = 0. `report(counts)` liste les dépassements en français.
- `QualityController.start()` : détecte, applique `Lighting.GlobalShadows`, pose l'attribut `QualiteEffets` du joueur (« haute » si le préréglage a des rayons de soleil, « basse » sinon), lance `PerfMonitor`, puis une boucle d'une seconde qui appelle `adapt` si le choix est « auto ».
- Accesseurs : `current()`, `preset()`, `densityScale()`, `particleScale()`, `maxNpcAnimated()`, `maxVfxSimultaneous()`, `onChanged(fn)` (renvoie la fonction de désabonnement, appelle aussitôt si déjà appliqué), `setUserChoice(id)`, `shouldSkipFrame()`.

## 3) Lignes de branchement pour l'orchestrateur (non écrites par moi)

a) `src/client/init.client.lua`
- Après la ligne 20 (`local LightQualityController = require(...)`), ajouter :
  `local QualityController = require(script.controllers.QualityController)`
- Après la ligne 44 (`State.start()`), ajouter, même indentation (une tabulation) :
  `QualityController.start()`
  Raison : l'attribut `QualiteEffets` doit exister avant que le menu applique son défaut, et avant `LightQualityController.start()` (ligne 64) qui le lit.

b) `src/client/controllers/VegetationController.lua`
- Ajouter en haut, après la ligne `local PlateauDensity = ...` : `local QualityController = require(script.Parent.QualityController)`
- Ligne 456 : remplacer
  `local chance = if rule then rule.treeChance else (if home then 0.4 else 0.55)`
  par
  `local chance = (if rule then rule.treeChance else (if home then 0.4 else 0.55)) * QualityController.densityScale()`
- Ligne 480 : remplacer `for _ = 1, count do` par
  `for _ = 1, math.floor(count * QualityController.densityScale() + 0.5) do`
  (le même texte n'apparaît qu'une fois dans le fichier).

c) `src/client/controllers/NpcIdleController.lua`
- Ajouter `local QualityController = require(script.Parent.QualityController)` après les `local Workspace = ...`.
- Ligne 67 : remplacer `for i = 1, math.min(MAX_ANIMATED, #near) do` par `for i = 1, math.min(QualityController.maxNpcAnimated(), #near) do`.

d) `src/client/controllers/NpcMarcheController.lua`
- Ajouter `local QualityController = require(script.Parent.QualityController)` après les `local Marche = ...`.
- Ligne 267 : remplacer `for i = 1, math.min(settings.maxAnimated, #near) do` par `for i = 1, math.min(settings.maxAnimated, QualityController.maxNpcAnimated(), #near) do`.

e) `src/client/controllers/VfxPlayer.lua`
- Ajouter `local QualityController = require(script.Parent.QualityController)` après `local VfxPool = require(...)`.
- Lignes 498, 783 et 960 : remplacer `quality.particleScale` par `quality.particleScale * QualityController.particleScale()` (trois occurrences, à faire une par une car `VfxRules.scaleCount` les reçoit telles quelles).
- Optionnel : la limite `maxVfxSimultaneous` est exposée mais n'est pas branchée (`VfxRules.canPlay` utilise `quality.maxActive`).

f) Non branché, à décider : le plafond de Parts du plateau (`PerfBudget.partBudget` / `clampCount`). Le générateur n'a pas de compteur de Parts : il faudra un compteur dans `VegetationController.grow` avant de brancher. Les budgets sont prêts et testés.

## 4) Résultats des commandes

- `lune run tools/lune/run_tests QualityProfile` : 40 passés, 0 échoué.
- `lune run tools/lune/run_tests PerfBudget` : 23 passés, 0 échoué.
- `stylua` : formatage appliqué aux seuls fichiers créés ; `stylua --check` OK.
- `selene` sur les 7 fichiers : 0 erreur, 0 avertissement.
- `luau-lsp analyze` : aucune erreur sur mes fichiers source. Les seuls messages sur les specs sont « Unknown global » pour `describe`, `it`, `expect` (globales TestEZ, même cas que les autres specs).

## 5) Limites, points fragiles, à valider en Studio

- Rien n'a été testé dans Studio. Les seuils 24/40 i/s, la marge de 12 et les budgets de Parts sont des valeurs de départ.
- Au démarrage, `PerfMonitor.fps()` est encore nul : la règle « petit écran + FPS < 20 → très bas » ne s'applique qu'au retour en « auto ». La descente automatique couvre le cas en pratique.
- `QualityController` ne règle pas `UserGameSettings.SavedQualityLevel` : ce réglage est persistant et appartient au joueur. C'est un choix délibéré, documenté dans `docs/performance_mobile.md`.
- `memoryMb` n'est jamais fourni : pas d'API de mémoire sûre trouvée dans le projet.
- Écrire `QualiteEffets` peut écraser un choix fait dans le menu, jusqu'au prochain changement de préréglage. À vérifier dans `MenuView`.
- `bloomScale` est exposé mais `LightQualityController` garde ses valeurs fixes (0,35 et 0,15).
- `shouldSkipFrame()` suppose un seul appelant par image.
- `GetPlatform` est lu sous `pcall`, avec repli sur l'entrée tactile. Les valeurs réelles de l'énumération sont à confirmer.
- `StreamingEnabled` n'est pas activé : voir `docs/performance_mobile.md`.
