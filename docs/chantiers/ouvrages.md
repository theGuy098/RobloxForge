# Ouvrages modulaires : ponts de Croquevase, brise-vent de Selvent, escaliers de Mareval

Script : `art/blender/carte/ouvrages.py`. Exports : `art/export/carte/ouvrages/` (GLB, LOD1, `manifeste.json`). Planche : `art/preview/carte/ouvrages.png`.
Contrôles : `controle_studio.py -- ouvrages` et `verifier_faces.py`, zéro erreur. Rien n'a été essayé dans Roblox Studio.

## Pièces (triangles complet / LOD1)
| Pièce | Mesures | Triangles |
|---|---|---|
| `pont_dos_d_ane_29` | portée 29, flèche 3,2, largeur 7 | 4424 / 1400 |
| `pont_dos_d_ane_34` | portée 33,5, flèche 3,8, largeur 8 | 4600 / 1412 |
| `pont_dos_d_ane_41` | portée 40,6, flèche 4,6, largeur 8 | 5724 / 1704 |
| `brise_vent_gauche` | 3 panneaux (18 d'arc), hauban à gauche | 3040 / 560 |
| `brise_vent_milieu` | 4 panneaux (24 d'arc), répétable | 3628 / 606 |
| `brise_vent_droit` | 3 panneaux, dernier poteau et hauban | 3368 / 604 |
| `cale_de_yourte` | 8 x 4,6, dessus plat à 3, enterrée de 3 | 2900 / 636 |
| `escalier_depart` | monte 1,5 sur 3, deux piliers à boule | 1588 / 660 |
| `escalier_volee` | 12 marches 0,75 x 1,5 x 10 : monte 9 sur 18 | 4196 / 1380 |
| `escalier_palier` | 8 x 10, massif de 12 sous le dessus | 3656 / 1128 |
| `mur_soutenement` | 48 x 9,5, fruit 5 %, pilastres tous les 24, barbacanes tous les 16 | 2740 / 1000 |
| `mur_soutenement_24` | 24 x 9,5, même profil, un pilastre au milieu, raccords x = ±12 | 1496 / 548 |
| `mur_angle` | angle sortant 90°, bras de 4 | 1732 / 692 |
| `parapet` | balustrade 12 x 3, épaisseur 1,2 | 1596 / 828 |
| `quai_nu` | 24 x 16, dessus à 12, mer en -Y, raccords x = ±12 | 2528 / 518 (LOD2 122) |

## Ponts : qui prend quoi (manifeste, clé `ponts_croquevase` : milieu, cap, berges, échelle)
- `pont_dos_d_ane_29` : ponts 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22 (échelle en longueur 0,971 à 1,024).
- `pont_dos_d_ane_34` : Passage du Sud. `pont_dos_d_ane_41` : Passage du Nord.
- Ponton de la Souche (25e, en V, large de 18) : rien à poser, `plan.json` le donne au modèle `souche_noyee`.
- Pose : origine au milieu des deux bouts, axe du modèle = X. `cap_plan` = atan2(dz, dx) dans le plan, soit `CFrame.Angles(0, -cap, 0)`. Mise à l'échelle sur la longueur seule.
- Hauteur : z = 0 du modèle aux berges. **Eau à 16,5 : poser les bouts à max(berge, 19).** Berges sous 19 à relever : 2, 4, 7, 9, 11, 12, 13, 15, 16, 17, 20.
- Collisions : 8 rampes par pont et garde-corps ; planches sans collision.

## Brise-vent (origine au milieu de chaque pièce, concave vers -Y, soit vers le feu)
- Assemblage (manifeste, `assemblages.brise_vent`) : milieu en (0, 0) rot 0 ; gauche en (-20,25, -4,81) rot 26,74 ; droit en (20,25, -4,81) rot -26,74.
- Centre du cercle en (0, -45) du milieu. Rallonge : un milieu de plus tous les 30,56°. À poser à l'ouest de chaque feu (+Y vers l'ouest).
- Couleur du clan : pièce `Bande` seule. Teintes : brique #A5432F, ocre #C98B4A, safran #D9A43B, indigo #35507A, olive #6F7A3A, turquoise #4C8C8A, prune #6E3F5C.
- Attribution (voisins toujours différents, `couleurs_clans`) : de la Corne : prune, du Lait : ocre, des Poulains : safran, des Tisserandes : brique, du Milan : indigo, des Roues : brique, du Sel : safran, des Longues-Nattes : olive, du Loup maigre : indigo, des Bergers : ocre, de l'Herbe : olive, des Archers montés : turquoise, du Tambour : prune, des Arrivants : ocre.
- Cale : sous le bord aval de la yourte, -Y vers le bas de la pente, dessus au niveau du plancher ; plusieurs côte à côte le long de l'arc. Enfoncer pour ajuster.

## Mareval : raccords bout à bout (on monte vers +Y ; origine = entrée de la pièce, au niveau où l'on marche)
- départ (0, 0, 0) → volée (0, 3, 1,5) → palier (0, 21, 10,5) → volée (0, 29, 10,5) → palier (0, 47, 19,5).
- La volée descend de 3 sous son entrée, le palier de 12 : au-dessus d'une autre volée, mettre des murs dessous (rien ne porte la 2e volée).
- Mur : raccords en x = ±24. Angle : mur en (-4, 0), le suivant tourné de 90° en (0, 4). Parapet : raccords x = ±6, posé à z = 9,5 et y = 1,45 sur le mur.
- Terrasse de la planche : murs en (±30,45, 21, 1) contre le palier, couvertine au niveau 10,5.
- Collisions : rampe à 26,6° et murets pour les volées (marches sans collision), boîtes pour le reste.

## Réserves
- Flèche des ponts réduite à 3,2 à 4,6 (pente 25° au plus) : le passage libre sous les longerons va d’environ 4 studs (berge à 19) à plus de 7 (berge haute), pas 7 partout.
- Les LOD1 des brise-vent sont plus légers que 30 % (environ 600 triangles). Pas de LOD2.

## Quai nu (demande 38) et mur de 24
- `quai_nu` : script `art/blender/carte/ouvrages_quai.py`. C'est `quai_droit` de `cote_port` (mêmes pierres, mêmes défenses, anneaux, échelle, algues) sans bollards, cordes ni ballots. Les scripts et le manifeste de `cote_port` ne sont pas modifiés.
- Ses coques et ses points restent donc différents du reste du domaine : une seule boîte de collision, aucun point d'amarre.
- `ouvrages.py` garde désormais au manifeste les entrées qu'il ne construit pas. `quai_nu` n'est pas dans la planche `ouvrages.png` : voir `meubles_villes.png`.
- `mur_soutenement_24` : mêmes raccords en bout que le mur de 48 ; les deux se suivent sans reprise.
