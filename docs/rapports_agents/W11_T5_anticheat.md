# Rapport W11_T5_anticheat : plafond de vitesse par joueur et administration sans identifiant

## 1. Fichiers créés ou modifiés

Créés :
- `src/shared/data/AdminConfig.lua` : `adminUserIds = {}` (vide), commentaire sur l'ajout du UserId du créateur.
- `docs/anticheat_integration.md` : contrat des attributs, seuils mesurés, branchements, limites.
- `docs/rapports_agents/W11_T5_anticheat.md` : ce rapport.

Modifiés (ajouts uniquement, aucun symbole existant supprimé ni renommé) :
- `src/shared/logic/AntiCheat.lua` : type `SpeedState`, fonction `AntiCheat.speedCapFor(state)`, paramètre optionnel `speedCap` ajouté à `detector.check` (le sixième argument). `evaluateSpeed` reçoit le plafond du pas ; sans argument, la formule donne le même résultat qu'avant.
- `tests/AntiCheat.spec.lua` : 14 tests ajoutés (bloc « plafond de vitesse par joueur »).
- `src/server/services/AntiCheatService.lua` : lecture des attributs `Mounted`, `Gliding`, `SpeedBoost` (fonction `speedStateOf`), passage du plafond à `check`. `ENFORCE` reste `false`.
- `src/shared/logic/AdminPolicy.lua` : `adminIdsFrom`, `commandsEnabled`, `fromAdminConfig`.
- `tests/AdminPolicy.spec.lua` : 11 tests ajoutés (configuration vide et renseignée).

## 2. Comportement

**Plafond par joueur.** `AntiCheat.speedCapFor(state)` renvoie le plafond en studs/s :
- sans information (`nil` ou table vide) : 26 (plafond de base, course) ;
- `mountSpeed` valide : `max(26, min(mountSpeed, 50))` ;
- `gliding == true` : `max(plafond, 40)` ;
- `speedBoost` : plafond × `clamp(speedBoost, 1, 1.5)` ;
- valeur non finie, nulle ou négative : ignorée (le plafond de base reste en vigueur).

Le détecteur accepte ce plafond à l'argument `speedCap` de `check`. Une valeur absente ou invalide retombe sur le plafond de base.

**Point important, mesuré et non prévu par les rapports précédents.** Le seuil de vitesse soutenue est `cap × 2` (la tolérance 1,25 et la marge de latence 0,75 sont toutes deux proportionnelles au plafond). Sonde exécutée sur le module : base 26 → signal au-delà d'environ 52 studs/s ; plafond 38,4 → environ 77 ; plafond 40 → environ 80. Le « plafond global 32,5 » du W5_T3 ne correspond pas au comportement réel : les montures et le planeur, aux vitesses actuelles (au plus 40), ne sont pas signalés même avec le plafond de base. Le plafond par joueur relâche en revanche la détection des montures d'environ 52 à 77 studs/s. Ce compromis est documenté dans `docs/anticheat_integration.md` §1 ; je ne l'ai pas tranché, car il modifie le détecteur existant.

**Administration.** `AdminConfig.adminUserIds` est vide. `AdminPolicy.commandsEnabled` renvoie faux tant qu'aucun UserId entier positif n'est présent. `adminIdsFrom` écarte les noms, décimaux, zéros, négatifs et doublons. `fromAdminConfig` produit la politique à passer à `isAdmin`, `canUseDebug` ou `AdminCommands.authorize`. Avec la liste vide, `AdminCommands.authorize` refuse toutes les commandes (le test vérifie `isAdmin` et `canUseDebug`, pas `AdminCommands` directement, car ce module n'est pas dans mon périmètre).

## 3. LIGNES DE BRANCHEMENT (à faire par l'orchestrateur)

Aucune ligne n'est requise pour `AntiCheatService` : il est déjà requis et démarré dans `src/server/init.server.lua`.

1. `src/server/services/MapTeleportService.lua`, et `src/server/services/NpcService.lua` dans `onTravel` : appeler `AntiCheatService.grantGrace(player, 3)` juste avant le déplacement légitime (rapport W1_T3, §3, étapes 2 et 3, toujours ouvertes).
2. Dans le service de téléportation : `local ADMIN_CONFIG = AdminPolicy.fromAdminConfig(require(Shared.data.AdminConfig))` en tête de fichier, puis `AdminPolicy.isAdmin(player.UserId, ADMIN_CONFIG)` à la place de `MapAdmin.isAdmin`.
3. Les services de montures et de planeur (à créer, hors de ce lot) doivent poser sur le `Player` : `Mounted` (nombre, vitesse maximale de la monture), `Gliding` (booléen), `SpeedBoost` (nombre). Le contrat est dans `docs/anticheat_integration.md` §1.

## 4. Résultats des commandes

Depuis `/home/user/RobloxForge` :
- `lune run tools/lune/run_tests AntiCheat` : 53 passés, 0 échoué (39 existants + 14 nouveaux).
- `lune run tools/lune/run_tests AdminPolicy` : 25 passés, 0 échoué (14 existants + 11 nouveaux).
- `stylua` appliqué aux 6 fichiers Lua créés ou modifiés. Le diff ne retire que les lignes de signature et la formule de vitesse que j'ai volontairement changées.
- `selene` sur les 6 fichiers : 0 erreur, 0 avertissement.
- `luau-lsp analyze` sur les 4 fichiers `src` : aucune erreur.
- `rojo sourcemap` écrit dans le scratchpad, pas dans le dépôt.

## 5. Limites, points fragiles, à valider en Studio

- Le seuil effectif vaut 2 × plafond (voir §2). Le relâchement pour les montures (environ 77 studs/s) et le planeur (environ 80) est un choix à confirmer avant toute activation.
- `ENFORCE` reste `false`. Les signaux (`anticheat_snapback`, `anticheat_kick`) sont journalisés seulement. Les seuils sont des estimations à valider en Studio.
- Les attributs `Mounted`, `Gliding` et `SpeedBoost` ne sont posés par aucun service pour l'instant : le plafond reste celui de base tant que les services de montures et de planeur ne les écrivent pas.
- La position est en propriété réseau du client. Le détecteur réduit la triche grossière, il ne l'élimine pas.
- Rien n'est testé en Studio. Le repère de la caméra et la physique réelle des montures ne sont pas vérifiés.
- Le plafond est lu sur le `Player`. Si un autre service le pose sur le personnage, le contrat doit changer.
