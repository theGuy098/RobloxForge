# Fiche 14 — Kitsune à trois queues

![fiche](fiche.png)

> Source : capture `reference.jpg` (modèle low-poly style Roblox). Données machine : `spec.json` (mêmes valeurs que ce document).

## 1. Identité
- **Slug** : `kitsune_trois_queues`   **Catégorie** : quadrupede
- **Résumé** : Renard blanc lavande sur quatre pattes, bien campé, avec trois grandes queues en flamme dégradé rouge-orange vers jaune doré, rayées de filets dorés. Visage marqué de traits rouges, yeux vert émeraude lumineux, corde dorée au cou avec clochette et pompon rouge, bracelets dorés aux chevilles, pattes arrière et avant sombres terminées par des pieds blancs.
- **Budget polygones** : ~1600 triangles cible ; ~992 triangles avec les primitives de la liste (31 pièces)

## 2. Repère, échelle et conventions
- Unités Blender = mètres. Origine = centre du monstre **au sol** (plan z=0). Le monstre **regarde vers -Y** (vue Front Num1 = on voit son visage).
- X = droite (vue de face), Y = profondeur (avant = -Y), Z = haut. `pos` = centre de la pièce en coordonnées **monde** ; `size` = dimensions de la boîte englobante (X,Y,Z locaux) **avant** rotation ; `rot` = Euler XYZ en degrés (ordre Blender XYZ) autour du centre de la pièce.
- `mirror_x: true` ⇒ créer aussi la copie miroir (x → -x ; rot = [rx, -ry, -rz]) : ne PAS la modéliser à la main.
- Dimensions déclarées : L(X) 1.60 × P(Y) 2.40 × H(Z) 2.00 m — mesurées sur les pièces : 1.81 × 2.71 × 2.15 m (z min 0.00).
- Primitives (définies dans `primitives.py` du zip) : box, ico (icosphère facettée, `subdiv` 0 ou 1), cone/cylinder/crystal (`sides`), pyramid, wedge (rampe), triprism (triangle extrudé : épines/plumes/ailerons), octa, torus (`ring_ratio`). `taper` = échelle XY du haut relatif au bas (z local +). Ombrage plat, pas de lissage, pas de subsurf.

## 3. Silhouette par vue
- **Face (Num1)** : Tête haute et large au centre, deux oreilles pointues dressées (intérieur rouge), poitrail blanc arrondi, rope dorée horizontale au cou avec clochette centrale ; les trois queues dépassent derrière le corps : la centrale au-dessus de la tête (pointe vers l'avant-haut), les deux latérales écartées en éventail vers l'extérieur à ±30°.
- **Profil gauche (Ctrl+Num3, tête à droite)** : Corps allongé et trapu sur quatre pattes ; tête avancée vers -Y, museau pointu ; pattes avant sombres et verticales, pattes arrière sombres un peu plus courtes ; les trois queues se dressent à l'arrière en pales inclinées vers +Y, la pointe dorée recourbée vers l'arrière.
- **Dos (Ctrl+Num1)** : Masse blanc-lavande arrondie, dos marqué d'une ligne grise ; les trois queues forment un éventail de flammes dressées, la centrale plus haute et plus large, les deux latérales légèrement plus basses ; les pieds arrière blancs dépassent sous la croupe (déduit).
- **Dessus (Num7)** : Corps en ovale allongé (≈ 0.8 × 1.2 m) ; tête en avant au centre (-Y), deux oreilles de part et d'autre, trois queues rayonnant vers l'arrière (+Y) en éventail : la centrale droite, les deux latérales à environ 30° de l'axe (déduit).

## 4. Palette & matériaux
| id | nom | hex | finition | usage |
|---|---|---|---|---|
| `fur_white` | Blanc lavande | `#EAE8F1` | matte | Tête, corps, poitrail, museau, oreilles |
| `fur_grey` | Gris lavande | `#B7BBCB` | matte | Joues, épaules, croupe, ligne de dos |
| `dark_leg` | Gris anthracite | `#2B2A36` | matte | Pattes avant et arrière |
| `paw_white` | Blanc pied | `#F6F6F9` | matte | Pieds avant et arrière |
| `tail_red` | Rouge braise | `#E2452B` | matte | Base des queues |
| `tail_orange` | Orange flamme | `#F48A2A` | matte | Corps des trois queues |
| `tail_gold` | Jaune doré | `#F7C23A` | glossy | Pointes des queues |
| `stripe_gold` | Filet doré clair | `#FFE38A` | glossy | Filets lumineux sur les queues |
| `gold` | Or | `#D9A234` | metal | Corde, clochette, bracelets |
| `red_mark` | Rouge marque | `#D3263A` | matte | Traits du visage, pompon, intérieur des oreilles |
| `eye_green` | Vert émeraude | `#4FF2C2` | emissive | Yeux |
| `nose_dark` | Noir truffe | `#1C1B22` | matte | Truffe, ligne de bouche |

Règles matériaux : un matériau Principled par id de palette (nom `mat_<id>`), Base Color = hex (en sRGB), Roughness 0.85 (matte) / 0.35 (glossy) / 0.25 + Metallic 0.8 (metal), `emissive` = Emission même couleur, strength 2.0. Aucune texture image, aucun vertex color.

## 5. Pièces (ordre = ordre de construction ; parent avant enfant)
| # | id | nom | groupe | parent | primitive | opts | pos (x,y,z) | size (x,y,z) | rot (deg) | miroir | couleur | détail |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | `body_core` | Corps central | corps | — | ico | subdiv=1 | [0, 0.1, 0.8] | [0.8, 1.15, 0.6] | [0, 0, 0] | non | `fur_white` | Masse principale allongée en Y, icosphère facettée ; racine de toute la hiérarchie. |
| 2 | `chest_fluff` | Poitrail | corps | `body_core` | ico | subdiv=1 | [0, -0.4, 0.8] | [0.7, 0.55, 0.62] | [0, 0, 0] | non | `fur_white` | Poitrail bombé qui avance vers -Y, porte la corde et la tête. |
| 3 | `rump` | Croupe | corps | `body_core` | ico | subdiv=1 | [0, 0.55, 0.8] | [0.72, 0.6, 0.58] | [0, 0, 0] | non | `fur_grey` | Croupe un peu plus grise pour casser le blanc ; porte les trois queues. |
| 4 | `shoulder_ruff` | Ruff d'épaule | corps | `chest_fluff` | ico | subdiv=0 | [0.42, -0.25, 1] | [0.3, 0.45, 0.4] | [0, 0, 0] | oui | `fur_grey` | Touffe grise anguleuse sur l'épaule, copie miroir à gauche. |
| 5 | `head_c` | Tête | tete | `chest_fluff` | ico | subdiv=1 | [0, -0.72, 1.3] | [0.56, 0.56, 0.52] | [0, 0, 0] | non | `fur_white` | Tête ronde-triangulaire, légèrement plus haute que large. |
| 6 | `muzzle` | Museau | tete | `head_c` | box | taper=0.7 | [0, -1, 1.2] | [0.26, 0.32, 0.2] | [0, 0, 0] | non | `fur_white` | Museau en tronc de pyramide rétréci vers l'avant (taper 0.7). |
| 7 | `nose` | Truffe | tete | `muzzle` | ico | subdiv=0 | [0, -1.18, 1.25] | [0.1, 0.07, 0.08] | [0, 0, 0] | non | `nose_dark` | Petite truffe noire à l'extrémité du museau. |
| 8 | `mouth_line` | Ligne de bouche | tete | `muzzle` | box | — | [0, -1.08, 1.1] | [0.14, 0.03, 0.02] | [0, 0, 0] | non | `nose_dark` | Fine ligne sombre de la bouche, sous le museau. |
| 9 | `cheek_ruff` | Joue | tete | `head_c` | triprism | — | [0.27, -0.8, 1.18] | [0.2, 0.2, 0.26] | [0, 0, 180] | oui | `fur_grey` | Pointe de fourrure grise qui pend de la joue, pointe vers le bas-extérieur. |
| 10 | `ear` | Oreille | tete | `head_c` | triprism | — | [0.17, -0.7, 1.62] | [0.22, 0.14, 0.44] | [0, 0, -8] | oui | `fur_white` | Oreille triangulaire dressée, légèrement inclinée vers l'extérieur ; copie miroir. |
| 11 | `ear_inner` | Intérieur d'oreille | tete | `ear` | triprism | — | [0.17, -0.75, 1.6] | [0.13, 0.03, 0.3] | [0, 0, -8] | oui | `red_mark` | Liseré rouge au centre de l'oreille, plaqué sur la face avant. |
| 12 | `eye` | Œil | tete | `head_c` | box | — | [0.16, -0.96, 1.33] | [0.13, 0.04, 0.07] | [0, 0, -12] | oui | `eye_green` | Œil vert émeraude en amande, légèrement incliné vers l'intérieur ; copie miroir. |
| 13 | `eye_mark` | Trait sous l'œil | tete | `head_c` | box | — | [0.19, -0.97, 1.3] | [0.22, 0.03, 0.04] | [0, 0, 24] | oui | `red_mark` | Trait rouge fin qui part du coin de l'œil vers l'oreille ; copie miroir. |
| 14 | `forehead_mark` | Marque du front | tete | `head_c` | box | — | [0, -0.92, 1.52] | [0.06, 0.03, 0.16] | [0, 0, 0] | non | `red_mark` | Trait rouge vertical au milieu du front, entre les deux oreilles. |
| 15 | `rope` | Corde du cou | accessoires | `chest_fluff` | torus | sides=10, ring_ratio=0.3 | [0, -0.6, 1] | [0.66, 0.5, 0.14] | [-20, 0, 0] | non | `gold` | Corde dorée torsadée qui fait le tour du cou, inclinée vers l'avant ; axe Z. |
| 16 | `rope_knot` | Nœud de corde | accessoires | `rope` | ico | subdiv=0 | [0, -0.92, 0.92] | [0.14, 0.12, 0.14] | [0, 0, 0] | non | `gold` | Petit nœud doré au point bas de la corde, sur le poitrail. |
| 17 | `bell` | Clochette | accessoires | `rope` | ico | subdiv=0 | [0, -0.96, 0.8] | [0.13, 0.13, 0.13] | [0, 0, 0] | non | `gold` | Clochette dorée suspendue sous le nœud. |
| 18 | `tassel` | Pompon rouge | accessoires | `bell` | cone | sides=5 | [0, -0.97, 0.62] | [0.1, 0.1, 0.22] | [180, 0, 0] | non | `red_mark` | Pompon rouge pointe vers le bas, accroché sous la clochette. |
| 19 | `fl_leg` | Patte avant | pattes | `chest_fluff` | box | taper=0.85 | [0.22, -0.3, 0.36] | [0.2, 0.22, 0.5] | [0, 0, 0] | oui | `dark_leg` | Patte fine et sombre, légèrement plus étroite en bas (taper 0.85) ; copie miroir. |
| 20 | `fl_cuff` | Bracelet avant | pattes | `fl_leg` | cylinder | sides=8 | [0.22, -0.3, 0.2] | [0.26, 0.26, 0.1] | [0, 0, 0] | oui | `gold` | Anneau doré à 8 côtés juste au-dessus du pied ; copie miroir. |
| 21 | `fl_paw` | Pied avant | pattes | `fl_leg` | box | — | [0.22, -0.4, 0.08] | [0.24, 0.36, 0.16] | [0, 0, 0] | oui | `paw_white` | Pied blanc arrondi qui dépasse légèrement vers l'avant (-Y) ; copie miroir. |
| 22 | `rl_leg` | Patte arrière | pattes | `rump` | box | taper=0.85 | [0.24, 0.5, 0.36] | [0.2, 0.24, 0.5] | [0, 0, 0] | oui | `dark_leg` | Patte arrière sombre, un peu plus épaisse en haut (taper 0.85) ; copie miroir. |
| 23 | `rl_cuff` | Bracelet arrière | pattes | `rl_leg` | cylinder | sides=8 | [0.24, 0.5, 0.2] | [0.26, 0.26, 0.1] | [0, 0, 0] | oui | `gold` | Anneau doré à 8 côtés au-dessus du pied arrière ; copie miroir. |
| 24 | `rl_paw` | Pied arrière | pattes | `rl_leg` | box | — | [0.24, 0.44, 0.08] | [0.24, 0.36, 0.16] | [0, 0, 0] | oui | `paw_white` | Pied blanc arrière, plat, dépasse vers l'avant ; copie miroir. |
| 25 | `tail_root` | Base des queues | queues | `rump` | ico | subdiv=0 | [0, 0.9, 1.2] | [0.5, 0.5, 0.45] | [0, 0, 0] | non | `tail_red` | Noyau rouge braise où s'attachent les trois queues, caché entre les épaules et la croupe. |
| 26 | `tail_c_core` | Queue centrale | queues | `rump` | triprism | — | [0, 1, 1.45] | [0.26, 0.2, 0.9] | [-25, 0, 0] | non | `tail_orange` | Queue centrale en pale de flamme, dressée et inclinée de 25° vers +Y. |
| 27 | `tail_c_tip` | Pointe de queue centrale | queues | `tail_c_core` | triprism | — | [0, 1.28, 1.92] | [0.3, 0.22, 0.42] | [-40, 0, 0] | non | `tail_gold` | Pointe jaune dorée qui se recourbe vers l'arrière au sommet de la queue centrale. |
| 28 | `tail_c_stripe` | Filet de queue centrale | queues | `tail_c_core` | box | — | [0, 0.87, 1.45] | [0.025, 0.03, 0.85] | [-25, 0, 0] | non | `stripe_gold` | Filet doré fin posé sur la face avant de la queue centrale. |
| 29 | `tail_r_core` | Queue latérale | queues | `rump` | triprism | — | [0.5, 0.95, 1.3] | [0.26, 0.2, 0.9] | [-20, 0, -30] | oui | `tail_orange` | Queue latérale écartée à 30° vers l'extérieur ; copie miroir à gauche. |
| 30 | `tail_r_tip` | Pointe de queue latérale | queues | `tail_r_core` | triprism | — | [0.78, 1.05, 1.82] | [0.3, 0.2, 0.42] | [-20, 0, -50] | oui | `tail_gold` | Pointe dorée recourbée vers l'extérieur ; copie miroir. |
| 31 | `tail_r_stripe` | Filet de queue latérale | queues | `tail_r_core` | box | — | [0.48, 0.82, 1.3] | [0.025, 0.03, 0.85] | [-20, 0, -30] | oui | `stripe_gold` | Filet doré fin sur la face avant de la queue latérale ; copie miroir. |

## 6. Étapes de construction (dans l'ordre)
1. Préparer la scène : unités métriques, grille 0.1 m, caméra orthographique Front (Num1). Créer une collection `monster_14_kitsune_trois_queues`. Importer `reference.jpg` comme image de fond (Front) uniquement pour contrôle visuel. Créer les 12 matériaux de la palette (`mat_fur_white`, …) avant tout objet.
2. Créer `body_core` (icosphère subdiv 1, mise à l'échelle 0.8×1.15×0.6, centre (0,0.1,0.8)). Appliquer l'échelle (Ctrl+A) ; shading **Flat**. C'est la racine : tous les autres objets seront parentés (Ctrl+P, Keep Transform) à leur `parent` du tableau.
3. Créer `chest_fluff` (icosphère, poitrail vers -Y) puis `rump` (icosphère, couleur `fur_grey`, en arrière). Ajouter `shoulder_ruff` (icosphère basse résolution à x=+0.42, copie miroir) et vérifier qu'elle ne dépasse pas le poitrail de plus de 5 cm.
4. Construire la tête : `head_c` (icosphère 0.5×0.5×0.46 à (0,-0.72,1.3)), `muzzle` (boîte taper 0.7 vers -Y), `nose` (petite icosphère noire au bout du museau) et `mouth_line` (fine boîte sombre sous le museau).
5. Ajouter les joues `cheek_ruff` (prisme triangulaire gris, rot Z=180°, copie miroir) et les oreilles `ear` (prisme triangulaire blanc, rot [0,0,-8], miroir) puis `ear_inner` (prisme rouge très fin plaqué sur la face avant de l'oreille, miroir).
6. Poser les yeux : `eye` (boîte vert émeraude 0.13×0.04×0.07, rot [0,0,-12], miroir), `eye_mark` (trait rouge horizontal de 0.22 m, rot Z=24°, miroir) et `forehead_mark` (petite boîte rouge verticale sur le front entre les deux oreilles).
7. Construire la corde : `rope` (tore 10 côtés, ring_ratio 0.3, rot [-20,0,0], autour du cou), `rope_knot` (petite icosphère dorée au point bas de la corde) puis `bell` (icosphère dorée 0.13 m sous le nœud).
8. Ajouter `tassel` (cône 5 côtés rouge, rot [180,0,0], pointe vers le bas) accroché sous la clochette `bell` ; vérifier qu'il ne traverse pas le poitrail.
9. Construire les pattes avant : `fl_leg` (boîte taper 0.85 à x=+0.22, z=0.42, couleur `dark_leg`), `fl_cuff` (cylindre 8 côtés doré à z=0.2), `fl_paw` (boîte blanche plate qui dépasse vers -Y). Toujours créer le côté +X puis la copie miroir.
10. Construire les pattes arrière : `rl_leg` (boîte taper 0.85 à x=+0.24, y=0.5, parentée à `rump`), `rl_cuff` (cylindre doré 8 côtés à z=0.2), `rl_paw` (boîte blanche plate). Vérifier que les quatre pieds touchent exactement z=0.
11. Créer la base des queues `tail_root` (icosphère rouge braise 0.5×0.5×0.45 à (0,0.9,1.2)) qui cache la jonction entre les trois queues et le corps.
12. Dresser la queue centrale : `tail_c_core` (prisme triangulaire orange, rot [-25,0,0], pointe vers le haut/arrière), `tail_c_tip` (prisme doré recourbé, rot [-40,0,0]) et `tail_c_stripe` (fin filet doré collé sur la face avant de la queue).
13. Dresser les queues latérales : `tail_r_core` (prisme orange, rot [-20,0,-30], écarté vers +X, copie miroir à gauche), `tail_r_tip` (prisme doré, rot [-20,0,-50], miroir) puis `tail_r_stripe` (filet doré, miroir). Les queues latérales doivent être un peu plus basses que la centrale.
14. Contrôle d'ensemble : comparer Front, Profil gauche et Dessus à la capture (superposer les vues), vérifier que tout est en shading Flat, appliquer échelles et rotations (Ctrl+A), vérifier les normales (Shift+N), nommer chaque objet exactement par son id (suffixe `.L`/`.R` pour les miroirs) et hiérarchiser selon la colonne parent.

## 7. Contraintes et règles à respecter
- Style low-poly facetté : ombrage Flat partout, aucun modificateur Subdivision, aucun Smooth shading, aucune texture image.
- Toutes les formes sont composées des 10 primitives de `primitives.py` (ico, box, cone, cylinder, pyramid, crystal, wedge, triprism, torus, octa) : ne pas sculpter, ne pas ajouter de détails au-delà de la liste.
- Le renard regarde vers -Y, centré en X=0, pieds posés exactement sur z=0 ; symétrie parfaite en X pour toutes les pièces marquées `mirror_x`.
- Respecter les couleurs hex de la palette à l'identique ; un matériau par couleur, partagé entre tous les objets.
- L'élément `emissive` (yeux) utilise Emission (strength 2.0), pas de lumière de scène.
- Les trois queues doivent garder les mêmes proportions : la queue centrale mesure ≈ 2 m de haut au sommet de sa pointe, les latérales ≈ 1.8 m ; leurs pales font 0.24 à 0.34 m d'épaisseur.
- La tête est la partie la plus haute du corps sans queue : le sommet des oreilles ≈ 1.75 m, la pointe de la queue centrale ≈ 2.0 m.
- Les pièces se chevauchent volontairement (pas d'espace visible entre cou, tête et poitrail) ; aucune géométrie n'est détachée du parent sans raison.
- Budget : ≤ 1600 triangles au total ; une icosphère = subdiv 1 maximum, les petites pièces (nœud, clochette, truffe) = subdiv 0.
- Chaque objet porte le nom de son `id` de pièce ; hiérarchie conforme à la colonne `parent`.
- Corde, clochette et bracelets sont dorés et métalliques ; le pompon est rouge, pas doré.

## 8. Pose, rig et animation
- **Pose de référence (celle de la capture)** : Pose neutre statique face caméra, quatre pattes bien écartées, tête haute, trois queues déployées en éventail.
- **Idle** : Respiration : poitrail (`chest_fluff`) ±2 % en Z sur 1.6 s ; les trois queues ondulent ±5° en Z en décalé de 0.2 s ; clochette (`bell`) qui oscille ±6° avec la corde.
- **Attaque / action** : Tête (`head_c`) en avant de 0.2 m, mâchoire fermée qui se redresse ; queues qui s'écartent de 10° ; yeux (`eye`) qui s'intensifient (emission 2→5).

## 9. Éléments flottants et effets visuels
- Aucun objet flottant. Option VFX (moteur de jeu, pas Blender) : petites particules dorées autour de la pointe des queues et de la clochette.

## 10. Pièges fréquents
- Oublier que `size` est donné AVANT rotation : pour les queues en prisme, ne pas échanger X/Z après rotation (rot [-25,0,0] les incline vers +Y).
- Copies miroir : ne pas simplement mettre l'échelle X à -1 sans recalculer les normales ; utiliser la formule rot = [rx,-ry,-rz].
- Ne pas lisser les icosphères : le côté facetté est l'identité visuelle du modèle.
- Les trois queues ne sont PAS identiques : la centrale est la plus haute et la plus droite ; les latérales sont tournées de 30° vers l'extérieur et un peu plus basses.
- La corde est dorée mais le pompon est rouge : ne pas étendre la couleur or au pompon.

## 11. Checklist de validation (comparer au rendu Front / Profil / Dessus de la fiche)
- [ ] Vue Front : tête centrale au milieu, deux oreilles pointues symétriques, trois queues visibles au-dessus et derrière.
- [ ] Vue Front : corde dorée qui fait le tour du cou, clochette et pompon rouge centrés en X=0.
- [ ] Vue Profil : tête avancée vers -Y, queues dressées vers l'arrière (+Y).
- [ ] Vue Dessus : trois queues en éventail, les latérales à environ 30° de l'axe.
- [ ] Les 4 pieds touchent z=0 ; aucune pièce n'est sous le sol.
- [ ] Yeux vert émeraude émissifs ; traits rouges sur le front et sous les yeux.
- [ ] Palette identique à la fiche (12 matériaux, 1 émissif : les yeux).
- [ ] Shading Flat, 0 modificateur, ≤ 1600 triangles, noms d'objets = ids.
