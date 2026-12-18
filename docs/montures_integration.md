# Montures et planeur : intégration serveur et client (W13_T2)

Ce document décrit le service des montures et du planeur, les remotes qu'il expose, les attributs
qu'il pose, et ce qui reste à brancher par l'orchestrateur. Rien n'est activé : le drapeau
`ServerConfig.features.mounts` reste à `false`, et aucune ligne de démarrage n'est ajoutée ici.
Tout est à valider en Studio (aucun test Studio n'a été fait).

## 1. Architecture

| Fichier | Rôle |
|---|---|
| `src/shared/data/MountData.lua` | Données des montures (existant, non modifié) |
| `src/shared/logic/Mounts.lua` | Possession, conditions, vitesses, endurance (existant, non modifié) |
| `src/shared/logic/Glider.lua` | Vol, endurance du planeur, atterrissage (existant, non modifié) |
| `src/shared/logic/MountFlow.lua` | **Nouveau, pur** : cadence, invocation, planeur suivi, mort, téléportation |
| `src/shared/data/remotes/Mounts.lua` | **Nouveau** : remotes `MountSummon`, `MountDismiss`, `GliderToggle`, `MountChanged` |
| `src/server/services/MountService.lua` | **Nouveau** : lit le personnage, applique les décisions, répond aux remotes |
| `src/client/controllers/MountController.lua` | **Nouveau** : touches M et G, lecture de l'état |
| `tests/MountFlow.spec.lua` | **Nouveau** : 34 tests purs |

Le serveur décide de tout. Le client envoie une intention (quelle monture, descendre, planeur) et
affiche l'état renvoyé. Aucune vitesse, position ou endurance ne vient du client.

## 2. Remotes

| Nom | Type | Entrée | Sortie |
|---|---|---|---|
| `MountSummon` | `function` | identifiant de monture (liste livrée) | `{ ok, reason? }` |
| `MountDismiss` | `function` | aucune | `{ ok, reason? }` |
| `GliderToggle` | `function` | aucune | `{ ok, reason? }` |
| `MountChanged` | `serverEvent` | aucune | état (voir ci-dessous) |

Raisons de refus possibles : `dead`, `gliding`, `cooldown`, `unknown_mount`, `not_owned`,
`already_mounted`, `in_combat`, `in_cave`, `indoors`, `not_mounted`, `mounted`, `too_soon`, `too_low`,
`no_endurance`, `not_opened`, `not_ready`, `no_character`.

Charge utile de `MountChanged` : `mounted` (identifiant ou absent), `summoning` (identifiant ou
absent), `gliding` (booléen), `endurance` (secondes de la monture montée), `gliderEndurance`,
`owned` (liste d'identifiants débloqués, dans l'ordre de `MountData.list`).

## 3. Attributs posés sur le joueur (contrat de l'anti-triche)

| Attribut | Valeur | Quand |
|---|---|---|
| `Mounted` | **nombre** : `maxSpeedStudsPerSecond` de la monture montée | monté ; retiré à pied |
| `Gliding` | booléen | vrai pendant un vol ouvert |
| `SpeedBoost` | `1` | posé à l'arrivée du joueur (aucun boost pour l'instant) |

**Écart avec la demande initiale** : la demande parlait de `Mounted` booléen. Le lecteur
(`AntiCheatService`, ligne 54, et `docs/anticheat_integration.md`) attend un nombre. Un booléen aurait
été ignoré et la monture jugée au plafond de base. Le service pose donc le nombre. À confirmer.

## 4. Vitesse et cadence

- Invocation : 2 secondes (`MountData.summonSeconds`). Un coup reçu pendant ce temps l'annule.
- Cadence : 3 secondes (`MountFlow.COOLDOWN_SECONDS`) après une invocation ou une descente.
- Vitesse de la monture montée : galop (`Mounts.currentSpeed`) tant qu'il reste de l'endurance, sinon trot.
  Le terrain n'est pas mesuré : terrain plat.
- L'endurance s'use uniquement quand le joueur avance (vitesse horizontale au-dessus de 2 studs/s).
- Le serveur écrit `Humanoid.WalkSpeed` seulement quand une monture est montée.

## 5. Planeur

- Ouverture : `Glider.canDeploy` (en l'air depuis 0,4 s, à 12 studs du sol, avec de l'énergie).
  Interdit pendant une monture montée.
- Le sol est trouvé par un rayon vers le bas, en excluant le personnage. Sans sol, la hauteur de repli
  est `-500`.
- Le planeur est piloté par la vélocité de la racine (`AssemblyLinearVelocity`), calculée à partir de
  la position suivie par `Glider`. Fermer le planeur ne fait que lâcher les commandes : la chute reste
  suivie, donc l'atterrissage est classé (`Glider.landing`).
- Dégât d'atterrissage dur : `fraction × MaxHealth`. Ce mode de conversion est une proposition.
- L'énergie du planeur se recharge hors vol à 10 par seconde (`MountFlow.GLIDER_RECHARGE_PER_SECOND`).

## 6. Contextes lus par le serveur

Le service lit trois attributs de joueur, qui ne sont posés par personne aujourd'hui :

- `InCombat`, `InCave`, `Indoors` (booléens). Absents : faux, donc aucune restriction.

Ces attributs doivent être posés par les services qui connaissent ces états (combat, grottes,
bâtiments). Tant qu'ils ne le sont pas, les refus `in_combat`, `in_cave` et `indoors` ne se
déclenchent jamais.

## 7. Possession

`MountService.setOwnershipReader(reader)` remplace la lecture par défaut. La lecture par défaut lit
`profil.mounts[mountId] == true`. Ce champ n'existe pas dans le schéma du profil : tant qu'il est absent,
aucune monture n'est débloquée. Le champ est à ajouter à `DataSchema` et `PlayerDefaults` (hors de ce lot).

## 8. Branchements à faire par l'orchestrateur

Ces lignes touchent des fichiers hors du lot. Elles ne sont pas écrites.

1. `src/shared/data/RemoteDefinitionsExtra.lua`, liste `builders`, après
   `require("./remotes/Dialogue") :: any,` :
   ```lua
   	require("./remotes/Mounts") :: any,
   ```
2. `src/shared/data/ServerConfig.lua`, dans `features`, après `social = false, ...` :
   ```lua
   		mounts = false, -- montures et planeur : à valider en Studio avant activation
   ```
3. `src/server/init.server.lua`, après le bloc `startFeature("bossTelegraph", ...)` et avant
   `if AntiCheatService then` :
   ```lua
   startFeature("mounts", "MountService", function()
   	return require(script.services.MountService)
   end)
   ```
   `MountService.start` doit venir après `RemoteService.start`, ce qui est le cas.
4. `src/client/init.client.lua`, dans la suite de `startOptional`, après le bloc `bossTelegraph` :
   ```lua
   	startOptional("mounts", "MountController", function()
   		return require(script.controllers.MountController)
   	end)
   ```
5. `src/server/services/MapTeleportService.lua`, dans `onTeleport`, juste avant le déplacement du
   joueur : appeler `MountService.onTeleport(player)`. Le module est requis à la demande, seulement
   si `ServerConfig.features.mounts` est vrai.
6. `src/shared/data/DataSchema.lua` et `PlayerDefaults.lua` : champ `mounts = {}` (table vide par défaut) pour
   que la lecture de possession ait une forme stable.
7. Combat, grottes, bâtiments : poser les attributs `InCombat`, `InCave`, `Indoors` (voir section 6).

## 9. Points à régler côté client (à ne pas faire ici)

`MovementController.lua` réécrit `Humanoid.WalkSpeed` à chaque image (16 ou 26 studs/s). Il écrase donc la
vitesse de monture posée par le serveur. Il faut un point d'accroche pour la vitesse de monture, par
exemple un réglage « vitesse de base » que `MountController` pourrait poser, ou une exception
tant qu'un attribut `Mounted` est présent. `MovementController.limit` ne convient pas : il ne fait que
plafonner, et les montures dépassent 26 studs/s.

## 10. Anti-triche

- `AntiCheatService` lit `Mounted`, `Gliding` et `SpeedBoost` comme décrit dans `docs/anticheat_integration.md`.
- Le détecteur reste en observation (`ENFORCE = false`). Les vitesses des montures (jusqu'à 38,4 studs/s)
  restent sous le seuil effectif de 2 × plafond, mais les seuils sont à valider.

## 11. Incohérences relevées dans la documentation existante

- `docs/gameplay_divers.md` (section 5) propose les noms `MountDismount` et `GliderDeploy`. Ce service
  utilise `MountDismiss` et `GliderToggle`, comme demandé. Le document d'origine est à mettre à jour.
- Le même document propose aussi `AdminCommand`, que ce lot ne touche pas. `MountChanged` est repris ici
  avec le même nom.

## 12. Limites

- Aucun test Studio. Le suivi du planeur par vélocité, la gravité pendant le vol et le raycast du sol
  sont à valider.
- La racine du personnage appartient en général au client (propriété réseau). Le serveur peut donc ne
  pas être obéi pour la vélocité du planeur. Si le planeur saccade ou ne suit pas, il faut passer par
  `CFrame` ou revoir la propriété réseau.
- Aucun retour visuel ou sonore : l'affichage (barre d'endurance, icône de monture) reste à faire.
