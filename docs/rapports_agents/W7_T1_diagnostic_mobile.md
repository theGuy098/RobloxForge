# W7_T1 : surcouche de diagnostic mobile et test de fumée Studio

## 1. Fichiers créés (aucun fichier existant modifié)

- `src/shared/logic/DiagnosticFormat.lua` : module pur de mise en forme (lignes, en-tête, regroupement, geste).
- `tests/DiagnosticFormat.spec.lua` : 29 tests.
- `src/client/controllers/DiagnosticController.lua` : collecte des avertissements et erreurs, statistiques, envoi au serveur.
- `src/client/ui/DiagnosticOverlay.lua` : surcouche à l'écran (ScreenGui `Diagnostic`, masquée par défaut).
- `tools/studio/smoke_test.luau` : script à coller dans la barre de commande de Studio.
- `docs/diagnostic_mobile.md` : mode d'emploi pour l'utilisateur.
- `docs/rapports_agents/W7_T1_diagnostic_mobile.md` : ce rapport.

Les fichiers `PerfMonitor.lua`, `QualityController.lua`, `ErrorLog.lua`, `Theme.lua`, `ZoneTitle.lua`, `RemoteClient.lua`,
`TouchLayout.lua`, `ErrorTelemetryService.lua` et `init.server.lua` ont été lus, jamais modifiés.
Le dépôt contient déjà `PerfMonitor.lua` et `QualityController.lua` (committés) : aucun nouveau fichier n'a été créé pour eux.

## 2. Comportement

- **DiagnosticFormat** (pur) :
  - `line(entry, maxChars, now?)` : `[E] 12 s message ×14`, message tronqué avec « … », jamais plus de `maxChars` caractères.
  - `header(stats)` : `31 fps · 412 Mo · bas · Aureval · 120,4,-310`, « ? » pour chaque champ absent.
  - `dedupe(entries)`, `lastN(entries, n)`, `levelStyle(level)`, `normalizeLevel(level)`, `age(time, now)`.
  - `toggleGesture(state, touchPosition, now, requiredTaps?)` : renvoie `(newState, toggled)`. Quatre appuis dans le coin
    80 × 80 px en moins de 2 s (sur fenêtre glissante). Un appui hors du coin remet le compte à zéro.
    Le geste souris utilise `DiagnosticFormat.MOUSE_CLICKS` (5).
- **DiagnosticController** :
  - `start()` (idempotent) : `LogService.MessageOut` (erreurs, avertissements, `print` commençant par « [RobloxForge] »),
    `ScriptContext.Error`, démarre `PerfMonitor`. Tampon borné à 200 entrées.
  - Envoi au serveur par `RemoteClient.fire("ReportClientError", message, trace)` : une fois par seconde au plus,
    un drapeau `sending` empêche tout envoi concurrent, un drapeau `reporting` ignore les messages émis pendant l'envoi,
    chaque message distinct n'est envoyé qu'une fois par session (200 au plus), file limitée à 20.
    Les messages sont coupés à 300 octets et la trace à 800, sans casser un caractère UTF-8.
  - Une même erreur reçue par `ScriptContext` puis par `LogService` dans la seconde n'est comptée qu'une fois.
  - `snapshot()` : `{fps, memoryMb, quality, zone, position}`, chaque champ protégé par pcall et nil si indisponible.
  - `entries()` (copie), `clear()`.
- **DiagnosticOverlay** :
  - `start()` (idempotent) : ScreenGui `Diagnostic` (DisplayOrder 1000, ResetOnSpawn false, Enabled false).
    Panneau ≤ 55 % × 45 % de l'écran, police `Enum.Font.Code` 13 pt, boutons Copier / Effacer / Fermer de 44 px.
  - Bascule : `TouchStarted` (geste tactile), `InputBegan` (5 clics souris dans le coin, F9).
  - Rafraîchissement à 2 Hz uniquement quand visible : la boucle s'arrête à la fermeture.
  - « Copier » affiche le texte complet dans une `TextBox` sélectionnée (le presse-papiers n'est pas accessible).
- **Test de fumée** (`tools/studio/smoke_test.luau`) : `require` sous pcall de chaque ModuleScript de
  `ReplicatedStorage.Shared`, `ServerScriptService.Server` et `StarterPlayer.StarterPlayerScripts.Client` ;
  `validate()` appelé seulement si la source contient `-- validate()`. Résumé « X modules chargés, Y échecs ».

## 3. LIGNES DE BRANCHEMENT à faire par l'orchestrateur

Fichier : `src/client/init.client.lua` (non touché).

**a)** Après la ligne 30 (`local ChestController = require(script.controllers.ChestController)`), ajouter :

```lua
local DiagnosticController = require(script.controllers.DiagnosticController)
local DiagnosticOverlay = require(script.ui.DiagnosticOverlay)
```

**b)** Dans le bloc `task.spawn(function()`, juste AVANT la ligne 33 (`local ok, info = RemoteClient.invoke("GetServerInfo")`),
ajouter en première instruction du bloc :

```lua
	pcall(DiagnosticController.start)
```

**c)** Après la ligne 45 (`QualityController.start()`), ajouter :

```lua
	pcall(DiagnosticOverlay.start)
```

Remarque : `DiagnosticOverlay.start()` attend `PlayerGui`. Il doit donc être appelé dans la tâche de démarrage, comme ci-dessus.
Les erreurs survenues pendant le chargement des modules (avant `task.spawn`) ne sont pas captées.

Aucune autre ligne n'est à ajouter. `ReportClientError` est déjà déclaré dans `src/shared/data/RemoteDefinitions.lua`
(ligne ~487) et déjà branché côté serveur dans `src/server/init.server.lua` (ligne ~75).

## 4. Résultats des commandes

- `lune run tools/lune/run_tests DiagnosticFormat` : **29 passés, 0 échoué**.
- `stylua` sur les 5 fichiers : OK (mise en forme appliquée).
- `selene` sur les 5 fichiers : **0 erreur, 0 avertissement**.
- `luau-lsp analyze` sur les 3 modules Luau : **0 erreur**. Le `sourcemap.json` du dépôt est obsolète (il ne contient pas
  les nouveaux fichiers) et n'appartient pas à cette tâche : j'ai donc généré un sourcemap dans le scratchpad
  (`/tmp/claude-0/s/968063736133/scratchpad/sourcemap_w7.json`) pour l'analyse. `rojo sourcemap` n'a pas été lancé sur le dépôt.
- `smoke_test.luau` : non exécuté (nécessite Studio). Il passe `selene` et `stylua`.

## 5. Limites, points fragiles, à valider en Studio

- **Rien n'a été exécuté dans Studio ni sur téléphone.** L'interface (positions, tailles, défilement, boutons) reste à valider sur appareil.
- **Aucun module ne documente encore `-- validate()`** : le test de fumée ne lancera donc aucun `validate()` tant qu'aucun module
  ne porte ce commentaire. C'est une convention à appliquer si l'on veut ces vérifications.
- **Zone affichée** : `ZoneTitle` ne publie pas la zone courante ; `DiagnosticController.readZone` lit le texte du premier
  `TextLabel` de la ScreenGui `ZoneTitle`. Si l'ordre de création change dans `ZoneTitle.lua`, la zone affiche « ? ».
  Amélioration possible, hors de ma liste de fichiers : exposer `ZoneTitle.currentName()`.
- **Chevauchement avec le bouton de menu** : le bouton tactile de `TouchLayout` (menu) est dans le même coin haut-gauche.
  Chaque appui du geste ouvre aussi le menu. Les appuis ne sont pas consommés, car le geste doit compter même sur un bouton.
- **Débit serveur** : `ReportClientError` a un seau de capacité 5 et une recharge de 0,2/s (`RemoteDefinitions.lua`).
  Le client envoie jusqu'à 1 message par seconde : au-delà du seau, le serveur écarte les messages. Ce point est à
  arbitrer côté `RemoteDefinitions.lua` (fichier non possédé ici).
- **Doublons** : la fenêtre de 1 s pour fusionner `ScriptContext.Error` et `LogService` est une heuristique.
  Une erreur qui se répète plus vite peut rester comptée deux fois.
- **API non vérifiée hors Studio** : `Stats:GetTotalMemoryUsageMb()`, `LogService.MessageOut` et `ScriptContext.Error`
  sont protégés par pcall ; si la mémoire n'est pas disponible, elle s'affiche « ? ».
- **Erreurs serveur** : elles ne sont pas affichées côté client (`ErrorTelemetryService` les persiste en DataStore).
  Le mode d'emploi indique comment les lire et précise ce qui n'a pas été vérifié (chemin Creator Hub Analytics).
- `docs/journal.md`, `src/client/init.client.lua`, `default.project.json`, `RemoteDefinitions.lua` et `sourcemap.json` n'ont pas été touchés.
