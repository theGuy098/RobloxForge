# Audit du butin

> Généré par `lune run tools/lune/audit_butin` (depuis la racine du dépôt). La section « ## Analyse » en fin de fichier est écrite à la main et conservée à chaque régénération.

## 1. Méthode

- Coffres : Loot.chest (code réel) au niveau de joueur de référence 50, 4000 tirages par rareté.
- Boss : règles de LootService.bossDrop (recopiées), au niveau du boss = niveau max de sa zone + 20, 4000 tirages par boss.
- Monstres normaux : règles de LootService.monsterDrop (recopiées), espèces tirées au hasard, 20000 tirages par niveau.
- Raretés d'équipement : parts de `EquipmentData.baseWeights` (niveau de forge 0, sans bonus de classe). Raretés de matériaux : `ItemStats.materialRarityWeights`. Parts exactes (analytiques), car les raretés rares ne se mesurent pas à l'échantillon.
- Valeur en écus : équipement = `Smithing.priceFor` x `EquipmentData.priceMultiplier` (prix de boutique) ; matériau = formule de `Crafting.materialValue` moyennée sur les raretés ; écus donnés tels quels.
- Graine fixe par source : le script est déterministe.

## 2. Taux de drop par source

| Source | Niveau | Tirages | Au moins un objet | Équipement | Objets équip. / tirage | Unités matériau / tirage | Écus moyens | Valeur moyenne (écus) |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| Monstre normal, niveau 5 | 5 | 20000 | 47,3 % | 0,00 % | 0,000 | 0,721 | 0,0 | 4,4 |
| Monstre normal, niveau 20 | 20 | 20000 | 47,2 % | 0,00 % | 0,000 | 0,719 | 0,0 | 4,4 |
| Monstre normal, niveau 40 | 40 | 20000 | 47,6 % | 0,00 % | 0,000 | 0,726 | 0,0 | 8,6 |
| Monstre normal, niveau 60 | 60 | 20000 | 48,3 % | 0,00 % | 0,000 | 0,733 | 0,0 | 17,4 |
| Monstre normal, niveau 80 | 80 | 20000 | 47,5 % | 0,00 % | 0,000 | 0,721 | 0,0 | 25,4 |
| Monstre normal, niveau 120 | 120 | 20000 | 47,7 % | 0,00 % | 0,000 | 0,725 | 0,0 | 30,1 |
| Monstre normal, niveau 150 | 150 | 20000 | 5,0 % | 0,00 % | 0,000 | 0,050 | 0,0 | 0,9 |
| Monstre normal, niveau 200 | 200 | 20000 | 5,1 % | 0,00 % | 0,000 | 0,051 | 0,0 | 1,3 |
| Coffre commun | 50 | 4000 | 100,0 % | 5,95 % | 0,059 | 2,247 | 65,6 | 114,1 |
| Coffre rare | 50 | 4000 | 100,0 % | 38,25 % | 0,424 | 4,991 | 243,6 | 401,1 |
| Coffre epique | 50 | 4000 | 100,0 % | 44,98 % | 0,504 | 7,407 | 852,1 | 1102,4 |
| Coffre legendaire | 50 | 4000 | 100,0 % | 90,25 % | 1,408 | 11,891 | 3107,1 | 3723,3 |
| Vieux Crabe-Roi | 50 | 4000 | 100,0 % | 58,85 % | 0,718 | 4,996 | 0,0 | 186,8 |
| Meunier Fendu | 70 | 4000 | 100,0 % | 57,35 % | 0,690 | 5,053 | 0,0 | 231,0 |
| Cerf Blanc des Brumes | 89 | 4000 | 100,0 % | 57,63 % | 0,696 | 4,939 | 0,0 | 283,1 |
| Mère des Noyés | 109 | 4000 | 100,0 % | 58,30 % | 0,700 | 5,025 | 0,0 | 342,9 |
| Contremaître de Fer | 129 | 4000 | 100,0 % | 58,65 % | 0,709 | 4,984 | 0,0 | 403,5 |
| Matriarche des galeries | 129 | 4000 | 100,0 % | 57,05 % | 0,682 | 4,991 | 0,0 | 385,3 |
| Archiviste Desséché | 154 | 4000 | 100,0 % | 58,88 % | 0,708 | 4,966 | 0,0 | 473,4 |
| Gardien du Col Glacé | 179 | 4000 | 100,0 % | 58,65 % | 0,707 | 5,011 | 0,0 | 536,3 |
| Cendrier Premier | 199 | 4000 | 100,0 % | 57,38 % | 0,700 | 5,005 | 0,0 | 578,4 |
| Wyrm de la Faille | 199 | 4000 | 100,0 % | 58,05 % | 0,694 | 5,005 | 0,0 | 598,7 |
| Statue Veilleuse | 219 | 4000 | 100,0 % | 59,03 % | 0,713 | 5,010 | 0,0 | 668,4 |
| Souvenir du Premier Forgeron | 219 | 4000 | 100,0 % | 58,73 % | 0,711 | 6,574 | 0,0 | 677,5 |

## 3. Raretés d'équipement : taux par tirage et essais attendus

| Source | Commun | Rare | Épique | Légendaire | Essais pour un rare | Essais pour un épique | Essais pour un légendaire |
|---|---:|---:|---:|---:|---:|---:|---:|
| Coffre commun | 5,89e-02 | 4,76e-04 | 1,13e-04 | 5,95e-06 | 2101 | 8846 | 168067 |
| Coffre rare | 4,20e-01 | 3,39e-03 | 8,05e-04 | 4,24e-05 | 295 | 1242 | 23599 |
| Coffre epique | 4,99e-01 | 4,03e-03 | 9,57e-04 | 5,04e-05 | 248 | 1045 | 19851 |
| Coffre legendaire | 1,39e+00 | 1,13e-02 | 2,68e-03 | 1,41e-04 | 89 | 374 | 7102 |
| Vieux Crabe-Roi | 7,11e-01 | 5,75e-03 | 1,36e-03 | 7,18e-05 | 174 | 733 | 13923 |
| Meunier Fendu | 6,83e-01 | 5,52e-03 | 1,31e-03 | 6,90e-05 | 181 | 763 | 14498 |
| Cerf Blanc des Brumes | 6,89e-01 | 5,57e-03 | 1,32e-03 | 6,96e-05 | 180 | 756 | 14373 |
| Mère des Noyés | 6,93e-01 | 5,60e-03 | 1,33e-03 | 7,00e-05 | 179 | 752 | 14281 |
| Contremaître de Fer | 7,02e-01 | 5,67e-03 | 1,35e-03 | 7,09e-05 | 176 | 743 | 14109 |
| Matriarche des galeries | 6,75e-01 | 5,45e-03 | 1,30e-03 | 6,82e-05 | 183 | 772 | 14668 |
| Archiviste Desséché | 7,01e-01 | 5,66e-03 | 1,35e-03 | 7,08e-05 | 177 | 743 | 14124 |
| Gardien du Col Glacé | 7,00e-01 | 5,65e-03 | 1,34e-03 | 7,07e-05 | 177 | 745 | 14149 |
| Cendrier Premier | 6,93e-01 | 5,60e-03 | 1,33e-03 | 7,00e-05 | 179 | 752 | 14291 |
| Wyrm de la Faille | 6,87e-01 | 5,55e-03 | 1,32e-03 | 6,94e-05 | 180 | 759 | 14420 |
| Statue Veilleuse | 7,06e-01 | 5,71e-03 | 1,36e-03 | 7,13e-05 | 175 | 738 | 14020 |
| Souvenir du Premier Forgeron | 7,04e-01 | 5,69e-03 | 1,35e-03 | 7,11e-05 | 176 | 740 | 14065 |

## 4. Matériaux : taux par tirage et par rareté (unités)

| Source | Commun | Rare | Épique | Légendaire | Essais pour un légendaire |
|---|---:|---:|---:|---:|---:|
| Monstre normal, niveau 5 | 7,13e-01 | 4,32e-03 | 2,16e-03 | 7,21e-04 | 1388 |
| Monstre normal, niveau 20 | 7,12e-01 | 4,31e-03 | 2,16e-03 | 7,19e-04 | 1391 |
| Monstre normal, niveau 40 | 7,19e-01 | 4,36e-03 | 2,18e-03 | 7,26e-04 | 1377 |
| Monstre normal, niveau 60 | 7,25e-01 | 4,40e-03 | 2,20e-03 | 7,33e-04 | 1365 |
| Monstre normal, niveau 80 | 7,14e-01 | 4,33e-03 | 2,16e-03 | 7,21e-04 | 1387 |
| Monstre normal, niveau 120 | 7,17e-01 | 4,35e-03 | 2,17e-03 | 7,25e-04 | 1380 |
| Monstre normal, niveau 150 | 4,91e-02 | 2,97e-04 | 1,49e-04 | 4,95e-05 | 20182 |
| Monstre normal, niveau 200 | 5,09e-02 | 3,08e-04 | 1,54e-04 | 5,14e-05 | 19455 |
| Coffre commun | 2,22e+00 | 1,35e-02 | 6,74e-03 | 2,25e-03 | 445 |
| Coffre rare | 4,94e+00 | 2,99e-02 | 1,50e-02 | 4,99e-03 | 200 |
| Coffre epique | 7,33e+00 | 4,44e-02 | 2,22e-02 | 7,41e-03 | 135 |
| Coffre legendaire | 1,18e+01 | 7,13e-02 | 3,57e-02 | 1,19e-02 | 84 |
| Vieux Crabe-Roi | 4,95e+00 | 3,00e-02 | 1,50e-02 | 5,00e-03 | 200 |
| Meunier Fendu | 5,00e+00 | 3,03e-02 | 1,52e-02 | 5,05e-03 | 198 |
| Cerf Blanc des Brumes | 4,89e+00 | 2,96e-02 | 1,48e-02 | 4,94e-03 | 202 |
| Mère des Noyés | 4,97e+00 | 3,01e-02 | 1,51e-02 | 5,02e-03 | 199 |
| Contremaître de Fer | 4,93e+00 | 2,99e-02 | 1,50e-02 | 4,98e-03 | 201 |
| Matriarche des galeries | 4,94e+00 | 2,99e-02 | 1,50e-02 | 4,99e-03 | 200 |
| Archiviste Desséché | 4,92e+00 | 2,98e-02 | 1,49e-02 | 4,97e-03 | 201 |
| Gardien du Col Glacé | 4,96e+00 | 3,01e-02 | 1,50e-02 | 5,01e-03 | 200 |
| Cendrier Premier | 4,95e+00 | 3,00e-02 | 1,50e-02 | 5,00e-03 | 200 |
| Wyrm de la Faille | 4,96e+00 | 3,00e-02 | 1,50e-02 | 5,01e-03 | 200 |
| Statue Veilleuse | 4,96e+00 | 3,01e-02 | 1,50e-02 | 5,01e-03 | 200 |
| Souvenir du Premier Forgeron | 6,51e+00 | 3,94e-02 | 1,97e-02 | 6,57e-03 | 152 |

## 5. Coffres : des raretés aux valeurs

| Rareté | Écus moyens | Valeur moyenne (écus) | Chance d'équipement | Parts de placement (ville / route / sauvage / cache) |
|---|---:|---:|---:|---:|
| commun | 65,6 | 114,1 | 5,9 % | 60,0 % / 70,0 % / 46,0 % / 4,0 % |
| rare | 243,6 | 401,1 | 38,2 % | 30,0 % / 24,0 % / 37,0 % / 22,0 % |
| epique | 852,1 | 1102,4 | 45,0 % | 9,0 % / 5,0 % / 15,0 % / 50,0 % |
| legendaire | 3107,1 | 3723,3 | 90,2 % | 1,0 % / 1,0 % / 2,0 % / 24,0 % |

## 5 bis. Boss face au monstre normal de même niveau

| Boss | Niveau | Valeur boss (écus) | Monstre normal, même niveau (écus) | Rapport |
|---|---:|---:|---:|---:|
| Vieux Crabe-Roi | 50 | 186,8 | 8,7 | x21,5 |
| Meunier Fendu | 70 | 231,0 | 17,2 | x13,4 |
| Cerf Blanc des Brumes | 89 | 283,1 | 25,5 | x11,1 |
| Mère des Noyés | 109 | 342,9 | 29,5 | x11,6 |
| Contremaître de Fer | 129 | 403,5 | 0,9 | x430,6 |
| Matriarche des galeries | 129 | 385,3 | 0,9 | x429,9 |
| Archiviste Desséché | 154 | 473,4 | 1,2 | x396,2 |
| Gardien du Col Glacé | 179 | 536,3 | 1,2 | x450,6 |
| Cendrier Premier | 199 | 578,4 | 1,3 | x453,2 |
| Wyrm de la Faille | 199 | 598,7 | 1,3 | x470,3 |
| Statue Veilleuse | 219 | 668,4 | 1,3 | x516,9 |
| Souvenir du Premier Forgeron | 219 | 677,5 | 1,2 | x570,3 |

## 6. Anomalies

| Gravité | Source | Constat |
|---|---|---|
| moyenne | Monstre normal, niveau 150 | quasi aucun matériau par tirage (0,05) : aucun matériau du catalogue ne couvre ce niveau |
| moyenne | Monstre normal, niveau 200 | quasi aucun matériau par tirage (0,05) : aucun matériau du catalogue ne couvre ce niveau |
| moyenne | Tout le jeu | « legendaire » inatteignable : la meilleure source (Coffre legendaire) tombe en 7102 essais en moyenne |

## 7. Recommandations chiffrées

Part que doit avoir le légendaire dans les objets d'équipement d'un boss pour qu'il tombe en N kills de ce boss en moyenne. Part actuelle : `EquipmentData.baseWeights.legendaire`. Les valeurs sont des options à arbitrer, pas des réglages appliqués.

| Boss | Objets équip. / kill | Légendaire actuel | Part pour 1 / 100 kills | 1 / 300 kills | 1 / 1000 kills |
|---|---:|---:|---:|---:|---:|
| Vieux Crabe-Roi | 0,718 | 1,00e-04 | 1,39e-02 | 4,64e-03 | 1,39e-03 |
| Meunier Fendu | 0,690 | 1,00e-04 | 1,45e-02 | 4,83e-03 | 1,45e-03 |
| Cerf Blanc des Brumes | 0,696 | 1,00e-04 | 1,44e-02 | 4,79e-03 | 1,44e-03 |
| Mère des Noyés | 0,700 | 1,00e-04 | 1,43e-02 | 4,76e-03 | 1,43e-03 |
| Contremaître de Fer | 0,709 | 1,00e-04 | 1,41e-02 | 4,70e-03 | 1,41e-03 |
| Matriarche des galeries | 0,682 | 1,00e-04 | 1,47e-02 | 4,89e-03 | 1,47e-03 |
| Archiviste Desséché | 0,708 | 1,00e-04 | 1,41e-02 | 4,71e-03 | 1,41e-03 |
| Gardien du Col Glacé | 0,707 | 1,00e-04 | 1,41e-02 | 4,72e-03 | 1,41e-03 |
| Cendrier Premier | 0,700 | 1,00e-04 | 1,43e-02 | 4,76e-03 | 1,43e-03 |
| Wyrm de la Faille | 0,694 | 1,00e-04 | 1,44e-02 | 4,81e-03 | 1,44e-03 |
| Statue Veilleuse | 0,713 | 1,00e-04 | 1,40e-02 | 4,67e-03 | 1,40e-03 |
| Souvenir du Premier Forgeron | 0,711 | 1,00e-04 | 1,41e-02 | 4,69e-03 | 1,41e-03 |

Une part plus haute se règle par `EquipmentData.baseWeights` (monde entier) ou, plus ciblé, par `LootPity` : une garantie après N kills sans légendaire, par table de butin et par joueur.

## 8. Limites

- Élite : le jeu ne définit aucune catégorie « élite » (aucun champ dans `Bestiary`) : cette catégorie n'est pas mesurée.
- Les règles de boss et de monstre sont recopiées de `LootService` (service Roblox, non chargeable hors Studio) : à synchroniser si ce service change.
- Niveau de forge 0 : les joueurs qui forgent ou ont une classe de forge tirent plus de raretés hautes (`Forge.rollRarity`) ; l'audit sous-estime donc les raretés pour eux.
- Valeurs en écus : prix de boutique pour l'équipement, formule de craft pour les matériaux, donc indicatives ; le marché (médiane des ventes) peut différer.
- Les valeurs moyennes des boss sont dominées par les rares équipements : un écart de quelques pour cent est de l'ordre de l'erreur d'échantillonnage.

## Analyse

### Constats

1. **Coffres : aucune incohérence de progression.** La valeur moyenne croît de commun à légendaire (114, 401, 1 102, 3 723 écus), la chance d'équipement aussi (6 %, 38 %, 45 %, 90 %). Un coffre commun ne donne ni rare ni légendaire « par conception » : il ne tombe jamais dans l'anomalie source par source.
2. **Boss : valeur toujours supérieure au monstre normal du même niveau.** Le rapport va de x11 à x21 pour les boss de niveau 50 à 109. Au-delà (niveau 129 et plus), le rapport n'a plus de sens : le monstre normal de référence ne lâche presque rien (voir constat 4), donc le rapport explose sans signaler une incohérence des boss.
3. **Légendaire d'équipement : le seul vrai problème de rareté.** Un boss donne en moyenne 0,7 équipement par kill, dont un légendaire sur 10 000 : il faut environ **14 000 kills** de boss pour un légendaire. La meilleure source du jeu est le coffre légendaire, à environ **7 100 ouvertures**. L'épique reste accessible (environ 374 essais via un coffre légendaire, environ 750 via un boss).
4. **Monstres normaux de niveau 126 et plus : quasi aucun butin.** La fourchette de matériaux de `LootService.monsterDrop` (niveaux `tier x 2 - 3` à `tier x 2`, tier = niveau / 25 arrondi au supérieur) ne contient plus aucun matériau à partir de 126, car le catalogue monte à 8 seulement. Résultat mesuré : 0,05 matériau par tirage au niveau 150 et 200, contre 0,73 au niveau 120. Cette lacune contredit en pratique le principe « le loot vient des boss, coffres et marchés » (economie.md §1.4) de façon silencieuse : à arbitrer.
5. **Les boss ne donnent aucun écu direct** (`ecus = 0` dans `bossDrop`) : toute leur valeur vient de leurs objets et matériaux. Un boss dépend donc des équipements tirés, donc de la rareté du légendaire (constat 3).

### Recommandations (options à arbitrer, rien n'est appliqué)

- **Légendaire de boss (priorité haute).** Part requise dans les objets d'équipement pour un légendaire tous les N kills de boss, contre une part actuelle de 0,0001 :
  - N = 1 000 : 0,0014 (x14) ;
  - N = 300 : 0,0048 (x48) ;
  - N = 100 : 0,0139 (x139).
  Le levier global `EquipmentData.baseWeights` touche aussi la forge et les coffres ; un levier ciblé est préférable.
- **Garantie ciblée par `LootPity`.** Appliquée à la table de butin des boss, la pitié rend le légendaire garanti après `hard` kills sans légendaire. La config d'exemple (`legendaire` : soft 60, hard 150) est nettement plus généreuse que les 14 000 kills actuels : il faudrait la régler plutôt vers hard 300 à 1 000 pour garder la rareté.
- **Monstres de niveau 126 et plus.** Deux options : étendre le catalogue de matériaux à partir du niveau 9 (ou plafonner `tier` à 5 dans `monsterDrop`), ou accepter le butin nul et le documenter dans economie.md. Ce choix relève du game design.
- **Coffres.** Aucun changement nécessaire sur la progression. Le coffre légendaire (environ 7 100 ouvertures) reste deux fois plus généreux que le boss (environ 14 000 kills) : à garder en tête si l'on relève les boss.

### Ce que l'audit ne couvre pas

- Élite : aucune catégorie n'existe dans les données, donc rien n'est mesuré.
- Niveau de forge et bonus de classe : tout est calculé au niveau de forge 0. Un joueur forgeron a des raretés hautes plus fréquentes.
- Les règles de `LootService` sont recopiées dans le script : si ce service change, relancer après l'avoir synchronisé.
