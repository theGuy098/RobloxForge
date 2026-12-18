# Rapport W13_T1_audio : pas, préchargement et atténuation de la musique

Aucun branchement n'a été fait. Les fichiers hors périmètre (`ServerConfig.lua`, `init.client.lua`,
`MusicController.lua`, `DialogueController.lua`, `CinematicController.lua`) n'ont pas été modifiés.

## 1. Fichiers créés (aucun fichier existant modifié)

- `src/shared/logic/DuckLogic.lua` : cible d'atténuation, lissage attaque et relâchement, gain plancher (pur).
- `tests/DuckLogic.spec.lua` : 19 tests.
- `src/shared/logic/FootstepPlan.lua` : cadence des pas à partir de `Footsteps` (pur). Extraction supplémentaire
  autorisée par le périmètre.
- `tests/FootstepPlan.spec.lua` : 15 tests.
- `src/client/controllers/MusicDuck.lua` : lit l'attribut `MusicDuck`, lisse la cible, expose `gain()`.
- `src/client/controllers/FootstepController.lua` : pas du personnage local.
- `src/client/controllers/PreloadController.lua` : préchargement par lots, budget de 10 s, annulable.
- `docs/audio_integration.md` : contrat et points à valider en Studio.
- `docs/rapports_agents/W13_T1_audio.md` : ce rapport.

## 2. Comportement

- **DuckLogic** : `target(raw)` ramène l'attribut à [0, 1] ; absent, NaN, infini ou texte valent 0.
  `step(level, target, dt)` monte en 0,4 s et redescend en 1,5 s, sans jamais dépasser la cible ; un `dt`
  invalide ne fait rien, un `dt` supérieur à 0,5 s est ramené à 0,5 s. `gain(level)` vaut 1 sans atténuation
  et 0,3 au plus bas (plancher audible).
- **FootstepPlan** : le premier mouvement joue un pas tout de suite. Le temps s'accumule seulement au sol et
  en mouvement ; un pas joué remet le temps à zéro (pas de rattrapage). Un `dt` est plafonné à 0,25 s : une
  longue pause ne produit pas de rafale. Le numéro de pas est conservé après un saut.
- **MusicDuck** : `start()` lit l'attribut et s'y abonne. Une boucle lisse la cible toutes les 0,1 s avec le
  temps réel renvoyé par `task.wait`. `MusicDuck.gain()` renvoie le gain à appliquer. Sans attribut, le gain vaut 1.
- **FootstepController** : `start()` ne lance rien si aucun identifiant `step_<famille>_<1..4>` n'existe dans
  `SfxCustom.sounds`. Sinon, une boucle lit le Humanoid local, la vitesse horizontale, la marche ou la course
  (`WalkSpeed` > 16) et `FloorMaterial`. Le son est attaché à la racine du personnage, son volume =
  0,5 × variation déterministe, routé vers le groupe « Effects » si `AudioMixController` est présent, sinon
  multiplié par le réglage `VolumeEffets`. Le nombre de sons simultanés est borné par `Footsteps.canStart`
  (8 sur ordinateur, 4 sur mobile). Un son dure au plus 1,5 s.
- **PreloadController** : `start(manifest?, context?, resolve?)` ne fait rien sans manifeste. `run` planifie
  avec `AssetPreload.plan`, charge chaque lot avec `ContentProvider:PreloadAsync` dans une tâche séparée et
  attend au plus le budget restant (10 s au total, cumulés à partir du temps réel renvoyé par `task.wait`). Un
  lot qui dépasse le budget est abandonné ; ses instances temporaires ne sont pas détruites. `cancel()` arrête
  la prochaine vérification. `progress()` renvoie l'avancement de 0 à 1.

## 3. Lignes de branchement à faire par l'orchestrateur

Chaque ligne est exacte. Les numéros de ligne sont ceux du dépôt au moment de l'écriture.

**a. `src/shared/data/ServerConfig.lua`**, dans `features`, après la ligne `social = false, -- groupe + chat ...` :

```lua
		footsteps = false, -- bruits de pas par matériau : silencieux tant qu'aucun son step_* n'est renseigné
		preload = false, -- préchargement par lots (10 s au plus) : sans manifeste, sans effet
```

**b. `src/client/init.client.lua`**, dans le `task.spawn`, après le bloc `startOptional("music", "MusicController", ...)`
(lignes 73 à 75) :

```lua
	startOptional("music", "MusicDuck", function()
		return require(script.controllers.MusicDuck)
	end)
```

**c. `src/client/init.client.lua`**, après le bloc `startOptional("audioMix", "AudioMixController", ...)`
(lignes 79 à 81) :

```lua
	startOptional("footsteps", "FootstepController", function()
		return require(script.controllers.FootstepController)
	end)
	startOptional("preload", "PreloadController", function()
		return require(script.controllers.PreloadController)
	end)
```

Le drapeau `preload` ne fait rien tant que `PreloadController.start` n'a pas de manifeste. Il faut donc un
appel explicite, par exemple `PreloadController.start(manifeste, contexte, resolve)`, quand la liste d'assets
existe.

**d. `src/client/controllers/MusicController.lua`** : l'abonnement est à faire, et il y a un conflit à trancher.

- Ajouter après `local CombatController = require(script.Parent.combat.CombatController)` :
  `local MusicDuck = require(script.Parent.MusicDuck)`
- Le volume de la piste est fixé par `fade` (tween sur `Sound.Volume`). Une écriture à chaque tick écraserait
  donc le fondu. Proposition : ajouter `local currentBaseVolume = 0` et `local fading = false` près de
  `local currentSound`. Dans `begin()`, juste après `currentSound = sound`, écrire `currentBaseVolume = decision.volume`.
  Dans `fade`, écrire `fading = true` avant `tween:Play()`, et dans le `Completed` ajouter `fading = false`.
  Dans la boucle `task.spawn` de `MusicController.start`, après `step()` :
  `if currentSound ~= nil and not fading then currentSound.Volume = currentBaseVolume * MusicDuck.gain() end`.
- Tant que `fadeOutCurrent` ne remet pas `currentSound` à nil, la musique se coupe normalement. À vérifier en Studio.

**e. Contrôles de dialogue et de cinématique** (`DialogueController.lua`, `CinematicController.lua`, hors périmètre) :
au début d'une réplique ou d'une cinématique, `localPlayer:SetAttribute("MusicDuck", 1)` ; à la fin,
`localPlayer:SetAttribute("MusicDuck", 0)`. Sans cela, `MusicDuck` reste sans effet.

**f. Son de pas à fournir** : ajouter dans `SfxCustom.sounds` (généré par `tools/sfx/export_lua.py`) les clés
`step_<famille>_<1..4>` pour les 9 familles, soit 36 entrées, avec leur `asset` `rbxassetid://`. Tant que ces
clés manquent, `FootstepController` ne joue rien.

## 4. Résultats des commandes

- `lune run tools/lune/run_tests DuckLogic` : 19 passés, 0 échoué.
- `lune run tools/lune/run_tests FootstepPlan` : 15 passés, 0 échoué.
- `stylua` appliqué aux 7 fichiers Lua. `selene` : 0 erreur, 0 avertissement.
- `luau-lsp analyze` sur les 5 fichiers source : aucune erreur. Sur les specs, seuls les `UnknownGlobal` de
  `describe`, `it` et `expect` apparaissent, comme dans les specs existantes.
- Sourcemap généré dans le scratchpad (`/tmp/claude-0/s/968063736133/scratchpad/w13/sourcemap.json`), pour ne
  pas toucher le `sourcemap.json` du dépôt.

## 5. Limites, points fragiles, à valider en Studio

- **Rien n'a été testé dans Studio.** Les contrôleurs (`FootstepController`, `PreloadController`, `MusicDuck`)
  ne sont pas couverts par Lune : seule la logique pure l'est.
- **Pas** : aucun son `step_*` n'existe encore, donc `FootstepController` est inerte. Les longueurs de pas
  (2,4 et 3,2 studs) et `STEP_VOLUME = 0,5` sont des estimations à régler au test sur téléphone.
- **Joueurs distants** : seuls les pas du joueur local sont joués. Ceux des autres joueurs ne sont pas gérés.
- **Préchargement** : `PreloadAsync` sur des instances non parentées (`Sound`, `ImageLabel`, `MeshPart`) est
  supposé fonctionner ; à vérifier. Le choix du type d'instance par famille est une convention de ce module.
  Un lot abandonné au-delà du budget continue en arrière-plan, sans pouvoir être interrompu.
- **Atténuation** : la courbe est linéaire (gain 0,3 au plus bas), pas en décibels. Le ressenti est à juger.
  La vitesse de retour (1,5 s) et d'attaque (0,4 s) sont à régler à l'oreille.
- **Double volume** : si `AudioMix` est activé, les pas passent par le groupe « Effects » et ne subissent pas
  le réglage `VolumeEffets` directement. Vérifier qu'il n'y a pas de double application.
- **Conflit musique** : `SfxData.music` (menu et exploration, joué par `SfxController`) et `MusicController`
  jouent encore la même musique si les deux sont actifs. Ce point vient de W6_T3 et reste à trancher.
- **Volume de la musique** : le point du groupe `Music` (`(master × groupe)²`) signalé dans W2 et W6 reste ouvert.
  `DuckLogic.gain` se multiplie au volume de piste, donc le problème reste inchangé.
