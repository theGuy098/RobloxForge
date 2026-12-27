# Relief : ce qui est FIGÉ (écrit par tools/carte/figer_villes.py)

Studs du jeu. Tableau en tête, détail ensuite. Un lieu marqué FIGÉ ne bougera plus : terrain, eau et routes dans son rectangle. Lire le sol exact avec
`CarteRelief` (`src/shared/data/carte`), jamais les altitudes de `carte_orrevane.json`. Le bruit du sol est presque effacé
(22 %) dans une ville. Écrire le terrain : `python tools/carte/exporter_grille.py --zone X0 X1 Z0 Z1 FICHIER`, puis
`tools/monde_gen/40_zone_terrain.luau` avec les mêmes bords (épaisseur : 24 cases). `pose` : au Val d'Aube, rien à réécrire.

| Lieu | État | x | z | centre | altitude | écart dans le rayon | pente médiane | pente à 95 % |
|---|---|---|---|---|---|---|---|---|
| brechemoulin | FIGÉ | -4900 à -2252 | 4300 à 6100 | -2950, 5050 | 74 | 47 à 116 | 0.14 | 0.26 |
| aureval | FIGÉ | -5120 à 3072 | -6400 à 1652 | -1000, -1000 | 117 | 40 à 264 | 0.05 | 0.13 |
| port_de_mareval | FIGÉ | -29696 à -25600 | -1024 à 2944 | -27450, 1000 | 56 | 2 à 116 | 0.09 | 0.16 |
| anse_aux_mouettes | FIGÉ | -26496 à -24448 | 11136 à 12800 | -25300, 11950 | 3 | 3 à 28 | 0.01 | 0.14 |
| brasillon | FIGÉ | 12160 à 15232 | 6784 à 9984 | 13700, 8350 | 614 | 289 à 683 | 0.07 | 0.56 |
| cruxmont | FIGÉ | 15104 à 18304 | -6400 à -3200 | 16700, -4850 | 403 | 301 à 449 | 0.08 | 0.17 |
| vigile_sur_neige | FIGÉ | 4096 à 7680 | -23680 à -20096 | 5850, -21900 | 98 | 5 à 154 | 0.09 | 0.11 |
| cathedrale | FIGÉ | 7680 à 12288 | -20480 à -14848 | 9500, -16500 | 2000 | 2000 à 2000 | 0.00 | 0.00 |
| hautepine | FIGÉ | -2816 à 896 | -12672 à -8832 | -1000, -10750 | 41 | 41 à 111 | 0.04 | 0.10 |
| croquevase | FIGÉ | 15360 à 19200 | 14720 à 18432 | 17250, 16600 | 18 | 12 à 95 | 0.04 | 0.10 |
| selvent | FIGÉ | -16640 à -13312 | 10112 à 13440 | -15000, 11750 | 28 | 23 à 99 | 0.04 | 0.10 |
| cantelame | FIGÉ | -3328 à 384 | 18432 à 22144 | -1500, 20300 | 34 | 18 à 84 | 0.04 | 0.10 |
| feuillancre | FIGÉ | 22912 à 26496 | -9984 à -6528 | 24700, -8250 | 12 | 9 à 71 | 0.03 | 0.10 |
| dernier_feu | FIGÉ | -10368 à -8960 | -9856 à -8448 | -9650, -9150 | 81 | 77 à 118 | 0.05 | 0.12 |

Pas encore figés : aucun.

## brechemoulin : FIGÉ
- rectangle x [-4900, -2252], z [4300, 6100] ; centre (-2950, 5050), rayon 600, altitude au centre 74, de 47 à 116 dans le rayon
- pente dans le rayon : médiane 0.14, 56 % du sol à 0,15 ou moins, 99 % sous 0.39
- portes : route_de_la_farine (-2702, 4551), y 61, largeur 20, cap 43° ; route_de_la_farine finit en ville (-2940, 5060), y 73 ; route_du_festival (-2520, 5436), y 80, largeur 13, cap 339° ; route_du_festival finit en ville (-2940, 5060), y 73 ; route_du_midi (-3296, 5503), y 58, largeur 12, cap 187° ; route_du_midi finit en ville (-2938, 5060), y 73
- eau : fleuve_d_aube de (-2559, 4301) surface 41 à (-3402, 6075) surface 41, large de 91 à 96

## aureval : FIGÉ
- rectangle x [-5120, 3072], z [-6400, 1652] ; centre (-1000, -1000), rayon 4000, altitude au centre 117, de 40 à 264 dans le rayon
- pente dans le rayon : médiane 0.05, 96 % du sol à 0,15 ou moins, 99 % sous 0.30
- portes : route_de_la_farine (-1929, 2698), y 58, largeur 20, cap 2° ; route_de_la_farine finit en ville (-996, -1000), y 117 ; porte_sud finit en ville (-1883, 2392), y 54 ; porte_sud finit en ville (-695, 2200), y 222 ; route_des_caravanes (-3142, 2132), y 81, largeur 20, cap 231° ; route_des_caravanes finit en ville (-996, -1000), y 117 ; route_de_la_sylve (-425, -4747), y 101, largeur 20, cap 25° ; route_de_la_sylve finit en ville (-1000, -996), y 117 ; route_de_l_ouest (-4772, -667), y 110, largeur 20, cap 266° ; route_de_l_ouest finit en ville (-1002, -994), y 117 ; route_de_l_est (2794, -1120), y 130, largeur 20, cap 63° ; route_de_l_est finit en ville (-1002, -994), y 117 ; sentier_du_dernier_feu (-4776, -667), y 110, largeur 6, cap 266° ; sentier_du_dernier_feu finit en ville (-1002, -994), y 117
- ponts : (-1523, 335) y 47.6, portée 84 [route_des_caravanes] ; (-2029, -919) y 49.1, portée 84 [route_de_l_ouest] ; (-2029, -919) y 49.1, portée 84 [sentier_du_dernier_feu]
- eau : fleuve_d_aube de (-4052, -6395) surface 41 à (-1559, 1641) surface 41, large de 64 à 84 ; lac_miroir centre (-4500, -6500), rayon moyen 2400, surface 41

## port_de_mareval : FIGÉ
- rectangle x [-29696, -25600], z [-1024, 2944] ; centre (-27450, 1000), rayon 1700, altitude au centre 56, de 2 à 116 dans le rayon
- pente dans le rayon : médiane 0.09, 95 % du sol à 0,15 ou moins, 99 % sous 0.27
- portes : route_de_l_ouest (-26551, -354), y 16, largeur 20, cap 222° ; route_de_l_ouest finit en ville (-27450, 998), y 55 ; corniche_des_brisants (-27524, 2609), y 52, largeur 12, cap 184° ; corniche_des_brisants finit en ville (-27450, 998), y 55
- eau : fleuve_des_brisants de (-25618, -852) surface 12 à (-28679, 1510) surface 0, large de 101 à 130 ; mer, surface 0 ; 33 ha de rivage sous 9 studs, bons pour des quais

## anse_aux_mouettes : FIGÉ
- rectangle x [-26496, -24448], z [11136, 12800] ; centre (-25300, 11950), rayon 600, altitude au centre 3, de 3 à 28 dans le rayon
- pente dans le rayon : médiane 0.01, 96 % du sol à 0,15 ou moins, 99 % sous 0.16
- portes : corniche_des_brisants (-25478, 11408), y 3, largeur 12, cap 177° ; corniche_des_brisants finit en ville (-25326, 11968), y 3 ; route_du_sel (-24802, 11657), y 6, largeur 12, cap 234° ; route_du_sel finit en ville (-25326, 11968), y 3
- eau : mer, surface 0 ; 102 ha de rivage sous 9 studs, bons pour des quais

## brasillon : FIGÉ
- rectangle x [12160, 15232], z [6784, 9984] ; centre (13700, 8350), rayon 1300, altitude au centre 614, de 289 à 683 dans le rayon
- pente dans le rayon : médiane 0.07, 88 % du sol à 0,15 ou moins, 99 % sous 1.39
- portes : route_de_braise (14840, 8829), y 509, largeur 12, cap 314° ; route_de_braise finit en ville (13710, 8350), y 612 ; route_du_fer (14833, 8820), y 511, largeur 12, cap 134° ; route_du_fer finit en ville (13713, 8349), y 612
- ponts : (15013, 9135) y 443.6, portée 98 [route_de_braise] ; (13868, 8237) y 604.3, portée 70 [route_de_braise] ; (13871, 8236) y 604.3, portée 70 [route_du_fer]
- eau : riviere_de_braise de (13250, 7250) surface 663 à (14756, 9962) surface 319, large de 35 à 120 ; lac_des_fanges centre (15000, 10250), rayon moyen 1100, surface 284

## cruxmont : FIGÉ
- rectangle x [15104, 18304], z [-6400, -3200] ; centre (16700, -4850), rayon 1400, altitude au centre 403, de 301 à 449 dans le rayon
- pente dans le rayon : médiane 0.08, 94 % du sol à 0,15 ou moins, 99 % sous 0.32
- portes : route_de_l_est (16199, -6090), y 375, largeur 20, cap 111° ; route_de_l_est finit en ville (16676, -4876), y 403 ; route_du_fer (18005, -5113), y 272, largeur 12, cap 188° ; route_du_fer finit en ville (16676, -4876), y 403 ; route_des_racines (18004, -5106), y 273, largeur 10, cap 11° ; route_des_racines finit en ville (16676, -4876), y 403
- eau : riviere_verte de (17400, -5500) surface 391 à (18277, -5292) surface 160, large de 35 à 42

## vigile_sur_neige : FIGÉ
- rectangle x [4096, 7680], z [-23680, -20096] ; centre (5850, -21900), rayon 1600, altitude au centre 98, de 5 à 154 dans le rayon
- pente dans le rayon : médiane 0.09, 98 % du sol à 0,15 ou moins, 99 % sous 0.17
- portes : route_du_gel (4347, -22136), y 5, largeur 12, cap 117° ; route_du_gel finit en ville (5840, -21896), y 97 ; montee_des_pelerins (6741, -20682), y 126, largeur 9, cap 121° ; montee_des_pelerins finit en ville (5840, -21896), y 97
- ponts : (4695, -21886) y 4.7, portée 56 [route_du_gel]
- eau : riviere_blanche de (4120, -20950) surface 0 à (4932, -23675) surface 0, large de 40 à 71 ; lac_de_cime centre (4000, -21250), rayon moyen 900, surface 1

## cathedrale : FIGÉ
- rectangle x [7680, 12288], z [-20480, -14848] ; centre (9500, -16500), rayon 1100, altitude au centre 2000, de 2000 à 2000 dans le rayon
- pente dans le rayon : médiane 0.00, 100 % du sol à 0,15 ou moins, 99 % sous 0.00
- portes : montee_des_pelerins (10516, -16766), y 2000, largeur 9, cap 222° ; montee_des_pelerins finit en ville (9520, -16480), y 2000

## hautepine : FIGÉ
- rectangle x [-2816, 896], z [-12672, -8832] ; centre (-1000, -10750), rayon 1700, altitude au centre 41, de 41 à 111 dans le rayon
- pente dans le rayon : médiane 0.04, 99 % du sol à 0,15 ou moins, 99 % sous 0.12
- portes : route_de_la_sylve (-1553, -9224), y 54, largeur 20, cap 355° ; route_de_la_sylve finit en ville (-1002, -10740), y 41 ; route_du_gel (-875, -12352), y 57, largeur 12, cap 353° ; route_du_gel finit en ville (-1003, -10737), y 41
- ponts : (-991, -11610) y 45.2, portée 56 [route_du_gel]
- eau : fleuve_d_aube de (271, -12646) surface 41 à (-2780, -9545) surface 41, large de 44 à 55 ; lac_miroir centre (-4500, -6500), rayon moyen 2400, surface 41

## croquevase : FIGÉ
- rectangle x [15360, 19200], z [14720, 18432] ; centre (17250, 16600), rayon 1700, altitude au centre 18, de 12 à 95 dans le rayon
- pente dans le rayon : médiane 0.04, 100 % du sol à 0,15 ou moins, 99 % sous 0.11
- portes : route_des_roseaux (15803, 17329), y 98, largeur 12, cap 63° ; route_des_roseaux finit en ville (17272, 16607), y 20 ; piste_du_mirage (17408, 18207), y 27, largeur 10, cap 357° ; piste_du_mirage finit en ville (17261, 16613), y 20 ; route_de_braise (17086, 15006), y 19, largeur 12, cap 8° ; route_de_braise finit en ville (17261, 16613), y 20
- ponts : (17223, 16635) y 21.9, portée 70 [route_des_roseaux] ; (17217, 16646) y 22.8, portée 112 [piste_du_mirage]
- eau : fleuve_des_fanges de (16666, 14750) surface 19 à (18700, 18408) surface 10, large de 63 à 90

## selvent : FIGÉ
- rectangle x [-16640, -13312], z [10112, 13440] ; centre (-15000, 11750), rayon 1500, altitude au centre 28, de 23 à 99 dans le rayon
- pente dans le rayon : médiane 0.04, 100 % du sol à 0,15 ou moins, 99 % sous 0.11
- portes : route_des_caravanes (-14704, 10346), y 42, largeur 20, cap 202° ; route_des_caravanes finit en ville (-14998, 11770), y 28 ; route_du_sel (-16236, 11062), y 38, largeur 12, cap 298° ; route_du_sel finit en ville (-14998, 11770), y 28 ; piste_du_sel_brule (-14045, 12791), y 34, largeur 10, cap 148° ; piste_du_sel_brule finit en ville (-14998, 11770), y 28
- eau : riviere_d_ocre de (-16620, 10909) surface 29 à (-15031, 13425) surface 29, large de 96 à 126 ; lac_des_salines centre (-14750, 14500), rayon moyen 1600, surface 29

## cantelame : FIGÉ
- rectangle x [-3328, 384], z [18432, 22144] ; centre (-1500, 20300), rayon 1700, altitude au centre 34, de 18 à 84 dans le rayon
- pente dans le rayon : médiane 0.04, 100 % du sol à 0,15 ou moins, 99 % sous 0.12
- portes : route_du_midi (-3042, 19789), y 40, largeur 12, cap 136° ; route_du_midi finit en ville (-1520, 20289), y 35 ; piste_du_sel_brule (-3030, 19773), y 40, largeur 10, cap 137° ; piste_du_sel_brule finit en ville (-1523, 20287), y 35 ; piste_du_mirage (-231, 19313), y 38, largeur 10, cap 69° ; piste_du_mirage finit en ville (-1523, 20287), y 35
- ponts : (-1726, 20124) y 39.7, portée 126 [route_du_midi] ; (-1728, 20122) y 39.7, portée 126 [piste_du_sel_brule]
- eau : oued_des_dunes de (379, 19180) surface 36 à (-2750, 20400) surface 36, large de 106 à 130 ; oasis_centrale centre (-3500, 20750), rayon moyen 900, surface 36

## feuillancre : FIGÉ
- rectangle x [22912, 26496], z [-9984, -6528] ; centre (24700, -8250), rayon 1600, altitude au centre 12, de 9 à 71 dans le rayon
- pente dans le rayon : médiane 0.03, 99 % du sol à 0,15 ou moins, 99 % sous 0.14
- portes : route_des_racines (25605, -7021), y 30, largeur 10, cap 323° ; route_des_racines finit en ville (24684, -8230), y 12

## dernier_feu : FIGÉ
- rectangle x [-10368, -8960], z [-9856, -8448] ; centre (-9650, -9150), rayon 500, altitude au centre 81, de 77 à 118 dans le rayon
- pente dans le rayon : médiane 0.05, 97 % du sol à 0,15 ou moins, 99 % sous 0.17
- portes : sentier_du_dernier_feu (-9476, -8695), y 72, largeur 6, cap 358° ; sentier_du_dernier_feu finit en ville (-9650, -9130), y 80

## La Cave qui respire
Entrée tranchée par le pilote : (-2864, 4992), sous le grand moulin de Brèchemoulin (sol du Val d'Aube, inchangé). La position (-3150, 5300) de `carte_orrevane.json` est périmée.

## Routes
Les 18 routes et la bretelle `porte_sud` sont figées : `docs/carte/routes.json` (`points` : x, z, y du sol fini tous les 14 studs ;
`ponts` : milieu, tablier, portée ; `largeur`). Le même tracé est dans `src/shared/data/carte/Routes.lua`.

## Porte sud d'Auréval : altitudes du sol (agent ville_aureval)
Sol taillé par le plan de la ville (`tools/carte/villes/aureval_donnees.luau`), pas par CarteRelief. Écrit à la main : à garder si ce fichier est régénéré.
- **Seuil : y 193**, centre (-850, 1899), axe nord-sud (on entre par le sud, z 1936, on sort au nord, z 1862). Esplanade plate de 150 (est-ouest) sur 74 (nord-sud), tout à y 193 : le bas de `porte_sud_bas` (128 × 63) se pose à **193 partout**, sans marche entre l'avant et l'arrière.
- La porte ferme un col taillé dans la crête : au-delà de l'esplanade, le talus monte à l'est vers 224 et plus.
- Côté campagne : la bretelle part de la Route de la Farine en (-1883, 2392), **y 53,5**, et monte à 11,5 % sur 1 216 studs jusqu'à (-852, 1936), y 193.
- Côté ville : la Montée de la Porte descend à 11,5 % au plus depuis (-850, 1866), y 193.
- L'altitude du haut (`porte_sud_haut`) dépend de la hauteur de `porte_sud_bas`, donnée par Atelier : 193 + cette hauteur.
