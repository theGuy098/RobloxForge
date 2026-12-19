# Fiche 12 — Fleur carnivore

![fiche](fiche.png)

> Source : capture `reference.jpg` (modèle low-poly style Roblox). Données machine : `spec.json` (mêmes valeurs que ce document).

## 1. Identité
- **Slug** : `fleur_carnivore`   **Catégorie** : plante
- **Résumé** : Plante carnivore trapue : une fleur à 5 pétales rose vif, chacun bordé d'une pointe pêche, qui entoure une gueule verte hérissée de crocs crème ; tige verte épaisse qui sort d'un bulbe vert à pointes lime, et 2 racines-pattes marron qui s'écartent au sol. Yeux jaunes sous une arcade lime.
- **Budget polygones** : ~1500 triangles cible ; ~846 triangles avec les primitives de la liste (30 pièces)

## 2. Repère, échelle et conventions
- Unités Blender = mètres. Origine = centre du monstre **au sol** (plan z=0). Le monstre **regarde vers -Y** (vue Front Num1 = on voit son visage).
- X = droite (vue de face), Y = profondeur (avant = -Y), Z = haut. `pos` = centre de la pièce en coordonnées **monde** ; `size` = dimensions de la boîte englobante (X,Y,Z locaux) **avant** rotation ; `rot` = Euler XYZ en degrés (ordre Blender XYZ) autour du centre de la pièce.
- `mirror_x: true` ⇒ créer aussi la copie miroir (x → -x ; rot = [rx, -ry, -rz]) : ne PAS la modéliser à la main.
- Dimensions déclarées : L(X) 1.80 × P(Y) 1.30 × H(Z) 2.60 m — mesurées sur les pièces : 1.94 × 1.23 × 2.63 m (z min 0.00).
- Primitives (définies dans `primitives.py` du zip) : box, ico (icosphère facettée, `subdiv` 0 ou 1), cone/cylinder/crystal (`sides`), pyramid, wedge (rampe), triprism (triangle extrudé : épines/plumes/ailerons), octa, torus (`ring_ratio`). `taper` = échelle XY du haut relatif au bas (z local +). Ombrage plat, pas de lissage, pas de subsurf.

## 3. Silhouette par vue
- **Face (Num1)** : Fleur en éventail : pétale du haut vertical, deux pétales latéraux à ±72° et deux pétales inférieurs à ±144° ; visage vert au centre avec gueule horizontale en bas du cercle, crocs visibles ; bulbe trapu en bas, 2 racines marron qui s'écartent en V.
- **Profil gauche (Ctrl+Num3, tête à droite)** : Tête en avant du bulbe : le menton (lime) et la gueule avancent vers -Y ; la tige monte presque verticale puis la fleur se déporte légèrement vers l'avant. Pétales en éventail perpendiculaire au profil.
- **Dos (Ctrl+Num1)** : Dos du bulbe arrondi vert, pointes lime en couronne, tige épaisse, cinq pétales rose vif vus de dos (face arrière des pétales unie, sans détails). Racines marron visibles dessous (déduit).
- **Dessus (Num7)** : Cercle de cinq pétales (pentagone irrégulier) autour de la tête ; les pointes pêche forment un pentagone de diamètre ≈ 1.6 m ; bulbe centré en dessous, racines qui sortent aux 4 points cardinaux (déduit pour le dessus du bulbe).

## 4. Palette & matériaux
| id | nom | hex | finition | usage |
|---|---|---|---|---|
| `petal_pink` | Rose vif | `#E0185F` | glossy | Cinq pétales |
| `petal_peach` | Pêche | `#F5A27A` | matte | Pointes des pétales |
| `leaf_dark` | Vert sombre | `#1F6B33` | matte | Visage, cœur de la fleur |
| `leaf_mid` | Vert moyen | `#3E9A3A` | matte | Tige, bulbe, joues |
| `lime` | Lime | `#9BD63A` | glossy | Arcade, lèvre supérieure, pointes du bulbe, menton |
| `mouth_magenta` | Intérieur magenta | `#6B1F4D` | matte | Intérieur de la gueule |
| `tooth_cream` | Crème croc | `#F4EBD0` | matte | Dents supérieures et inférieures |
| `eye_yellow` | Jaune œil | `#F2D230` | emissive | Yeux |
| `root_brown` | Marron racine | `#9A5B2A` | matte | Racines-pattes, orteils |

Règles matériaux : un matériau Principled par id de palette (nom `mat_<id>`), Base Color = hex (en sRGB), Roughness 0.85 (matte) / 0.35 (glossy) / 0.25 + Metallic 0.8 (metal), `emissive` = Emission même couleur, strength 2.0. Aucune texture image, aucun vertex color.

## 5. Pièces (ordre = ordre de construction ; parent avant enfant)
| # | id | nom | groupe | parent | primitive | opts | pos (x,y,z) | size (x,y,z) | rot (deg) | miroir | couleur | détail |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | `bulb_base` | Bulbe de base | corps | — | ico | subdiv=1 | [0, 0.05, 0.5] | [0.95, 0.85, 0.75] | [0, 0, 0] | non | `leaf_mid` | Bulbe trapu vert moyen, icosphère facettée ; racine de toute la hiérarchie, centre à z=0.5. |
| 2 | `bulb_side` | Bulbe latéral | corps | `bulb_base` | ico | subdiv=1 | [0.5, -0.05, 0.42] | [0.4, 0.38, 0.38] | [0, 0, 0] | oui | `lime` | Petit bulbe lime collé au flanc du bulbe principal (copie miroir à gauche). |
| 3 | `spike_1` | Pointe centrale du bulbe | feuilles | `bulb_base` | cone | sides=5 | [0, -0.12, 0.98] | [0.36, 0.36, 0.42] | [0, 0, 0] | non | `lime` | Pointe lime dressée au sommet du bulbe, 5 côtés, pointe vers +Z. |
| 4 | `spike_2` | Pointe latérale du bulbe | feuilles | `bulb_base` | cone | sides=5 | [0.28, -0.2, 0.88] | [0.3, 0.3, 0.36] | [0, 20, 0] | oui | `lime` | Pointe lime inclinée de 20° vers l'extérieur (copie miroir à gauche). |
| 5 | `spike_3` | Pointe avant du bulbe | feuilles | `bulb_base` | cone | sides=5 | [0, 0.15, 0.92] | [0.28, 0.28, 0.34] | [15, 0, 0] | non | `lime` | Pointe lime penchée de 15° vers -Y, la plus petite des trois. |
| 6 | `stem` | Tige | tige | `bulb_base` | cylinder | sides=8, taper=0.8 | [0, 0.05, 1.2] | [0.4, 0.4, 0.66] | [0, 0, 0] | non | `leaf_mid` | Tige cylindrique 8 côtés, épaisse en bas (taper 0.8 vers le haut), ancrée au bulbe, monte jusqu'au cœur de la fleur. |
| 7 | `flower_core` | Cœur de la fleur | fleur | `stem` | ico | subdiv=1 | [0, 0, 1.8] | [0.62, 0.5, 0.62] | [0, 0, 0] | non | `leaf_dark` | Tête de la plante, icosphère aplatie en profondeur ; racine des pétales et du visage. |
| 8 | `cheek` | Joue | visage | `flower_core` | ico | subdiv=1 | [0.38, -0.12, 1.78] | [0.3, 0.42, 0.42] | [0, 0, 0] | oui | `leaf_mid` | Masse verte qui relie le cœur aux pétales latéraux (copie miroir à gauche). |
| 9 | `petal_top` | Pétale du haut | petales | `flower_core` | box | taper=1.35 | [0, 0, 2.18] | [0.36, 0.14, 0.8] | [0, 0, 0] | non | `petal_pink` | Pétale vertical, plat, qui s'élargit vers la pointe (taper 1.7). Centre à 0.38 m du cœur. |
| 10 | `petal_tip_top` | Pointe pêche du pétale du haut | petales | `petal_top` | pyramid | — | [0, 0, 2.48] | [0.5, 0.18, 0.3] | [0, 0, 0] | non | `petal_peach` | Pyramide pêche qui termine le pétale, apex vers le haut. |
| 11 | `petal_right` | Pétale droit | petales | `flower_core` | box | taper=1.35 | [0.36, 0, 1.917] | [0.36, 0.14, 0.8] | [0, 72, 0] | oui | `petal_pink` | Pétale orienté à 72° du haut vers +X, même largeur que le pétale du haut (copie miroir = pétale gauche à -72°). |
| 12 | `petal_tip_right` | Pointe pêche du pétale droit | petales | `petal_right` | pyramid | — | [0.647, 0, 2.01] | [0.5, 0.18, 0.3] | [0, 72, 0] | oui | `petal_peach` | Pointe pêche du pétale droit, apex dans la direction du pétale. |
| 13 | `petal_lower_right` | Pétale bas droit | petales | `flower_core` | box | taper=1.35 | [0.224, 0, 1.493] | [0.36, 0.14, 0.8] | [0, 144, 0] | oui | `petal_pink` | Pétale incliné à 144° du haut, qui pend sous la gueule (copie miroir = pétale bas gauche). |
| 14 | `petal_tip_lower_right` | Pointe pêche du pétale bas droit | petales | `petal_lower_right` | pyramid | — | [0.4, 0, 1.25] | [0.5, 0.18, 0.3] | [0, 144, 0] | oui | `petal_peach` | Pointe pêche du pétale bas droit. |
| 15 | `face_plate` | Plaque du visage | visage | `flower_core` | box | — | [0, -0.36, 1.78] | [0.7, 0.22, 0.5] | [0, 0, 0] | non | `leaf_dark` | Plaque verte plate qui forme la face avant du cœur, tournée vers -Y. |
| 16 | `lip_upper` | Lèvre supérieure | visage | `face_plate` | box | — | [0, -0.44, 1.98] | [0.72, 0.2, 0.16] | [-8, 0, 0] | non | `lime` | Lèvre lime qui recouvre la rangée de dents du haut, inclinée de -8° vers l'avant. |
| 17 | `lip_lower` | Lèvre inférieure | visage | `face_plate` | box | — | [0, -0.48, 1.6] | [0.6, 0.2, 0.16] | [15, 0, 0] | non | `leaf_mid` | Mâchoire inférieure verte, basculée de 15° vers le bas. |
| 18 | `mouth_inner` | Intérieur de la gueule | visage | `face_plate` | box | — | [0, -0.46, 1.8] | [0.56, 0.1, 0.18] | [0, 0, 0] | non | `mouth_magenta` | Plaque magenta sombre entre les deux lèvres, visible dans la gueule ouverte. |
| 19 | `chin_spike` | Pointe du menton | visage | `face_plate` | cone | sides=4 | [0, -0.6, 1.52] | [0.2, 0.2, 0.34] | [110, 0, 0] | non | `lime` | Cône lime à 4 côtés sous la lèvre inférieure, apex vers l'avant et le bas (rot X = 110°). |
| 20 | `brow` | Arcade lime | visage | `face_plate` | box | — | [0.18, -0.44, 2.14] | [0.44, 0.12, 0.09] | [0, 20, 0] | oui | `lime` | Arcade lime au-dessus de l'œil, inclinée de 20° vers le centre (copie miroir à gauche). |
| 21 | `eye` | Œil | visage | `face_plate` | box | — | [0.2, -0.44, 2.06] | [0.14, 0.05, 0.1] | [0, 15, 0] | oui | `eye_yellow` | Œil jaune émissif en fente, sous l'arcade lime (copie miroir à gauche). |
| 22 | `tooth_up_1` | Dent haute centrale | dents | `lip_upper` | cone | sides=4 | [0, -0.5, 1.84] | [0.08, 0.08, 0.2] | [180, 0, 0] | non | `tooth_cream` | Croc crème à 4 côtés pendu sous la lèvre supérieure, pointe vers le bas (rot X = 180°). |
| 23 | `tooth_up_2` | Dent haute | dents | `lip_upper` | cone | sides=4 | [0.16, -0.5, 1.84] | [0.08, 0.08, 0.2] | [180, 0, 0] | oui | `tooth_cream` | Croc crème supérieur, deuxième dent (copie miroir à gauche). |
| 24 | `tooth_up_3` | Dent haute de coin | dents | `lip_upper` | cone | sides=4 | [0.3, -0.48, 1.9] | [0.07, 0.07, 0.16] | [180, 0, 0] | oui | `tooth_cream` | Petit croc crème à la commissure, plus court (copie miroir à gauche). |
| 25 | `tooth_low_1` | Dent basse centrale | dents | `lip_lower` | cone | sides=4 | [0.08, -0.5, 1.66] | [0.07, 0.07, 0.16] | [0, 0, 0] | oui | `tooth_cream` | Croc crème qui monte de la lèvre inférieure, pointe vers le haut (copie miroir à gauche). |
| 26 | `tooth_low_2` | Dent basse | dents | `lip_lower` | cone | sides=4 | [0.24, -0.5, 1.64] | [0.06, 0.06, 0.14] | [0, 0, 0] | oui | `tooth_cream` | Croc crème inférieur plus court, en retrait (copie miroir à gauche). |
| 27 | `root_leg` | Racine-patte | racines | `bulb_base` | box | — | [0.575, -0.05, 0.22] | [0.22, 0.22, 0.72] | [0, -72, 0] | oui | `root_brown` | Racine-patte marron qui sort du bas du bulbe et s'écarte vers l'extérieur et le bas, inclinée de 72° (copie miroir à gauche). |
| 28 | `root_foot_claw` | Pied de racine | racines | `root_leg` | cone | sides=4 | [0.9, -0.05, 0.12] | [0.14, 0.14, 0.22] | [180, 0, 0] | oui | `root_brown` | Extrémité pointue qui touche le sol, pointe vers le bas (rot X = 180°). |
| 29 | `toe_front` | Orteil avant | racines | `root_leg` | cone | sides=4 | [0.88, -0.2, 0.08] | [0.12, 0.12, 0.3] | [90, 0, 0] | oui | `root_brown` | Orteil marron pointant vers -Y (rot X = 90°), copie miroir à gauche. |
| 30 | `toe_back` | Orteil arrière | racines | `root_leg` | cone | sides=4 | [0.9, 0.12, 0.08] | [0.12, 0.12, 0.3] | [-90, 0, 0] | oui | `root_brown` | Orteil marron pointant vers +Y (rot X = -90°), copie miroir à gauche. |

## 6. Étapes de construction (dans l'ordre)
1. Préparer la scène : unités métriques, grille 0.5 m, caméra orthographique Front (Num1). Créer une collection `monster_12_fleur_carnivore`. Importer `reference.jpg` comme image de fond (Front) uniquement pour contrôle visuel. Créer les 9 matériaux de la palette (`mat_petal_pink`, `mat_petal_peach`, `mat_leaf_dark`, `mat_leaf_mid`, `mat_lime`, `mat_mouth_magenta`, `mat_tooth_cream`, `mat_eye_yellow`, `mat_root_brown`) avant tout objet.
2. Créer `bulb_base` (icosphère subdiv 1, mise à l'échelle 0.95×0.85×0.75, centre (0,0.05,0.5)) : c'est la racine de la hiérarchie. Appliquer l'échelle (Ctrl+A), shading **Flat**. Créer ensuite `bulb_side` (icosphère lime à x=+0.5, z=0.42) puis sa copie miroir X en x=-0.5 (Mirror ou rot = [rx,-ry,-rz]).
3. Poser les pointes lime du sommet du bulbe : `spike_1` (cône 5 côtés au centre, z=0.98), `spike_2` (cône 5 côtés à x=+0.28, rot Y=+20°, puis miroir) et `spike_3` (cône 5 côtés penché de 15° vers -Y, z=0.92).
4. Créer `stem` (cylindre 8 côtés, taper 0.8, centre (0,0.05,1.2), 0.4×0.4×0.66) parenté à `bulb_base`. Elle doit traverser le haut du bulbe pour éviter tout jour visible à la jonction.
5. Construire le cœur `flower_core` (icosphère aplatie 0.62×0.5×0.62 à (0,0,1.8), parenté à `stem`), puis les joues `cheek` (icosphères 0.3×0.42×0.42 à x=±0.38, vert moyen) qui le relient aux pétales latéraux.
6. Poser le pétale du haut `petal_top` (boîte 0.42×0.16×0.9, taper 1.7, centre (0,0,2.18)), puis sa pointe pêche `petal_tip_top` (pyramide 0.5×0.18×0.3, centre (0,0,2.48), apex vers +Z).
7. Poser le pétale droit `petal_right` (boîte rot Y=+72°, centre (0.36,0,1.917), taper 1.7) puis sa copie miroir = pétale gauche à -72°. Vérifier qu'elle est bien symétrique par rapport à x=0.
8. Ajouter la pointe pêche `petal_tip_right` (pyramide rot Y=+72°, centre (0.647,0,2.01)) dans le prolongement de `petal_right`, puis sa copie miroir.
9. Poser le pétale bas droit `petal_lower_right` (boîte rot Y=+144°, centre (0.2235,0,1.493), taper 1.7) qui pend sous la gueule, puis sa copie miroir = pétale bas gauche à -144°.
10. Ajouter la pointe pêche `petal_tip_lower_right` (pyramide rot Y=+144°, centre (0.4,0,1.25)) au bout de `petal_lower_right`, puis sa copie miroir.
11. Construire le visage : `face_plate` (boîte verte 0.7×0.22×0.5 à (0,-0.36,1.78), parent `flower_core`), `lip_upper` (lèvre lime 0.72×0.2×0.16 à z=1.98, rot X=-8°), `mouth_inner` (plaque magenta 0.56×0.1×0.18 à y=-0.46) et `lip_lower` (mâchoire verte basculée de 15°).
12. Ajouter `chin_spike` (cône lime 4 côtés, 0.2×0.2×0.34, rot X=110°) sous la mâchoire inférieure : son apex pointe vers l'avant et le bas.
13. Poser les arcades lime `brow` (boîte 0.44×0.12×0.09 à x=±0.18, rot Y=±20°) puis les yeux jaunes `eye` (boîte 0.14×0.05×0.1 à x=±0.2, z=2.06, rot Y=±15°) sous chaque arcade.
14. Dents du haut : `tooth_up_1` (cône 4 côtés, centre x=0, pointe vers le bas), `tooth_up_2` (cône 4 côtés à x=+0.16, miroir), `tooth_up_3` (plus petite, à la commissure x=+0.3, miroir). Toutes parentées à `lip_upper`.
15. Dents du bas : `tooth_low_1` (cône 4 côtés à x=+0.08, pointe vers le haut, miroir) et `tooth_low_2` (plus courte, à x=+0.24, miroir), parentées à `lip_lower`. Vérifier que les pointes basses et hautes se croisent sans se traverser.
16. Construire les racines-pattes `root_leg` (boîte marron 0.22×0.22×0.72, centre (0.575,-0.05,0.22), rot Y=-72°, parent `bulb_base`) puis sa copie miroir à gauche. Vérifier que les pointes touchent z=0.
17. Finir chaque racine : `root_foot_claw` (cône 4 côtés, pointe vers le bas, rot X=180°, au bout de `root_leg`), `toe_front` (orteil 4 côtés pointant vers -Y) et `toe_back` (orteil 4 côtés pointant vers +Y), avec copies miroir.
18. Contrôle d'ensemble : comparer Front, Profil gauche et Dessus à la fiche, vérifier que tout est en shading Flat, appliquer échelles/rotations (Ctrl+A), vérifier les normales (Shift+N), nommer chaque objet exactement par son id (suffixe `.L`/`.R` pour les miroirs) et hiérarchiser selon la colonne parent.

## 7. Contraintes et règles à respecter
- Style low-poly facetté : ombrage Flat partout, aucun modificateur Subdivision, aucun Smooth shading, aucune texture image.
- Toutes les formes sont composées des 10 primitives de `primitives.py` (ico, box, cone, cylinder, pyramid, crystal, wedge, triprism, torus, octa) : ne pas sculpter, ne pas ajouter de détails au-delà de la liste.
- Le monstre regarde vers -Y, centré en X=0, bulbe et racines posés sur z=0 ; symétrie parfaite en X pour toutes les pièces marquées `mirror_x`, sauf les 5 pétales dont la copie miroir donne bien le pétale opposé.
- Respecter les couleurs hex de la palette à l'identique ; un matériau par couleur, partagé entre tous les objets.
- Les pétales sont à 72° et 144° du haut : pétale du haut à 0°, latéraux à ±72°, bas à ±144°. Ne pas les placer à 90°/180°.
- Le pétale du haut mesure 0.9 m de long (base à 1.73 m, pointe à 2.63 m) ; la fleur dépasse le bulbe de ≈ 1.8 m.
- Les pointes pêches sont des pyramides de 0.5 × 0.18 × 0.3 m, collées à l'extrémité de chaque pétale, sans dépasser de plus de 2 cm.
- Les dents sont des cônes 4 côtés ; les 2 orteils et le pied de racine sont des cônes 4 côtés ; les pointes du bulbe sont des cônes 5 côtés.
- Budget : ≤ 1500 triangles au total ; une icosphère = subdiv 1 maximum.
- Chaque objet porte le nom de son `id` de pièce ; hiérarchie conforme à la colonne `parent`.
- Les éléments émissifs (œil jaune) utilisent Emission (strength 2.0), pas de lumière de scène.

## 8. Pose, rig et animation
- **Pose de référence (celle de la capture)** : Pose neutre statique face caméra, gueule ouverte, 5 pétales déployés, deux racines-pattes écartées au sol.
- **Idle** : Respiration : le bulbe `bulb_base` ±2 % en Z sur 1.6 s ; la fleur (`flower_core` et ses pétales) oscille de ±3° en rotation Z en décalé de 0.2 s ; les pointes `spike_1`, `spike_2`, `spike_3` vibrent de ±2°.
- **Attaque / action** : La gueule `lip_lower` et `chin_spike` s'ouvrent de +30° en X en 0.15 s ; la tige `stem` se tend vers l'avant de 0.3 m ; `eye` pulse en émissif (2 → 5).

## 9. Éléments flottants et effets visuels
- Aucun objet flottant. Option VFX (moteur de jeu, pas Blender) : petites particules de pollen rose autour des pétales.

## 10. Pièges fréquents
- Oublier que `size` est donné AVANT rotation : pour les pétales, la longueur est sur Z local (0.9) et la rotation Y les oriente ; ne pas échanger X et Z.
- Copies miroir : ne pas simplement mettre l'échelle X à -1 sans recalculer les normales ; utiliser la formule rot = [rx,-ry,-rz].
- Ne pas lisser les icosphères : le côté facetté est l'identité visuelle du modèle.
- Le taper 1.7 des pétales élargit vers la pointe : si on inverse le sens (taper < 1), on obtient des pétales en goutte qui ne ressemblent pas à la capture.

## 11. Checklist de validation (comparer au rendu Front / Profil / Dessus de la fiche)
- [ ] Vue Front : les cinq pétales sont visibles, le pétale du haut est le plus haut, symétrie parfaite sur x.
- [ ] Vue Front : la gueule est dans le bas du cœur, avec crocs crème visibles et lèvre lime au-dessus.
- [ ] Vue Profil : la gueule et le menton sont la partie la plus avancée (-Y), la tige monte presque verticale.
- [ ] Vue Dessus : cinq pointes pêche en pentagone, sans superposition entre pétales latéraux et bas.
- [ ] Les 2 racines-pattes touchent z=0 ; aucune pièce n'est sous le sol.
- [ ] Pointes lime du bulbe : trois pointes, `spike_1` la plus haute, `spike_3` la plus petite.
- [ ] Palette identique à la fiche (9 matériaux, 1 émissif).
- [ ] Shading Flat, 0 modificateur, ≤ 1500 triangles, noms d'objets = ids.
