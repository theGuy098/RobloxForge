# W1_T2_tactile : contrôles tactiles et interface mobile (suggestions 13, 14, 20 ; aide contextuelle 24)

## 1) Fichiers

Créés (aucun fichier existant modifié) :
- `src/shared/logic/TouchLayout.lua` : disposition pure des boutons, décision d'activation tactile.
- `tests/TouchLayout.spec.lua` : 32 tests.
- `src/shared/logic/ContextHelp.lua` : registre des aides contextuelles, affichage unique.
- `tests/ContextHelp.spec.lua` : 16 tests.
- `src/client/ui/TouchButtons.lua` : ScreenGui « TouchControls », boutons, retour de pression, voile de recharge.
- `src/client/controllers/TouchController.lua` : fine couche Roblox, branchement sur `CombatController`.
- `docs/rapports_agents/W1_T2_tactile.md` : ce rapport.

## 2) Comportement

- `TouchLayout.isTouchPrimary(touch, keyboard, mouse)` renvoie `touch and not keyboard`. La souris est ignorée à dessein : une tablette avec trackpad reste en mode tactile.
- `TouchLayout.compute(screen, skillCount, scale, leftHanded)` renvoie une liste `{id, kind, anchorX, anchorY, sizePx, offsetX, offsetY}`. `anchorX`/`anchorY` valent 0 ou 1 (bord de l'écran) ; `offset*` se compte vers l'intérieur depuis ce bord.
  - Ordre stable : `attack`, `dodge`, `skill1..N`, `interact`, `menu`.
  - Gros bouton : environ 20 % de la hauteur, borné 64 à 88 px, échelle utilisateur bornée 0,8 à 1,4.
  - Autres boutons : 80 % de l'attaque, 44 px minimum. Disposition en arcs concentriques autour du pouce ; l'écart minimal entre deux boutons est de 10 px.
  - Le pouce droit réserve `JUMP_RESERVE = 130` px en bas, pour le bouton de saut de Roblox. Le mode gaucher miroite la disposition et ne réserve rien.
  - Si la disposition déborde, l'attaque est réduite par pas de 2 px jusqu'à ce qu'elle tienne (plancher 44 px). Renvoie une liste vide si la zone est inutilisable.
- `ContextHelp.next(seen, triggerId, isTouch)` renvoie `(texte?, nouvel état)`. Il ne modifie jamais `seen`. `ContextHelp.ids()` et `ContextHelp.text()` sont aussi exposés. 8 déclencheurs : forge, market, destiny, chests, inventory, harvest, map, skills. Textes tactiles « Touchez… », textes PC « Cliquez… » ou « Appuyez sur … », tous sous 90 caractères.
- `TouchButtons` crée le ScreenGui `TouchControls` (`ResetOnSpawn=false`, `IgnoreGuiInset=true`, `DisplayOrder=-1`, `ScreenInsets=DeviceSafeInsets`). Les boutons sont ronds, se réduisent à la pression, affichent un voile et un compteur de recharge. Le relâchement est aussi détecté hors du bouton, via `UserInputService.InputEnded`.
- `TouchController.start()` ne fait rien si `isTouchPrimary` est faux. Sinon il relie chaque bouton aux fonctions publiques de `CombatController`, comme le clavier :
  - `attack` : `CombatController.attack()` à la pression, puis répété à chaque image tant que le doigt reste posé.
  - `dodge` : `CombatController.dodge(false)`.
  - `skill1`, `skill2` : `CombatController.use("skill1" | "skill2")`.
  - `skill3` : `CombatController.use("ultimate")`.
  - `guard` : `CombatController.guard(true|false)`, via `setActionHandler` uniquement (pas de bouton, voir limites).
  - `interact`, `menu` : pas d'action branchée, un avertissement est journalisé à la pression.
  - Expose `setActionHandler(id, fn)`, `setScale(value)`, `setLeftHanded(bool)`. Les absences de fonction ou les erreurs sont journalisées par `warn`, jamais propagées.
- Cacher les boutons quand une page est ouverte ou que le menu principal est affiché, comme `CombatHud`.

## 3) Lignes de branchement (à faire par l'orchestrateur)

Fichier : `src/client/init.client.lua`
1. Après la ligne `local MovementController = require(script.controllers.MovementController)`, ajouter :
   `local TouchController = require(script.controllers.TouchController)`
2. Après la ligne `CombatHud.start()`, ajouter :
   `TouchController.start()`

ATTENTION, décision à prendre avant d'activer ces lignes : `src/client/ui/CombatHud.lua` crée déjà des boutons tactiles (`TOUCH_LAYOUT`), reliés à `CombatController.actions` via `InputBinding.UIButton`. Avec les deux systèmes actifs, les boutons seraient en double et chaque action partirait deux fois (la seconde est souvent refusée par la recharge, mais l'écran est chargé). Il faut choisir :
- (a) remplacer la branche tactile de `CombatHud` (le bloc `if touch then ... end`) par `TouchController`, ce qui suppose d'ajouter un bouton de garde à la disposition ;
- (b) ne pas brancher `TouchController` et garder `CombatHud`.

Recommandation : (a), car `TouchController` gère mieux la zone sûre, le mode gaucher et la disposition en arcs. Mais il lui manque la garde (voir limites).

## 4) Résultats des commandes

Depuis `/home/user/RobloxForge` :
- `lune run tools/lune/run_tests TouchLayout` : 32 passés, 0 échoué.
- `lune run tools/lune/run_tests ContextHelp` : 16 passés, 0 échoué.
- `stylua` appliqué aux 6 fichiers Luau et aux 2 specs.
- `selene` : 0 erreur, 0 avertissement sur mes fichiers.
- `luau-lsp analyze` : 0 erreur sur mes 4 fichiers Luau. La sourcemap a été écrite dans le scratchpad, pas dans le dépôt.

Tailles réelles (disposition gauche/droite, sans encoche) :
- 640x360 : attaque 58 px, les autres 46 px, tous dans la zone sûre.
- 800x360 : attaque 70 px.
- 1280x720 et au-delà : attaque 88 px, autres boutons 70 px.

## 5) Limites, points fragiles, à valider sur appareil

- Rien n'a été testé dans Roblox Studio ni sur téléphone. `JUMP_RESERVE = 130`, la marge de 24 px et la zone `ScreenInsets` sont des estimations.
- Sur 640x360, la réserve du saut réduit l'attaque à 58 px, sous la cible de 64 px. Le plancher minimal de 44 px est respecté partout.
- **Garde absente de la disposition.** `TouchLayout` n'a pas de type `guard`, le type `kind` étant imposé par la spécification. Le gestionnaire existe, mais il n'y a pas de bouton. Il faudra ajouter un type `guard` si on garde ce contrôleur.
- **Interagir et menu** : les boutons existent mais aucune action n'est branchée. Pour la forge et les coffres, les `ProximityPrompt` de Roblox doivent être déclenchables au tactile : à vérifier.
- **Attaque maintenue** : `CombatController.holding` est local, donc `TouchController` répète `attack()` à chaque image. Un `CombatController.setHolding(value)` serait plus propre, mais ce fichier ne m'appartient pas.
- **Relâchement** : il est reconnu par identité de l'objet `InputObject`. Si Roblox crée un autre objet au relâchement, un bouton pourrait rester enfoncé. Un `releaseAll` est appelé quand une interface s'ouvre. À vérifier sur appareil.
- **Textes d'aide** : « Appuyez sur E » suppose la touche par défaut des `ProximityPrompt` (non précisée dans le dépôt). Les touches 1 à 4 et R, F, G sont celles de `SkillBar` et `CombatController`. « Bouton de la carte » suppose le bouton `openButton` de `Minimap`.
- `isTouchPrimary` ignore la souris, comme demandé. Un PC sans clavier mais avec souris serait donc en mode tactile.
- Les tests couvrent la géométrie (chevauchement, zone sûre, miroir, balayage de 640x360 à 2560x1440 par pas de 160 et 60), pas le rendu réel.
