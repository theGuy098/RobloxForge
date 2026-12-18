# Rapport W12_T5_loot : table de correction du butin (niveaux 150 et plus)

Aucune donnée de butin existante n'est modifiée. Rien n'est branché : `LootService.lua`, `Loot.lua`, `LootPity.lua`, `LootShare.lua`, `LootAudit.lua` et `default.project.json` sont intacts. Résultats chiffrés dans `docs/butin_correction.md`.

## 1. Fichiers créés (aucun fichier existant modifié)

- `src/shared/data/LootTuning.lua` : données générées (multiplicateurs par tranche, pitié, calibration).
- `src/shared/logic/LootTuningApply.lua` : logique pure (tranche, multiplicateur, quantité arrondie, configuration de pitié).
- `tools/lune/gen_loot_tuning.luau` : générateur (lecture seule ; n'écrit que `LootTuning.lua`).
- `tests/LootTuningApply.spec.lua` : 18 tests.
- `tests/LootTuning.spec.lua` : 18 tests (dont avant/après via `LootAudit`).
- `docs/butin_correction.md` : chiffres avant/après et limites.
- `docs/rapports_agents/W12_T5_loot.md` : ce rapport.

## 2. Comportement

- **Multiplicateur de quantité** : par tranche `ceil(niveau / 25)` (1 à 8). Référence = tranche 5. Multiplicateur = référence / mesure, borné à [1 ; 4], arrondi au centième supérieur ; écart inférieur à 5 % ou tranche au-dessus de la référence : 1. Tranches 6 à 8 : plafonnées à 4.
- **Avant / après** (matériaux par tirage de monstre) : tranches 1 à 5 inchangées (0,72 à 0,74) ; tranches 6 à 8 : 0,050 avant, environ 0,20 après. La cible (0,74) n'est **pas atteinte** : la tranche 6+ n'a plus de matériau de silhouette, seule l'essence reste, et le plafond limite la correction. Le seuil d'anomalie de l'audit (0,10) est franchi.
- **Pitié légendaire des boss** : `soft 800`, `hard 1000` (rare et épique : valeurs par défaut de `LootPity`). Espérance de kills pour un légendaire : 1 116 (au lieu d'environ 14 245), pire cas 1 425. Objectif « espérance ≤ 1 500 kills » atteint. La consigne « ≤ 1/1 500 » a été lue comme espérance de kills, pas comme probabilité par kill.
- `LootTuningApply.scaleCount(count, level)` : quantité multipliée, arrondie au plus proche (demi vers le haut), jamais réduite, zéro reste zéro. `LootTuningApply.pityConfig()` renvoie une copie validée par `LootPity.validate`.

## 3. LIGNES DE BRANCHEMENT (à faire par l'orchestrateur, rien n'est branché)

a) Quantité des monstres, `src/server/services/LootService.lua` :
- après la ligne 11 (`local MaterialData = require(Shared.data.MaterialData)`), ajouter :
  `local LootTuningApply = require(Shared.logic.LootTuningApply)`
- ligne 183, remplacer `count = random:NextInteger(1, 2) })` par :
  `count = LootTuningApply.scaleCount(random:NextInteger(1, 2), level) })`
- ligne 196, remplacer `{ id = pool[random:NextInteger(1, #pool)].id, count = 1 }` par :
  `{ id = pool[random:NextInteger(1, #pool)].id, count = LootTuningApply.scaleCount(1, level) }`
- `level` est le paramètre de `LootService.monsterDrop` (ligne 168).

b) Pitié du légendaire des boss, `LootService.bossDrop` (lignes 86 à 112). **Ne pas activer avant décision : cela change les taux de tout le jeu.**
- après la ligne 11, ajouter aussi : `local LootPity = require(Shared.logic.LootPity)` et `local EquipmentData = require(Shared.data.EquipmentData)` et `local LootTuningApply = require(Shared.logic.LootTuningApply)` (si pas déjà fait en a).
- avant la boucle (après la ligne 101), charger `counters` pour ce boss et ce joueur (`LootPity.decode(text, config)` depuis la sauvegarde, `{}` sinon), avec `config = LootTuningApply.pityConfig()`.
- ligne 100 (`return ForgeService.rollRarity(player)`) : tirer sur `LootPity.adjust(EquipmentData.baseWeights, counters, config)` au lieu du poids de forge. **Point ouvert** : `ForgeService.rollRarity` applique des bonus de forge et de classe qui seraient perdus ; ils doivent être intégrés aux poids avant `adjust`.
- après chaque équipement donné (ligne 107, dans `table.insert(reward.equipment, drop)`), ajouter : `counters = LootPity.update(counters, drop.rarity, config)`.
- persister `LootPity.encode(counters, config)` par boss et par joueur : champ `lootPity` dans la sauvegarde (`DataService` / `DataSchema`, hors de mon périmètre).

c) `RemoteDefinitions` : aucune entrée nécessaire.

## 4. Résultats des commandes

- `lune run tools/lune/gen_loot_tuning` : tranches et pitié écrites ; `LootTuning.lua` produit.
- `lune run tools/lune/run_tests LootTuning` : 18 passés, 0 échoué (`LootTuning.spec.lua`).
- `lune run tools/lune/run_tests LootTuningApply` : 18 passés, 0 échoué (`LootTuningApply.spec.lua`).
- `luau-lsp analyze` sur `LootTuningApply.lua` et `LootTuning.lua` : 0 erreur (sourcemap généré dans le scratchpad, pas dans le dépôt).
- `selene` sur les 5 fichiers : 0 erreur, 0 avertissement.
- `stylua --check` sur les 5 fichiers : conforme.

## 5. Limites et points fragiles

- Rien n'a été testé en Studio : tout est vérifié avec Lune, luau-lsp, stylua et selene.
- **Quantité** : la correction ne comble pas l'écart (0,20 contre 0,74). Le vrai correctif est le contenu (matériaux au-delà du niveau 8) : décision de game design.
- **Pitié** : l'espérance (1 116 kills) est une estimation Monte Carlo (5 000 cycles, écart type de la moyenne ±4 kills), pas une formule exacte. Elle est dominée par le taux de base et par le plafond `hard`.
- **Pitié** : compteurs par objet tiré ; persistance par joueur et par boss à créer. Bonus de forge et de classe non inclus dans les poids ajustés.
- Les règles de monstre et de boss sont recopiées de `LootService` (service Roblox, non chargeable hors Studio) : à resynchroniser si ce service change.
- `tools/lune/gen_loot_tuning.luau` n'appelle pas stylua : lancer `stylua src/shared/data/LootTuning.lua` après régénération.
- `LootTuningApply` requiert `../data/LootTuning` (même convention que `BalanceTuningApply`) : si `LootTuning.lua` est supprimé, le module ne se charge plus.
