# Rapport W3_T5_monde_cycle : cycle jour/nuit, météo par région, zones de danger

Suggestions traitées : #45 (cycle jour/nuit et météo par région), #50 (zones de danger lisibles).
Détail et tableaux : `docs/monde_cycle_meteo.md`.

## 1. Fichiers créés (aucun fichier existant modifié)

- `src/shared/logic/DayNight.lua` (pur)
- `tests/DayNight.spec.lua` (25 tests)
- `src/shared/logic/Weather.lua` (pur)
- `tests/Weather.spec.lua` (34 tests)
- `src/shared/data/WeatherData.lua` (données)
- `src/shared/logic/DangerZones.lua` (pur)
- `tests/DangerZones.spec.lua` (18 tests)
- `src/client/controllers/AtmosphereController.lua`
- `docs/monde_cycle_meteo.md`
- `docs/rapports_agents/W3_T5_monde_cycle.md` (ce fichier)

## 2. Comportement

**DayNight (pur)**
- `clockTime(serverTime, config?)` : 2400 s réelles par jour de jeu, heure dans [0, 24[, déterministe, NaN et heure négative gérés.
- `lighting(clock)` : ambiance, lumière extérieure, teinte, luminosité, brouillard, densité d'atmosphère, hauteur du soleil. Interpolation HSV, lissage de Hermite, images clés à 0/6/12/18/24 h. Midi = valeurs de SceneryStyle.
- Plancher d'ambiance 45 par canal, luminosité de nuit ≥ 0,9 : la nuit reste jouable.
- `phase(clock)` (aube, jour, crepuscule, nuit), `isNight(clock)`.

**Weather (pur)**
- `at(regionId, serverTime, seed)` : tranches de 10 min, tirage déterministe (région, tranche, graine), fondu de 60 s avec intensité continue aux frontières.
- Jamais deux états extrêmes (orage, tempête de sable, cendres) de suite. Vérifié sur les 9 régions.
- `effects(state, intensity)` : visibilité et vitesse interpolées depuis le ciel clair ; particules à partir de 0,25.
- `regions()` : liste triée des régions.

**WeatherData**
- 8 états, 9 régions de Valdrenne (ids de `ContinentData.regions`) avec poids totalisant 100 chacune.

**DangerZones (pur)**
- `assess(niveau, min, max)` → `{ band, color, label, warning, icon, warn }`. Bandes : sure (≥ max+5), adaptee, risquee (min−6 à min−3), mortelle (< min−6). Icônes `check`, `warn1`, `skull`.
- `bandOf` seul pour les tests. Niveaux non entiers, NaN et min/max inversés gérés.

**AtmosphereController (client)**
- `start()` : Heartbeat, mise à jour à 4 Hz. Lighting et Atmosphere via TweenService (un tween par objet, annulé à chaque mise à jour). `ClockTime` affecté directement pour éviter un retour de 24 h au passage de minuit.
- Ne touche à rien tant qu'un effet « Menu… » est présent dans Lighting. Valeurs d'origine mémorisées et rétablies par `setEnabled(false)`.
- Météo : un seul ParticleEmitter réutilisé, dans une part invisible qui suit le joueur. Pas de particules en qualité « basse ».
- Accès : `start()`, `setEnabled(bool)`, `isEnabled()`, `currentWeather()` → (état, intensité), `weatherEffects()`.
- Appels Roblox douteux (heure serveur, JobId, propriétés de forme) sous pcall. Erreur dans une image ignorée avec `warn`.

## 3. LIGNES DE BRANCHEMENT À FAIRE par l'orchestrateur

Dans `src/client/init.client.lua` (non modifié par ce travail) :

1. Avec les autres `require` de contrôleurs, vers la ligne 20 :
   `local AtmosphereController = require(script.controllers.AtmosphereController)`
2. Juste après `LightQualityController.start()` (ligne 66) :
   `AtmosphereController.start()`

Aucune autre ligne n'est requise. `RemoteDefinitions`, `default.project.json` et `journal.md` ne sont pas concernés.

## 4. Résultats des commandes

- `lune run tools/lune/run_tests DayNight` : 25 passés, 0 échoué
- `lune run tools/lune/run_tests Weather` : 34 passés, 0 échoué
- `lune run tools/lune/run_tests DangerZones` : 18 passés, 0 échoué
- `luau-lsp analyze` (5 fichiers de src) : 0 erreur
- `selene` (fichiers de src et tests) : 0 erreur, 0 avertissement
- `stylua --check` : conforme

Total : 77 tests, tous passés.

## 5. Limites, points fragiles, à valider en Studio

- **Non testé en Studio.** L'éclairage et les couleurs sont subjectifs : à régler à l'œil. Les constantes sont dans `DayNight.lua`, la table `PARTICLES` dans `AtmosphereController.lua`.
- **Forme des particules** : `ParticleEmitter.Shape = Box` sur une part de 70 studs est supposée. Sans cela, les gouttes sortent d'un point. Le pcall évite l'erreur, pas le rendu.
- **Texture** `rbxasset://textures/particles/sparkles_main.dds` : reprise de `FinisherEffects`, à confirmer sur mobile.
- **Vitesse de déplacement** : `moveSpeed` est calculé mais **non appliqué**. Le déplacement est piloté par le serveur ; l'application (WalkSpeed côté serveur) est un chantier à part. `weatherEffects()` l'expose pour information.
- **Biomes** : le brief citait « ids de biomes » ; les données (`src/shared/data/monde/biomes.lua`, 42 entrées) décrivent Orrevane, pas Valdrenne. La météo est donc indexée par les 9 régions de `ContinentData`. Si le monde doit suivre `biomes.lua`, il faudra une table de correspondance.
- **Niveaux de zone** : lus dans `Bestiary` (via `Spawning.zoneAt`), pas dans `WorldData` qui ne les porte pas, comme le demandait le brief.
- **Cohabitation** : `SceneryStyle` fixe `ClockTime = 15.2` au démarrage serveur ; le client l'écrase localement. À vérifier qu'aucun autre script client ne réécrit `ClockTime`.
- **Graine** : `game.JobId` (chaque serveur a sa météo). En Studio, la graine est `"local"`.
- **Poids** : premier réglage, à équilibrer une fois le monde joué.
