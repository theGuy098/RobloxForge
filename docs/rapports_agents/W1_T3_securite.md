# Rapport W1_T3_securite : anti-triche, audit des remotes, administration par UserId

Suggestions couvertes : #10, #11, #106.

## 1. Fichiers créés (aucun fichier existant modifié)

- `src/shared/logic/AntiCheat.lua` (pur) : détecteur de mouvement et garde de cadence.
- `tests/AntiCheat.spec.lua` : 39 tests, dont 11 marqués « faux positif ».
- `src/server/services/AntiCheatService.lua` (couche Roblox mince).
- `src/shared/logic/AdminPolicy.lua` (pur) : droits d'administration par UserId uniquement.
- `tests/AdminPolicy.spec.lua` : 14 tests.
- `docs/audit_remotes.md` : audit des 60 remotes de `RemoteDefinitions.lua`.
- `docs/rapports_agents/W1_T3_securite.md` : ce rapport.

## 2. Comportement

**AntiCheat (pur).** `AntiCheat.new(options)` renvoie un détecteur ; `detector:check(userId, now, {x,y,z}, grounded, sampleDt)` renvoie `{ ok, reason?, suspicion, action }` avec `action` = `none` | `snapback` | `kick`.
- Vitesse : moyenne glissante sur 1 s, plafond = `maxSpeed` (26, course) × `tolerance` (1,25) × durée + marge de latence (0,75 s de course). Pas d'évaluation avant 0,5 s de données.
- Téléportation : saut horizontal > 34 studs en un échantillon, ou vertical hors de la chute libre tolérée. Admise seulement si `grantGrace` a été accordée (plafonnée à 3 s).
- Vol : montée continue sans sol au-delà de 2,5 s.
- Score de suspicion : chaque faute ajoute un poids (vitesse 1, vol 1, téléportation 3), décroît de 0,5 par seconde. Retour arrière dès 3, expulsion dès 8. Une seule faute de vitesse ne déclenche jamais de sanction.
- `grantGrace`, `reset` (réapparition : garde le score), `forget` (départ), `lastValid` (position de retour).
- `AntiCheat.cooldownGuard(minInterval)` : `check(now)` accepte une action si le délai est écoulé ; une action refusée ne repousse pas le délai.

**AntiCheatService (Roblox).** Un seul Heartbeat, accumulateur de 0,25 s, tous les joueurs en une passe. Snapback : `PivotTo` vers la dernière position valide, vitesse remise à zéro. Kick : `player:Kick` avec un message français, `AuditLog.record` (`anticheat_snapback` / `anticheat_kick`, niveau warn). `CharacterAdded` : reset et grâce de 2 s. `PlayerRemoving` : `forget`.

**AdminPolicy (pur).** `isAdmin(userId, config)` ne compare que des entiers positifs ; un nom donne toujours `false`. `canUseDebug(userId, config, isStudio)` = Studio ou administrateur. `debugRemotesCreated(config, isStudio)` = Studio, ou `studioOnlyDebug` désactivé. `fromLegacy(names, userIds)` garde les UserId valides et renvoie les noms à convertir à la main (`unmappedNames`). Aucun UserId n'est inventé dans le code.

## 3. LIGNES DE BRANCHEMENT (à faire par l'orchestrateur, aucun de ces fichiers n'est possédé par ce lot)

1. `src/server/init.server.lua` : ajouter `local AntiCheatService = require(script.services.AntiCheatService)` avec les autres `require`, puis appeler `AntiCheatService.start()` juste après `RemoteService.start({ enableDebug = RunService:IsStudio() })` (ligne 47).
2. `src/server/services/MapTeleportService.lua` :
   - ajouter `local AdminPolicy = require(Shared.logic.AdminPolicy)` et `local AntiCheatService = require(script.Parent.AntiCheatService)` ;
   - remplacer le bloc `local isAdmin = MapAdmin.isAdmin(player.Name, player.UserId, {...})` par `local isAdmin = AdminPolicy.isAdmin(player.UserId, ADMIN_CONFIG)`, où `ADMIN_CONFIG = AdminPolicy.fromLegacy(nil, { <UserId administrateur> }).config` est défini une fois en tête de fichier ;
   - juste avant `arrive(player, character, root, target)`, ajouter `AntiCheatService.grantGrace(player, 3)`.
3. `src/server/services/NpcService.lua`, dans `onTravel`, juste avant `teleport(player, root, destination)` (ligne ~468) : ajouter `AntiCheatService.grantGrace(player, 3)` (et le `require` correspondant).
4. `src/server/remotes/RemoteService.lua`, correctif de défense en profondeur (détaillé dans `docs/audit_remotes.md` §3) :
   - en tête : `local RunService = game:GetService("RunService")` et `local AdminPolicy = require(Shared.logic.AdminPolicy)` ;
   - `local ADMIN_CONFIG = AdminPolicy.fromLegacy(nil, { <UserId administrateur> }).config` ;
   - dans `process`, après le test `if handler == nil` et avant `pcall(handler, ...)`, bloquer les remotes `Debug*` si `not AdminPolicy.canUseDebug(player.UserId, ADMIN_CONFIG, RunService:IsStudio())` (journal `debug_denied`) ;
   - supprimer la table `DEBUG_REMOTES` (redondante avec le préfixe).

Pour l'activation, il faut le UserId de l'administrateur (le nom présent dans `MapAdmin.lua` ne suffit pas). Sans cette valeur, `MapTeleport` n'autorise plus personne si l'étape 2 est branchée.

## 4. Résultats des commandes

- `lune run tools/lune/run_tests AntiCheat` : 39 passés, 0 échoué.
- `lune run tools/lune/run_tests AdminPolicy` : 14 passés, 0 échoué.
- `stylua` appliqué aux 5 fichiers créés.
- `selene` sur les 5 fichiers : 0 erreur, 0 avertissement.
- `luau-lsp analyze` sur les 3 fichiers `src` : aucune erreur. Les specs signalent `UnknownGlobal` pour `it` et `expect`, comme les specs existantes (ex. `tests/RemoteGuard.spec.lua`).
- `rojo sourcemap` généré dans le scratchpad, pas dans le dépôt.

## 5. Limites, points fragiles, à valider en Studio

- Tous les seuils (26 studs/s, 34 studs par échantillon, 2,5 s de vol, 0,75 s de latence) sont des estimations à valider en Studio, notamment l'esquive (70 studs/s pendant 0,2 s) et les lags réels. Une fausse alerte se voit dans `[audit] anticheat_snapback`.
- La position d'un personnage est en propriété réseau du client : le serveur ne voit que ce que le client envoie. Le détecteur réduit la triche grossière, il ne l'élimine pas.
- Les téléportations hors `MapTeleport` et `NpcTravel` (portails, ascenseurs scriptés, éjections, sauts sur tremplin) doivent appeler `grantGrace`, sinon elles seront renvoyées en arrière. À recenser en Studio.
- La grâce de réapparition (2 s) ne couvre que `CharacterAdded`. Un tremplin ou un effet de combat qui déplace le personnage à grande vitesse pourrait encore déclencher un snapback.
- `AdminPolicy` n'est pas encore branché : `MapAdmin.isAdmin` reste actif tant que les étapes 2 et 4 ne sont pas faites.
- Le bug mobile signalé (chute en boucle sur une surface invisible, réapparition en haut) n'est pas traité par ce lot. Le détecteur ne sanctionne pas la chute libre, mais il ne le corrige pas non plus.
- Audit par lecture seule : les effets réels de la cadence sous charge n'ont pas été exécutés.
