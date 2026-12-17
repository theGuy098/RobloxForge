# Rapport W2_T3_statuts : altérations d'état (#34), pénalité de mort douce (#36), durabilité (#64)

## 1. Fichiers créés (aucun fichier existant modifié)

- `src/shared/data/StatusData.lua` (données : 9 statuts)
- `src/shared/logic/StatusEffects.lua` (logique pure)
- `tests/StatusEffects.spec.lua` (44 tests)
- `src/shared/logic/DeathPenalty.lua` (logique pure)
- `tests/DeathPenalty.spec.lua` (24 tests)
- `src/shared/logic/Durability.lua` (logique pure)
- `tests/Durability.spec.lua` (27 tests)
- `docs/rapports_agents/W2_T3_statuts.md` (ce rapport)

Non touchés : `src/client/init.client.lua`, `src/server/init.server.lua`, `default.project.json`, `src/shared/data/RemoteDefinitions.lua`, `docs/journal.md`, `CombatService.lua`, `Skills.lua`, `ArmorData.lua`.

## 2. Comportement

**StatusData** : liste `StatusData.list` de statuts (id, nom FR, catégorie, `school`, durée, `stacking = {max, policy}`, `tick`, `modifiers`, `phases`, `boss = {mode}`, `diminishing`, `dispellable`, `color`). Le champ `icon` est absent (à résoudre plus tard). Les statuts : brûlure (empilable x3), gel (ralentissement à 50 % puis immobilisation, immunité boss), poison, saignement (empilable x5), étourdissement (politique `ignore`, rendements décroissants, moitié pour les boss), ralentissement, silence, protection (dégâts reçus x0,8), régénération (soin).

**StatusEffects** : `StatusEffects.new(resistances?)` renvoie un conteneur dont les méthodes s'appellent avec `:`.
- `:apply(id, source, now, opts) -> ok, raison`. `opts.lands = false` pour un jet raté, `opts.boss = true` pour un boss. Raisons : `invalid_input`, `unknown_status`, `missed`, `boss_immune`, `already_active`, `immune_dr`, `resisted`. Aucune modification en cas de refus.
- Résistance par `school`, plafonnée à 0,75, appliquée uniquement aux statuts nocifs. Le chance n'est jamais tirée ici.
- Rendements décroissants des étourdissements : 100 %, 50 %, puis 25 % ; après le 3e réduit, immunité de 8 s après la fin de ce statut. La chaîne repart après 15 s sans étourdissement.
- `:tick(now) -> événements` : `{statusId, kind = "degats"|"soin", fraction, flat, source}`. La cible calcule `fraction * vie_max + flat`. Idempotent pour un même `now`.
- `:modifiers(now) -> {speedMul, damageTakenMul, canCast, canMove}`.
- `:cleanse(filtre?, now?)` : sans filtre, retire les nocifs dissipables. Accepte un identifiant, une catégorie ou un prédicat. Renvoie les identifiants retirés.
- `:list(now)` : statuts actifs avec `remaining` et `stacks`.
- Aucun hasard ni horloge interne.

**DeathPenalty** : `DeathPenalty.DEFAULT_CONFIG` fournit les valeurs de départ.
- `compute(level, ecus, morts10min, config?) -> {ecusLost, durabilityLossPct, xpDebt}`. Zone de départ (niveau ≤ 5) : aucune perte. Niveau ≤ 10 : moitié. Écus à 2 % (plafond 5 % et 2000). Chaque mort récente ajoute 10 %, jusqu'à 4 morts. Durabilité 5 % (plafond 10 %). Dette d'XP 20 par niveau. Aucun objet ni niveau n'est touché.
- `graveReward(ecusPerdus, position, now, secondes?)` renvoie `{ecus, expiresAt, position}` ou `nil`. Délai par défaut : 600 s. La position est recopiée.
- `claimGrave(tombe, now, idRéclamant, idPropriétaire) -> écus, raison`. Raisons : `no_grave`, `invalid_input`, `not_owner`, `expired` (exactement à l'échéance inclus). L'appelant supprime la tombe après succès.

**Durability** : `DEFAULT_CONFIG` fournit les valeurs de départ. Le rarity multiplier est repris de `ItemStats.rarityMultiplier`.
- `new(max, courant?) -> état | nil, raison`.
- `wear(état, "dealt"|"taken", config?) -> points perdus, raison`. Ne descend pas sous 0. Un objet à 0 n'est jamais supprimé.
- `efficiency(état, config?)` : 0,6 à 0 %, 1 à 100 %, linéaire.
- `alert(état, config?)` : `"normal"`, `"alerte"` (≤ 25 %), `"critique"` (≤ 10 %), `"epuise"` (0).
- `repair(état, pct) -> points rendus` (réparation partielle).
- `repairCost(objet, missingPct, niveauForge, config?) -> coût, raison`. Coût selon le niveau, la rareté et le forgeron (remise max 30 %), arrondi au supérieur, plancher 1.

## 3. Lignes de branchement (à faire par l'orchestrateur, je n'y touche pas)

Aucune ligne obligatoire pour que les modules fonctionnent. Pour brancher :

1. `src/server/services/CombatService.lua` : `local StatusEffects = require(Shared.logic.StatusEffects)`, puis un conteneur par joueur ou monstre. Dans `CombatService.hitPlayer`, multiplier les dégâts par `modifiers(now).damageTakenMul`. Appeler `tick(now)` dans la boucle de combat et convertir chaque événement en dégâts ou soin.
2. Durabilité : `Durability.wear(state, "dealt"|"taken")` à chaque coup porté ou subi, puis `efficiency` dans le calcul des stats.
3. Mort : `DeathPenalty.compute(level, ecus, morts10min)` au moment de la mort, puis `graveReward` pour créer la tombe. `claimGrave` au ramassage.
4. `src/shared/data/RemoteDefinitions.lua` : si la liste des statuts doit être envoyée au client, déclarer un remote (non fait ici).

## 4. Résultats des commandes

- `lune run tools/lune/run_tests StatusEffects` : 44 passés, 0 échoué
- `lune run tools/lune/run_tests DeathPenalty` : 24 passés, 0 échoué
- `lune run tools/lune/run_tests Durability` : 27 passés, 0 échoué
- `stylua` : formatage appliqué aux 7 fichiers
- `selene` : 0 erreur, 0 avertissement
- `luau-lsp analyze` (4 fichiers de production) : 0 erreur
- Sourcemap généré hors dépôt : `/tmp/claude-0/s/968063736133/scratchpad/sourcemap.json`

## 5. Limites, points fragiles, à valider

- **Chevauchement avec l'existant** : `Skills.lua` gère déjà des effets (`stun`, `slow`, `burn`, `bleed`, `shield`, `regen`, `guard`) dans `Skills.Effects`. `StatusEffects` est un second modèle parallèle, non branché. Il faut décider : migrer les effets vers `StatusEffects`, ou garder `StatusEffects` comme couche nouvelle. Je n'ai rien dupliqué dans `Skills.lua`.
- **Résistances** : aucune résistance n'existe dans `ArmorData.lua` ni ailleurs. Le conteneur accepte une table `{ [school] = valeur }`, mais aucune source ne la remplit.
- **« Zone de départ »** : implémentée comme `niveau ≤ 5` (seuil de niveau, pas une vraie zone). Le conteneur `DeathPenalty` ne connaît pas la zone.
- **Morts répétées** : le compteur `morts10min` doit être fourni par l'appelant (les morts des 10 dernières minutes).
- **Dégâts de ticks** : la fraction et la valeur plate sont renvoyées séparément. La cible doit appliquer `fraction * vieMax + flat` avant les réductions, pour rester cohérente avec `CombatService.hitPlayer`.
- **Comportement non vérifié en Studio** : tout est testé sous Lune, sans Roblox. À valider en Studio : cadence des ticks dans une vraie boucle, interaction avec `Humanoid`.
- **Valeurs d'équilibrage** (durée, pourcentages, DR, coût de réparation) : des valeurs de départ, à régler en jeu.
