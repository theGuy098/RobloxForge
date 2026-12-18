# Rapport W13_T2_montures : service des montures et du planeur

## 1. Fichiers

Créés (aucun fichier existant modifié) :

- `src/shared/logic/MountFlow.lua` : règles pures (cadence, invocation, planeur suivi, mort, téléportation).
- `tests/MountFlow.spec.lua` : 34 tests.
- `src/shared/data/remotes/Mounts.lua` : remotes `MountSummon`, `MountDismiss`, `GliderToggle` (fonctions) et `MountChanged` (événement serveur).
- `src/server/services/MountService.lua` : service serveur, démarré derrière `ServerConfig.features.mounts`.
- `src/client/controllers/MountController.lua` : touches M (invoquer ou descendre) et G (planeur), lecture de `MountChanged`.
- `docs/montures_integration.md` : contrat, attributs, branchements, limites.
- `docs/rapports_agents/W13_T2_montures.md` : ce rapport.

Régénéré : `sourcemap.json` (sortie de `rojo sourcemap`, demandée par la procédure).

## 2. Comportement

- Le client n'envoie qu'une intention. Le serveur valide la monture (liste livrée), la possession (lue par `setOwnershipReader`, par défaut `profil.mounts[id]`), la cadence (3 s), et les conditions (combat, grotte, intérieur, mort, déjà montée).
- Invocation de 2 s. Un coup la annule. Une entrée en combat pendant l'invocation l'annule aussi.
- Pendant la monture : `Humanoid.WalkSpeed` = galop tant qu'il reste de l'endurance, sinon trot. L'endurance s'use seulement quand le joueur avance.
- Planeur : ouverture soumise à `Glider.canDeploy` (0,4 s en l'air, 12 studs du sol, énergie). Fermer ne lâche que les commandes ; l'atterrissage reste classé par `Glider.landing`.
- Attributs posés : `Mounted` (nombre, voir section 5), `Gliding` (booléen), `SpeedBoost` = 1.
- Mort : tout s'arrête. Téléportation : `MountService.onTeleport(player)` démonte.

## 3. Lignes de branchement (orchestrateur)

1. `src/shared/data/RemoteDefinitionsExtra.lua`, liste `builders`, après `require("./remotes/Dialogue") :: any,` :
   `	require("./remotes/Mounts") :: any,`
2. `src/shared/data/ServerConfig.lua`, dans `features`, après `social = false, ...` :
   `		mounts = false, -- montures et planeur : à valider en Studio avant activation`
3. `src/server/init.server.lua`, après le bloc `startFeature("bossTelegraph", ...)`, avant `if AntiCheatService then` :
   ```lua
   startFeature("mounts", "MountService", function()
   	return require(script.services.MountService)
   end)
   ```
4. `src/client/init.client.lua`, après le bloc `startOptional("bossTelegraph", ...)` :
   ```lua
   	startOptional("mounts", "MountController", function()
   		return require(script.controllers.MountController)
   	end)
   ```
5. `src/server/services/MapTeleportService.lua`, dans `onTeleport`, avant le déplacement du joueur :
   `MountService.onTeleport(player)`, avec le module requis seulement si `ServerConfig.features.mounts`.
6. `src/shared/data/DataSchema.lua` et `PlayerDefaults.lua` : champ `mounts = {}` (table vide) pour la possession.
7. Services de combat, grottes et bâtiments : poser les attributs `InCombat`, `InCave`, `Indoors` (booléens). Sans eux, les refus `in_combat`, `in_cave`, `indoors` ne se déclenchent jamais.

## 4. Résultats des commandes

- `lune run tools/lune/run_tests MountFlow` : 34 passés, 0 échoué.
- `stylua --check` sur les 5 fichiers : OK.
- `selene` sur les 5 fichiers (source et spec) : 0 erreur, 0 avertissement.
- `luau-lsp analyze` : aucune erreur dans les fichiers du lot. Les erreurs `UnknownGlobal` sur `describe`/`it`/`expect` de la spec sont propres à TestEZ.
- La suite complète n'a pas été lancée, conformément à la consigne.

## 5. Écarts et points à trancher

- **`Mounted` : nombre, pas booléen.** La demande parlait d'un booléen. `AntiCheatService` (ligne 54) et `docs/anticheat_integration.md` attendent la vitesse max de la monture (nombre). Un booléen serait ignoré par l'anti-triche. Le service pose donc le nombre. À confirmer par l'orchestrateur.
- **Conflit avec `MovementController`.** Il réécrit `WalkSpeed` à chaque image côté client, ce qui écrase la vitesse de monture. Le fichier n'a pas été modifié. Un point d'accroche est à prévoir (voir `docs/montures_integration.md`, section 9).
- **`docs/gameplay_divers.md`** propose `MountDismount` et `GliderDeploy`. Le lot utilise `MountDismiss` et `GliderToggle`, comme demandé.
- **Données manquantes.** Le profil n'a pas de champ `mounts` (lecture par défaut : rien n'est débloqué). Les attributs de contexte `InCombat`, `InCave`, `Indoors` ne sont posés par aucun service.
- **Conversion de dégât d'atterrissage** : `fraction × MaxHealth`, proposition.
- **Terrain** : non mesuré, terrain plat partout. Les facteurs de `MountData.terrainFactors` ne s'appliquent pas encore.

## 6. Limites

- Aucun test en Studio. Le suivi du planeur par `AssemblyLinearVelocity` (propriété réseau de la racine côté client), le raycast du sol, et les valeurs (2 s, 3 s, 10/s de recharge, seuil de 2 studs/s pour « avance ») sont à valider.
- Pas d'affichage : barre d'endurance, icône de monture, messages de refus. Le contrôleur expose l'état et les actions, sans HUD.
- `MountController.summon()` choisit la première monture possédée par défaut. Un choix de monture passe par l'argument de `summon`, à brancher sur l'interface.
- Les touches M et G sont fixes. Le mobile n'a pas de bouton.
- Les valeurs de gameplay (endurances, vitesses) reprennent `MountData` et `Glider` sans les modifier.
