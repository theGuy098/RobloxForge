# Rapport D1_butin : correction du butin 150+ (multiplicateur plafonné x4)

Décision : multiplier la quantité de matériaux des monstres de niveau 150 et plus, par tranche, plafonné à x4. Vérification faite sur les données existantes, rien n'a été modifié dans le code métier.

## 1. Fichiers

Créés : aucun.

Modifiés : aucun fichier de code. Seule la régénération de `src/shared/data/LootTuning.lua` a été lancée ; le résultat est strictement identique au fichier existant (aucun diff).

Ce rapport : `docs/rapports_agents/D1_butin.md`.

## 2. Vérifications

- Table `tierMultipliers` (`src/shared/data/LootTuning.lua`) : tranches 1 à 5 à 1,00 ; tranches 6, 7 et 8 (niveaux 126 à 200, et au-delà) à 4,00. Le plafond est bien x4 (`LootTuningApply.MAX_MULTIPLIER = 4`, `gen_loot_tuning.luau` `MAX_MULTIPLIER = 4`). Aucune valeur n'a été changée.
- Branchement `src/server/services/LootService.lua` : `monsterDrop` appelle `LootTuningGate.monsterCount(tuned, ...)` aux deux quantités (matériau de silhouette, lignes 193 et 208), `tuned` vient de `lootTuningEnabled()` qui lit `ServerConfig.features` sous `pcall`. Déjà branché, rien à ajouter.
- Drapeau : `src/shared/data/ServerConfig.lua` ligne 73, `lootTuning = false,`. Non modifié.

## 3. LIGNE DE BRANCHEMENT / DRAPEAU (pour l'orchestrateur)

- Valeur actuelle : `lootTuning = false` (ligne 73 de `src/shared/data/ServerConfig.lua`).
- Recommandation : garder `false` tant que la correction n'a pas été validée en Studio, comme le demande `docs/butin_correction.md` (section 7). Passer à `true` seulement après cette validation.
- Pour activer, il faut aussi modifier volontairement `tests/FeatureFlags.spec.lua` : `"lootTuning"` figure dans `RISKY_FLAGS` (ligne 34) et `EXPECTED_FLAGS` (ligne 72). Ce test n'a pas été relancé ici (hors périmètre).

## 4. Chiffres avant / après (matériaux moyens par tirage de monstre)

| Tranche | Niveaux | Avant | Multiplicateur | Après |
|---|---|---|---|---|
| 1 | 1 à 25 | 0,721 | 1,00 | 0,721 |
| 2 | 26 à 50 | 0,725 | 1,00 | 0,725 |
| 3 | 51 à 75 | 0,721 | 1,00 | 0,721 |
| 4 | 76 à 100 | 0,728 | 1,00 | 0,728 |
| 5 (référence) | 101 à 125 | 0,737 | 1,00 | 0,737 |
| 6 | 126 à 150 | 0,050 | 4,00 | 0,202 |
| 7 | 151 à 175 | 0,050 | 4,00 | 0,198 |
| 8 | 176 à 200 | 0,050 | 4,00 | 0,199 |

Niveau 150 et plus : 0,050 avant, environ 0,20 après. Le plafond x4 ne ramène pas la quantité au niveau de la référence (0,737) : il reste un écart d'environ 0,54 matériau par tirage. Le vrai correctif est le contenu (matériaux de silhouette au-delà du niveau 8), c'est une décision de game design.

Note : la pitié des boss (légendaire) est calibrée dans le même fichier (800 soft / 1000 hard, espérance environ 1 116 kills), mais elle n'est pas branchée dans `LootService.bossDrop`. Elle reste en attente, comme indiqué dans `docs/rapports_agents/W12_T5_loot.md`, point b.

## 5. Résultats des commandes

- `lune run tools/lune/gen_loot_tuning` : fichier régénéré, identique à l'existant.
- `lune run tools/lune/run_tests LootTuning` : 18 passés, 0 échoué.
- `lune run tools/lune/run_tests LootServiceTuning` : 17 passés, 0 échoué.
- `lune run tools/lune/run_tests Loot` : 147 passés, 0 échoué (7 fichiers).
- `stylua --check` sur les fichiers concernés : conforme (aucune sortie).
- `selene` sur les fichiers concernés : 0 erreur, 0 avertissement.
- `luau-lsp analyze` sur `LootTuningGate.lua`, `LootTuningApply.lua`, `LootTuning.lua` : aucune erreur.

## 6. Limites

- Rien n'a été testé en Studio. `LootService` n'est pas chargeable sous Lune : le câblage de `monsterDrop` n'est vérifié que par lecture et par la porte pure testée.
- Les règles de tirage de `monsterDrop` sont recopiées dans `gen_loot_tuning.luau` : à resynchroniser si `LootService` change.
- Le drapeau reste coupé : tant qu'il vaut `false`, la quantité de matériaux des monstres est inchangée dans le jeu.
