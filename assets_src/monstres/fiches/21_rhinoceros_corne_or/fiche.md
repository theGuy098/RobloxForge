# Fiche 21 — Rhinocéros corne d'or

![fiche](fiche.png)

> Source : capture `reference.jpg` (modèle low-poly style Roblox). Données machine : `spec.json` (mêmes valeurs que ce document).

## 1. Identité
- **Slug** : `rhinoceros_corne_or`   **Catégorie** : quadrupede
- **Résumé** : Rhinocéros trapu orange et rouge rayé, à grosse corne dorée pointue portée vers l'avant, entourée de deux anneaux crème flottants qui se terminent par une boule rouge. Museau crème à deux narines sombres, petits yeux verts, oreilles roses, épaulières et plaque de rump ornées d'une spirale orange, pieds gris en sabots.
- **Budget polygones** : ~1600 triangles cible ; ~1588 triangles avec les primitives de la liste (31 pièces)

## 2. Repère, échelle et conventions
- Unités Blender = mètres. Origine = centre du monstre **au sol** (plan z=0). Le monstre **regarde vers -Y** (vue Front Num1 = on voit son visage).
- X = droite (vue de face), Y = profondeur (avant = -Y), Z = haut. `pos` = centre de la pièce en coordonnées **monde** ; `size` = dimensions de la boîte englobante (X,Y,Z locaux) **avant** rotation ; `rot` = Euler XYZ en degrés (ordre Blender XYZ) autour du centre de la pièce.
- `mirror_x: true` ⇒ créer aussi la copie miroir (x → -x ; rot = [rx, -ry, -rz]) : ne PAS la modéliser à la main.
- Dimensions déclarées : L(X) 1.70 × P(Y) 3.30 × H(Z) 2.40 m — mesurées sur les pièces : 1.62 × 4.09 × 2.35 m (z min 0.00).
- Primitives (définies dans `primitives.py` du zip) : box, ico (icosphère facettée, `subdiv` 0 ou 1), cone/cylinder/crystal (`sides`), pyramid, wedge (rampe), triprism (triangle extrudé : épines/plumes/ailerons), octa, torus (`ring_ratio`). `taper` = échelle XY du haut relatif au bas (z local +). Ombrage plat, pas de lissage, pas de subsurf.

## 3. Silhouette par vue
- **Face (Num1)** : Masse trapue large et basse : le museau crème carré occupe le centre bas, la corne dorée pointe au-dessus du museau (base ≈ 0.42 m, hauteur ≈ 1.0 m) et dépasse le sommet de la tête. Deux anneaux crème flottent autour de la corne, la boule rouge à gauche en haut. Épaulières orange de chaque côté, pattes avant rouges écartées, sabots gris au ras du sol.
- **Profil gauche (Ctrl+Num3, tête à droite)** : Corps long et bas, poitrail qui avance vers -Y, tête basse à l'avant, corne inclinée de 15° vers l'avant (-Y). Crêtes rouges en pointes sur le dos, queue courte relevée vers l'arrière, pattes trapues en légère colonne.
- **Dos (Ctrl+Num1)** : Dos large et arrondi en orange et rouge, trois crêtes rouges en pointes alignées sur la ligne du dos, plaque spirale orange visible sur chaque épaule et sur la croupe (déduit).
- **Dessus (Num7)** : Ovale allongé : corps large (≈ 1.4 m) qui se rétrécit vers le museau ; corne et deux anneaux au centre avant ; épaulières et plaque de croupe visibles de chaque côté ; sabots gris visibles aux quatre coins (déduit).

## 4. Palette & matériaux
| id | nom | hex | finition | usage |
|---|---|---|---|---|
| `hide_orange` | Orange peau | `#E8863A` | matte | Poitrail, arrière-train |
| `hide_light` | Orange clair | `#F2A45C` | matte | Épaulières et plaque de croupe |
| `hide_red` | Rouge brique | `#B9452C` | matte | Corps central, pattes, crêtes, tête, queue |
| `hide_dark` | Rouge sombre | `#7E2A22` | matte | Rayures des pattes |
| `spiral_red` | Spirale rouge | `#D0553A` | matte | Spirales des épaulières et de la croupe |
| `gold` | Or corne | `#E8B43A` | metal | Corne |
| `ring_cream` | Crème anneau | `#F5EDD2` | glossy | Anneaux flottants autour de la corne |
| `ball_red` | Rouge boule | `#E2432E` | glossy | Boule au bout de l'anneau |
| `hoof_grey` | Gris sabot | `#7A7C8C` | matte | Sabots des quatre pattes |
| `face_cream` | Crème museau | `#EDD6B0` | matte | Museau et menton |
| `nostril_dark` | Brun narine | `#3A2420` | matte | Narines |
| `eye_green` | Vert œil | `#46F08A` | emissive | Yeux |
| `ear_pink` | Rose oreille | `#E8907E` | matte | Oreilles |

Règles matériaux : un matériau Principled par id de palette (nom `mat_<id>`), Base Color = hex (en sRGB), Roughness 0.85 (matte) / 0.35 (glossy) / 0.25 + Metallic 0.8 (metal), `emissive` = Emission même couleur, strength 2.0. Aucune texture image, aucun vertex color.

## 5. Pièces (ordre = ordre de construction ; parent avant enfant)
| # | id | nom | groupe | parent | primitive | opts | pos (x,y,z) | size (x,y,z) | rot (deg) | miroir | couleur | détail |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | `body_core` | Corps central | corps | — | ico | subdiv=1 | [0, 0.2, 0.93] | [1.3, 1.9, 1] | [0, 0, 0] | non | `hide_red` | Masse centrale allongée, icosphère facettée aplatie : racine de toute la hiérarchie. |
| 2 | `chest` | Poitrail | corps | `body_core` | ico | subdiv=1 | [0, -0.75, 0.88] | [1.2, 0.95, 1] | [0, 0, 0] | non | `hide_orange` | Poitrail orange large qui avance vers -Y et porte les pattes avant, les épaulières et la tête. |
| 3 | `rump` | Arrière-train | corps | `body_core` | ico | subdiv=1 | [0, 0.75, 0.88] | [1.2, 0.9, 0.95] | [0, 0, 0] | non | `hide_orange` | Croupe orange, légèrement plus basse que le poitrail, porte les pattes arrière. |
| 4 | `crest_front` | Crête avant | crete | `body_core` | cone | sides=4 | [0, -0.3, 1.73] | [0.34, 0.34, 0.5] | [-20, 0, 0] | non | `hide_red` | Pointe rouge sur le dos, derrière la corne, inclinée de 20° vers l'arrière. |
| 5 | `crest_mid` | Crête centrale | crete | `body_core` | cone | sides=4 | [0, 0.4, 1.68] | [0.36, 0.36, 0.55] | [-20, 0, 0] | non | `hide_red` | Deuxième pointe, un peu plus haute que la crête avant ; même inclinaison. |
| 6 | `crest_rear` | Crête arrière | crete | `rump` | cone | sides=4 | [0, 1, 1.48] | [0.3, 0.3, 0.45] | [-25, 0, 0] | non | `hide_red` | Troisième pointe, plus petite, posée sur la croupe. |
| 7 | `tail` | Queue | corps | `rump` | cone | sides=5 | [0, 1.35, 1.03] | [0.2, 0.2, 0.45] | [-60, 0, 0] | non | `hide_red` | Petite queue rouge relevée vers l'arrière (déduite, non visible sur la capture). |
| 8 | `shoulder_plate` | Épaulière | plaques | `chest` | box | — | [0.6, -0.35, 1.13] | [0.22, 0.75, 0.8] | [0, 0, 0] | oui | `hide_light` | Plaque orange clair sur l'épaule, plate, dépasse de la paroi du poitrail vers l'extérieur (copie miroir à gauche). |
| 9 | `shoulder_spiral` | Spirale d'épaule | plaques | `shoulder_plate` | torus | sides=10, ring_ratio=0.35 | [0.73, -0.35, 1.13] | [0.6, 0.6, 0.06] | [0, 90, 0] | oui | `spiral_red` | Anneau rouge orangé posé à plat sur la face extérieure de l'épaulière, imite la spirale ; axe selon X. |
| 10 | `rump_plate` | Plaque de croupe | plaques | `rump` | box | — | [0.6, 0.75, 1.08] | [0.22, 0.8, 0.8] | [0, 0, 0] | oui | `hide_light` | Plaque orange clair sur le flanc de la croupe, même épaisseur que l'épaulière (copie miroir). |
| 11 | `rump_spiral` | Spirale de croupe | plaques | `rump_plate` | torus | sides=10, ring_ratio=0.35 | [0.73, 0.75, 1.08] | [0.6, 0.6, 0.06] | [0, 90, 0] | oui | `spiral_red` | Deuxième spirale, identique à celle de l'épaule, sur la plaque de croupe. |
| 12 | `fl_leg` | Patte avant | pattes | `chest` | box | taper=0.85 | [0.5, -0.7, 0.33] | [0.46, 0.5, 0.66] | [0, 0, 0] | oui | `hide_red` | Patte trapue légèrement conique, descend du poitrail au sol (copie miroir à gauche). |
| 13 | `fl_leg_band` | Rayure de patte avant | pattes | `fl_leg` | box | — | [0.5, -0.7, 0.5] | [0.5, 0.54, 0.12] | [0, 0, 0] | oui | `hide_dark` | Bande rouge sombre qui fait le rayage horizontal de la patte, à mi-hauteur de l'avant-bras. |
| 14 | `fl_hoof_in` | Sabot avant interne | pattes | `fl_leg` | ico | subdiv=0 | [0.3, -0.82, 0.14] | [0.22, 0.3, 0.28] | [0, 0, 0] | oui | `hoof_grey` | Sabot gris arrondi côté intérieur, dépasse vers l'avant (copie miroir). |
| 15 | `fl_hoof_mid` | Sabot avant central | pattes | `fl_leg` | ico | subdiv=0 | [0.5, -0.9, 0.14] | [0.22, 0.32, 0.28] | [0, 0, 0] | oui | `hoof_grey` | Sabot central, le plus avancé des trois (copie miroir). |
| 16 | `fl_hoof_out` | Sabot avant externe | pattes | `fl_leg` | ico | subdiv=0 | [0.7, -0.8, 0.14] | [0.22, 0.3, 0.28] | [0, 0, 0] | oui | `hoof_grey` | Sabot gris côté extérieur (copie miroir). |
| 17 | `rl_leg` | Patte arrière | pattes | `rump` | box | taper=0.85 | [0.5, 0.85, 0.33] | [0.46, 0.5, 0.66] | [0, 0, 0] | oui | `hide_red` | Patte arrière trapue, même gabarit que la patte avant (copie miroir à gauche). |
| 18 | `rl_leg_band` | Rayure de patte arrière | pattes | `rl_leg` | box | — | [0.5, 0.85, 0.5] | [0.5, 0.54, 0.12] | [0, 0, 0] | oui | `hide_dark` | Bande rouge sombre à mi-hauteur, comme sur la patte avant. |
| 19 | `rl_hoof_in` | Sabot arrière interne | pattes | `rl_leg` | ico | subdiv=0 | [0.36, 0.95, 0.14] | [0.24, 0.32, 0.28] | [0, 0, 0] | oui | `hoof_grey` | Sabot gris arrière côté intérieur (copie miroir). |
| 20 | `rl_hoof_out` | Sabot arrière externe | pattes | `rl_leg` | ico | subdiv=0 | [0.64, 0.95, 0.14] | [0.24, 0.32, 0.28] | [0, 0, 0] | oui | `hoof_grey` | Sabot gris arrière côté extérieur (copie miroir). |
| 21 | `head_skull` | Tête | tete | `chest` | ico | subdiv=1 | [0, -1.4, 0.98] | [0.95, 0.9, 0.8] | [0, 0, 0] | non | `hide_red` | Crâne rouge brique, icosphère facettée, porte la corne et le museau. |
| 22 | `snout` | Museau | tete | `head_skull` | box | — | [0, -1.85, 0.83] | [0.8, 0.55, 0.55] | [0, 0, 0] | non | `face_cream` | Museau crème en bloc carré, face avant plate vers -Y, sans rétrécissement. |
| 23 | `nostril` | Narine | tete | `snout` | box | — | [0.17, -2.13, 0.83] | [0.14, 0.05, 0.12] | [0, 0, 0] | oui | `nostril_dark` | Petit carré sombre sur la face avant du museau (copie miroir à gauche). |
| 24 | `chin` | Menton | tete | `head_skull` | box | — | [0, -1.85, 0.48] | [0.7, 0.5, 0.2] | [0, 0, 0] | non | `face_cream` | Mâchoire crème sous le museau, qui se prolonge jusqu'au bas du crâne. |
| 25 | `eye` | Œil | tete | `head_skull` | box | — | [0.42, -1.65, 1.03] | [0.1, 0.14, 0.12] | [0, 0, 0] | oui | `eye_green` | Petit œil vert émissif sur le flanc de la tête, légèrement à l'avant (copie miroir). |
| 26 | `ear` | Oreille | tete | `head_skull` | cone | sides=4 | [0.42, -1.2, 1.38] | [0.26, 0.22, 0.34] | [0, 25, 0] | oui | `ear_pink` | Oreille rose en pyramide, dressée et tournée de 25° vers l'extérieur (copie miroir). |
| 27 | `head_fin` | Aileron de tête | tete | `head_skull` | triprism | — | [0.5, -1, 1.43] | [0.3, 0.55, 0.4] | [0, 0, 0] | oui | `hide_red` | Petit aileron rouge en triangle sur le côté du crâne, derrière l'oreille (copie miroir). |
| 28 | `horn` | Corne | corne | `head_skull` | cone | sides=6 | [0, -1.98, 1.63] | [0.42, 0.42, 1.05] | [15, 0, 0] | non | `gold` | Grande corne dorée à 6 côtés, base posée sur le museau, pointe inclinée de 15° vers l'avant (-Y) ; pointe à ≈ 2.28 m. |
| 29 | `horn_ring_1` | Anneau flottant haut | corne | `horn` | torus | sides=12, ring_ratio=0.12 | [0, -2.05, 1.88] | [1.15, 1.15, 0.07] | [30, 0, 0] | non | `ring_cream` | Anneau crème de grand diamètre autour de la corne, incliné de 30°, sans contact avec la corne. |
| 30 | `horn_ring_2` | Anneau flottant bas | corne | `horn` | torus | sides=12, ring_ratio=0.12 | [0, -1.92, 1.48] | [0.95, 0.95, 0.07] | [-10, 12, 0] | non | `ring_cream` | Second anneau crème plus petit, plus bas, incliné dans l'autre sens (-10° X, 12° Y). |
| 31 | `ring_ball` | Boule rouge | corne | `horn_ring_1` | ico | subdiv=0 | [-0.5, -2.05, 2.23] | [0.24, 0.24, 0.24] | [0, 0, 0] | non | `ball_red` | Petite boule rouge brillante au bord gauche de l'anneau haut, sphère facettée subdiv 0. |

## 6. Étapes de construction (dans l'ordre)
1. Préparer la scène : unités métriques, grille 0.5 m, caméra orthographique Front (Num1). Créer une collection `monster_21_rhinoceros_corne_or`. Importer `reference.jpg` comme image de fond (Front) uniquement pour contrôle visuel. Créer les 13 matériaux de la palette (`mat_hide_orange`, `mat_hide_light`, `mat_hide_red`, `mat_hide_dark`, `mat_spiral_red`, `mat_gold`, `mat_ring_cream`, `mat_ball_red`, `mat_hoof_grey`, `mat_face_cream`, `mat_nostril_dark`, `mat_eye_green`, `mat_ear_pink`) avant tout objet.
2. Créer `body_core` (icosphère subdiv 1, mise à l'échelle 1.3×1.9×1.0, centre (0,0.2,1.05)). Appliquer l'échelle (Ctrl+A) ; shading Flat. C'est la racine : tous les autres objets seront parentés (Ctrl+P, Keep Transform) à leur `parent` du tableau.
3. Créer `chest` (icosphère 1.2×0.95×1.0 à (0,-0.75,1.0)) et `rump` (icosphère 1.2×0.9×0.95 à (0,0.75,1.0)), toutes deux orange. Le poitrail chevauche volontairement le corps central.
4. Poser les crêtes `crest_front` et `crest_mid` (cônes 4 côtés rouges, rot [-20,0,0] : pointe vers l'arrière), puis la crête `crest_rear` (cône 4 côtés, parenté à `rump`).
5. Ajouter la queue `tail` (cône 5 côtés rouge, rot [-60,0,0], parentée à `rump`) puis les épaulières `shoulder_plate` (boîte orange clair à x=+0.6, copie miroir).
6. Poser la spirale d'épaule `shoulder_spiral` (tore 10 côtés, ring_ratio 0.35, rot [0,90,0], parent `shoulder_plate`, copie miroir) ; l'anneau doit être à plat sur la face extérieure de l'épaulière.
7. Construire la plaque de croupe `rump_plate` (boîte orange clair à x=+0.6, parent `rump`, copie miroir) puis sa spirale `rump_spiral` (même tore que l'épaule, parent `rump_plate`, copie miroir).
8. Créer les pattes avant `fl_leg` (boîte taper 0.85 à x=+0.5, parent `chest`, copie miroir) puis leur rayure `fl_leg_band` (boîte rouge sombre 0.5×0.54×0.12 à z=0.62, parent `fl_leg`).
9. Ajouter les trois sabots gris de chaque patte avant : `fl_hoof_in` (x=0.3), `fl_hoof_mid` (x=0.5, le plus avancé à y=-0.9) et `fl_hoof_out` (x=0.7), icosphères subdiv 0 de 0.22×0.3×0.28 posées à z=0.14, copie miroir.
10. Construire les pattes arrière `rl_leg` (boîte taper 0.85 à x=+0.5, y=0.85, parent `rump`, copie miroir) puis sa rayure `rl_leg_band` (boîte rouge sombre à z=0.62, parent `rl_leg`).
11. Ajouter les deux sabots gris arrière `rl_hoof_in` (x=0.36) et `rl_hoof_out` (x=0.64), icosphères subdiv 0 de 0.24×0.32×0.28 à y=0.95, z=0.14, parentés à `rl_leg`, copie miroir. Vérifier que les quatre pattes touchent z=0.
12. Construire la tête : `head_skull` (icosphère subdiv 1, 0.95×0.9×0.8 à (0,-1.4,1.1), rouge, parent `chest`), puis le menton `chin` (boîte crème 0.7×0.5×0.2 à (0,-1.85,0.6), parent `head_skull`).
13. Poser le museau crème `snout` (boîte 0.8×0.55×0.55 à (0,-1.85,0.95), parent `head_skull`) et les deux narines sombres `nostril` (petits carrés 0.14×0.05×0.12 sur la face avant, copie miroir).
14. Ajouter les yeux verts `eye` (boîte émissive 0.1×0.14×0.12, copie miroir), les oreilles roses `ear` (cônes 4 côtés, rot [0,25,0], copie miroir) et les ailerons rouges `head_fin` (prismes triangulaires, copie miroir) sur le crâne.
15. Créer la corne dorée `horn` (cône 6 côtés 0.42×0.42×1.05 à (0,-1.98,1.75), rot [15,0,0], parent `head_skull`). Sa base doit tomber sur le museau, sa pointe à environ 2.28 m.
16. Ajouter les deux anneaux crème `horn_ring_1` (tore 12 côtés, rot [30,0,0], diamètre 1.15, parent `horn`) et `horn_ring_2` (rot [-10,12,0], diamètre 0.95, parent `horn`) sans les coller à la corne ; puis la boule rouge `ring_ball` au bord gauche de `horn_ring_1`.
17. Contrôle d'ensemble : comparer Front, Profil gauche et Dessus à la capture (superposer les vues), vérifier que tout est en shading Flat, appliquer échelles et rotations (Ctrl+A), vérifier les normales (Shift+N) et nommer chaque objet exactement par son id (suffixe `.L`/`.R` pour les miroirs).

## 7. Contraintes et règles à respecter
- Style low-poly facetté : ombrage Flat partout, aucun modificateur Subdivision, aucun Smooth shading, aucune texture image.
- Toutes les formes sont composées des 10 primitives de `primitives.py` (ico, box, cone, cylinder, pyramid, crystal, wedge, triprism, torus, octa) : ne pas sculpter, ne pas ajouter de détails au-delà de la liste.
- Le monstre regarde vers -Y, centré en X=0, pieds posés exactement sur z=0 ; symétrie parfaite en X pour toutes les pièces marquées `mirror_x`.
- Respecter les couleurs hex de la palette à l'identique ; un matériau par couleur, partagé entre tous les objets.
- Les éléments `emissive` (yeux) utilisent Emission (strength 2.0), pas de lumière de scène.
- La corne `horn` est la pièce la plus haute du modèle au sommet de sa pointe (≈ 2.28 m) ; les anneaux `horn_ring_1` et `ring_ball` peuvent monter à ≈ 2.5 m mais ne touchent jamais la corne.
- Les deux anneaux crème ne touchent pas la corne : laisser un écart d'au moins 0.2 m entre le tube de l'anneau et le cône.
- Les deux spirales (`shoulder_spiral`, `rump_spiral`) sont des tores à plat sur les plaques, jamais des pièces qui traversent le corps.
- Les quatre sabots gris `fl_hoof_*` et `rl_hoof_*` doivent toucher z=0 et ne jamais être sous le sol.
- Les pièces se chevauchent volontairement (poitrail et corps, tête et poitrail) ; aucune géométrie n'est détachée de son parent sans raison, sauf les anneaux et la boule qui flottent.
- Budget : ≤ 1600 triangles au total ; une icosphère = subdiv 1 maximum, les sabots en subdiv 0.
- Chaque objet porte le nom de son `id` de pièce ; hiérarchie conforme à la colonne `parent`.
- Livrer le modèle avec origine au sol (0,0,0) et rotation/échelle appliquées (Ctrl+A) sur tous les objets.

## 8. Pose, rig et animation
- **Pose de référence (celle de la capture)** : Pose neutre statique face caméra : tête basse, corne pointée vers l'avant, anneaux flottant à l'horizontale autour de la corne, pattes trapues écartées.
- **Idle** : Respiration : poitrail (`chest`) ±2 % en Z sur 1.6 s ; les deux anneaux `horn_ring_1` et `horn_ring_2` tournent autour de l'axe de la corne à 20°/s ; la boule `ring_ball` suit l'anneau haut.
- **Attaque / action** : La tête (`head_skull`) s'abaisse de 15° vers -Y en 0.2 s, la corne reste inclinée vers l'avant ; les yeux `eye` passent de 2 à 6 d'émission ; les anneaux s'écartent de 0.1 m le long de l'axe.

## 9. Éléments flottants et effets visuels
- Les deux anneaux `horn_ring_1` et `horn_ring_2` et la boule `ring_ball` flottent autour de la corne sans la toucher. Option VFX (moteur de jeu, pas Blender) : une lueur dorée légère sur la corne et des petites étincelles blanches autour des anneaux.

## 10. Pièges fréquents
- Oublier que `size` est donné AVANT rotation : pour la corne, la pointe monte vers +Z ; rot [15,0,0] la penche vers -Y sans la coucher.
- Copies miroir : ne pas simplement mettre l'échelle X à -1 sans recalculer les normales ; utiliser la formule rot = [rx,-ry,-rz].
- Ne pas lisser les icosphères : le côté facetté est l'identité visuelle du modèle.
- Les anneaux crème ne doivent pas être collés à la corne : ils doivent flotter, sinon la silhouette devient un cône simple et perd son effet 'corne cerclée'.

## 11. Checklist de validation (comparer au rendu Front / Profil / Dessus de la fiche)
- [ ] Vue Front : la corne dorée est centrée en X=0 et dépasse nettement le sommet de la tête.
- [ ] Vue Front : les deux anneaux crème sont visibles autour de la corne, la boule rouge est à gauche en haut.
- [ ] Vue Front : le museau crème est carré, deux narines sombres centrées sur la face avant.
- [ ] Vue Profil : la corne est inclinée de 15° vers l'avant (-Y) ; les crêtes rouges sont sur le dos, la queue est la partie la plus reculée.
- [ ] Vue Dessus : le corps est large et plat, les deux épaulières orange clair dépassent de chaque côté.
- [ ] Les 8 sabots gris touchent z=0 ; aucun sabot n'est sous le sol.
- [ ] Palette identique à la fiche (13 matériaux, 2 émissifs seulement : yeux ; anneaux et boule en glossy).
- [ ] Shading Flat, 0 modificateur, ≤ 1600 triangles, noms d'objets = ids.
