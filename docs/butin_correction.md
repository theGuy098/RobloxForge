# Correction du butin (niveaux 150 et plus) : proposition chiffrée

> Statut : **rien n'est appliqué au jeu.** Les données de butin existantes (`Loot`, `LootService`, `EquipmentData`, `MaterialData`, `Bestiary`) ne sont pas modifiées. La correction vit dans `src/shared/data/LootTuning.lua`, qui n'est lu par aucun service tant que l'orchestrateur ne branche pas `LootTuningApply` (lignes décrites dans `docs/rapports_agents/W12_T5_loot.md`).

Suite de l'audit `docs/audit_butin.md`, constats 3 (légendaire) et 4 (monstres de niveau 126 et plus).

## 1. Ce qui est corrigé et ce qui ne peut pas l'être

| Constat de l'audit | Correction proposée | Résultat |
|---|---|---|
| Monstres de niveau 150 et plus : 0,05 matériau par tirage, contre 0,73 au niveau 120 | multiplicateur de quantité par tranche, borné à [1 ; 15] (plafond relevé de 4 à 15, décision de l'utilisateur) | 0,74 à 0,76 par tirage : **environ 100 % de la référence** (critère 1 : au moins 0,70). |
| Légendaire de boss : environ 1 sur 14 000 kills | pitié (`LootPity`) sur les raretés d'équipement des boss | espérance de **1 116 kills**, pire cas **1 425 kills** |

Pourquoi le multiplicateur va si haut : les tranches 6 à 8 n'ont **aucun matériau de silhouette** (la fourchette `tier x 2 - 3` à `tier x 2` vaut 9 à 12 ou plus, et le catalogue s'arrête au niveau 8). Le seul butin restant est l'essence (5 % par tirage, quantité 1). Multiplier une quantité ne fait pas apparaître de matériau absent du catalogue : la correction ne peut qu'amplifier le canal essence. Pour atteindre 0,70 matériau par tirage, il faut donc un multiplicateur d'au moins 14 (0,05 x 14 = 0,70). Le plafond est fixé à **15** : une marge de 1 au-dessus du minimum, et un plafond explicite. Aucune valeur infinie n'est possible.

Ce plafond est une décision de l'utilisateur (« monter les probabilités jusqu'à ce que tu considères que ce soit correct »). Il a un coût : l'essence arrive environ 15 fois plus souvent, ce qui gonfle l'économie des monstres de niveau 150+. Le risque d'inflation est à valider avec `docs/rapports_agents/D5_economie.md` avant activation.

La vraie correction durable reste une décision de game design : étendre le catalogue de matériaux au-delà du niveau 8. Le multiplicateur est un palliatif chiffré, pas un remplacement.

## 2. Multiplicateurs de quantité des monstres

Méthode : `lune run tools/lune/gen_loot_tuning`. Pour chaque tranche (`ceil(niveau / 25)`, bornée à 1..8), 20 000 tirages de monstre normal avec les règles de `LootService.monsterDrop` (matériau 45 %, essence 5 %, quantité 1 à 2). Référence : tranche 5 (niveaux 101 à 125), dernière tranche dont le catalogue couvre la fourchette. Multiplicateur = référence / mesure, arrondi au centième supérieur, borné à [1 ; 15]. Écart de 5 % ou moins : multiplicateur 1 (bruit d'échantillonnage). Une tranche qui dépasse la référence n'est jamais réduite, et les multiplicateurs ne décroissent jamais d'une tranche à la suivante. « Après » est mesuré sur les mêmes tirages (même graine), avec l'arrondi de `LootTuningApply.scaleCount`.

| Tranche | Niveau type | Matériaux par tirage, avant | Multiplicateur | Matériaux par tirage, après |
|---:|---:|---:|---:|---:|
| 1 | 25 | 0,721 | 1,00 | 0,721 |
| 2 | 50 | 0,725 | 1,00 | 0,725 |
| 3 | 75 | 0,721 | 1,00 | 0,721 |
| 4 | 100 | 0,728 | 1,00 | 0,728 |
| 5 (référence) | 125 | 0,737 | 1,00 | 0,737 |
| 6 | 150 | 0,050 | 14,63 | 0,756 |
| 7 | 175 | 0,050 | 14,88 | 0,743 |
| 8 | 200 | 0,050 | 14,88 | 0,746 |

Lecture : le seuil d'anomalie de l'audit (`LootAudit.MIN_MONSTER_UNITS` = 0,10) est franchi, donc l'anomalie « quasi aucun matériau » disparaît. Les tranches 6 à 8 atteignent la référence (0,74 à 0,76 contre 0,737), au lieu de 0,20 avec le plafond x4.

Les multiplicateurs des tranches 6 à 8 sont arrondis par `ceilHundredth` et rendus non décroissants (une tranche n'est jamais réduite par rapport à la précédente) : la mesure brute fluctue d'une tranche à l'autre (contenu identique, graines différentes), ce qui donnait 14,88 puis 14,84 avant cette règle.

## 3. Pitié du légendaire des boss

Configuration proposée (`LootTuning.pity`) :

| Rareté | soft | hard | Origine |
|---|---:|---:|---|
| rare | 6 | 20 | `LootPity.DEFAULT_CONFIG`, inchangé |
| épique | 25 | 60 | `LootPity.DEFAULT_CONFIG`, inchangé |
| légendaire | 800 | 1 000 | proposé ici |

Les compteurs de `LootPity` comptent les **objets d'équipement** tirés, pas les kills. Un boss donne en moyenne 0,702 objet par kill (0,45 + 0,18 + 0,072), ce qui convertit les objets en kills (espérance de Wald).

| Mesure | Sans pitié (actuel) | Avec pitié (soft 800, hard 1 000) |
|---|---:|---:|
| Part du légendaire dans les objets d'équipement | 0,0100 % | inchangée hors garantie |
| Espérance de kills pour un légendaire | environ 14 245 | **1 116** (≈ 784 objets ; écart type de la moyenne ±4 kills) |
| Pire cas (garantie) | aucun | **1 425 kills** (1 000 objets) |
| Cible de l'objectif | 1 500 kills | respectée en moyenne et au pire cas |

Le « ≤ 1/1 500 » de la consigne a été lu comme **espérance de kills ≤ 1 500** (une probabilité de 1/1 500 par kill rendrait le légendaire encore plus rare, ce qui va contre l'objectif). Le choix 800/1 000 se situe près de l'option « 1 / 1 000 kills » de l'audit.

Lecture importante : la moyenne est dominée par le taux de base (1 pour 10 000 objets) tronqué par la garantie. Le seuil `soft` a donc peu d'effet sur la moyenne ; c'est `hard` qui fixe le plafond. Un `soft` plus bas (par exemple 400) donnerait une moyenne d'environ 600 kills, ce qui est plus généreux que l'option retenue.

Estimation par Monte Carlo sur le vrai `LootPity` (5 000 cycles, graine fixe) : la valeur est reproductible, mais elle n'est pas une formule exacte.

## 4. Chiffres de référence (fichier généré)

`src/shared/data/LootTuning.lua`, bloc `calibration` : `referenceTier = 5`, `bossItemsPerKill = 0.702`, `legendaryKillTarget = 1500`, `expectedLegendaryKills = 1116`, `worstLegendaryKills = 1425`. Les tests (`tests/LootTuning.spec.lua`) vérifient les bornes, la cible et la cohérence avec `LootPity`.

## 5. Fichiers

- `src/shared/data/LootTuning.lua` : données générées (multiplicateurs, pitié, calibration).
- `src/shared/logic/LootTuningApply.lua` : logique pure (tranche, multiplicateur, quantité arrondie, configuration de pitié copiée et validée).
- `tools/lune/gen_loot_tuning.luau` : générateur (lecture seule sur les données de butin, n'écrit que `LootTuning.lua`).
- `tests/LootTuningApply.spec.lua` (18 tests), `tests/LootTuning.spec.lua` (19 tests, dont avant/après via `LootAudit` et le critère 0,70 sur les tranches 150+), `tests/LootServiceTuning.spec.lua` (17 tests).

Régénérer : `lune run tools/lune/gen_loot_tuning` puis `stylua src/shared/data/LootTuning.lua` (le générateur n'appelle pas stylua).

## 6. Limites

- Aucune donnée de butin existante n'est corrigée ; rien n'est branché.
- Le plafond x15 multiplie l'essence des niveaux 150+ : risque d'inflation de l'économie (à croiser avec D5_economie). Les tranches 1 à 5 restent à 1,00.
- Les règles de monstre et de boss sont recopiées de `LootService` (service Roblox) : à resynchroniser si ce service change.
- La pitié demande une persistance par joueur et par boss (`DataService` / `DataSchema`), hors de ce périmètre.
- La pitié suppose le niveau de forge 0 : les bonus de forge et de classe de `ForgeService.rollRarity` ne sont pas inclus dans les poids ajustés.
- Rien n'a été testé en Studio : tout est vérifié avec Lune, luau-lsp, stylua et selene.

## 7. Activation

- Drapeau : `ServerConfig.features.lootTuning`, **à `false`**. Drapeau coupé = les tirages de monstres sont exactement ceux d'avant (test `tests/LootServiceTuning.spec.lua`).
- Branchement : `LootService.monsterDrop` applique `LootTuningGate.monsterCount` aux deux quantités (matériau de silhouette, essence). Le drapeau est lu à chaque tirage, protégé par `pcall`.
- Porte pure : `src/shared/logic/LootTuningGate.lua` (`isEnabled`, `monsterCount`). Seul le drapeau égal à `true` active la correction ; toute autre valeur la laisse coupée.
- **La pitié des boss n'est pas branchée** (`LootService.bossDrop` inchangé) : elle change les taux de tout le jeu et demande une persistance par joueur (section 3 et `docs/rapports_agents/W12_T5_loot.md`, point b).
- Avant d'activer : valider en Studio la quantité des monstres de niveau 150 et plus, puis passer `lootTuning` à `true` dans `ServerConfig`. `FeatureFlags.spec.lua` range le drapeau parmi les risqués : il faut modifier ce test volontairement pour l'activer.
- Désactiver : remettre `false`. Aucune donnée joueur n'est écrite par la correction des quantités, donc aucune migration n'est nécessaire.
