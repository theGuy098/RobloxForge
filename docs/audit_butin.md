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
| Monstre normal, niveau 5 | 5 | 20000 | 47,2 % | 0,00 % | 0,000 | 0,691 | 0,0 | 5,7 |
| Monstre normal, niveau 20 | 20 | 20000 | 47,4 % | 0,00 % | 0,000 | 0,693 | 0,0 | 5,7 |
| Monstre normal, niveau 40 | 40 | 20000 | 47,6 % | 0,00 % | 0,000 | 0,831 | 0,0 | 20,5 |
| Monstre normal, niveau 60 | 60 | 20000 | 47,9 % | 0,00 % | 0,000 | 0,793 | 0,0 | 30,7 |
| Monstre normal, niveau 80 | 80 | 20000 | 48,2 % | 0,00 % | 0,000 | 0,776 | 0,0 | 40,9 |
| Monstre normal, niveau 120 | 120 | 20000 | 47,3 % | 0,00 % | 0,000 | 0,755 | 0,0 | 51,4 |
| Monstre normal, niveau 150 | 150 | 20000 | 47,2 % | 0,00 % | 0,000 | 0,753 | 0,0 | 66,6 |
| Monstre normal, niveau 200 | 200 | 20000 | 47,9 % | 0,00 % | 0,000 | 0,768 | 0,0 | 52,3 |
| Coffre commun | 50 | 4000 | 100,0 % | 5,95 % | 0,059 | 2,247 | 65,6 | 117,7 |
| Coffre rare | 50 | 4000 | 100,0 % | 38,25 % | 0,424 | 4,991 | 243,6 | 410,6 |
| Coffre epique | 50 | 4000 | 100,0 % | 44,98 % | 0,504 | 7,407 | 852,1 | 1122,5 |
| Coffre legendaire | 50 | 4000 | 100,0 % | 90,25 % | 1,408 | 11,891 | 3107,1 | 3752,1 |
| Vieux Crabe-Roi | 50 | 4000 | 100,0 % | 59,88 % | 0,723 | 8,576 | 0,0 | 230,3 |
| Meunier Fendu | 70 | 4000 | 100,0 % | 57,27 % | 0,695 | 9,156 | 0,0 | 328,0 |
| Cerf Blanc des Brumes | 89 | 4000 | 100,0 % | 59,13 % | 0,703 | 11,090 | 0,0 | 462,0 |
| Mère des Noyés | 109 | 4000 | 100,0 % | 57,50 % | 0,700 | 11,070 | 0,0 | 675,1 |
| Contremaître de Fer | 129 | 4000 | 100,0 % | 59,55 % | 0,722 | 12,466 | 0,0 | 842,5 |
| Matriarche des galeries | 129 | 4000 | 100,0 % | 57,30 % | 0,694 | 12,517 | 0,0 | 722,3 |
| Archiviste Desséché | 154 | 4000 | 100,0 % | 57,70 % | 0,691 | 12,430 | 0,0 | 1026,5 |
| Gardien du Col Glacé | 179 | 4000 | 100,0 % | 57,88 % | 0,701 | 8,349 | 0,0 | 938,9 |
| Cendrier Premier | 199 | 4000 | 100,0 % | 56,60 % | 0,684 | 8,336 | 0,0 | 1026,3 |
| Wyrm de la Faille | 199 | 4000 | 100,0 % | 57,98 % | 0,705 | 8,381 | 0,0 | 999,9 |
| Statue Veilleuse | 219 | 4000 | 100,0 % | 56,62 % | 0,690 | 11,218 | 0,0 | 1150,4 |
| Souvenir du Premier Forgeron | 219 | 4000 | 100,0 % | 56,97 % | 0,691 | 12,745 | 0,0 | 1340,9 |

## 3. Raretés d'équipement : taux par tirage et essais attendus

| Source | Commun | Rare | Épique | Légendaire | Essais pour un rare | Essais pour un épique | Essais pour un légendaire |
|---|---:|---:|---:|---:|---:|---:|---:|
| Coffre commun | 5,89e-02 | 4,76e-04 | 1,13e-04 | 5,95e-06 | 2101 | 8846 | 168067 |
| Coffre rare | 4,20e-01 | 3,39e-03 | 8,05e-04 | 4,24e-05 | 295 | 1242 | 23599 |
| Coffre epique | 4,99e-01 | 4,03e-03 | 9,57e-04 | 5,04e-05 | 248 | 1045 | 19851 |
| Coffre legendaire | 1,39e+00 | 1,13e-02 | 2,68e-03 | 1,41e-04 | 89 | 374 | 7102 |
| Vieux Crabe-Roi | 7,16e-01 | 5,78e-03 | 1,37e-03 | 7,23e-05 | 173 | 728 | 13836 |
| Meunier Fendu | 6,88e-01 | 5,56e-03 | 1,32e-03 | 6,95e-05 | 180 | 758 | 14399 |
| Cerf Blanc des Brumes | 6,96e-01 | 5,63e-03 | 1,34e-03 | 7,03e-05 | 178 | 748 | 14220 |
| Mère des Noyés | 6,93e-01 | 5,60e-03 | 1,33e-03 | 7,00e-05 | 179 | 752 | 14281 |
| Contremaître de Fer | 7,15e-01 | 5,77e-03 | 1,37e-03 | 7,22e-05 | 173 | 729 | 13855 |
| Matriarche des galeries | 6,87e-01 | 5,55e-03 | 1,32e-03 | 6,94e-05 | 180 | 758 | 14409 |
| Archiviste Desséché | 6,84e-01 | 5,53e-03 | 1,31e-03 | 6,91e-05 | 181 | 762 | 14477 |
| Gardien du Col Glacé | 6,94e-01 | 5,61e-03 | 1,33e-03 | 7,01e-05 | 178 | 751 | 14260 |
| Cendrier Premier | 6,77e-01 | 5,47e-03 | 1,30e-03 | 6,84e-05 | 183 | 769 | 14615 |
| Wyrm de la Faille | 6,97e-01 | 5,64e-03 | 1,34e-03 | 7,05e-05 | 177 | 747 | 14194 |
| Statue Veilleuse | 6,83e-01 | 5,52e-03 | 1,31e-03 | 6,90e-05 | 181 | 763 | 14493 |
| Souvenir du Premier Forgeron | 6,84e-01 | 5,53e-03 | 1,31e-03 | 6,91e-05 | 181 | 762 | 14477 |

## 4. Matériaux : taux par tirage et par rareté (unités)

| Source | Commun | Rare | Épique | Légendaire | Essais pour un légendaire |
|---|---:|---:|---:|---:|---:|
| Monstre normal, niveau 5 | 6,84e-01 | 4,15e-03 | 2,07e-03 | 6,91e-04 | 1447 |
| Monstre normal, niveau 20 | 6,86e-01 | 4,16e-03 | 2,08e-03 | 6,93e-04 | 1442 |
| Monstre normal, niveau 40 | 8,23e-01 | 4,99e-03 | 2,49e-03 | 8,31e-04 | 1203 |
| Monstre normal, niveau 60 | 7,85e-01 | 4,76e-03 | 2,38e-03 | 7,93e-04 | 1261 |
| Monstre normal, niveau 80 | 7,68e-01 | 4,66e-03 | 2,33e-03 | 7,76e-04 | 1288 |
| Monstre normal, niveau 120 | 7,48e-01 | 4,53e-03 | 2,27e-03 | 7,55e-04 | 1324 |
| Monstre normal, niveau 150 | 7,45e-01 | 4,52e-03 | 2,26e-03 | 7,53e-04 | 1328 |
| Monstre normal, niveau 200 | 7,61e-01 | 4,61e-03 | 2,31e-03 | 7,68e-04 | 1301 |
| Coffre commun | 2,22e+00 | 1,35e-02 | 6,74e-03 | 2,25e-03 | 445 |
| Coffre rare | 4,94e+00 | 2,99e-02 | 1,50e-02 | 4,99e-03 | 200 |
| Coffre epique | 7,33e+00 | 4,44e-02 | 2,22e-02 | 7,41e-03 | 135 |
| Coffre legendaire | 1,18e+01 | 7,13e-02 | 3,57e-02 | 1,19e-02 | 84 |
| Vieux Crabe-Roi | 8,49e+00 | 5,15e-02 | 2,57e-02 | 8,58e-03 | 117 |
| Meunier Fendu | 9,06e+00 | 5,49e-02 | 2,75e-02 | 9,16e-03 | 109 |
| Cerf Blanc des Brumes | 1,10e+01 | 6,65e-02 | 3,33e-02 | 1,11e-02 | 90 |
| Mère des Noyés | 1,10e+01 | 6,64e-02 | 3,32e-02 | 1,11e-02 | 90 |
| Contremaître de Fer | 1,23e+01 | 7,48e-02 | 3,74e-02 | 1,25e-02 | 80 |
| Matriarche des galeries | 1,24e+01 | 7,51e-02 | 3,76e-02 | 1,25e-02 | 80 |
| Archiviste Desséché | 1,23e+01 | 7,46e-02 | 3,73e-02 | 1,24e-02 | 80 |
| Gardien du Col Glacé | 8,27e+00 | 5,01e-02 | 2,50e-02 | 8,35e-03 | 120 |
| Cendrier Premier | 8,25e+00 | 5,00e-02 | 2,50e-02 | 8,34e-03 | 120 |
| Wyrm de la Faille | 8,30e+00 | 5,03e-02 | 2,51e-02 | 8,38e-03 | 119 |
| Statue Veilleuse | 1,11e+01 | 6,73e-02 | 3,37e-02 | 1,12e-02 | 89 |
| Souvenir du Premier Forgeron | 1,26e+01 | 7,65e-02 | 3,82e-02 | 1,27e-02 | 78 |

## 5. Coffres : des raretés aux valeurs

| Rareté | Écus moyens | Valeur moyenne (écus) | Chance d'équipement | Parts de placement (ville / route / sauvage / cache) |
|---|---:|---:|---:|---:|
| commun | 65,6 | 117,7 | 5,9 % | 60,0 % / 70,0 % / 46,0 % / 4,0 % |
| rare | 243,6 | 410,6 | 38,2 % | 30,0 % / 24,0 % / 37,0 % / 22,0 % |
| epique | 852,1 | 1122,5 | 45,0 % | 9,0 % / 5,0 % / 15,0 % / 50,0 % |
| legendaire | 3107,1 | 3752,1 | 90,2 % | 1,0 % / 1,0 % / 2,0 % / 24,0 % |

## 5 bis. Boss face au monstre normal de même niveau

| Boss | Niveau | Valeur boss (écus) | Monstre normal, même niveau (écus) | Rapport |
|---|---:|---:|---:|---:|
| Vieux Crabe-Roi | 50 | 230,3 | 6,5 | x35,4 |
| Meunier Fendu | 70 | 328,0 | 15,0 | x21,8 |
| Cerf Blanc des Brumes | 89 | 462,0 | 34,1 | x13,6 |
| Mère des Noyés | 109 | 675,1 | 47,8 | x14,1 |
| Contremaître de Fer | 129 | 842,5 | 48,8 | x17,3 |
| Matriarche des galeries | 129 | 722,3 | 49,5 | x14,6 |
| Archiviste Desséché | 154 | 1026,5 | 55,3 | x18,6 |
| Gardien du Col Glacé | 179 | 938,9 | 65,1 | x14,4 |
| Cendrier Premier | 199 | 1026,3 | 73,1 | x14,0 |
| Wyrm de la Faille | 199 | 999,9 | 71,3 | x14,0 |
| Statue Veilleuse | 219 | 1150,4 | 72,6 | x15,8 |
| Souvenir du Premier Forgeron | 219 | 1340,9 | 74,4 | x18,0 |

## 6. Anomalies

| Gravité | Source | Constat |
|---|---|---|
| moyenne | Tout le jeu | « legendaire » inatteignable : la meilleure source (Coffre legendaire) tombe en 7102 essais en moyenne |

## 7. Recommandations chiffrées

Part que doit avoir le légendaire dans les objets d'équipement d'un boss pour qu'il tombe en N kills de ce boss en moyenne. Part actuelle : `EquipmentData.baseWeights.legendaire`. Les valeurs sont des options à arbitrer, pas des réglages appliqués.

| Boss | Objets équip. / kill | Légendaire actuel | Part pour 1 / 100 kills | 1 / 300 kills | 1 / 1000 kills |
|---|---:|---:|---:|---:|---:|
| Vieux Crabe-Roi | 0,723 | 1,00e-04 | 1,38e-02 | 4,61e-03 | 1,38e-03 |
| Meunier Fendu | 0,695 | 1,00e-04 | 1,44e-02 | 4,80e-03 | 1,44e-03 |
| Cerf Blanc des Brumes | 0,703 | 1,00e-04 | 1,42e-02 | 4,74e-03 | 1,42e-03 |
| Mère des Noyés | 0,700 | 1,00e-04 | 1,43e-02 | 4,76e-03 | 1,43e-03 |
| Contremaître de Fer | 0,722 | 1,00e-04 | 1,39e-02 | 4,62e-03 | 1,39e-03 |
| Matriarche des galeries | 0,694 | 1,00e-04 | 1,44e-02 | 4,80e-03 | 1,44e-03 |
| Archiviste Desséché | 0,691 | 1,00e-04 | 1,45e-02 | 4,83e-03 | 1,45e-03 |
| Gardien du Col Glacé | 0,701 | 1,00e-04 | 1,43e-02 | 4,75e-03 | 1,43e-03 |
| Cendrier Premier | 0,684 | 1,00e-04 | 1,46e-02 | 4,87e-03 | 1,46e-03 |
| Wyrm de la Faille | 0,705 | 1,00e-04 | 1,42e-02 | 4,73e-03 | 1,42e-03 |
| Statue Veilleuse | 0,690 | 1,00e-04 | 1,45e-02 | 4,83e-03 | 1,45e-03 |
| Souvenir du Premier Forgeron | 0,691 | 1,00e-04 | 1,45e-02 | 4,83e-03 | 1,45e-03 |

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
2. **Boss : valeur toujours supérieure au monstre normal du même niveau.** Le boss reste très au-dessus du monstre normal de son niveau, à tous les niveaux.
3. **Légendaire d'équipement : le seul vrai problème de rareté.** Un boss donne en moyenne 0,7 équipement par kill, dont un légendaire sur 10 000 : il faut environ **14 000 kills** de boss pour un légendaire. La meilleure source du jeu est le coffre légendaire, à environ **7 100 ouvertures**. L'épique reste accessible (environ 374 essais via un coffre légendaire, environ 750 via un boss).
4. **Monstres normaux : quantité homogène.** Chaque espèce a ses drops uniques (`shared/logic/CreatureLoot`) et le tirage de silhouette garde au-delà de 125 la fourchette de la tranche 5 : entre 0,69 et 0,83 matériau par tirage à tous les niveaux (avant : 0,72 jusqu'au niveau 125, 0,05 ensuite). La valeur par tirage monte, surtout aux hauts niveaux, car les drops ont leur rareté propre.
5. **Les boss ne donnent aucun écu direct** (`ecus = 0` dans `bossDrop`) : toute leur valeur vient de leurs objets et matériaux. Un boss dépend donc des équipements tirés, donc de la rareté du légendaire (constat 3).

### Recommandations (options à arbitrer, rien n'est appliqué)

- **Légendaire de boss (priorité haute).** Part requise dans les objets d'équipement pour un légendaire tous les N kills de boss, contre une part actuelle de 0,0001 :
  - N = 1 000 : 0,0014 (x14) ;
  - N = 300 : 0,0048 (x48) ;
  - N = 100 : 0,0139 (x139).
  Le levier global `EquipmentData.baseWeights` touche aussi la forge et les coffres ; un levier ciblé est préférable.
- **Garantie ciblée par `LootPity`.** Appliquée à la table de butin des boss, la pitié rend le légendaire garanti après `hard` kills sans légendaire. La config d'exemple (`legendaire` : soft 60, hard 150) est nettement plus généreuse que les 14 000 kills actuels : il faudrait la régler plutôt vers hard 300 à 1 000 pour garder la rareté.
- **Coffres.** Aucun changement nécessaire sur la progression. Le coffre légendaire (environ 7 100 ouvertures) reste deux fois plus généreux que le boss (environ 14 000 kills) : à garder en tête si l'on relève les boss.

### Ce que l'audit ne couvre pas

- Élite : aucune catégorie n'existe dans les données, donc rien n'est mesuré.
- Niveau de forge et bonus de classe : tout est calculé au niveau de forge 0. Un joueur forgeron a des raretés hautes plus fréquentes.
- Les règles de `LootService` sont recopiées dans le script : si ce service change, relancer après l'avoir synchronisé.
