# Fiche 28 — Crocodile violet à herbe

![fiche](fiche.png)

> Source : capture `reference.jpg` (modèle low-poly style Roblox). Données machine : `spec.json` (mêmes valeurs que ce document).

## 1. Identité
- **Slug** : `crocodile_violet_herbe`   **Catégorie** : quadrupede
- **Résumé** : Crocodile-tortue violet trapu et bas sur pattes courtes, gueule large à dents blanches visibles, yeux blancs lumineux. Crête dorsale de brins d'herbe : tufs orange dressés sur la tête et le cou, brins verts couchés vers l'arrière. Queue longue et aplatie à lamelles dorsales en dents de scie.
- **Budget polygones** : ~1500 triangles cible ; ~706 triangles avec les primitives de la liste (44 pièces)

## 2. Repère, échelle et conventions
- Unités Blender = mètres. Origine = centre du monstre **au sol** (plan z=0). Le monstre **regarde vers -Y** (vue Front Num1 = on voit son visage).
- X = droite (vue de face), Y = profondeur (avant = -Y), Z = haut. `pos` = centre de la pièce en coordonnées **monde** ; `size` = dimensions de la boîte englobante (X,Y,Z locaux) **avant** rotation ; `rot` = Euler XYZ en degrés (ordre Blender XYZ) autour du centre de la pièce.
- `mirror_x: true` ⇒ créer aussi la copie miroir (x → -x ; rot = [rx, -ry, -rz]) : ne PAS la modéliser à la main.
- Dimensions déclarées : L(X) 1.40 × P(Y) 3.60 × H(Z) 1.60 m — mesurées sur les pièces : 1.24 × 3.59 × 1.47 m (z min 0.00).
- Primitives (définies dans `primitives.py` du zip) : box, ico (icosphère facettée, `subdiv` 0 ou 1), cone/cylinder/crystal (`sides`), pyramid, wedge (rampe), triprism (triangle extrudé : épines/plumes/ailerons), octa, torus (`ring_ratio`). `taper` = échelle XY du haut relatif au bas (z local +). Ombrage plat, pas de lissage, pas de subsurf.

## 3. Silhouette par vue
- **Face (Num1)** : Corps large et bas, tête élargie en trapèze avec gueule plate qui occupe environ 60 % de la largeur de la tête ; deux yeux blancs sous un bourrelet sombre ; tufs orange dressés au sommet de la tête, écartés symétriquement ; pattes avant courtes et écartées, pieds plats avec trois griffes blanches chacun.
- **Profil gauche (Ctrl+Num3, tête à droite)** : Corps bas (dos à environ 0,9 m du sol), tête avancée vers -Y, mâchoire inférieure pâle ouverte d'environ 12°, crête de brins verts qui descend du cou vers la queue, queue qui se relève légèrement à partir de la hanche et se termine en pointe.
- **Dos (Ctrl+Num1)** : Déduit : dos violet à quatre plaques superposées, crête de brins verts et orange sur toute la ligne dorsale, queue large à trois ou quatre lamelles en dents de scie qui décroissent vers la pointe.
- **Dessus (Num7)** : Ovale aplati, plus large à l'arrière des épaules qu'au museau ; tête en trapèze avec museau fin à l'avant (-Y) ; crête d'herbe centrée ; queue visible comme une pointe aplatie vers +Y ; pattes arrière dépassant légèrement de chaque côté.

## 4. Palette & matériaux
| id | nom | hex | finition | usage |
|---|---|---|---|---|
| `hide_purple` | Violet écaille | `#6A3D8F` | matte | Corps, tête, pattes avant et arrière |
| `hide_dark` | Violet nuit | `#3F2259` | matte | Ombres, sourcils, pieds, queue, flancs |
| `hide_light` | Violet clair | `#8C5FB0` | matte | Plaques dorsales, lamelles de la queue, épines |
| `belly` | Ventre brun gris | `#5A4B52` | matte | Dessous du corps |
| `jaw_pale` | Mâchoire rose pâle | `#D8BCC4` | matte | Mâchoire inférieure |
| `mouth_red` | Intérieur gueule | `#8E2A4A` | matte | Plaque de gueule entre museau et mâchoire |
| `tooth_white` | Blanc dent | `#F4F1EA` | matte | Dents et griffes |
| `eye_white` | Blanc œil lumineux | `#F2F6FF` | emissive | Yeux |
| `pupil` | Pupille noire | `#140C1C` | matte | Pupilles |
| `grass_green` | Herbe verte | `#8DC43A` | matte | Brins d'herbe couchés sur le dos |
| `grass_orange` | Herbe orange | `#E9A23B` | matte | Tufs dressés sur la tête et le cou |

Règles matériaux : un matériau Principled par id de palette (nom `mat_<id>`), Base Color = hex (en sRGB), Roughness 0.85 (matte) / 0.35 (glossy) / 0.25 + Metallic 0.8 (metal), `emissive` = Emission même couleur, strength 2.0. Aucune texture image, aucun vertex color.

## 5. Pièces (ordre = ordre de construction ; parent avant enfant)
| # | id | nom | groupe | parent | primitive | opts | pos (x,y,z) | size (x,y,z) | rot (deg) | miroir | couleur | détail |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | `body_core` | Corps central | corps | — | ico | subdiv=1 | [0, 0.2, 0.5] | [1.1, 1.2, 0.6] | [0, 0, 0] | non | `hide_purple` | Masse du tronc, icosphère facettée aplatie et allongée sur Y : racine de toute la hiérarchie. Dessus à environ 0,9 m. |
| 2 | `belly` | Ventre | corps | `body_core` | box | — | [0, 0.1, 0.24] | [0.8, 1.1, 0.22] | [0, 0, 0] | non | `belly` | Plaque brun gris qui dépasse sous le tronc de 5 cm ; le ventre reste visible en vue de face entre les pattes. |
| 3 | `plate_d1` | Plaque dorsale 1 | pelage | `body_core` | box | — | [0, -0.25, 0.95] | [0.55, 0.3, 0.1] | [-8, 0, 0] | non | `hide_light` | Plaque fine posée sur le dos, légèrement inclinée vers l'arrière, premier élément de la carapace. |
| 4 | `plate_d2` | Plaque dorsale 2 | pelage | `body_core` | box | — | [0, 0.1, 0.98] | [0.6, 0.32, 0.1] | [-6, 0, 0] | non | `hide_light` | Plaque la plus large du dos, au-dessus du centre du corps. |
| 5 | `plate_d3` | Plaque dorsale 3 | pelage | `body_core` | box | — | [0, 0.45, 0.94] | [0.56, 0.3, 0.1] | [-6, 0, 0] | non | `hide_light` | Plaque qui recouvre l'arrière de la plaque 2 ; même inclinaison. |
| 6 | `plate_d4` | Plaque dorsale 4 | pelage | `body_core` | box | — | [0, 0.78, 0.85] | [0.46, 0.26, 0.1] | [-6, 0, 0] | non | `hide_light` | Dernière plaque avant la hanche, plus petite et plus basse. |
| 7 | `tail_base` | Base de queue | queue | `body_core` | cone | sides=6 | [0, 1.25, 0.62] | [0.4, 0.3, 1.2] | [-80, 0, 0] | non | `hide_dark` | Cône 6 côtés, base large dans la hanche, pointe vers +Y et relevée de 10° ; longueur de queue environ 1,2 m. |
| 8 | `tail_fin_1` | Lamelle de queue 1 | queue | `tail_base` | triprism | — | [0, 0.95, 0.84] | [0.08, 0.26, 0.28] | [0, 0, 0] | non | `hide_light` | Lamelle triangulaire dressée sur le dessus de la queue, la plus haute, près de la hanche. |
| 9 | `tail_fin_2` | Lamelle de queue 2 | queue | `tail_base` | triprism | — | [0, 1.2, 0.86] | [0.07, 0.24, 0.24] | [0, 0, 0] | non | `hide_light` | Deuxième lamelle, 20 % plus basse que la première. |
| 10 | `tail_fin_3` | Lamelle de queue 3 | queue | `tail_base` | triprism | — | [0, 1.45, 0.8] | [0.06, 0.2, 0.18] | [0, 0, 0] | non | `hide_light` | Troisième lamelle, réduite de moitié par rapport à la première. |
| 11 | `tail_fin_4` | Lamelle de queue 4 | queue | `tail_base` | triprism | — | [0, 1.65, 0.8] | [0.05, 0.16, 0.14] | [0, 0, 0] | non | `hide_light` | Dernière petite lamelle vers la pointe de la queue. |
| 12 | `head_c` | Tête | tete | `body_core` | ico | subdiv=1 | [0, -0.9, 0.6] | [0.9, 0.85, 0.5] | [0, 0, 0] | non | `hide_purple` | Tête large et plate, icosphère facettée ; sommet à 0,85 m, légèrement plus basse que le dos. |
| 13 | `snout_c` | Museau | tete | `head_c` | box | taper=0.8 | [0, -1.45, 0.5] | [0.62, 0.6, 0.28] | [0, 0, 0] | non | `hide_purple` | Museau en tronc de pyramide, rétréci de 20 % vers l'avant (-Y) ; le bout du museau est à y = -1,75. |
| 14 | `jaw_c` | Mâchoire inférieure | tete | `head_c` | box | — | [0, -1.38, 0.3] | [0.56, 0.62, 0.1] | [12, 0, 0] | non | `jaw_pale` | Mâchoire basse pâle, basculée de 12° pour que l'avant descende : gueule entrouverte. |
| 15 | `mouth_c` | Plaque de gueule | tete | `head_c` | box | — | [0, -1.3, 0.37] | [0.46, 0.46, 0.04] | [0, 0, 0] | non | `mouth_red` | Plaque rouge sombre entre le museau et la mâchoire, visible seulement par la fente de la gueule. |
| 16 | `tooth_u1` | Dent haute 1 | dents | `snout_c` | cone | sides=4 | [0.2, -1.55, 0.36] | [0.06, 0.06, 0.14] | [180, 0, 0] | oui | `tooth_white` | Dent blanche qui pend du museau, pointe vers le bas (rot x=180) ; copie miroir. |
| 17 | `tooth_u2` | Dent haute 2 | dents | `snout_c` | cone | sides=4 | [0.36, -1.32, 0.36] | [0.06, 0.06, 0.14] | [180, 0, 0] | oui | `tooth_white` | Deuxième dent haute, plus en arrière, même orientation. |
| 18 | `tooth_u3` | Dent haute 3 | dents | `head_c` | cone | sides=4 | [0.46, -1.08, 0.38] | [0.05, 0.05, 0.12] | [180, 0, 0] | oui | `tooth_white` | Plus petite dent du fond de gueule, pointe vers le bas. |
| 19 | `tooth_l1` | Dent basse 1 | dents | `jaw_c` | cone | sides=4 | [0.2, -1.5, 0.28] | [0.06, 0.06, 0.13] | [0, 0, 0] | oui | `tooth_white` | Dent blanche qui monte de la mâchoire, pointe vers le haut ; elle s'intercale avec les dents hautes. |
| 20 | `tooth_l2` | Dent basse 2 | dents | `jaw_c` | cone | sides=4 | [0.34, -1.24, 0.3] | [0.05, 0.05, 0.12] | [0, 0, 0] | oui | `tooth_white` | Deuxième dent basse, vers le fond de la gueule. |
| 21 | `tooth_front` | Dent centrale | dents | `snout_c` | cone | sides=4 | [0, -1.7, 0.34] | [0.06, 0.06, 0.14] | [180, 0, 0] | non | `tooth_white` | Dent centrale du bout du museau, pointe vers le bas, non miroitée. |
| 22 | `brow_ridge` | Bourrelet sourcilier | tete | `head_c` | box | — | [0.3, -1, 0.98] | [0.3, 0.42, 0.1] | [0, 0, -10] | oui | `hide_dark` | Bourrelet sombre au-dessus de l'œil, donne l'expression renfrognée ; copie miroir. |
| 23 | `eye_w` | Œil | tete | `head_c` | box | — | [0.3, -1.05, 0.86] | [0.16, 0.12, 0.1] | [0, 0, 0] | oui | `eye_white` | Œil blanc lumineux posé sur le haut de la tête, sous le bourrelet ; copie miroir. |
| 24 | `pupil` | Pupille | tete | `eye_w` | box | — | [0.3, -1.12, 0.86] | [0.06, 0.04, 0.09] | [0, 0, 0] | oui | `pupil` | Petite pupille noire collée sur l'avant de l'œil ; copie miroir. |
| 25 | `cheek_spike` | Épine de joue | tete | `head_c` | cone | sides=4 | [0.48, -0.95, 0.45] | [0.08, 0.08, 0.2] | [0, 80, 0] | oui | `hide_light` | Petite pointe latérale sur la joue, dirigée vers l'extérieur (+X) ; copie miroir. |
| 26 | `grass_o1` | Tuf orange 1 | herbe | `head_c` | cone | sides=4 | [0.12, -0.8, 1.05] | [0.07, 0.07, 0.5] | [10, 0, 0] | oui | `grass_orange` | Brin orange dressé sur le sommet de la tête, légèrement incliné vers l'avant ; copie miroir. |
| 27 | `grass_o2` | Tuf orange 2 | herbe | `body_core` | cone | sides=4 | [0.2, -0.2, 0.95] | [0.06, 0.06, 0.42] | [-10, 0, 8] | oui | `grass_orange` | Brin orange sur le cou, dressé et incliné vers l'arrière ; copie miroir. |
| 28 | `grass_o3` | Tuf orange 3 | herbe | `body_core` | cone | sides=4 | [0, 0.05, 1.2] | [0.07, 0.07, 0.55] | [-12, 0, 0] | non | `grass_orange` | Brin orange central le plus haut du dos, au-dessus de la plaque 2. |
| 29 | `grass_o4` | Tuf orange 4 | herbe | `body_core` | cone | sides=4 | [0.28, 0.5, 1] | [0.06, 0.06, 0.46] | [-18, 0, -10] | oui | `grass_orange` | Brin orange vers le milieu du dos, incliné vers l'arrière ; copie miroir. |
| 30 | `grass_g1` | Brin vert 1 | herbe | `body_core` | cone | sides=4 | [0.3, 0.4, 1.02] | [0.05, 0.05, 0.6] | [-55, 0, 18] | oui | `grass_green` | Long brin vert couché vers l'arrière, qui part du dos et pointe vers +Y ; copie miroir. |
| 31 | `grass_g2` | Brin vert 2 | herbe | `body_core` | cone | sides=4 | [0.22, 0.8, 0.92] | [0.05, 0.05, 0.55] | [-60, 0, 15] | oui | `grass_green` | Brin vert plus bas, près de la hanche, couché à -60° ; copie miroir. |
| 32 | `grass_g3` | Brin vert 3 | herbe | `body_core` | cone | sides=4 | [0, 0.65, 1.12] | [0.05, 0.05, 0.5] | [-50, 0, 0] | non | `grass_green` | Brin vert central, couché sur la ligne dorsale. |
| 33 | `grass_g4` | Brin vert 4 | herbe | `body_core` | cone | sides=4 | [0, -0.35, 1.2] | [0.05, 0.05, 0.44] | [-20, 0, 0] | non | `grass_green` | Brin vert court au-dessus du cou, presque droit, à la jonction avec la tête. |
| 34 | `flank_spike` | Pointe de flanc | pelage | `body_core` | cone | sides=4 | [0.42, 0.05, 0.82] | [0.08, 0.08, 0.2] | [0, 80, 0] | oui | `hide_dark` | Pointe courte sur le flanc, dirigée vers l'extérieur (+X) ; copie miroir. |
| 35 | `fl_leg` | Patte avant | pattes | `body_core` | box | taper=0.85 | [0.42, -0.5, 0.25] | [0.3, 0.34, 0.5] | [0, 0, 0] | oui | `hide_purple` | Patte courte et trapue, légèrement conique (haut 15 % plus étroit), descend du corps au sol ; copie miroir. |
| 36 | `fl_foot` | Pied avant | pattes | `fl_leg` | box | — | [0.42, -0.62, 0.07] | [0.36, 0.5, 0.14] | [0, 0, 0] | oui | `hide_dark` | Pied plat qui dépasse de 15 cm vers l'avant (-Y) ; copie miroir. |
| 37 | `fl_claw_o` | Griffe avant externe | pattes | `fl_foot` | cone | sides=4 | [0.58, -0.9, 0.07] | [0.05, 0.05, 0.16] | [90, 0, 0] | oui | `tooth_white` | Griffe blanche côté extérieur, pointe vers -Y (rot x=90) ; copie miroir. |
| 38 | `fl_claw_m` | Griffe avant centrale | pattes | `fl_foot` | cone | sides=4 | [0.42, -0.9, 0.07] | [0.05, 0.05, 0.18] | [90, 0, 0] | oui | `tooth_white` | Griffe centrale, la plus longue des trois (0,18 m contre 0,16 et 0,14). |
| 39 | `fl_claw_i` | Griffe avant interne | pattes | `fl_foot` | cone | sides=4 | [0.26, -0.86, 0.07] | [0.05, 0.05, 0.14] | [90, 0, 0] | oui | `tooth_white` | Griffe côté intérieur, la plus courte ; copie miroir. |
| 40 | `rl_leg` | Patte arrière | pattes | `body_core` | box | taper=0.85 | [0.44, 0.45, 0.25] | [0.3, 0.4, 0.5] | [0, 0, 0] | oui | `hide_purple` | Patte arrière un peu plus large que l'avant, conique (haut 15 % plus étroit) ; copie miroir. |
| 41 | `rl_foot` | Pied arrière | pattes | `rl_leg` | box | — | [0.44, 0.36, 0.07] | [0.36, 0.44, 0.14] | [0, 0, 0] | oui | `hide_dark` | Pied arrière plat, dépasse légèrement de l'arrière du corps ; copie miroir. |
| 42 | `rl_claw_o` | Griffe arrière externe | pattes | `rl_foot` | cone | sides=4 | [0.58, 0.64, 0.07] | [0.05, 0.05, 0.14] | [-90, 0, 0] | oui | `tooth_white` | Griffe blanche vers l'arrière (rot x=-90, pointe vers +Y) ; copie miroir. |
| 43 | `rl_claw_m` | Griffe arrière centrale | pattes | `rl_foot` | cone | sides=4 | [0.44, 0.66, 0.07] | [0.05, 0.05, 0.16] | [-90, 0, 0] | oui | `tooth_white` | Griffe arrière centrale, la plus longue ; copie miroir. |
| 44 | `rl_claw_i` | Griffe arrière interne | pattes | `rl_foot` | cone | sides=4 | [0.3, 0.64, 0.07] | [0.05, 0.05, 0.14] | [-90, 0, 0] | oui | `tooth_white` | Griffe arrière côté intérieur ; copie miroir. |

## 6. Étapes de construction (dans l'ordre)
1. Préparer la scène : unités métriques, grille 0.1 m, caméra orthographique Front (Num1). Créer une collection `monster_28_crocodile_violet_herbe`. Importer `reference.jpg` en fond (Front) uniquement pour le contrôle visuel. Créer les 11 matériaux de la palette (`hide_purple`, `hide_dark`, `hide_light`, `belly`, `jaw_pale`, `mouth_red`, `tooth_white`, `eye_white`, `pupil`, `grass_green`, `grass_orange`) avant tout objet ; `eye_white` en Emission strength 2.0.
2. Créer `body_core` (icosphère subdiv 1, échelle 0.95×1.2×0.7, centre (0,0.2,0.55)). Appliquer l'échelle (Ctrl+A) et mettre le shading Flat. C'est la racine : tous les autres objets seront parentés (Ctrl+P, Keep Transform) à leur `parent` du tableau.
3. Créer `belly` (boîte 0.8×1.1×0.22 au centre (0,0.1,0.24), couleur `belly`) puis les quatre plaques dorsales `plate_d1`, `plate_d2`, `plate_d3`, `plate_d4` (boîtes fines `hide_light`, inclinées de -6° à -8° sur X), de l'avant vers l'arrière, en les chevauchant légèrement.
4. Construire la queue : `tail_base` (cône 6 côtés, rot [-80,0,0], pointe vers +Y, base dans la hanche) puis les quatre lamelles `tail_fin_1`, `tail_fin_2`, `tail_fin_3`, `tail_fin_4` (prismes triangulaires `hide_light`, de plus en plus petites vers la pointe), toutes parentées à `tail_base`.
5. Construire la tête : `head_c` (icosphère subdiv 1, 0.9×0.85×0.5 à (0,-0.9,0.6)), puis `snout_c` (boîte taper 0.8 vers -Y, bout du museau à y=-1.75). Vérifier que le museau et la tête se recouvrent sans trou visible.
6. Mâchoire et gueule : `jaw_c` (boîte pâle `jaw_pale` basculée de 12° sur X pour que l'avant descende) et `mouth_c` (plaque `mouth_red` de 0.04 m d'épaisseur, entre museau et mâchoire, visible uniquement par la fente).
7. Dents hautes : `tooth_u1` et `tooth_u2` (cônes 4 côtés blancs, rot [180,0,0], pointe vers le bas, copies miroir sur `snout_c`), `tooth_u3` (plus petite, sur `head_c`) puis `tooth_front` (dent centrale du bout du museau, sans miroir).
8. Dents basses : `tooth_l1` et `tooth_l2` (cônes 4 côtés blancs, pointe vers le haut, copies miroir sur `jaw_c`). Elles doivent se placer entre les dents hautes sans les traverser : vérifier en vue de face que les deux rangées alternent.
9. Yeux et sourcils : `eye_w` (boîte émissive `eye_white` 0.16×0.12×0.1 à (0.3,-1.05,0.86)), `pupil` (petite boîte `pupil` parentée à `eye_w`, collée à l'avant), puis `brow_ridge` (bourrelet `hide_dark` incliné de -10° sur Z), chacun avec sa copie miroir.
10. Épines de joue : `cheek_spike` (cône 4 côtés `hide_light`, rot [0,80,0], dirigé vers +X, copie miroir sur `head_c`).
11. Tufs orange de la tête et du cou : `grass_o1` (sur le sommet de `head_c`, incliné de 10° vers l'avant), `grass_o2` (sur le cou, rot [-10,0,8], miroir), `grass_o3` (brin central le plus haut au-dessus de `plate_d2`), `grass_o4` (rot [-18,0,-10], miroir, milieu du dos).
12. Brins verts couchés : `grass_g1` (rot [-55,0,18], miroir), `grass_g2` (rot [-60,0,15], miroir, près de la hanche), `grass_g3` (rot [-50,0,0], ligne dorsale), `grass_g4` (rot [-20,0,0], court, à la jonction tête-cou). Tous `grass_green` et parentés à `body_core`.
13. Pointes de flanc : `flank_spike` (cône 4 côtés `hide_dark`, rot [0,80,0], posé sur le flanc à x=+0.42, copie miroir sur `body_core`).
14. Pattes avant : `fl_leg` (boîte taper 0.85 à (0.42,-0.5,0.25), côté +X puis copie miroir), `fl_foot` (boîte plate qui dépasse de 15 cm vers -Y, parentée à `fl_leg`). Vérifier que les pieds touchent exactement z=0.
15. Griffes avant : `fl_claw_o`, `fl_claw_m` et `fl_claw_i` (cônes 4 côtés blancs rot [90,0,0], pointe vers -Y, parentés à `fl_foot`). `fl_claw_m` (0.18) est plus longue que `fl_claw_o` (0.16) et `fl_claw_i` (0.14).
16. Pattes arrière : `rl_leg` (boîte taper 0.85 à (0.44,0.45,0.25), miroir), `rl_foot` (boîte plate parentée à `rl_leg`, dépasse légèrement de l'arrière), puis les griffes `rl_claw_o`, `rl_claw_m`, `rl_claw_i` (cônes blancs rot [-90,0,0], pointe vers +Y, parentées à `rl_foot`).
17. Contrôle d'ensemble : comparer Front, Profil gauche, Dessus et Dos à la fiche (superposer les vues). Vérifier que tout est en shading Flat, appliquer échelles et rotations (Ctrl+A), vérifier les normales (Shift+N), nommer chaque objet exactement par son id (suffixe `.L`/`.R` pour les miroirs) et hiérarchiser selon la colonne parent.

## 7. Contraintes et règles à respecter
- Style low-poly facetté : ombrage Flat partout, aucun modificateur Subdivision, aucun Smooth shading, aucune texture image.
- Toutes les formes sont composées des 10 primitives de `primitives.py` (ico, box, cone, cylinder, pyramid, crystal, wedge, triprism, torus, octa) : pas de sculpture, pas de détail supplémentaire.
- Le monstre regarde vers -Y, centré en X=0, pieds posés exactement sur z=0 ; symétrie parfaite en X pour toutes les pièces marquées `mirror_x`.
- Respecter les couleurs hex de la palette à l'identique ; un matériau par couleur, partagé entre tous les objets.
- L'élément émissif (yeux `eye_w`) utilise Emission strength 2.0, pas de lumière de scène.
- Les deux pattes avant sont à 0.84 m d'écart entre leurs centres (x=±0.42) ; les pattes arrière à x=±0.44 : la largeur totale hors griffes reste d'environ 1.4 m.
- La crête d'herbe orange (`grass_o1` à `grass_o4`) dépasse la ligne du dos d'au moins 0.4 m ; les brins verts (`grass_g1` à `grass_g4`) sont couchés vers +Y, jamais dressés plus haut que le sommet de la tête.
- La queue reste dans le plan médian (x=0) pour `tail_base` ; seules ses lamelles restent centrées. Les lamelles décroissent de 0.26 m à 0.16 m de haut.
- Les dents ne dépassent pas de la gueule de plus de 0.14 m ; les griffes ne dépassent pas de la patte de plus de 0.18 m.
- Budget : ≤ 1500 triangles au total ; une icosphère = subdiv 1 maximum (`body_core`, `head_c` seulement).
- Chaque objet porte le nom de son `id` de pièce ; hiérarchie conforme à la colonne `parent`.
- Livrer le modèle avec origine au sol (0,0,0) et rotation/échelle appliquées (Ctrl+A) sur tous les objets.

## 8. Pose, rig et animation
- **Pose de référence (celle de la capture)** : Pose neutre statique : crocodile posé sur ses quatre pattes, gueule entrouverte, tête basse vers -Y, queue détendue relevée à 10°.
- **Idle** : Respiration : `body_core` ±2 % en Z sur 1.6 s ; `grass_g1` à `grass_g4` oscillent de ±5° sur X en décalé de 0.2 s ; la queue (`tail_base`) bouge de ±3° sur Z.
- **Attaque / action** : `jaw_c` s'ouvre à +25° en 0.15 s, tête (`head_c`) avancée de 0.3 m vers -Y, `eye_w` pulse (émission 2 → 5), `grass_o1` à `grass_o4` se redressent de 15°.

## 9. Éléments flottants et effets visuels
- Aucun objet flottant. Option VFX (moteur de jeu, pas Blender) : une poussière brune au contact des pieds à chaque pas.

## 10. Pièges fréquents
- Oublier que `size` est donné AVANT rotation : pour pointer un cône vers -Y utiliser rot [90,0,0], pas un échange X/Z.
- Copies miroir : ne pas simplement mettre l'échelle X à -1 sans recalculer les normales ; utiliser la formule rot = [rx,-ry,-rz].
- Ne pas lisser les icosphères : le côté facetté est l'identité visuelle du modèle.
- Les tufs orange (`grass_o*`) sont dressés et les brins verts (`grass_g*`) sont couchés : ne pas inverser les rotations X, sinon la crête part vers l'avant.
- Dents hautes et basses : elles doivent alterner. Si `tooth_l1` est placée à la même position que `tooth_u1`, la gueule paraît bourrée de dents.

## 11. Checklist de validation (comparer au rendu Front / Profil / Dessus de la fiche)
- [ ] Vue Front : tête large et plate, deux yeux blancs sous les bourrelets, tufs orange dressés symétriques au sommet de la tête.
- [ ] Vue Front : quatre pieds touchent z=0 ; les griffes blanches sont visibles sous les pieds.
- [ ] Vue Profil : tête avancée vers -Y, mâchoire pâle entrouverte, queue qui part à l'arrière et se relève légèrement.
- [ ] Vue Profil : crête verte couchée vers l'arrière, de l'arrière de la tête jusqu'à la hanche.
- [ ] Vue Dessus : museau en pointe, plaques dorsales alignées sur l'axe X=0, queue centrée.
- [ ] Vue Dessus : les pattes arrière dépassent légèrement du corps de chaque côté.
- [ ] Palette identique à la fiche (11 matériaux, 1 émissif).
- [ ] Shading Flat, 0 modificateur, ≤ 1500 triangles, noms d'objets = ids.
