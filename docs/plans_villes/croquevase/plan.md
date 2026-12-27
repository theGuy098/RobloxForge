# Croquevase

*La ville que la souche a retenue : 18 îlots, trois lignes de barques* Plan : `plan.png` ; données : `plan.json`. Proposition, rien n'est posé ni vu dans Roblox Studio.

## Pourquoi une ville ici
Il y a mille ans, l'arbre est tombé au bord du fleuve. Sa souche a retenu l'eau des crues derrière elle, dans le creux de l'est, et l'eau n'est jamais repartie. On est venu pour la tourbe et les lotus, puis on est resté : ici, dit-on, on ne meurt pas tout à fait.

## L'arrivée
Trois routes se rejoignent au pied de la souche, haute de 220 studs. Le fleuve frotte ses racines d'un côté ; de l'autre, l'eau ne bouge plus. On longe le bassin par la Chaussée, on débouche sur la levée, et là seulement on découvre l'autre moitié : de l'eau plate, des îlots, des dizaines de lampes à hauteur de barque.

## La place et sa fête
La Levée aux Bols est une digue longue et courbe, entre le bassin de la Souche et l'eau du marais. Le ponton qui sort du tronc arrive au milieu. Ce n'est pas une place où l'on se tient au milieu : on s'assoit sur les bords. À la **Nuit des Murmures**, chacun pose un bol éclairé sur le Miroir ; la foule tient sur la levée, les barques ferment le cercle.

## Quartiers
- **La Rive Haute**, sur la terre sèche, au nord : forge, auberge, maisons serrées. On y dort avec ses chaussures.
- **Les Îlots** : un métier par île (alambics, draps, anguilles, vannerie, lotus, tourbe, calfats, souches). Le ponton fait le tour, les jardins sont au milieu, à l'abri des vapeurs.
- **La Frange**, au bord extérieur : maisons sur pieux, face à la ville, dos à la roselière.
- **Le Faubourg d'en Face**, rive ouest : ceux qui n'aiment pas l'eau.

## Matières et toits
Planches noircies, osier, vase séchée, roseau. Toits bas, gris-vert, souvent faits d'autre chose : une coque, un champignon, une souche. Lampes rose lotus sur l'eau, vert de vase aux fenêtres d'Ysmé.

## La porte fermée
La Maison sans pont, seule sur son îlot de l'est. Aucune barque ne s'y arrête. Sur la marche, un bol propre, toujours plein.

## Chemins de l'histoire
- `c3_02` : l'entrée par la Chaussée, Mère Corvane au bout du ponton de la Souche.
- `c3_03` : l'Officine d'Ysmé, de l'autre côté du Miroir ; on y va en barque ou par trois ponts.
- `c3_04` : les lanternes partent du bord de la levée.
- `c3_07` : une barque vient vous chercher, et s'arrête à la Maison sans pont.
- `c3_08` : à la Maison des Draps.

## Lumière et habitants
Une lampe tous les 105 studs autour de chaque îlot, posée bas : elle éclaire l'eau, pas le ciel. Neuf bols sur la levée, remplis chaque soir.

## Services
| Service | Lot | Position | Depuis le centre |
|---|---|---|---|
| auberge, contrats | 2 `auberge_croquevase` (Auberge du Plancher) | 17583, 16411 | +333, -189 |
| halle, marché | 3 `halle_aux_remedes` (Halle aux Remèdes) | 17607, 16763 | +357, +163 |
| coffre de ville | 3 `halle_aux_remedes` (Halle aux Remèdes) | 17607, 16763 | +357, +163 |
| maison du maître | 4 `officine_ysme` (Officine d'Ysmé) | 17870, 16600 | +620, +0 |
| forge | 6 `forge_croquevase` (Forge du Sec) | 17351, 16444 | +101, -156 |
| écurie du passeur | 7 `embarcadere_passeur` (Embarcadère du passeur) | 17687, 16441 | +437, -159 |
| poste de garde | 8 `poste_de_la_levee` (Poste de la Levée) | 17258, 16506 | +8, -94 |
| guérisseur | 9 `maison_des_draps` (Maison des Draps) | 17823, 16415 | +573, -185 |
| porte fermée | 10 `maison_sans_pont` (Maison sans pont) | 18144, 16596 | +894, -4 |

## Relief à préparer par Studio
- Creuser « Bassin de la Souche » sur 6 studs, eau à 16.5. Eau immobile au pied du tronc, au même niveau que le marais ; elle ne rejoint pas le fleuve.
- Creuser « Canaux et Miroir aux Bols » sur 5 studs, eau à 16.5. Sol naturel de 16 à 22 : on creuse peu, les îlots restent à leur hauteur.
- Aplanir à 17 (sol actuel 20 à 28), talus 30. Assise de la Souche : creuser la rive est de 5 à 11 studs. Une berge de 10 studs reste entre elle et le fleuve, qui ne bouge pas.
- Aplanir à 21.5 (sol actuel 17 à 24), talus 30. Dessus de la levée, en pente douce vers les deux eaux.
- Asseoir chaque maison à la hauteur `sol` du plan. Dénivelé le plus fort sous une maison : 7,3 studs ; 36 maisons dépassent 3 studs et demandent un muret du côté bas.

## Arbres
- 419 arbres placés un par un dans `arbres` (x, z, lacet, échelle), aucun dans une vue à garder ni devant une porte.
- `Arbre_saule_tetard_01` : 87.
- `Arbre_saule_tetard_02` : 95.
- `Arbre_saule_tetard_03` : 61.
- `arbre_tordu_c` : 65.
- `champi_cloche_geant` : 12.
- `croquevase_aulne_noye` : 99.

## Ouvrages
- Barques : trois lignes, barque plate de 6 × 16 pour quatre, largeur 16. Tracés dans `lignes_eau` ; un départ par minute, ou barque louée.
- Ponts des îlots : dos d'âne en bois, largeur 7. 7 studs libres au milieu, pour laisser passer une barque et un rameur assis.
- Pont des Roseaux : pont figé par Studio, largeur 12. (17223, 16635), tablier à 22, portée 70.

## Contrôle
- Centre : (17250, 16600), sol à 19. Dans `plan.json`, `x`, `z` sont absolus ; `rx`, `rz` et `axe_rel` partent du centre.
- 261 bâtiments (attendu 250 à 400), 27 modèles ; le plus répété : `croquevase_sechoir`, 22 fois.
- 63 rues, 13414 studs ; 23 % sur deux directions (60 % serait une grille).
- Repères vus de la place, avec les bâtiments du plan, sans les arbres : La Souche (170 studs), Tour aux Roseaux (270 studs), Mont Ardent (13,1 km).
- Refaire : `python tools/plans_villes/fabriquer.py croquevase`.
