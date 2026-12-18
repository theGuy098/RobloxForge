# Intégration de l'anti-triche : plafond par joueur et administration (W11_T5)

Ce document décrit comment les services de montures, de planeur et de boost doivent renseigner le
détecteur de mouvement, et ce qui reste à brancher. Rien n'est activé en production : le détecteur
reste en observation (`ENFORCE = false` dans `src/server/services/AntiCheatService.lua`), et aucune
commande d'administration n'est active tant que `src/shared/data/AdminConfig.lua` est vide.

## 1. Plafond de vitesse par joueur

Le détecteur (`src/shared/logic/AntiCheat.lua`) comparait jusqu'ici tous les joueurs à un seul plafond
de 26 studs/s (course). `AntiCheat.speedCapFor(state)` calcule désormais un plafond propre à chaque
joueur, et `detector:check` accepte un sixième argument optionnel `speedCap` (studs/s). Sans cet
argument, le comportement est strictement celui d'avant.

### Contrat des attributs du joueur

Le service lit ces attributs sur l'objet `Player` (`player:GetAttribute`). Ce sont les autres services,
côté serveur, qui les posent. Un client ne peut pas les écrire.

| Attribut | Type | Sens | Absent ou invalide |
|---|---|---|---|
| `Mounted` | nombre | vitesse maximale de la monture montée (studs/s), par exemple `MountData.list[i].maxSpeedStudsPerSecond` | à pied : plafond de base |
| `Gliding` | booléen | vrai pendant un vol au planeur | faux |
| `SpeedBoost` | nombre | multiplicateur accordé (1 = aucun) | 1 |

Le service `MountService` (à créer) doit poser `Mounted` au montage et le retirer au démontage.
`GliderService` doit poser `Gliding` pendant le vol. Un attribut d'un autre type (chaîne, booléen pour
`Mounted`) est ignoré et le joueur retombe sur le plafond de base.

### Règles de calcul (`AntiCheat.speedCapFor`)

- Sans information : plafond de base, 26 studs/s.
- Monture : `max(26, min(Mounted, 50))`. Une monture plus lente que la course ne baisse jamais le plafond.
- Planeur : `max(plafond, 40)`, aligné sur `Glider.CONFIG.maxSpeedStudsPerSecond`.
- Boost : plafond × `clamp(SpeedBoost, 1, 1.5)`. Un boost inférieur à 1 ne baisse pas le plafond.
- Valeur non finie, nulle ou négative : ignorée. Valeur au-delà de 50 studs/s pour une monture : bornée à 50.

### Seuil effectif : point à valider avant toute activation

Le détecteur mesure la vitesse moyenne sur une seconde et l'autorise jusqu'à
`cap × tolérance + cap × marge de latence` = `cap × (1,25 + 0,75)` = **2 × cap**. Le seuil effectif
est donc deux fois le plafond. Mesures réelles (sonde exécutée sur le module, 40 échantillons) :

| Plafond | Vitesse soutenue au-dessus de laquelle un signal est levé |
|---|---|
| Base (26) | environ 52 studs/s |
| Monture 38,4 (lézard) | environ 77 studs/s |
| Planeur (40) | environ 80 studs/s |

Conséquence : les montures et le planeur, aux vitesses actuelles (au plus 40 studs/s), ne déclenchent
jamais de signal, même avec le plafond de base. Le plafond par joueur évite surtout une fausse alerte
si la règle de base devient plus stricte, mais il relâche la détection des joueurs montés de 52 à
environ 77 studs/s. Si ce relâchement est jugé trop large, il faut revoir la formule (par exemple
garder la marge de latence au plafond de base) avant d'activer l'application. Ce choix n'a pas été
tranché dans ce lot, car il modifie le comportement existant du détecteur.

## 2. Administration par UserId

- `src/shared/data/AdminConfig.lua` : `adminUserIds = {}`, vide. Le créateur y ajoute son UserId (nombre
  de `roblox.com/users/<UserId>/profile`). Aucun identifiant n'est écrit dans le dépôt.
- `AdminPolicy.adminIdsFrom(config)` : ne retient que les entiers positifs, sans doublon.
- `AdminPolicy.commandsEnabled(config)` : faux tant que la liste est vide. C'est l'état livré.
- `AdminPolicy.fromAdminConfig(config)` : construit la politique (`userIds`, `studioOnlyDebug = true`)
  à passer à `isAdmin`, `canUseDebug` ou `AdminCommands.authorize`.

Un nom de compte ne donne jamais de droit. Un administrateur configuré peut utiliser les remotes de test
hors Studio ; sans administrateur, ils restent réservés à Studio.

## 3. Branchements à faire par l'orchestrateur

Ces lignes touchent des fichiers hors de ce lot. Elles restent à écrire.

1. `src/server/services/MapTeleportService.lua` et `src/server/services/NpcService.lua` (voir
   `docs/rapports_agents/W1_T3_securite.md`, §3) : appeler `AntiCheatService.grantGrace(player, 3)`
   juste avant le déplacement légitime. Sans cela, ces téléportations sont renvoyées en arrière dès
   l'activation.
2. Dans le service de téléportation, remplacer `MapAdmin.isAdmin` par
   `AdminPolicy.isAdmin(player.UserId, ADMIN_CONFIG)`, avec
   `local ADMIN_CONFIG = AdminPolicy.fromAdminConfig(require(Shared.data.AdminConfig))`.
3. `src/server/services/MountService.lua` et `GliderService.lua` (à créer) : poser `Mounted`, `Gliding`
   et `SpeedBoost` sur le `Player`.

`AntiCheatService` est déjà démarré dans `src/server/init.server.lua` : aucune ligne à ajouter pour lui.

## 4. Limites

- Aucun test en Studio : les seuils et le comportement réel sont à valider.
- La position est en propriété réseau du client. Le détecteur réduit la triche grossière, il ne l'élimine pas.
- Les attributs `Mounted`, `Gliding` et `SpeedBoost` ne sont pas encore posés par aucun service.
- Les sanctions et l'expulsion restent désactivées (`ENFORCE = false`).
