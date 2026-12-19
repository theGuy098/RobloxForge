# Fiche 02 — Golem moitié noir / moitié blanc

![fiche](fiche.png)

> Source : capture `reference.jpg` (modèle low-poly style Roblox). Données machine : `spec.json` (mêmes valeurs que ce document).

## 1. Identité
- **Slug** : `golem_duo_noir_blanc`   **Catégorie** : bipede
- **Résumé** : Golem bipède coupé en deux dans l'axe X : moitié gauche (x<0) noir violacé à veines orange, moitié droite (x>0) blanc cassé à veines cyan. Gros œil-anneau doré à pupille noire au torse, plaques d'épaules dorées, poings massifs à bracelets dorés, petite tête casquée en pointe avec un œil jaune côté noir et un œil cyan côté blanc.
- **Budget polygones** : ~1500 triangles cible ; ~972 triangles avec les primitives de la liste (38 pièces)

## 2. Repère, échelle et conventions
- Unités Blender = mètres. Origine = centre du monstre **au sol** (plan z=0). Le monstre **regarde vers -Y** (vue Front Num1 = on voit son visage).
- X = droite (vue de face), Y = profondeur (avant = -Y), Z = haut. `pos` = centre de la pièce en coordonnées **monde** ; `size` = dimensions de la boîte englobante (X,Y,Z locaux) **avant** rotation ; `rot` = Euler XYZ en degrés (ordre Blender XYZ) autour du centre de la pièce.
- `mirror_x: true` ⇒ créer aussi la copie miroir (x → -x ; rot = [rx, -ry, -rz]) : ne PAS la modéliser à la main.
- Dimensions déclarées : L(X) 2.60 × P(Y) 1.30 × H(Z) 2.00 m — mesurées sur les pièces : 2.54 × 1.47 × 2.01 m (z min 0.00).
- Primitives (définies dans `primitives.py` du zip) : box, ico (icosphère facettée, `subdiv` 0 ou 1), cone/cylinder/crystal (`sides`), pyramid, wedge (rampe), triprism (triangle extrudé : épines/plumes/ailerons), octa, torus (`ring_ratio`). `taper` = échelle XY du haut relatif au bas (z local +). Ombrage plat, pas de lissage, pas de subsurf.

## 3. Silhouette par vue
- **Face (Num1)** : Tronc massif en deux demi-volumes arrondis (noir à gauche, blanc à droite) ; anneau doré au centre exact du torse, plaques dorées horizontales qui débordent aux épaules ; bras pendants bien écartés, poings à hauteur de hanche ; jambes courtes et trapues. Tête étroite au sommet en pointe, séparée en deux par la couleur. Déduit en partie : l'angle de la capture est de trois quarts.
- **Profil gauche (Ctrl+Num3, tête à droite)** : Corps plutôt épais d'avant en arrière (≈ 1.3 m), pieds et bassin avancés vers -Y ; bras pendant devant le tronc avec les poings avancés vers -Y de 0.5 m environ ; tête petite placée presque au-dessus du torse, pointe orientée vers le haut et très légèrement vers l'arrière.
- **Dos (Ctrl+Num1)** : Déduit (non visible sur la capture) : dos arrondi en deux teintes, plaques dorées visibles sur les épaules, bassin plus étroit que le torse, pieds qui dépassent moins vers l'arrière que vers l'avant.
- **Dessus (Num7)** : Silhouette en ovale allongé 2.6 m × 1.3 m, avec les deux poings qui débordent vers l'avant (-Y) de chaque côté ; plaques d'épaules dorées en barres horizontales ; tête au centre de l'ovale, pointe visible.

## 4. Palette & matériaux
| id | nom | hex | finition | usage |
|---|---|---|---|---|
| `dark_body` | Noir violacé | `#2B2836` | matte | Moitié noire : torse, bassin, jambes, bras, tête gauche |
| `dark_shade` | Noir ardoise | `#3F3A4E` | matte | Pieds, poing et pointe de tête côté noir (un peu plus clairs que le corps) |
| `white_body` | Blanc cassé | `#E8E4DC` | matte | Moitié blanche : torse, bassin, jambes, bras, tête droite |
| `white_shade` | Blanc gris | `#BFBAB2` | matte | Pieds, poing et pointe de tête côté blanc (un peu plus gris) |
| `gold` | Or | `#E8B234` | metal | Anneau de l'œil, plaques d'épaules, bracelets de poignet |
| `steel` | Acier clair | `#8C8C98` | metal | Logement circulaire de l'œil, derrière l'anneau doré |
| `ring_black` | Noir pupille | `#0D0D12` | matte | Pupille centrale de l'œil-anneau |
| `vein_orange` | Orange veine | `#FF8A1F` | emissive | Veines lumineuses de la moitié noire (bras, jambe, torse) |
| `vein_cyan` | Cyan veine | `#3CE6E0` | emissive | Veines lumineuses de la moitié blanche et œil droit |
| `eye_yellow` | Jaune œil | `#FFD93A` | emissive | Œil de la tête côté noir |

Règles matériaux : un matériau Principled par id de palette (nom `mat_<id>`), Base Color = hex (en sRGB), Roughness 0.85 (matte) / 0.35 (glossy) / 0.25 + Metallic 0.8 (metal), `emissive` = Emission même couleur, strength 2.0. Aucune texture image, aucun vertex color.

## 5. Pièces (ordre = ordre de construction ; parent avant enfant)
| # | id | nom | groupe | parent | primitive | opts | pos (x,y,z) | size (x,y,z) | rot (deg) | miroir | couleur | détail |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | `torso_dark` | Torse moitié noire | tronc | — | ico | subdiv=1 | [-0.4, 0, 1.15] | [0.85, 0.85, 0.95] | [0, 0, 0] | non | `dark_body` | Demi-torse gauche (x<0), icosphère facettée subdiv 1 ; c'est la racine de toute la hiérarchie. |
| 2 | `torso_white` | Torse moitié blanche | tronc | `torso_dark` | ico | subdiv=1 | [0.4, 0, 1.15] | [0.85, 0.85, 0.95] | [0, 0, 0] | non | `white_body` | Demi-torse droit (x>0), même taille que le noir ; les deux demi-sphères se chevauchent de 5 cm au centre pour ne laisser aucun vide. |
| 3 | `eye_housing` | Logement de l'œil | oeil | `torso_dark` | cylinder | sides=12 | [0, -0.45, 1.18] | [0.84, 0.84, 0.18] | [90, 0, 0] | non | `steel` | Disque acier à 12 côtés, axe selon Y, centré sur le torse et dépassant de 0.1 m vers -Y. |
| 4 | `eye_ring` | Anneau doré de l'œil | oeil | `eye_housing` | torus | sides=12, ring_ratio=0.2 | [0, -0.56, 1.18] | [0.72, 0.72, 0.1] | [90, 0, 0] | non | `gold` | Gros anneau doré épais qui entoure la pupille ; c'est l'élément le plus visible de la capture. |
| 5 | `eye_pupil` | Pupille de l'œil | oeil | `eye_housing` | cylinder | sides=12 | [0, -0.52, 1.18] | [0.5, 0.5, 0.06] | [90, 0, 0] | non | `ring_black` | Disque noir plein au centre de l'anneau, légèrement en retrait de l'anneau. |
| 6 | `shoulder_plate` | Plaque d'épaule dorée | epaules | `torso_dark` | box | — | [0.8, 0, 1.48] | [0.55, 0.5, 0.1] | [0, 0, 0] | oui | `gold` | Plaque dorée horizontale posée sur le haut de chaque épaule (copie miroir à gauche) ; elle déborde de l'épaule vers l'extérieur. |
| 7 | `head_dark` | Tête moitié noire | tete | `torso_dark` | box | taper=[0.7, 0.8] | [-0.1, -0.02, 1.78] | [0.3, 0.34, 0.3] | [0, 0, 0] | non | `dark_body` | Demi-tête gauche, étroite, qui se resserre vers le haut (taper). |
| 8 | `head_white` | Tête moitié blanche | tete | `torso_white` | box | taper=[0.7, 0.8] | [0.1, -0.02, 1.78] | [0.3, 0.34, 0.3] | [0, 0, 0] | non | `white_body` | Demi-tête droite, identique à la gauche ; le joint vertical forme la ligne de séparation de la capture. |
| 9 | `head_tip_dark` | Pointe de casque noire | tete | `head_dark` | pyramid | — | [-0.06, 0, 1.93] | [0.12, 0.16, 0.16] | [0, 0, 0] | non | `dark_shade` | Pyramide à base carrée qui forme la pointe du casque, côté noir. |
| 10 | `head_tip_white` | Pointe de casque blanche | tete | `head_white` | pyramid | — | [0.06, 0, 1.93] | [0.12, 0.16, 0.16] | [0, 0, 0] | non | `white_shade` | Même pyramide côté blanc, légèrement plus grise. |
| 11 | `eye_dark` | Œil jaune de la tête noire | tete | `head_dark` | box | — | [-0.1, -0.19, 1.8] | [0.14, 0.04, 0.05] | [0, 0, -10] | non | `eye_yellow` | Fente jaune émissive sur la face avant de la demi-tête noire, légèrement inclinée. |
| 12 | `eye_white` | Œil cyan de la tête blanche | tete | `head_white` | box | — | [0.1, -0.19, 1.8] | [0.14, 0.04, 0.05] | [0, 0, 10] | non | `vein_cyan` | Fente cyan émissive sur la face avant de la demi-tête blanche, inclinée à l'inverse de l'œil jaune. |
| 13 | `vein_torso_dark` | Veine du torse noir | veines | `torso_dark` | box | — | [-0.55, -0.4, 1.05] | [0.03, 0.03, 0.42] | [0, 0, 0] | non | `vein_orange` | Filet orange vertical collé sur le flanc du torse noir, en bordure de l'anneau. |
| 14 | `vein_torso_white` | Veine du torse blanc | veines | `torso_white` | box | — | [0.55, -0.4, 1] | [0.03, 0.03, 0.5] | [0, 0, 0] | non | `vein_cyan` | Filet cyan vertical collé sur le flanc du torse blanc, symétrique du filet orange. |
| 15 | `hip_dark` | Bassin noir | bassin | `torso_dark` | box | — | [-0.32, 0, 0.66] | [0.6, 0.6, 0.22] | [0, 0, 0] | non | `dark_body` | Bloc de bassin côté noir, sous le torse, large et plat. |
| 16 | `hip_white` | Bassin blanc | bassin | `torso_white` | box | — | [0.32, 0, 0.66] | [0.6, 0.6, 0.22] | [0, 0, 0] | non | `white_body` | Bloc de bassin côté blanc, symétrique du noir. |
| 17 | `leg_dark` | Jambe noire | jambes | `hip_dark` | box | taper=0.9 | [-0.3, 0, 0.35] | [0.56, 0.56, 0.45] | [0, 0, 0] | non | `dark_body` | Jambe trapue légèrement plus étroite en haut (taper 0.9), du bassin jusqu'à 10 cm du sol. |
| 18 | `leg_white` | Jambe blanche | jambes | `hip_white` | box | taper=0.9 | [0.3, 0, 0.35] | [0.56, 0.56, 0.45] | [0, 0, 0] | non | `white_body` | Jambe blanche identique à la noire. |
| 19 | `foot_dark` | Pied noir | pieds | `leg_dark` | box | — | [-0.3, -0.12, 0.1] | [0.6, 0.74, 0.2] | [0, 0, 0] | non | `dark_shade` | Pied large et plat (0.2 m de haut) qui dépasse vers -Y ; posé exactement sur z=0. |
| 20 | `foot_white` | Pied blanc | pieds | `leg_white` | box | — | [0.3, -0.12, 0.1] | [0.6, 0.74, 0.2] | [0, 0, 0] | non | `white_shade` | Pied blanc gris, symétrique du pied noir, posé sur z=0. |
| 21 | `toes_dark` | Orteils noirs | pieds | `foot_dark` | box | — | [-0.3, -0.5, 0.1] | [0.56, 0.1, 0.16] | [0, 0, 0] | non | `dark_body` | Bande d'orteils en bloc à l'avant du pied, qui crée les crans visibles sur la capture. |
| 22 | `toes_white` | Orteils blancs | pieds | `foot_white` | box | — | [0.3, -0.5, 0.1] | [0.56, 0.1, 0.16] | [0, 0, 0] | non | `white_body` | Bande d'orteils blancs, symétrique du noir. |
| 23 | `leg_vein_dark` | Veine de jambe noire | veines | `leg_dark` | box | — | [-0.2, -0.27, 0.35] | [0.03, 0.03, 0.4] | [0, 0, 0] | non | `vein_orange` | Filet orange vertical sur la face avant de la jambe noire. |
| 24 | `leg_vein_white` | Veine de jambe blanche | veines | `leg_white` | box | — | [0.2, -0.25, 0.35] | [0.03, 0.03, 0.4] | [0, 0, 0] | non | `vein_cyan` | Filet cyan vertical sur la face avant de la jambe blanche. |
| 25 | `arm_up_dark` | Bras haut noir | bras_noir | `torso_dark` | box | taper=0.9 | [-1, -0.02, 1.2] | [0.3, 0.36, 0.48] | [0, 0, 0] | non | `dark_body` | Bras pendant qui sort de l'épaule noire, légèrement plus étroit en bas (taper 0.9). |
| 26 | `forearm_dark` | Avant-bras noir | bras_noir | `arm_up_dark` | box | — | [-1.02, -0.36, 0.98] | [0.3, 0.52, 0.3] | [0, 0, 0] | non | `dark_body` | Avant-bras horizontal qui part vers l'avant (-Y) depuis le coude. |
| 27 | `hand_dark` | Poing noir | bras_noir | `forearm_dark` | ico | subdiv=1 | [-1.06, -0.72, 0.9] | [0.36, 0.4, 0.3] | [0, 0, 0] | non | `dark_shade` | Poing facetté massif, icosphère subdiv 1, légèrement plus large que l'avant-bras. |
| 28 | `fingers_dark` | Doigts noirs | bras_noir | `hand_dark` | box | — | [-1.08, -0.92, 0.86] | [0.3, 0.1, 0.2] | [0, 0, 0] | non | `dark_body` | Bloc de doigts replié à l'avant du poing, qui forme la prise visible sur la capture. |
| 29 | `cuff_dark` | Bracelet doré noir | ornements | `forearm_dark` | cylinder | sides=10 | [-1.02, -0.6, 0.98] | [0.34, 0.34, 0.08] | [90, 0, 0] | non | `gold` | Anneau doré à 10 côtés au poignet, axe selon Y. |
| 30 | `arm_vein_dark` | Veine de bras noir | veines | `arm_up_dark` | box | — | [-1.16, -0.2, 1.2] | [0.03, 0.03, 0.42] | [0, 0, 0] | non | `vein_orange` | Filet orange sur le côté extérieur du bras haut noir. |
| 31 | `forearm_vein_dark` | Veine d'avant-bras noir | veines | `forearm_dark` | box | — | [-1.18, -0.3, 0.98] | [0.03, 0.04, 0.3] | [0, 0, 0] | non | `vein_orange` | Filet orange sur le côté extérieur de l'avant-bras noir. |
| 32 | `arm_up_white` | Bras haut blanc | bras_blanc | `torso_white` | box | taper=0.9 | [1, -0.02, 1.2] | [0.3, 0.36, 0.48] | [0, 0, 0] | non | `white_body` | Bras pendant blanc, symétrique du noir, légèrement plus étroit en bas (taper 0.9). |
| 33 | `forearm_white` | Avant-bras blanc | bras_blanc | `arm_up_white` | box | — | [1.06, -0.42, 0.95] | [0.32, 0.56, 0.3] | [0, 0, 0] | non | `white_body` | Avant-bras blanc un peu plus avancé que le noir (-Y), le poing se tend vers le spectateur. |
| 34 | `hand_white` | Poing blanc | bras_blanc | `forearm_white` | ico | subdiv=1 | [1.1, -0.78, 0.9] | [0.4, 0.44, 0.36] | [0, 0, 0] | non | `white_shade` | Poing facetté blanc gris, légèrement plus gros que le noir. |
| 35 | `fingers_white` | Doigts blancs | bras_blanc | `hand_white` | box | — | [1.1, -0.98, 0.86] | [0.32, 0.12, 0.24] | [0, 0, 0] | non | `white_body` | Bloc de doigts blancs empilés à l'avant du poing (les lignes de doigts de la capture). |
| 36 | `cuff_white` | Bracelet doré blanc | ornements | `forearm_white` | cylinder | sides=10 | [1.06, -0.68, 0.98] | [0.36, 0.36, 0.08] | [90, 0, 0] | non | `gold` | Anneau doré à 10 côtés au poignet blanc, axe selon Y. |
| 37 | `arm_vein_white` | Veine de bras blanc | veines | `arm_up_white` | box | — | [1.16, -0.2, 1.2] | [0.03, 0.03, 0.42] | [0, 0, 0] | non | `vein_cyan` | Filet cyan sur le côté extérieur du bras haut blanc. |
| 38 | `forearm_vein_white` | Veine d'avant-bras blanc | veines | `forearm_white` | box | — | [1.19, -0.4, 0.95] | [0.03, 0.04, 0.3] | [0, 0, 0] | non | `vein_cyan` | Filet cyan sur le côté extérieur de l'avant-bras blanc. |

## 6. Étapes de construction (dans l'ordre)
1. Préparer la scène : unités métriques, grille 0.5 m, caméra orthographique Front (Num1). Créer une collection `monster_02_golem_duo_noir_blanc`. Importer `reference.jpg` comme image de fond (Front) uniquement pour contrôle visuel. Créer les 10 matériaux de la palette (`mat_dark_body`, `mat_dark_shade`, `mat_white_body`, `mat_white_shade`, `mat_gold`, `mat_steel`, `mat_ring_black`, `mat_vein_orange`, `mat_vein_cyan`, `mat_eye_yellow`) avant tout objet ; les quatre émissifs ont Emission strength 2.0.
2. Créer `torso_dark` (icosphère subdiv 1, échelle 0.85×0.85×0.95, centre (-0.4,0,1.15)) : c'est la racine, parent null. Appliquer l'échelle (Ctrl+A), shading Flat. Créer `torso_white` (même réglages, centre (0.4,0,1.15)) puis le parenter à `torso_dark` (Ctrl+P, Keep Transform).
3. Poser le logement de l'œil `eye_housing` (cylindre 12 côtés, rot [90,0,0], centre (0,-0.45,1.18)), puis `eye_ring` (tore ring_ratio 0.2, 12 segments, 0.72 m) et `eye_pupil` (disque noir 0.5 m). Les trois sont parentés à `eye_housing` pour l'anneau et la pupille, et `eye_housing` à `torso_dark`.
4. Ajouter les deux plaques d'épaule `shoulder_plate` (boîte dorée 0.7×0.6×0.12 à x=+0.85, z=1.5, parent `torso_dark`) puis créer la copie miroir X en x=-0.85 avec la formule de `fiche.md` (rot = [rx,-ry,-rz]).
5. Construire la tête : `head_dark` (boîte taper [0.7,0.8], 0.22×0.4×0.4 à (-0.1,-0.02,1.78)) et `head_white` (même boîte à x=+0.1, parent `torso_white`). Ajouter les pointes `head_tip_dark` (pyramide à x=-0.06, z=2.0) et `head_tip_white` (pyramide à x=+0.06, z=2.0).
6. Poser les deux yeux de tête : `eye_dark` (fente jaune émissive, rot [0,0,-10], parent `head_dark`) et `eye_white` (fente cyan émissive, rot [0,0,10], parent `head_white`). Vérifier qu'ils dépassent de la face avant de 1 cm, pas plus.
7. Ajouter les veines du torse : `vein_torso_dark` (filet orange 0.03×0.03×0.42, x=-0.55, y=-0.4) et `vein_torso_white` (filet cyan 0.03×0.03×0.5, x=+0.55, y=-0.4), chacun parenté à son demi-torse.
8. Créer le bassin : `hip_dark` (boîte 0.6×0.6×0.22 à (-0.32,0,0.66)) et `hip_white` (même boîte à x=+0.32, parent `torso_white`).
9. Construire les jambes : `leg_dark` (boîte taper 0.9, 0.5×0.52×0.5 à (-0.3,0,0.35), parent `hip_dark`) et `leg_white` (même à x=+0.3). Puis les pieds `foot_dark` et `foot_white` (boîtes plates 0.6×0.74×0.2 à y=-0.12, z=0.1) et les bandes d'orteils `toes_dark` et `toes_white` (0.56×0.1×0.16, y=-0.5). Tous les pieds touchent z=0.
10. Ajouter les veines de jambe `leg_vein_dark` (orange, x=-0.2, y=-0.27) et `leg_vein_white` (cyan, x=+0.2, y=-0.25), chacune collée sur la face avant de sa jambe.
11. Construire le bras noir : `arm_up_dark` (boîte taper 0.9, 0.3×0.36×0.48 à (-1.0,-0.02,1.2), parent `torso_dark`), puis `forearm_dark` (0.3×0.52×0.3 à (-1.02,-0.36,0.98)) et `hand_dark` (icosphère 0.36×0.4×0.3 à (-1.06,-0.72,0.9)), enfin `fingers_dark` (0.3×0.1×0.2 à (-1.08,-0.92,0.86)).
12. Finir le bras noir : `cuff_dark` (cylindre doré 10 côtés, rot [90,0,0], à (-1.02,-0.6,0.98)), `arm_vein_dark` (orange sur le côté extérieur du bras haut) et `forearm_vein_dark` (orange sur l'avant-bras).
13. Construire le bras blanc, en miroir mais plus avancé : `arm_up_white` (boîte taper 0.9 à (1.0,-0.02,1.2), parent `torso_white`), `forearm_white` (0.32×0.56×0.3 à (1.06,-0.42,0.95)), `hand_white` (icosphère 0.4×0.44×0.36 à (1.1,-0.78,0.9)) et `fingers_white` (0.32×0.12×0.24 à (1.1,-0.98,0.86)).
14. Finir le bras blanc : `cuff_white` (cylindre doré 10 côtés, rot [90,0,0], à (1.06,-0.68,0.98)), `arm_vein_white` (cyan sur le bras haut) et `forearm_vein_white` (cyan sur l'avant-bras).
15. Contrôle d'ensemble : comparer Front, Profil gauche et Dessus à la fiche (superposer les vues sur la capture). Vérifier que les deux demi-corps ont la même forme et que la ligne de séparation noir/blanc passe par l'anneau et la tête.
16. Finition : tout en shading Flat, aucun modificateur, appliquer échelles et rotations (Ctrl+A) sur chaque objet, vérifier les normales (Shift+N), nommer chaque objet exactement par son id de pièce et hiérarchiser selon la colonne parent. Exporter avec l'origine au sol.

## 7. Contraintes et règles à respecter
- Style low-poly facetté : ombrage Flat partout, aucun modificateur Subdivision, aucun Smooth shading, aucune texture image.
- Toutes les formes sont composées des 10 primitives de `primitives.py` (ico, box, cone, cylinder, pyramid, crystal, wedge, triprism, torus, octa) : ne pas sculpter ni ajouter de détails au-delà de la liste.
- Le monstre regarde vers -Y, centré en X=0, pieds posés exactement sur z=0 ; la moitié noire est en x<0 et la moitié blanche en x>0, la ligne de séparation passe par l'axe X=0.
- Les pièces ne sont PAS en miroir là où les couleurs diffèrent : chaque demi-corps est décrit explicitement avec sa couleur. Seules les plaques d'épaule dorées utilisent mirror_x.
- Respecter les couleurs hex de la palette à l'identique ; un matériau par couleur, partagé entre tous les objets.
- Les éléments émissifs (veines orange et cyan, yeux jaune et cyan) utilisent Emission (strength 2.0), pas de lumière de scène.
- Les deux moitiés doivent avoir exactement les mêmes proportions : tête noire = tête blanche, bras noir = bras blanc (le blanc avance de 5 cm vers -Y).
- L'anneau doré de l'œil est centré sur X=0 et Z=1.18 ; son diamètre (0.72 m) est le plus grand détail visible de face.
- Budget : ≤ 1500 triangles au total ; une icosphère = subdiv 1 maximum.
- Chaque objet porte le nom de son `id` de pièce ; hiérarchie conforme à la colonne `parent`.
- Les pieds, poings et pointes de casque sont en teintes proches mais distinctes de leur corps (dark_shade et white_shade).

## 8. Pose, rig et animation
- **Pose de référence (celle de la capture)** : Pose neutre statique face caméra : bras pendants écartés, poings à hauteur de hanche, tête droite. Les deux demi-corps restent symétriques sur X sauf pour les couleurs.
- **Idle** : Respiration : torse (`torso_dark` et `torso_white`) ±2 % en Z sur 1.8 s ; l'anneau de l'œil (`eye_ring`) pulse en émission de 2 à 3 ; les yeux de tête clignotent toutes les 4 s (`eye_dark` et `eye_white`).
- **Attaque / action** : Les deux poings (`hand_dark`, `hand_white`) se relèvent de 0.2 m en Z puis avancent de 0.3 m vers -Y en 0.2 s ; l'anneau (`eye_ring`) passe en émission 6 et la pupille reste noire.

## 9. Éléments flottants et effets visuels
- Aucun objet flottant. Option VFX (moteur de jeu, pas Blender) : petites étincelles orange du côté noir et cyan du côté blanc autour des veines.

## 10. Pièges fréquents
- Ne pas utiliser mirror_x sur les pièces de couleur différente : la copie miroir reprendrait la couleur de l'autre côté. Les demi-corps sont décrits deux fois.
- Oublier que `size` est donné AVANT rotation : pour un cylindre dont l'axe est Y, utiliser rot [90,0,0] et garder la hauteur dans size[2].
- Ne pas lisser les icosphères : la facette est l'identité visuelle du modèle.
- Les deux demi-torses se chevauchent au centre ; si on les écarte, une fente noire ou blanche apparaît entre eux et l'anneau de l'œil perd son point d'attache.

## 11. Checklist de validation (comparer au rendu Front / Profil / Dessus de la fiche)
- [ ] Vue Front : moitié noire à gauche (x<0), moitié blanche à droite (x>0), séparation nette au centre de la tête et du torse.
- [ ] Vue Front : anneau doré centré en X=0 et Z=1.18, pupille noire visible au centre.
- [ ] Vue Front : plaques dorées symétriques au-dessus des épaules, débordant vers l'extérieur.
- [ ] Vue Profil : les poings et les pieds sont les parties les plus avancées (-Y) ; le bassin est le plus reculé.
- [ ] Vue Dessus : silhouette ovale 2.6 m × 1.3 m, poings qui débordent vers l'avant.
- [ ] Les quatre pieds touchent z=0 ; aucune pièce n'est sous le sol.
- [ ] Yeux : jaune côté noir, cyan côté blanc ; veines orange côté noir, cyan côté blanc.
- [ ] Palette identique à la fiche (10 matériaux, 4 émissifs), shading Flat, 0 modificateur, ≤ 1500 triangles, noms d'objets = ids.
