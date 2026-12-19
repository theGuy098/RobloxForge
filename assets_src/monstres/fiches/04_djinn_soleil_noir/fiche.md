# Fiche 04 — Djinn au soleil noir

![fiche](fiche.png)

> Source : capture `reference.jpg` (modèle low-poly style Roblox). Données machine : `spec.json` (mêmes valeurs que ce document).

## 1. Identité
- **Slug** : `djinn_soleil_noir`   **Catégorie** : volant
- **Résumé** : Djinn violet flottant à queue en spirale dorée qui se termine par une gemme cyan. Tête = disque noir entouré d'une étoile dorée à 4 branches, deux cornes violettes, grandes ailes de plumes crème à filets dorés, bras-cornes levés au-dessus de la tête et bras inférieurs tendus vers l'avant. Écharpe crème sur les épaules, V doré avec gemme au poitrail, ceinture dorée.
- **Budget polygones** : ~1200 triangles cible ; ~1310 triangles avec les primitives de la liste (35 pièces)

## 2. Repère, échelle et conventions
- Unités Blender = mètres. Origine = centre du monstre **au sol** (plan z=0). Le monstre **regarde vers -Y** (vue Front Num1 = on voit son visage).
- X = droite (vue de face), Y = profondeur (avant = -Y), Z = haut. `pos` = centre de la pièce en coordonnées **monde** ; `size` = dimensions de la boîte englobante (X,Y,Z locaux) **avant** rotation ; `rot` = Euler XYZ en degrés (ordre Blender XYZ) autour du centre de la pièce.
- `mirror_x: true` ⇒ créer aussi la copie miroir (x → -x ; rot = [rx, -ry, -rz]) : ne PAS la modéliser à la main.
- Dimensions déclarées : L(X) 2.00 × P(Y) 1.00 × H(Z) 2.30 m — mesurées sur les pièces : 2.12 × 0.80 × 2.28 m (z min 0.63).
- Primitives (définies dans `primitives.py` du zip) : box, ico (icosphère facettée, `subdiv` 0 ou 1), cone/cylinder/crystal (`sides`), pyramid, wedge (rampe), triprism (triangle extrudé : épines/plumes/ailerons), octa, torus (`ring_ratio`). `taper` = échelle XY du haut relatif au bas (z local +). Ombrage plat, pas de lissage, pas de subsurf.

## 3. Silhouette par vue
- **Face (Num1)** : Tête noire centrale surmontée d'une étoile dorée, deux bras violets qui se redressent en arc et se terminent par un poing au-dessus des épaules ; ailes crème en éventail de chaque côté du torse, plus hautes que les épaules ; bras inférieurs écartés et mains mauves en avant ; queue dorée qui descend sous le torse et se termine par une gemme cyan.
- **Profil gauche (Ctrl+Num3, tête à droite)** : Torse compact avec la tête en avant-plan du disque, étoile dorée qui dépasse vers le haut et l'arrière ; bras levés en arc au-dessus de la tête ; ailes en plaques empilées derrière le torse, inclinées vers l'arrière ; queue en spirale qui descend vers l'arrière-bas, boucle dorée sous le ventre.
- **Dos (Ctrl+Num1)** : Déduit : masse violette du torse et des épaules, deux plaques d'ailes crème qui se superposent sur toute la hauteur, les deux bras levés forment un arc en U au-dessus du dos ; la queue dorée sort sous le bassin et remonte en spirale.
- **Dessus (Num7)** : Déduit : torse ovale violet, ailes qui s'étalent en éventail vers l'arrière (+Y) sur ±35°, bras levés vus en petits points à l'écart de l'axe, tête noire et étoile en avant (-Y) au centre.

## 4. Palette & matériaux
| id | nom | hex | finition | usage |
|---|---|---|---|---|
| `purple` | Violet djinn | `#4E2470` | matte | Corps, bras levés, cornes, cuisse |
| `purple_dark` | Violet sombre | `#2C1240` | matte | Cou, hanche |
| `black_disc` | Noir disque | `#0E0C12` | matte | Disque de la tête |
| `cream` | Crème plume | `#F3E3C3` | matte | Ailes, écharpe d'épaules |
| `gold` | Or | `#F0B42A` | metal | Étoile, ceinture, queue, anneau de tête |
| `gold_orange` | Or orangé | `#D9742A` | metal | Bracelets des bras |
| `wing_gold` | Or des plumes | `#C98A2B` | metal | Filets dorés sur les ailes |
| `hand_mauve` | Mauve paume | `#B7838E` | matte | Mains et doigts |
| `gem_cyan` | Gemme cyan | `#7FE9F2` | emissive | Gemme du poitrail et pointe de queue |

Règles matériaux : un matériau Principled par id de palette (nom `mat_<id>`), Base Color = hex (en sRGB), Roughness 0.85 (matte) / 0.35 (glossy) / 0.25 + Metallic 0.8 (metal), `emissive` = Emission même couleur, strength 2.0. Aucune texture image, aucun vertex color.

## 5. Pièces (ordre = ordre de construction ; parent avant enfant)
| # | id | nom | groupe | parent | primitive | opts | pos (x,y,z) | size (x,y,z) | rot (deg) | miroir | couleur | détail |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | `torso` | Torse | corps | — | ico | subdiv=1 | [0, 0, 1.6] | [0.72, 0.44, 0.82] | [0, 0, 0] | non | `purple` | Torse violet trapu, icosphère facettée ; racine de toute la hiérarchie. Centre à z=1.6. |
| 2 | `neck` | Cou | corps | `torso` | box | — | [0, 0, 2.1] | [0.22, 0.2, 0.22] | [0, 0, 0] | non | `purple_dark` | Court cou sombre qui relie le torse au disque de la tête. |
| 3 | `head_disc` | Disque de tête | tete | `neck` | cylinder | sides=12 | [0, -0.22, 2.24] | [0.26, 0.26, 0.08] | [90, 0, 0] | non | `black_disc` | Disque noir plat, diamètre 0.26 m, axe dirigé vers -Y (face au spectateur). Il occupe presque toute la tête. |
| 4 | `head_ring` | Anneau de tête | tete | `head_disc` | torus | sides=12, ring_ratio=0.2 | [0, -0.24, 2.24] | [0.3, 0.3, 0.05] | [90, 0, 0] | non | `gold` | Fin anneau doré qui cercle le disque noir et sert de base à l'étoile. |
| 5 | `star_top` | Rayon d'étoile haut | tete | `head_disc` | cone | sides=4 | [0, -0.24, 2.5] | [0.08, 0.08, 0.34] | [0, 0, 0] | non | `gold` | Rayon principal de l'étoile, pointe vers le haut, la plus haute pièce de la tête (sommet vers z=2.67). |
| 6 | `star_side` | Rayon d'étoile latéral | tete | `head_disc` | cone | sides=4 | [0.22, -0.24, 2.24] | [0.07, 0.07, 0.3] | [0, 90, 0] | oui | `gold` | Rayon horizontal, pointe vers +X ; copie miroir à gauche. |
| 7 | `star_diag` | Rayon d'étoile diagonal | tete | `head_disc` | cone | sides=4 | [0.17, -0.24, 2.42] | [0.06, 0.06, 0.26] | [0, 45, 0] | oui | `gold` | Rayon à 45° entre le haut et le côté, plus court que les rayons principaux ; copie miroir. |
| 8 | `horn_head` | Corne de tête | tete | `neck` | cone | sides=5 | [0.2, -0.02, 2.3] | [0.12, 0.12, 0.42] | [0, 30, 0] | oui | `purple` | Corne violette pyramidale qui part du cou et s'incline vers le haut et l'extérieur (+30° en Y) ; copie miroir. |
| 9 | `chest_sash` | Écharpe d'épaules | corps | `torso` | box | — | [0, -0.2, 1.96] | [0.62, 0.14, 0.14] | [0, 0, 0] | non | `cream` | Bande crème horizontale au sommet du torse, qui barre les épaules juste sous le cou. |
| 10 | `v_gold` | Branche du V doré | ceinture | `torso` | box | — | [0.15, -0.24, 1.7] | [0.36, 0.06, 0.12] | [0, -35, 0] | oui | `gold` | Bande dorée qui monte en V depuis le poitrail vers les épaules ; l'apex est en bas au centre (copie miroir). |
| 11 | `chest_gem` | Gemme du poitrail | ceinture | `torso` | octa | — | [0, -0.27, 1.66] | [0.16, 0.08, 0.22] | [0, 0, 0] | non | `gem_cyan` | Petit octaèdre cyan émissif posé à l'apex du V doré. |
| 12 | `belt_gold` | Ceinture dorée | ceinture | `torso` | box | — | [0, -0.2, 1.3] | [0.7, 0.3, 0.1] | [0, 0, 0] | non | `gold` | Ceinture dorée horizontale au bas du torse, juste au-dessus de la hanche. |
| 13 | `hip` | Hanche | corps | `torso` | ico | subdiv=1 | [0.1, 0.05, 1.15] | [0.26, 0.26, 0.26] | [0, 0, 0] | non | `purple_dark` | Petit bloc sombre sous le torse, point de départ de la queue. |
| 14 | `leg_hip` | Cuisse | corps | `hip` | box | — | [0.2, 0, 1.1] | [0.2, 0.2, 0.26] | [0, -20, 0] | non | `purple` | Cuisse violette qui part de la hanche vers la droite de l'image (+X) et se prolonge en queue. |
| 15 | `tail_seg1` | Queue segment 1 | queue | `hip` | box | — | [0.22, 0, 1.1] | [0.26, 0.16, 0.14] | [0, 29, 0] | non | `gold` | Premier segment doré de la spirale, incliné d'environ 29° vers le bas et la droite. |
| 16 | `tail_seg2` | Queue segment 2 | queue | `tail_seg1` | box | — | [0.36, 0, 1] | [0.2, 0.16, 0.14] | [0, 45, 0] | non | `gold` | Coude de la spirale, pivoté de 45° : la boucle la plus à droite de l'image. |
| 17 | `tail_seg3` | Queue segment 3 | queue | `tail_seg2` | box | — | [0.225, 0, 0.865] | [0.4, 0.15, 0.14] | [0, 154, 0] | non | `gold` | Segment qui revient vers la gauche sous la boucle, presque horizontal (154° en Y). |
| 18 | `tail_seg4` | Queue segment 4 | queue | `tail_seg3` | box | — | [-0.025, 0, 0.75] | [0.14, 0.14, 0.14] | [0, 158, 0] | non | `gold` | Dernier segment doré, légèrement remonté vers la pointe. |
| 19 | `tail_tip_gem` | Pointe de queue | queue | `tail_seg4` | octa | — | [-0.13, 0, 0.72] | [0.14, 0.1, 0.18] | [0, 0, 0] | non | `gem_cyan` | Gemme cyan émissive au bout de la queue, taille d'un petit diamant. |
| 20 | `shoulder` | Épaule | bras | `torso` | ico | subdiv=1 | [0.36, 0, 1.9] | [0.3, 0.3, 0.3] | [0, 0, 0] | oui | `purple` | Articulation d'épaule, icosphère facettée (copie miroir à gauche). |
| 21 | `arm_up` | Bras levé | bras | `shoulder` | box | — | [0.48, 0, 2.22] | [0.18, 0.22, 0.62] | [0, 18, 0] | oui | `purple` | Bras violet qui monte de l'épaule vers le haut, incliné de 18° vers l'extérieur ; copie miroir. |
| 22 | `arm_up_wrap` | Bague du bras levé | bras | `arm_up` | box | — | [0.5, -0.12, 2] | [0.2, 0.04, 0.12] | [0, 0, 0] | oui | `gold_orange` | Bande orangée sur la face avant du bras, juste au-dessus de l'épaule ; copie miroir. |
| 23 | `forearm_up` | Avant-bras levé | bras | `arm_up` | box | — | [0.6, 0, 2.6] | [0.17, 0.2, 0.4] | [0, 25, 0] | oui | `purple` | Partie haute du bras qui se recourbe vers l'extérieur (+25° en Y), comme une corne ; copie miroir. |
| 24 | `fist_up` | Poing haut | bras | `forearm_up` | ico | subdiv=1 | [0.62, -0.02, 2.8] | [0.24, 0.22, 0.22] | [0, 0, 0] | oui | `purple` | Extrémité facettée du bras levé, au-dessus de l'épaule ; copie miroir. |
| 25 | `arm_low` | Bras inférieur | bras | `torso` | box | — | [0.6, -0.12, 1.62] | [0.4, 0.18, 0.16] | [0, 15, 0] | oui | `purple` | Bras bas qui part du flanc et s'avance vers l'extérieur (+15° en Y, légèrement descendant) ; copie miroir. |
| 26 | `arm_low_cuff` | Bracelet du bras inférieur | bras | `arm_low` | box | — | [0.76, -0.12, 1.56] | [0.07, 0.24, 0.22] | [0, 15, 0] | oui | `gold_orange` | Bracelet orangé au poignet, à l'extrémité du bras bas ; copie miroir. |
| 27 | `hand_low` | Main basse | mains | `arm_low` | ico | subdiv=1 | [0.92, -0.18, 1.5] | [0.24, 0.22, 0.2] | [0, 0, 0] | oui | `hand_mauve` | Paume mauve facettée, ouverte vers le haut ; copie miroir. |
| 28 | `finger_low` | Doigts de la main basse | mains | `hand_low` | cone | sides=4 | [0.98, -0.36, 1.44] | [0.06, 0.06, 0.2] | [80, 0, 0] | oui | `hand_mauve` | Doigts coniques dirigés vers l'avant (-Y) et légèrement vers le haut (rot x=80) ; copie miroir. |
| 29 | `wing_f1` | Plume d'aile 1 | ailes | `torso` | box | — | [0.62, 0.12, 1.72] | [0.44, 0.05, 0.22] | [0, -20, 0] | oui | `cream` | Plaque crème basse, la plus proche du torse, inclinée de 20° vers le haut à l'extérieur (copie miroir). |
| 30 | `wing_f2` | Plume d'aile 2 | ailes | `torso` | box | — | [0.66, 0.18, 2] | [0.46, 0.05, 0.24] | [0, -26, 0] | oui | `cream` | Deuxième plaque, légèrement plus reculée (+Y) et plus longue ; copie miroir. |
| 31 | `wing_f3` | Plume d'aile 3 | ailes | `torso` | box | — | [0.66, 0.26, 2.3] | [0.44, 0.05, 0.22] | [0, -32, 0] | oui | `cream` | Troisième plaque au milieu de l'aile, plus haute que la précédente ; copie miroir. |
| 32 | `wing_f4` | Plume d'aile 4 | ailes | `torso` | box | — | [0.56, 0.32, 2.56] | [0.4, 0.05, 0.2] | [0, -40, 0] | oui | `cream` | Plume haute, la plus reculée (+Y) ; elle dépasse les épaules de 0.2 m. Copie miroir. |
| 33 | `wing_f5` | Plume d'aile 5 | ailes | `torso` | box | — | [0.85, 0.2, 1.42] | [0.4, 0.05, 0.2] | [0, -8, 0] | oui | `cream` | Plume basse qui déborde sous le bras bas, presque horizontale ; copie miroir. |
| 34 | `wing_line_1` | Filet doré aile 1 | ailes | `wing_f1` | box | — | [0.64, 0.085, 1.74] | [0.36, 0.02, 0.03] | [0, -20, 0] | oui | `wing_gold` | Fin filet doré sur la face avant de la plume 1 (copie miroir). |
| 35 | `wing_line_2` | Filet doré aile 2 | ailes | `wing_f2` | box | — | [0.66, 0.165, 2] | [0.36, 0.02, 0.03] | [0, -26, 0] | oui | `wing_gold` | Fin filet doré sur la face avant de la plume 2, à la même inclinaison (copie miroir). |

## 6. Étapes de construction (dans l'ordre)
1. Préparer la scène : unités métriques, grille 0.5 m, caméra orthographique Front (Num1). Créer une collection `monster_04_djinn_soleil_noir`. Importer `reference.jpg` comme image de fond (Front) uniquement pour contrôle visuel. Créer les 9 matériaux de la palette (`mat_purple`, `mat_purple_dark`, `mat_black_disc`, `mat_cream`, `mat_gold`, `mat_gold_orange`, `mat_wing_gold`, `mat_hand_mauve`, `mat_gem_cyan`) avant tout objet.
2. Créer `torso` (icosphère subdiv 1, 0.72×0.44×0.82 centrée en (0,0,1.6)). Appliquer l'échelle (Ctrl+A) ; shading Flat. C'est la racine : tous les autres objets seront parentés (Ctrl+P, Keep Transform) à leur `parent` du tableau. Ajouter `neck` (boîte sombre 0.22×0.2×0.22 à z=2.1) et `hip` (icosphère sombre 0.26 à (0.1,0.05,1.15)).
3. Poser `chest_sash` (boîte crème 0.62×0.14×0.14 à z=1.96, sous le cou) puis `belt_gold` (boîte dorée 0.7×0.3×0.1 à z=1.3, ceinture du bas du torse). Les deux pièces sont parentées à `torso`.
4. Poser le V doré : `v_gold` (boîte 0.36×0.06×0.12, rot [0,-35,0], x=+0.15 puis copie miroir en x=-0.15) et la gemme `chest_gem` (octaèdre cyan émissif 0.16×0.08×0.22 à l'apex (0,-0.27,1.66)).
5. Construire la tête : `head_disc` (cylindre 12 côtés 0.26×0.26×0.08, rot [90,0,0], centre (0,-0.22,2.24), noir) puis son anneau `head_ring` (tore ring_ratio 0.2, 0.3×0.3×0.05, rot [90,0,0], doré).
6. Étoile de la tête : `star_top` (cône 4 côtés doré à (0,-0.24,2.5), pointe vers +Z), `star_side` (cône 4 côtés, rot [0,90,0], x=+0.22 puis copie miroir) et `star_diag` (cône 4 côtés, rot [0,45,0], x=+0.17, z=2.42, puis copie miroir).
7. Cornes de tête : `horn_head` (cône 5 côtés violet 0.12×0.12×0.42, rot [0,30,0], x=+0.2, z=2.3) puis sa copie miroir. Elles partent du cou et s'écartent du disque.
8. Queue, partie haute : `leg_hip` (boîte violette 0.2×0.2×0.26, rot [0,-20,0], centre (0.2,0,1.1)) puis `tail_seg1` (boîte dorée 0.26×0.16×0.14, rot [0,29,0], centre (0.22,0,1.1)) et `tail_seg2` (boîte dorée 0.2×0.16×0.14, rot [0,45,0], centre (0.36,0,1.0)).
9. Queue, boucle basse : `tail_seg3` (boîte dorée 0.4×0.15×0.14, rot [0,154,0], centre (0.225,0,0.865)) puis `tail_seg4` (boîte dorée 0.14×0.14×0.14, rot [0,158,0], centre (-0.025,0,0.75)). Vérifier que la boucle ne touche pas le sol : sa base la plus basse doit rester au-dessus de z=0.6.
10. Pointe de la queue : `tail_tip_gem` (octaèdre cyan émissif 0.14×0.1×0.18 à (-0.13,0,0.72)), parentée à `tail_seg4`. Elle doit dépasser l'extrémité de `tail_seg4` d'environ 2 cm, pas plus.
11. Bras levés, partie basse : `shoulder` (icosphère violette 0.3 à (0.36,0,1.9), copie miroir), puis `arm_up` (boîte violette 0.18×0.22×0.62, rot [0,18,0], centre (0.48,0,2.22)) et sa bague `arm_up_wrap` (boîte orangée 0.2×0.04×0.12 sur la face avant, en (0.5,-0.12,2.0)).
12. Bras levés, partie haute : `forearm_up` (boîte violette 0.17×0.2×0.4, rot [0,25,0], centre (0.6,0,2.6)) puis `fist_up` (icosphère 0.24×0.22×0.22 au poing (0.62,-0.02,2.8)). Côté +X d'abord, puis copie miroir. Les poings doivent culminer vers z=2.9.
13. Bras inférieurs : `arm_low` (boîte violette 0.5×0.2×0.18, rot [0,15,0], centre (0.6,-0.12,1.62)) puis son bracelet `arm_low_cuff` (boîte orangée 0.07×0.24×0.22, rot [0,15,0], en (0.76,-0.12,1.56)). Les deux sont en miroir X.
14. Mains et doigts : `hand_low` (icosphère mauve 0.24×0.22×0.2 à (0.92,-0.18,1.5)) puis `finger_low` (cône 4 côtés mauve 0.06×0.06×0.2, rot [80,0,0], en (0.98,-0.36,1.44)). Vérifier que la main reste au-dessus de z=1.4 et qu'elle dépasse vers l'avant.
15. Plumes d'aile, bas et milieu : `wing_f1` (boîte crème 0.58×0.05×0.26, rot [0,-20,0], centre (0.62,0.12,1.72)), `wing_f2` (0.62×0.05×0.28, rot [0,-26,0], centre (0.66,0.18,2.0)) et `wing_f3` (0.58×0.05×0.26, rot [0,-32,0], centre (0.66,0.26,2.3)). Toutes en miroir X, parentées à `torso`.
16. Plumes d'aile, haut et bas : `wing_f4` (boîte crème 0.46×0.05×0.22, rot [0,-40,0], centre (0.56,0.32,2.56)) et `wing_f5` (boîte crème 0.52×0.05×0.22, rot [0,-8,0], centre (0.85,0.2,1.42)). Empilées, elles forment un éventail qui s'élève vers l'arrière.
17. Filets dorés : `wing_line_1` (boîte 0.5×0.02×0.03, rot [0,-20,0], en (0.64,0.085,1.74)) collée sur la face avant de `wing_f1`, puis `wing_line_2` (boîte 0.5×0.02×0.03, rot [0,-26,0], en (0.66,0.165,2.0)) sur `wing_f2`. Chacune dépasse la plume de 1 à 2 mm seulement. Copies miroir.
18. Contrôle d'ensemble : comparer Front, Profil gauche et Dessus à la fiche (superposer les vues), vérifier que tout est en shading Flat, appliquer échelles et rotations (Ctrl+A), vérifier les normales (Shift+N), nommer chaque objet exactement par son id (suffixe `.L`/`.R` pour les miroirs) et hiérarchiser selon la colonne `parent`. Vérifier que la tête reste la pièce la plus haute après les poings.

## 7. Contraintes et règles à respecter
- Style low-poly facetté : ombrage Flat partout, aucun modificateur Subdivision, aucun Smooth shading, aucune texture image.
- Toutes les formes sont composées des 10 primitives de `primitives.py` (ico, box, cone, cylinder, pyramid, crystal, wedge, triprism, torus, octa) : ne pas sculpter, ne pas ajouter de détail au-delà de la liste.
- Le monstre regarde vers -Y, centré en X=0 ; symétrie parfaite en X pour toutes les pièces marquées `mirror_x`. La queue n'est pas symétrique et reste du côté +X.
- Respecter les couleurs hex de la palette à l'identique ; un matériau par couleur, partagé entre tous les objets.
- Les éléments émissifs (gemme du poitrail et pointe de queue) utilisent Emission (strength 2.0), pas de lumière de scène.
- Le monstre flotte : la pointe de queue la plus basse est à z≈0.6 m, et le poing le plus haut à z≈2.9 m ; aucune pièce ne touche le sol (z=0).
- Le disque de tête (`head_disc`) est la pièce centrale la plus contrastée : noir mat, aucun reflet, et son diamètre (0.26 m) donne la référence de toutes les autres proportions de la tête.
- Les ailes sont des plaques plates empilées : écart de 0.06 à 0.08 m en Z entre deux plumes successives, jamais de plumes qui se coupent à angle droit.
- Les deux bras levés forment un arc en U : l'épaule est à z≈1.9 et le poing à z≈2.8, soit environ 0.9 m d'élévation au-dessus de l'épaule.
- Budget : ≤ 1200 triangles au total ; une icosphère = subdiv 1 maximum ; aucun cylindre en dehors de `head_disc` et `head_ring`.
- Chaque objet porte le nom de son `id` de pièce ; hiérarchie conforme à la colonne `parent`.
- Livrer le modèle avec origine au sol (0,0,0), rotation et échelle appliquées (Ctrl+A) sur tous les objets, mais le centre du monstre reste à z≈1.6 (flottant).

## 8. Pose, rig et animation
- **Pose de référence (celle de la capture)** : Pose statique face caméra : bras levés en arc, bras inférieurs écartés et mains ouvertes vers l'avant, plumes déployées, queue en boucle dorée sous le ventre.
- **Idle** : Flottement : tout le corps (`torso` et enfants) ±0.05 m en Z sur 2.4 s ; étoile (`star_top`, `star_side`, `star_diag`) qui tourne lentement de ±6° autour de Y ; queue (`tail_seg1` à `tail_tip_gem`) qui ondule ±4° avec 0.3 s de décalage entre segments.
- **Attaque / action** : Les deux bras levés (`arm_up`, `forearm_up`, `fist_up`) s'écartent de 15° en Y en 0.2 s ; les ailes (`wing_f1` à `wing_f5`) s'ouvrent de 10° en Y ; gemmes (`chest_gem`, `tail_tip_gem`) passent en émission 2 → 6.

## 9. Éléments flottants et effets visuels
- Aucun objet flottant au sens strict ; option VFX (moteur de jeu, pas Blender) : une faible ombre diffuse au sol sous la queue pour matérialiser la hauteur, et de petites étincelles dorées autour de l'étoile.

## 10. Pièges fréquents
- Oublier que `size` est donné AVANT rotation : pour les rayons de l'étoile, ne pas échanger X et Z après avoir tourné un cône (rot [0,90,0] pour pointer vers +X).
- Copies miroir : ne pas simplement mettre l'échelle X à -1 sans recalculer les normales ; utiliser la formule rot = [rx,-ry,-rz].
- Les plumes ne sont PAS des cônes : ce sont des plaques plates, leur face avant est la surface visible. Une plume orientée à l'envers apparaît comme un trait noir.
- Le disque de tête doit rester noir mat : l'étoile est dorée, mais ce n'est pas l'étoile qui doit paraître brillante. Ne pas mettre `black_disc` en métal.
- La queue est une chaîne de boîtes dorées : si les segments sont désalignés, elle paraît cassée. Les rot Y des segments 2 et 3 (45° et 154°) doivent suivre le chemin décrit dans `detail`.

## 11. Checklist de validation (comparer au rendu Front / Profil / Dessus de la fiche)
- [ ] Vue Front : l'étoile dorée est centrée au-dessus du disque noir, à 4 branches visibles (haut, deux côtés, diagonales).
- [ ] Vue Front : les deux bras violets se recourbent au-dessus des épaules et se terminent par un poing ; les poings dépassent la tête.
- [ ] Vue Front : les ailes crème forment un éventail symétrique de chaque côté du torse, plus hautes que les épaules.
- [ ] Vue Front : le V doré part des épaules et converge vers la gemme cyan du poitrail.
- [ ] Vue Profil : la queue descend sous le torse en spirale, et sa pointe cyan est la pièce la plus basse.
- [ ] Vue Profil : les plumes d'aile sont inclinées vers l'arrière (+Y) et s'étagent du bas vers le haut.
- [ ] Vue Dessus : les ailes s'étalent en éventail vers l'arrière, les bras levés restent sur l'axe X.
- [ ] Palette identique à la fiche : 9 matériaux, 2 émissifs (cyan), 4 métaux (or, or orangé, or des plumes, et noir mat non métallique).
- [ ] Shading Flat, 0 modificateur, ≤ 1200 triangles, noms d'objets = ids.
