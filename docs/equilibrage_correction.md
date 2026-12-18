# Correction d'équilibrage : espèces trop faibles et boss

Ce document décrit la table de correction `src/shared/data/BalanceTuning.lua`, générée par
`lune run tools/lune/gen_balance_tuning` (depuis la racine du dépôt). Aucune donnée de monstre
n'est modifiée : la correction est une couche séparée, à brancher par l'orchestrateur.

## Méthode

- **Espèces** (`speciesMultipliers`) : pour chaque espèce listée par `BalanceSim.speciesAnomalies`,
  multiplicateur de PV = `1 / ratio`, arrondi au centième supérieur, plafonné à **1,25**.
  Le ratio est celui du pire niveau de la zone face à la référence normale 10 niveaux plus bas.
  Les dégâts restent à 1 : la métrique d'anomalie ne porte que sur les PV.
- **Boss** (`bossMultipliers`) : multiplicateur de **dégâts** (pas de vie : allonger le combat
  ferait sortir le TTK des bornes de 60 s). Le plus petit multiplicateur au centième qui ramène
  toutes les classes sous la cible `3 × 0,9 = 2,7`, sinon le plafond 1,25. Le temps avant mort est
  recalculé exactement avec `BalanceSim.timeToDie`, car il est discret (nombre entier de coups).
- Les multiplicateurs restent dans **[1 ; 1,25]**. Le plafond est appliqué une seconde fois par
  `BalanceTuningApply` pour qu'une table mal générée ne puisse pas dépasser la borne.

Point d'interprétation : la consigne « corriger à moitié » a été lue comme « plafonner à 1,25 ».
Une correction à moitié de l'écart (`1 + (1/r - 1) / 2`) ramène toujours le ratio à `(r + 1) / 2 < 1`
et ne ferait donc diminuer le nombre d'anomalies pour aucune espèce : elle est incompatible avec le
critère de la spec `BalanceTuning`.

## Avant / après

| Indicateur | Avant | Après correction |
|---|---|---|
| Espèces sous la référence de 10 niveaux plus bas (`speciesAnomalies`) | 91 | **15** |
| Espèces corrigées (entrées dans `speciesMultipliers`) | 0 | 91 |
| Multiplicateurs au plafond 1,25 | - | 20 |
| Boss réels du bestiaire signalés « non dangereux » | 0 | 0 |

Répartition des multiplicateurs de vie : de 1,01 à 1,25, dont 20 au plafond. Les 15 espèces qui
restent sous la référence sont toutes au plafond : leur ratio initial était inférieur à 0,8.
Ratios après correction : feu_follet 0,84 ; tamanoir_des_tombes, paon_des_aurores, esprit_givre,
phalene_de_cendre, sorciere_de_la_couronne, gobelin_des_arenes 0,94 à 0,96 ; les autres de 0,97 à 0,99.

## Bug 1 restant : 15 espèces sous la référence

Le plafond de 1,25 ne suffit pas pour ces 15 espèces. Pour les corriger complètement, il faut une
décision de données (augmenter les PV de base dans `Bestiary`, ou revoir le niveau de la zone) ou une
décision de conception sur le plafond. Cette correction ne doit pas être appliquée sans arbitrage.

## Bug 2 restant : « boss non dangereux »

- Les **boss réels** du bestiaire ne sont plus signalés : aucun ne dépasse le ratio 3 pour une classe.
  Aucune correction de boss n'a donc été nécessaire, et `bossMultipliers` est vide.
- Le signalement vient du **boss de référence** (`BalanceSim.referenceMonster`, sans identifiant), que
  `BalanceSim.evaluate` utilise quand aucun `bossId` n'est fourni. Ce boss n'a pas de clé dans la table
  de correction. Chiffres mesurés (ratio = temps avant mort / TTK réaliste, seuil 3) :

| Niveau | Classes signalées | Pire classe (ratio) |
|---|---|---|
| 10 | 28 / 63 | forgeur_des_sceaux (3,60) |
| 30 | 28 / 63 | forgeur_des_sceaux (3,61) |
| 60 | 28 / 63 | forgeur_des_sceaux (3,60) |
| 100 | 63 / 63 | forgeur_des_sceaux (4,15) |
| 199 | 63 / 63 | forgeur_des_sceaux (4,14) |

Cette anomalie ne peut pas être corrigée par la table : elle relève de `BalanceSim` (choix de la
référence de boss par niveau de zone, ou seuil à revoir pour les classes à très fort DPS), comme le
propose `docs/tests_integration.md`.

## Où brancher la correction (pour l'orchestrateur)

La vie d'une espèce est calculée dans `src/server/services/WorldService.lua`, et non dans
`MonsterService` : le calcul `maxHealth` (l. 351-357) utilise `species.healthFactor`, et les dégâts sont
passés à `MonsterService.newBody` à la l. 365 (`species.damageFactor`). Les lignes exactes sont dans
`docs/rapports_agents/W10_T6_equilibrage.md`.

## Régénération

```
export PATH=$PATH:~/bin
cd /home/user/RobloxForge
lune run tools/lune/gen_balance_tuning
stylua src/shared/data/BalanceTuning.lua
lune run tools/lune/run_tests BalanceTuning
```

Le générateur lit `BalanceSim` et `Bestiary` sans les modifier et n'écrit que la table de correction.
Ne pas éditer `BalanceTuning.lua` à la main.

## Limites

- Simulation sans Studio : la correction n'est pas validée en combat réel.
- Les multiplicateurs supposent que la vie et les dégâts sont appliqués tels quels par le serveur ;
  à valider en Studio après branchement.
- Le ratio de référence reste celui de `BalanceSim` ; une correction de la référence changerait les
  résultats sans changer la table.
