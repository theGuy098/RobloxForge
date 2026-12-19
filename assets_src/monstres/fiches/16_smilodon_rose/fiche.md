# Fiche 16 — Smilodon rose

![fiche](fiche.png)

> Source : capture `reference.jpg` (modèle low-poly style Roblox). Données machine : `spec.json` (mêmes valeurs que ce document).

## 1. Identité
- **Slug** : `smilodon_rose`   **Catégorie** : quadrupede
- **Résumé** : Félin trapu blanc et noir rayé, accroupi, à longues dents de sabre roses courbées vers le bas, queue rayée relevée à pointe rose, perle blanche sous le menton, yeux cyan lumineux et pattes-chaussettes violet très sombre aux griffes crème.
- **Budget polygones** : ~1800 triangles cible ; ~966 triangles avec les primitives de la liste (36 pièces)

## 2. Repère, échelle et conventions
- Unités Blender = mètres. Origine = centre du monstre **au sol** (plan z=0). Le monstre **regarde vers -Y** (vue Front Num1 = on voit son visage).
- X = droite (vue de face), Y = profondeur (avant = -Y), Z = haut. `pos` = centre de la pièce en coordonnées **monde** ; `size` = dimensions de la boîte englobante (X,Y,Z locaux) **avant** rotation ; `rot` = Euler XYZ en degrés (ordre Blender XYZ) autour du centre de la pièce.
- `mirror_x: true` ⇒ créer aussi la copie miroir (x → -x ; rot = [rx, -ry, -rz]) : ne PAS la modéliser à la main.
- Dimensions déclarées : L(X) 1.60 × P(Y) 3.20 × H(Z) 1.60 m — mesurées sur les pièces : 1.37 × 3.30 × 1.82 m (z min 0.00).
- Primitives (définies dans `primitives.py` du zip) : box, ico (icosphère facettée, `subdiv` 0 ou 1), cone/cylinder/crystal (`sides`), pyramid, wedge (rampe), triprism (triangle extrudé : épines/plumes/ailerons), octa, torus (`ring_ratio`). `taper` = échelle XY du haut relatif au bas (z local +). Ombrage plat, pas de lissage, pas de subsurf.

## 3. Silhouette par vue
- **Face (Num1)** : Tête large encadrée d'une collerette blanche en pointes ; deux oreilles sombres dressées et petites ; deux dents de sabre roses très longues qui descendent de part et d'autre du museau jusqu'au niveau du menton ; perle blanche au centre du menton ; pattes avant écartées, avec griffes crème.
- **Profil gauche (Ctrl+Num3, tête à droite)** : Corps bas et allongé (dos à ≈ 1.1 m, ventre à ≈ 0.4 m), tête avancée vers -Y, collerette en pointes sur l'épaule, dents de sabre roses qui pendent sous la gueule, queue qui part de la croupe et remonte à ≈ 1.9 m avec la pointe rose.
- **Dos (Ctrl+Num1)** : Dos blanc barré de bandes sombres, croupe arrondie, pattes arrière sombres, queue cylindrique à trois anneaux sombres qui se termine en pointe rose ; les oreilles sombres dépassent du crâne.
- **Dessus (Num7)** : Masse blanche en ovale allongé, museau pointé vers -Y, deux dents roses qui débordent de part et d'autre du museau à ±0.14 m ; queue partant vers +Y depuis la croupe. (déduit pour la pointe de queue, visible en partie sur la capture)

## 4. Palette & matériaux
| id | nom | hex | finition | usage |
|---|---|---|---|---|
| `fur_white` | Blanc crème | `#ECEBF2` | matte | Corps, tête, collerette, queue, museau |
| `fur_dark` | Violet nuit | `#2B2638` | matte | Rayures, oreilles, pattes, bandes de queue |
| `pink_fang` | Rose vif | `#F26BB5` | glossy | Dents de sabre, pointe de queue |
| `claw_cream` | Crème griffe | `#F3EEDC` | matte | Griffes, petites dents du bas |
| `mouth_pink` | Rose gueule | `#C0476F` | matte | Intérieur de la gueule |
| `pearl` | Perle nacrée | `#EAF6FF` | glossy | Perle du menton |
| `eye_cyan` | Cyan œil | `#4FE6FF` | emissive | Yeux |

Règles matériaux : un matériau Principled par id de palette (nom `mat_<id>`), Base Color = hex (en sRGB), Roughness 0.85 (matte) / 0.35 (glossy) / 0.25 + Metallic 0.8 (metal), `emissive` = Emission même couleur, strength 2.0. Aucune texture image, aucun vertex color.

## 5. Pièces (ordre = ordre de construction ; parent avant enfant)
| # | id | nom | groupe | parent | primitive | opts | pos (x,y,z) | size (x,y,z) | rot (deg) | miroir | couleur | détail |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | `body_core` | Corps central | corps | — | ico | subdiv=1 | [0, 0.1, 0.75] | [0.95, 1.5, 0.7] | [0, 0, 0] | non | `fur_white` | Masse du tronc, icosphère facettée allongée d'avant en arrière : racine de la hiérarchie. |
| 2 | `chest` | Poitrail | corps | `body_core` | ico | subdiv=1 | [0, -0.55, 0.8] | [1, 0.8, 0.8] | [0, 0, 0] | non | `fur_white` | Poitrail large et bombé qui porte la tête et les pattes avant. |
| 3 | `rump` | Croupe | corps | `body_core` | ico | subdiv=1 | [0, 0.7, 0.78] | [0.9, 0.7, 0.72] | [0, 0, 0] | non | `fur_white` | Croupe arrondie, légèrement plus basse que le poitrail (silhouette accroupie). |
| 4 | `back_stripe_1` | Rayure dorsale 1 | rayures | `body_core` | box | — | [0, 0.4, 1.12] | [0.14, 0.2, 0.1] | [0, 0, 0] | non | `fur_dark` | Bande sombre posée en travers du dos, à l'aplomb de l'épaule arrière. |
| 5 | `back_stripe_2` | Rayure dorsale 2 | rayures | `body_core` | box | — | [0, -0.1, 1.1] | [0.14, 0.2, 0.1] | [0, 0, 0] | non | `fur_dark` | Seconde bande dorsale, plus près du poitrail, décalée vers l'avant. |
| 6 | `flank_stripe_1` | Rayure de flanc 1 | rayures | `body_core` | box | — | [0.43, -0.2, 0.8] | [0.1, 0.14, 0.42] | [0, 0, 0] | oui | `fur_dark` | Rayure verticale sur le flanc, copie miroir à gauche. |
| 7 | `flank_stripe_2` | Rayure de flanc 2 | rayures | `body_core` | box | — | [0.43, 0.2, 0.8] | [0.1, 0.14, 0.42] | [0, 0, 0] | oui | `fur_dark` | Rayure de flanc centrale, espacée de 0.4 m de la première. |
| 8 | `flank_stripe_3` | Rayure de croupe | rayures | `rump` | box | — | [0.4, 0.85, 0.8] | [0.1, 0.14, 0.4] | [0, 0, 0] | oui | `fur_dark` | Rayure sur la croupe, la plus proche de l'arrière. |
| 9 | `tail_base` | Base de queue | queue | `rump` | cylinder | sides=8 | [0, 1.15, 0.98] | [0.2, 0.2, 0.42] | [-35, 0, 0] | non | `fur_white` | Cylindre à 8 côtés qui part de la croupe, incliné de -50° sur X pour remonter vers l'arrière et le haut. |
| 10 | `tail_band_1` | Anneau de queue 1 | queue | `tail_base` | cylinder | sides=8 | [0, 1.25, 1.05] | [0.22, 0.22, 0.1] | [-35, 0, 0] | non | `fur_dark` | Premier anneau sombre sur la queue. |
| 11 | `tail_mid` | Queue médiane | queue | `tail_base` | cylinder | sides=8 | [0, 1.4, 1.2] | [0.18, 0.18, 0.34] | [-35, 0, 0] | non | `fur_white` | Tronçon blanc du milieu, un peu plus fin que la base. |
| 12 | `tail_band_2` | Anneau de queue 2 | queue | `tail_mid` | cylinder | sides=8 | [0, 1.5, 1.3] | [0.2, 0.2, 0.1] | [-35, 0, 0] | non | `fur_dark` | Second anneau sombre, juste avant la pointe. |
| 13 | `tail_tip` | Pointe de queue | queue | `tail_mid` | cone | sides=6 | [0, 1.6, 1.43] | [0.2, 0.2, 0.3] | [-35, 0, 0] | non | `pink_fang` | Cône rose à 6 côtés, apex vers le haut et l'arrière (même angle que la queue). |
| 14 | `fl_leg` | Patte avant | pattes | `chest` | box | taper=0.85 | [0.36, -0.55, 0.25] | [0.32, 0.36, 0.5] | [0, 0, 0] | oui | `fur_dark` | Patte avant sombre, légèrement plus fine en bas (taper 0.85), miroir à gauche. |
| 15 | `fl_paw` | Pied avant | pattes | `fl_leg` | box | — | [0.36, -0.7, 0.1] | [0.36, 0.48, 0.2] | [0, 0, 0] | oui | `fur_dark` | Pied plat qui dépasse vers l'avant (-Y), posé à z = 0. |
| 16 | `fl_claw_in` | Griffe avant interne | pattes | `fl_paw` | cone | sides=5 | [0.22, -0.98, 0.1] | [0.08, 0.08, 0.22] | [90, 0, 0] | oui | `claw_cream` | Griffe crème à 5 côtés pointant vers -Y, côté interne. |
| 17 | `fl_claw_mid` | Griffe avant centrale | pattes | `fl_paw` | cone | sides=5 | [0.36, -1, 0.1] | [0.09, 0.09, 0.26] | [90, 0, 0] | oui | `claw_cream` | Griffe centrale, la plus longue des trois. |
| 18 | `fl_claw_out` | Griffe avant externe | pattes | `fl_paw` | cone | sides=5 | [0.5, -0.96, 0.1] | [0.08, 0.08, 0.22] | [90, 0, 0] | oui | `claw_cream` | Griffe externe, pointe vers -Y. |
| 19 | `rl_leg` | Patte arrière | pattes | `rump` | box | taper=0.85 | [0.36, 0.8, 0.28] | [0.36, 0.5, 0.56] | [0, 0, 0] | oui | `fur_dark` | Patte arrière sombre et musclée, taper 0.85, miroir à gauche. |
| 20 | `rl_paw` | Pied arrière | pattes | `rl_leg` | box | — | [0.36, 0.62, 0.1] | [0.38, 0.5, 0.2] | [0, 0, 0] | oui | `fur_dark` | Pied arrière plat, posé à z = 0. |
| 21 | `rl_claw_in` | Griffe arrière interne | pattes | `rl_paw` | cone | sides=5 | [0.22, 0.36, 0.1] | [0.08, 0.08, 0.2] | [90, 0, 0] | oui | `claw_cream` | Griffe crème côté interne, pointée vers -Y. |
| 22 | `rl_claw_out` | Griffe arrière externe | pattes | `rl_paw` | cone | sides=5 | [0.5, 0.36, 0.1] | [0.08, 0.08, 0.2] | [90, 0, 0] | oui | `claw_cream` | Griffe crème côté externe, pointée vers -Y. |
| 23 | `head_c` | Tête | tete | `chest` | ico | subdiv=1 | [0, -1, 1.15] | [0.8, 0.74, 0.66] | [0, 0, 0] | non | `fur_white` | Tête large et plate, icosphère facettée ; c'est la pièce la plus haute après les oreilles. |
| 24 | `snout_c` | Museau | tete | `head_c` | box | taper=0.85 | [0, -1.3, 1.02] | [0.4, 0.4, 0.3] | [0, 0, 0] | non | `fur_white` | Museau en tronc de pyramide, rétréci vers l'avant (taper 0.85). |
| 25 | `nose_c` | Truffe | tete | `snout_c` | box | — | [0, -1.5, 1.12] | [0.12, 0.06, 0.08] | [0, 0, 0] | non | `fur_dark` | Petite truffe sombre au bout du museau. |
| 26 | `jaw_c` | Mâchoire | tete | `head_c` | box | — | [0, -1.32, 0.88] | [0.34, 0.36, 0.1] | [15, 0, 0] | non | `fur_white` | Mâchoire inférieure basculée de 15° vers l'avant (gueule ouverte). |
| 27 | `mouth_c` | Intérieur de gueule | tete | `snout_c` | box | — | [0, -1.3, 0.98] | [0.28, 0.3, 0.06] | [0, 0, 0] | non | `mouth_pink` | Plaque rose foncé entre museau et mâchoire, visible bouche ouverte. |
| 28 | `sabre_fang_c` | Dent de sabre | tete | `head_c` | triprism | — | [0.14, -1.42, 0.72] | [0.13, 0.1, 0.62] | [150, 0, 0] | oui | `pink_fang` | Lame triangulaire rose, attachée au haut du museau, pointe vers le bas et l'avant (rot X 150°). Copie miroir à gauche. |
| 29 | `low_tooth_c` | Petite dent du bas | tete | `jaw_c` | cone | sides=4 | [0.12, -1.36, 0.92] | [0.07, 0.07, 0.14] | [0, 0, 0] | oui | `claw_cream` | Dent crème courte pointant vers le haut, sur la mâchoire. |
| 30 | `pearl_c` | Perle du menton | tete | `head_c` | ico | subdiv=1 | [0, -1.45, 0.5] | [0.22, 0.22, 0.22] | [0, 0, 0] | non | `pearl` | Petite sphère facettée nacrée pendue sous la gueule, entre les dents roses. |
| 31 | `eye_c` | Œil | tete | `head_c` | box | — | [0.2, -1.25, 1.2] | [0.16, 0.05, 0.1] | [0, 10, 0] | oui | `eye_cyan` | Œil cyan lumineux en amande, légèrement incliné ; copie miroir à gauche. |
| 32 | `brow_stripe_c` | Rayure du front | tete | `head_c` | box | — | [0.14, -1.25, 1.42] | [0.07, 0.05, 0.14] | [0, 0, 15] | oui | `fur_dark` | Petite marque sombre au-dessus de l'œil, inclinée de 15° ; copie miroir. |
| 33 | `ear_c` | Oreille | tete | `head_c` | cone | sides=4 | [0.26, -0.95, 1.62] | [0.24, 0.22, 0.4] | [0, 12, 0] | oui | `fur_dark` | Oreille pyramidale sombre dressée, inclinée vers l'extérieur ; copie miroir. |
| 34 | `ruff_spike_1` | Pointe de collerette 1 | collerette | `chest` | cone | sides=4 | [0.46, -0.8, 1] | [0.22, 0.22, 0.46] | [0, 80, 0] | oui | `fur_white` | Pointe blanche de la collerette, dirigée vers +X puis miroir. |
| 35 | `ruff_spike_2` | Pointe de collerette 2 | collerette | `chest` | cone | sides=4 | [0.44, -0.42, 1.12] | [0.2, 0.2, 0.42] | [0, 70, 0] | oui | `fur_white` | Seconde pointe, plus haute et plus en arrière que la première. |
| 36 | `ruff_spike_3` | Pointe de collerette 3 | collerette | `head_c` | cone | sides=4 | [0.4, -1, 1.2] | [0.18, 0.18, 0.36] | [0, 70, 0] | oui | `fur_white` | Pointe blanche qui encadre la joue, au niveau de la tête. |

## 6. Étapes de construction (dans l'ordre)
1. Préparer la scène : unités métriques, grille 0.5 m, caméra orthographique Front (Num1). Créer une collection `monster_16_smilodon_rose`. Importer `reference.jpg` comme image de fond (Front) uniquement pour contrôle visuel. Créer les 7 matériaux de la palette (`mat_fur_white`, `mat_fur_dark`, `mat_pink_fang`, `mat_claw_cream`, `mat_mouth_pink`, `mat_pearl`, `mat_eye_cyan`) avant tout objet.
2. Créer `body_core` (icosphère subdiv 1, 0.95×1.5×0.7 à (0,0.1,0.75)). Appliquer l'échelle (Ctrl+A) ; shading **Flat**. C'est la racine : tous les autres objets seront parentés (Ctrl+P, Keep Transform) à leur `parent` du tableau.
3. Créer `chest` puis `rump` (icosphères, mêmes réglages). `chest` avance vers -Y, `rump` recule vers +Y et reste un peu plus basse. Poser les rayures `back_stripe_1` et `back_stripe_2` (boîtes sombres sur le dos) à l'aplomb du `body_core`.
4. Poser `flank_stripe_1` et `flank_stripe_2` (boîtes sombres sur les flancs, copie miroir X) sur `body_core`, puis `flank_stripe_3` sur `rump` (copie miroir X).
5. Construire la base de la queue : `tail_base` (cylindre 8 côtés, rot [-50,0,0], part de la croupe) puis `tail_band_1` (anneau sombre posé dessus).
6. Finir la queue : `tail_mid` (tronçon blanc), `tail_band_2` (second anneau sombre sur `tail_mid`) puis `tail_tip` (cône rose 6 côtés, apex dans le même axe que la queue).
7. Pattes avant : `fl_leg` (boîte taper 0.85, x=±0.36, sombre) puis `fl_paw` (boîte plate qui dépasse vers -Y). Toujours créer le côté +X d'abord puis la copie miroir.
8. Griffes avant : `fl_claw_in`, `fl_claw_mid` (la plus longue) et `fl_claw_out` (cônes 5 côtés crème, rot [90,0,0], pointés vers -Y).
9. Pattes arrière : `rl_leg` (boîte taper 0.85, x=±0.36, y=0.8, parentée à `rump`), `rl_paw` (boîte plate) puis `rl_claw_in` et `rl_claw_out` (deux cônes crème pointés vers -Y). Vérifier que les 4 pieds touchent exactement z=0.
10. Construire la tête : `head_c` (icosphère subdiv 1, 0.72×0.66×0.6 à (0,-1.0,1.15)) puis `snout_c` (boîte taper 0.85 vers -Y) et `nose_c` (truffe sombre au bout du museau).
11. Gueule : `jaw_c` (boîte basculée de 15° sur X) et `mouth_c` (plaque rose gueule entre museau et mâchoire).
12. Dents de sabre : `sabre_fang_c` (prisme triangulaire rose, rot [150,0,0], attaché au haut du museau, copie miroir X) ; `low_tooth_c` (petit cône crème pointé haut, sur `jaw_c`, miroir) ; `pearl_c` (icosphère nacrée sous la gueule, entre les deux dents).
13. Yeux et front : `eye_c` (boîte cyan émissive 0.16×0.05×0.1, rot [0,10,0], miroir) et `brow_stripe_c` (petite marque sombre inclinée de 15° au-dessus de l'œil, miroir).
14. Oreilles et truffe : `ear_c` (cône 4 côtés sombre, dressé, rot [0,12,0], miroir). Vérifier que l'oreille ne dépasse pas plus haut que z = 1.85.
15. Collerette : `ruff_spike_1` (cône 4 côtés blanc, rot [0,80,0], x=+0.46, miroir), `ruff_spike_2` (rot [0,70,0], plus haut et plus arrière), puis `ruff_spike_3` (cône blanc sur `head_c`, rot [0,70,0], miroir).
16. Vérifier la gueule : `sabre_fang_c` doit dépasser du menton d'environ 0.15 m, `pearl_c` doit rester sous `mouth_c` sans la traverser. Les deux dents roses doivent être symétriques en X.
17. Contrôle d'ensemble : comparer Front, Profil gauche, Dessus à la capture (superposer les vues), vérifier que tout est en shading Flat, appliquer échelles/rotations (Ctrl+A), vérifier les normales (Shift+N), nommer chaque objet exactement par son id (suffixe `.L`/`.R` pour les miroirs) et hiérarchiser selon la colonne parent.

## 7. Contraintes et règles à respecter
- Style low-poly facetté : ombrage Flat partout, aucun modificateur Subdivision, aucun Smooth shading, aucune texture image.
- Toutes les formes sont composées des 10 primitives de `primitives.py` (ico, box, cone, cylinder, pyramid, crystal, wedge, triprism, torus, octa) : ne pas sculpter, ne pas ajouter de détails au-delà de la liste.
- Le monstre regarde vers -Y, centré en X=0, pieds posés exactement sur z=0 ; symétrie parfaite en X pour toutes les pièces marquées `mirror_x`.
- Respecter les couleurs hex de la palette à l'identique ; un matériau par couleur, partagé entre tous les objets.
- Les éléments `emissive` (yeux cyan) utilisent Emission (strength 2.0), pas de lumière de scène.
- Les dents de sabre sont roses (`pink_fang`), jamais crème : seules les petites dents du bas et les griffes sont crème.
- La queue a trois anneaux sombres alternés avec du blanc, et une pointe rose ; ne pas la rendre entièrement blanche.
- Budget : ≤ 1800 triangles au total ; une icosphère = subdiv 1 maximum.
- Chaque objet porte le nom de son `id` de pièce ; hiérarchie conforme à la colonne `parent`.
- Livrer le modèle avec origine au sol (0,0,0) et rotation/échelle appliquées (Ctrl+A) sur tous les objets.

## 8. Pose, rig et animation
- **Pose de référence (celle de la capture)** : Pose neutre statique accroupie, 3/4 face caméra, gueule légèrement ouverte, dents roses bien visibles, queue relevée.
- **Idle** : Respiration : poitrail (`chest`) ±2 % en Z sur 1.6 s ; queue (`tail_base`) qui oscille de ±5° en rotation Z ; yeux cyan à intensité constante.
- **Attaque / action** : Mâchoire (`jaw_c`) s'ouvre à +35° en 0.15 s, dents roses (`sabre_fang_c`) en avant de 0.2 m, yeux cyan qui montent en émission (2→6) ; pattes avant (`fl_leg`) écartées de 10°.

## 9. Éléments flottants et effets visuels
- Aucun objet flottant. Option VFX (moteur de jeu, pas Blender) : une lueur cyan autour des yeux et de la perle du menton.

## 10. Pièges fréquents
- Oublier que `size` est donné AVANT rotation : pour une dent de sabre ou une queue, la longueur est sur Z local, puis la rotation la pousse vers le bas ou l'arrière.
- Copies miroir : ne pas simplement mettre l'échelle X à -1 sans recalculer les normales ; utiliser la formule rot = [rx,-ry,-rz].
- Ne pas lisser les icosphères : le côté facetté est l'identité visuelle du modèle.
- Ne pas confondre les dents roses (`sabre_fang_c`, longues) et les petites dents crème (`low_tooth_c`) : elles n'ont ni la même couleur ni la même taille.

## 11. Checklist de validation (comparer au rendu Front / Profil / Dessus de la fiche)
- [ ] Vue Front : collerette blanche symétrique, deux oreilles sombres dressées, deux dents roses qui descendent jusqu'au menton.
- [ ] Vue Front : perle nacrée centrée en X=0, sous la gueule, entre les dents roses.
- [ ] Vue Profil : la tête est la partie la plus avancée (-Y) ; la pointe rose de la queue est la plus haute (≈ 1.9 m).
- [ ] Vue Dessus : corps en ovale allongé, deux dents roses qui débordent du museau de part et d'autre.
- [ ] Les 4 pieds touchent z=0 ; aucune pièce n'est sous le sol.
- [ ] Toutes les griffes sont crème et pointent vers -Y ; dents roses sur les côtés du museau.
- [ ] Palette identique à la fiche (7 matériaux, 1 émissif).
- [ ] Shading Flat, 0 modificateur, ≤ 1800 triangles, noms d'objets = ids.
