# Mort douce : branchement (W18_T1)

Fonction : pénalité de mort douce et durabilité par objet. Tout est coupé par défaut
(`ServerConfig.features.death = false`). Rien ne démarre tant que les lignes ci-dessous ne sont pas
ajoutées par l'orchestrateur.

Règle de base : aucune perte irréversible. Pas d'objet détruit, pas de niveau perdu. Le pire cas est une
durabilité à 0, l'objet restant équipable, plus faible et réparable.

## Fichiers

- `src/shared/logic/DeathFlow.lua` : logique pure (anti-boucle, historique des morts, usure des objets
  équipés, dette d'XP, point de réapparition, résumé).
- `tests/DeathFlow.spec.lua` : 41 tests.
- `src/shared/data/remotes/Death.lua` : remote `DeathState` (serveur vers client, sans entrée client).
- `src/client/controllers/DeathController.lua` : écoute `DeathState`, sans interface.
- `src/server/services/DeathService.lua` : écoute `Humanoid.Died`, applique la pénalité, crée la tombe,
  réapparition au dernier point sûr, journal `AuditLog`. Reçoit toutes ses dépendances par `deps`.

## Lignes de branchement (à ajouter par l'orchestrateur)

1. `src/shared/data/ServerConfig.lua`, dans `features`, après `worldEvents = false,` :

   ```lua
   		-- Mort douce : pénalité en écus, durabilité par objet et dette d'XP. À valider en Studio.
   		death = false,
   ```

2. `src/shared/data/RemoteDefinitionsExtra.lua`, dans la liste `builders`, après la ligne
   `require("./remotes/WorldEvents") :: any,` :

   ```lua
   	require("./remotes/Death") :: any,
   ```

3. `src/server/init.server.lua`, après le bloc `startFeature("worldEvents", "WorldEventService", ...)` :

   ```lua
   startFeature("death", "DeathService", function()
   	local DeathService = require(script.services.DeathService)
   	return {
   		start = function()
   			DeathService.start({
   				read = --[[ à écrire : DataService.get(player) -> State? ]] nil :: any,
   				write = --[[ à écrire : applique ecusDelta, xpDebt, items ]] nil :: any,
   				respawn = --[[ à écrire : place le personnage au point donné ]] nil :: any,
   				spawnPoint = { x = 0, y = 0, z = 0 }, -- à remplacer par le point de départ réel
   			})
   		end,
   	}
   end)
   ```

   Les trois fonctions `read`, `write` et `respawn` ne doivent pas rester à `nil` : `DeathService.start`
   refuse de démarrer sans elles (assert). Voir « Champs de profil à créer » plus bas.

4. `src/client/init.client.lua`, après le bloc `startOptional("rewards", "RewardController", ...)` :

   ```lua
   	startOptional("death", "DeathController", function()
   		return require(script.controllers.DeathController)
   	end)
   ```

   Le drapeau `death` doit exister dans `ServerConfig.features` (ligne 1), sinon le client ne démarre pas.

## Champs de profil à créer (non faits, schéma non modifié)

`docs/profil_joueur.md` indique que la durabilité reste par objet. Le schéma actuel ne contient pas
ces champs, donc `read` et `write` ne peuvent pas être écrits tels quels :

- Durabilité par objet : `items[uid].durability` (`{ max: number, current: number }`), ou un champ
  équivalent. `DeathFlow.wearEquipment` attend `{ uid, maxDurability, current }` par objet équipé.
  Les objets équipés sont `data.equipment` (slot vers uid) et `data.equippedWeaponId`.
- Dette d'XP : `xpDebt: number` au niveau du profil, sans plafond au-delà de `DeathPenalty.DEFAULT_CONFIG.xpDebtCap` (2000).
- Position du dernier point sûr : `lastSafe: { x, y, z }?` au niveau du profil.

Ajouter ces champs est une tâche de schéma (`DataSchema.lua`, version de profil) à part.

## Comportement

- Mort appliquée : écus perdus (`DeathPenalty.compute`, plafonnés), usure des objets équipés, dette d'XP
  (`addXpDebt`, plafond cumulé), tombe des écus perdus (10 min), réapparition au dernier point sûr,
  résumé `DeathState` au client, entrée `death_penalty` au journal.
- Anti-boucle : une seule pénalité par tranche de 5 s (`DeathFlow.COOLDOWN_SECONDS`). Une mort refusée
  n'est pas comptée dans l'historique.
- Écriture refusée (`write` renvoie false) : rien n'est compté, la mort peut être rejouée.
- `DeathService.claimGrave(player)` récupère les écus d'une tombe une seule fois. Aucun déclencheur
  physique (contact avec la tombe) n'est posé.
