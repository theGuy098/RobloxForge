# Rapport D6_butin_releve : relèvement du multiplicateur de butin 150+

Décision de l'utilisateur : le plafond x4 est insuffisant ; il autorise à monter les probabilités et quantités jusqu'à ce que le résultat soit correct. Le plafond passe de x4 à x15.

## 1. Fichiers

Modifiés :
- `tools/lune/gen_loot_tuning.luau` : `MAX_MULTIPLIER` 4 -> 15 ; multiplicateurs rendus non décroissants d'une tranche à l'autre (deux boucles au lieu d'une) ; commentaires mis à jour.
- `src/shared/data/LootTuning.lua` : régénéré par `lune run tools/lune/gen_loot_tuning`, puis formaté par stylua.
- `src/shared/logic/LootTuningApply.lua` : `MAX_MULTIPLIER` 4 -> 15 ; commentaire de bornes.
- `tests/LootTuning.spec.lua` : bornes [1 ; 15] ; test « plafond de 4 » remplacé par « tranches 6 à 8 à environ 15 » ; nouveau test du critère 1 (au moins 0,70 par tirage sur les tranches 150+).
- `tests/LootTuningApply.spec.lua` : plafond 15 (borne d'une valeur trop forte, 1 unité -> 15, 2 unités -> 29).
- `docs/butin_correction.md` : chiffres après relèvement, justification du plafond, risque d'inflation.

Non modifiés (volontairement) : `src/shared/data/ServerConfig.lua`, `tests/FeatureFlags.spec.lua`, `tests/LootServiceTuning.spec.lua` (ses tests utilisent une table de test indépendante, ils restent valides sans changement).

Créé : ce rapport.

## 2. Plafond retenu et justification

- Constat : les tranches 6 à 8 (niveaux 126+) n'ont aucun matériau de silhouette (le catalogue s'arrête au niveau 8). Seul le canal essence subsiste : 5 % par tirage, quantité 1, soit 0,05 matériau par tirage.
- Pour atteindre 0,70 par tirage (critère 1), il faut un multiplicateur d'au moins 14 (0,05 x 14 = 0,70).
- Plafond retenu : **15**. Marge de 1 au-dessus du minimum, plafond explicite, aucune valeur infinie.
- Les multiplicateurs de la table générée sont 14,63 / 14,88 / 14,88 (tranches 6 / 7 / 8), soit 15 unités arrondies pour une essence de base.

## 3. Avant / après par tranche (matériaux moyens par tirage de monstre)

| Tranche | Niveaux | Avant | Multiplicateur avant | Multiplicateur après | Après |
|---|---|---|---|---|---|
| 1 | 1 à 25 | 0,721 | 1,00 | 1,00 | 0,721 |
| 2 | 26 à 50 | 0,725 | 1,00 | 1,00 | 0,725 |
| 3 | 51 à 75 | 0,721 | 1,00 | 1,00 | 0,721 |
| 4 | 76 à 100 | 0,728 | 1,00 | 1,00 | 0,728 |
| 5 (référence) | 101 à 125 | 0,737 | 1,00 | 1,00 | 0,737 |
| 6 | 126 à 150 | 0,050 | 4,00 (ancien x4) | 14,63 | 0,756 |
| 7 | 151 à 175 | 0,050 | 4,00 (ancien x4) | 14,88 | 0,743 |
| 8 | 176 à 200 | 0,050 | 4,00 (ancien x4) | 14,88 | 0,746 |

Les colonnes « Avant » et les tranches 1 à 5 sont les mesures de `gen_loot_tuning` (20 000 tirages, graine fixe). Pour l'ancien x4, le « après » mesuré était 0,198 à 0,202.

## 4. Critères de succès

1. Moyenne 150+ >= 0,70 : **atteint** (0,743 à 0,756 ; test `LootTuning.spec` « atteint au moins 0,70 »).
2. Tranches 1 à 5 à 1,00 : **atteint** (test « laisse les tranches de référence (1 à 5) sans correction »).
3. Multiplicateur borné et documenté : **atteint** (plafond 15 explicite dans le générateur et `LootTuningApply.MAX_MULTIPLIER` ; justification dans `docs/butin_correction.md`, section 1 et 2).
4. Drapeau inchangé : **atteint**. `ServerConfig.lua` ligne 73 : `lootTuning = false`.

## 5. Lignes de branchement pour l'orchestrateur

Aucune nouvelle ligne de branchement. Le câblage `LootService.monsterDrop` -> `LootTuningGate.monsterCount` est déjà en place (voir `docs/rapports_agents/D1_butin.md`, section 2). Pour activer après validation Studio : `ServerConfig.features.lootTuning = true` et modifier volontairement `tests/FeatureFlags.spec.lua` (le drapeau figure dans `RISKY_FLAGS` et `EXPECTED_FLAGS`).

## 6. Résultats des commandes

- `lune run tools/lune/gen_loot_tuning` : fichier régénéré, tranches 1 à 5 inchangées.
- `lune run tools/lune/run_tests LootTuning` : 37 passés, 0 échoué (LootTuning 19 + LootTuningApply 18).
- `lune run tools/lune/run_tests LootServiceTuning` : 17 passés, 0 échoué.
- `lune run tools/lune/run_tests Loot` : 148 passés, 0 échoué (7 fichiers).
- `lune run tools/lune/run_tests FeatureFlags` : 12 passés, 0 échoué.
- `stylua --check` sur les fichiers concernés : conforme.
- `selene` sur les fichiers concernés : 0 erreur, 0 avertissement.
- `luau-lsp analyze` sur `LootTuning.lua`, `LootTuningApply.lua`, `LootTuningGate.lua` : aucune erreur.

Note : la première version du générateur (sans règle de non-décroissance) donnait 14,88 puis 14,84 en tranche 8, ce qui faisait échouer le test de monotonie. La règle « une tranche plus haute n'est jamais plus basse » est désormais dans le générateur.

## 7. Risques et limites

- **Inflation d'économie** : l'essence des niveaux 150+ arrive environ 15 fois plus souvent (quantité moyenne 0,74 contre 0,05). Ce canal alimente des matériaux qui peuvent être vendus ou utilisés pour la forge. Ce risque doit être croisé avec `docs/rapports_agents/D5_economie.md` avant activation (non relu dans cette tâche, hors périmètre de mes fichiers).
- **Contenu** : le relèvement est un palliatif chiffré. La correction durable est d'étendre le catalogue de matériaux au-delà du niveau 8 (décision de game design).
- **Pitié du légendaire** : toujours non branchée (`LootService.bossDrop` inchangé), inchangée par cette tâche.
- **Rien n'a été testé en Studio** : `LootService` n'est pas chargeable sous Lune. La validation en Studio reste requise avant `lootTuning = true`.
- La formule de quantité arrondie est recopiée dans le générateur (`LootTuningApply.scaleCount`) : à resynchroniser si l'une change.
