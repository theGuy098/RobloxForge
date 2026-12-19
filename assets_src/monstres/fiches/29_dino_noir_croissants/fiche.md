# Fiche 29 — Dino noir à croissants rouges

![fiche](fiche.png)

> Source : capture `reference.jpg` (modèle low-poly style Roblox). Données machine : `spec.json` (mêmes valeurs que ce document).

## 1. Identité
- **Slug** : `dino_noir_croissants`   **Catégorie** : bipede
- **Résumé** : Dinosaure bipède trapu à corps noir-anthracite, deux grandes cornes rouges en croissant qui sortent de l'arrière du crâne, ventre rouge-rose en plaques segmentées, gueule noire à crocs crème, yeux orange émissifs, griffes rouges aux quatre membres, halo rose lumineux au sol. Capture en vue trois-quarts gauche, monstre tourné vers la caméra.
- **Budget polygones** : ~1800 triangles cible ; ~962 triangles avec les primitives de la liste (33 pièces)

## 2. Repère, échelle et conventions
- Unités Blender = mètres. Origine = centre du monstre **au sol** (plan z=0). Le monstre **regarde vers -Y** (vue Front Num1 = on voit son visage).
- X = droite (vue de face), Y = profondeur (avant = -Y), Z = haut. `pos` = centre de la pièce en coordonnées **monde** ; `size` = dimensions de la boîte englobante (X,Y,Z locaux) **avant** rotation ; `rot` = Euler XYZ en degrés (ordre Blender XYZ) autour du centre de la pièce.
- `mirror_x: true` ⇒ créer aussi la copie miroir (x → -x ; rot = [rx, -ry, -rz]) : ne PAS la modéliser à la main.
- Dimensions déclarées : L(X) 2.40 × P(Y) 3.20 × H(Z) 2.50 m — mesurées sur les pièces : 2.40 × 3.27 × 2.56 m (z min 0.00).
- Primitives (définies dans `primitives.py` du zip) : box, ico (icosphère facettée, `subdiv` 0 ou 1), cone/cylinder/crystal (`sides`), pyramid, wedge (rampe), triprism (triangle extrudé : épines/plumes/ailerons), octa, torus (`ring_ratio`). `taper` = échelle XY du haut relatif au bas (z local +). Ombrage plat, pas de lissage, pas de subsurf.

## 3. Silhouette par vue
- **Face (Num1)** : Tête noire trapue au centre, deux cornes rouges en croissant qui montent de part et d'autre du crâne puis se recourbent vers l'intérieur ; poitrail rouge-rose visible sous la tête ; deux bras noirs repliés aux coudes, mains à trois griffes rouges ; pieds arrière larges de chaque côté.
- **Profil gauche (Ctrl+Num3, tête à droite)** : Corps incliné vers l'avant, tête basse et avancée (vers -Y), gueule ouverte à l'avant ; dos noir bas avec une crête triangulaire ; queue qui part de la croupe, remonte légèrement et se termine en pointe ; ventre rouge en 3 plaques ; griffes rouges pointant vers l'avant.
- **Dos (Ctrl+Num1)** : Large dos noir arrondi, crête dorsale en lame, deux épaulières gris anthracite de chaque côté ; les cornes rouges dépassent du crâne de part et d'autre ; la queue sort au milieu de la croupe et s'élève en pointe ; pieds arrière visibles en bas de chaque côté.
- **Dessus (Num7)** : Ovale noir allongé (environ 1.0 × 2.6 m) : la tête et le museau forment la pointe avant (-Y), les deux cornes rouges encadrent le crâne en forme de V ouvert, la queue prolonge l'arrière (+Y) ; les épaulières forment deux bosses symétriques sur les côtés.

## 4. Palette & matériaux
| id | nom | hex | finition | usage |
|---|---|---|---|---|
| `body_dark` | Noir anthracite | `#2B2930` | matte | Corps, tête, cou, bras, pattes arrière, queue |
| `body_mid` | Gris anthracite clair | `#3F3C46` | matte | Épaulières, crête dorsale, extrémité de queue |
| `horn_red` | Rouge corne | `#E53943` | matte | Cornes en croissant, griffes des mains et des pieds |
| `belly_pink` | Rose-rouge ventre | `#D2505F` | matte | Plaques du ventre et du poitrail |
| `mouth_red` | Rouge gueule | `#B3303F` | matte | Intérieur de la gueule |
| `tooth` | Crème croc | `#F3E9E4` | matte | Crocs supérieurs et inférieurs |
| `eye_orange` | Orange œil | `#FF7A1F` | emissive | Yeux en fente |
| `glow_pink` | Rose halo | `#FF6E8C` | emissive | Halo au sol et taches lumineuses sous les pattes avant |

Règles matériaux : un matériau Principled par id de palette (nom `mat_<id>`), Base Color = hex (en sRGB), Roughness 0.85 (matte) / 0.35 (glossy) / 0.25 + Metallic 0.8 (metal), `emissive` = Emission même couleur, strength 2.0. Aucune texture image, aucun vertex color.

## 5. Pièces (ordre = ordre de construction ; parent avant enfant)
| # | id | nom | groupe | parent | primitive | opts | pos (x,y,z) | size (x,y,z) | rot (deg) | miroir | couleur | détail |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | `torso_core` | Torse | corps | — | ico | subdiv=1 | [0, 0.1, 0.95] | [1, 1.1, 0.8] | [0, 0, 0] | non | `body_dark` | Masse centrale trapue et facettée ; racine de toute la hiérarchie. Centre légèrement décalé vers +Y pour que la croupe soit plus large que le poitrail. |
| 2 | `chest` | Poitrail | corps | `torso_core` | ico | subdiv=1 | [0, -0.3, 1.05] | [0.9, 0.8, 0.9] | [0, 0, 0] | non | `body_dark` | Poitrail plus haut et plus large que la croupe, qui avance vers -Y ; porte la tête, les bras et le ventre. |
| 3 | `belly_1` | Plaque de ventre haute | ventre | `chest` | box | — | [0, -0.72, 1.12] | [0.7, 0.16, 0.18] | [-8, 0, 0] | non | `belly_pink` | Première plaque rouge-rose sous le poitrail, légèrement inclinée vers le bas. |
| 4 | `belly_2` | Plaque de ventre centrale | ventre | `chest` | box | — | [0, -0.74, 0.96] | [0.72, 0.16, 0.18] | [-8, 0, 0] | non | `belly_pink` | Deuxième plaque, la plus large, au centre du ventre. |
| 5 | `belly_3` | Plaque de ventre basse | ventre | `chest` | box | — | [0, -0.7, 0.8] | [0.64, 0.16, 0.18] | [-8, 0, 0] | non | `belly_pink` | Troisième plaque, plus étroite, qui touche presque la ligne de la patte arrière. |
| 6 | `neck` | Cou | tete | `chest` | box | taper=0.85 | [0, -0.55, 1.45] | [0.55, 0.5, 0.4] | [-35, 0, 0] | non | `body_dark` | Cou court incliné vers l'avant et le haut, à 35 degrés. |
| 7 | `head` | Tête | tete | `neck` | ico | subdiv=1 | [0, -0.72, 1.68] | [0.62, 0.66, 0.5] | [0, 0, 0] | non | `body_dark` | Crâne noir facetté, un peu plus haut que large ; c'est la pièce d'ancrage des cornes. |
| 8 | `brow_ridge` | Arcade sourcilière | tete | `head` | box | — | [0.2, -0.88, 1.82] | [0.3, 0.18, 0.1] | [0, 0, -15] | oui | `body_mid` | Arcade gris anthracite au-dessus de l'œil, inclinée vers l'intérieur (copie miroir à gauche). |
| 9 | `snout` | Museau | tete | `head` | box | taper=0.8 | [0, -1.08, 1.5] | [0.42, 0.5, 0.34] | [-8, 0, 0] | non | `body_dark` | Museau en tronc de pyramide, rétréci vers l'avant, bouche ouverte vers le bas. |
| 10 | `mouth_inner` | Intérieur de gueule | tete | `snout` | box | — | [0, -1.1, 1.36] | [0.34, 0.34, 0.12] | [0, 0, 0] | non | `mouth_red` | Plaque rouge foncé visible entre le museau et la mâchoire ouverte. |
| 11 | `lower_jaw` | Mâchoire inférieure | tete | `head` | box | — | [0, -1, 1.3] | [0.4, 0.46, 0.12] | [12, 0, 0] | non | `body_dark` | Mâchoire noire basculée de 12 degrés vers l'avant, dessous la gueule. |
| 12 | `tooth_up` | Croc supérieur | tete | `snout` | cone | sides=4 | [0.12, -1.2, 1.36] | [0.07, 0.07, 0.14] | [180, 0, 0] | oui | `tooth` | Croc crème pointe vers le bas, à 4 côtés (copie miroir à gauche). |
| 13 | `tooth_low` | Croc inférieur | tete | `lower_jaw` | cone | sides=4 | [0.1, -1.12, 1.2] | [0.06, 0.06, 0.12] | [0, 0, 0] | oui | `tooth` | Croc crème pointe vers le haut, à 4 côtés, miroir. |
| 14 | `eye` | Œil orange | tete | `head` | box | — | [0.18, -0.9, 1.7] | [0.14, 0.05, 0.07] | [0, 12, -10] | oui | `eye_orange` | Fente orange émissive, légèrement inclinée (copie miroir à gauche). |
| 15 | `horn_base` | Corne rouge, base | cornes | `head` | triprism | — | [0.3, -0.5, 1.95] | [0.34, 0.42, 0.62] | [-10, 35, 0] | oui | `horn_red` | Première partie de la corne en croissant : part de l'arrière du crâne, s'écarte vers l'extérieur à environ 35 degrés, copie miroir à gauche. |
| 16 | `horn_tip` | Corne rouge, pointe | cornes | `horn_base` | triprism | — | [0.5, -0.42, 2.3] | [0.28, 0.34, 0.5] | [15, -25, 0] | oui | `horn_red` | Pointe de la corne qui se recourbe vers l'intérieur et vers l'avant (-Y), miroir à gauche. |
| 17 | `back_ridge` | Crête dorsale | dos | `torso_core` | triprism | — | [0, 0.5, 1.4] | [0.14, 0.9, 0.35] | [-20, 0, 0] | non | `body_mid` | Lame triangulaire qui court sur le dos, de l'épaule à la croupe, pointe légèrement vers l'arrière. |
| 18 | `shoulder_plate` | Épaulière | dos | `chest` | box | — | [0.42, 0.05, 1.25] | [0.44, 0.6, 0.2] | [0, 0, -12] | oui | `body_mid` | Plaque gris anthracite posée sur l'épaule, légèrement inclinée vers l'extérieur (copie miroir à gauche). |
| 19 | `tail_base` | Queue, base | queue | `torso_core` | cone | sides=6 | [0, 1.05, 1] | [0.42, 0.42, 0.7] | [-75, 0, 0] | non | `body_dark` | Cône à 6 côtés qui sort de la croupe, incliné de 75 degrés vers l'arrière et légèrement vers le haut. |
| 20 | `tail_tip` | Queue, pointe | queue | `tail_base` | triprism | — | [0, 1.55, 1.15] | [0.16, 0.4, 0.34] | [-75, 0, 0] | non | `body_mid` | Pointe de queue en lame plate, même inclinaison que la base. |
| 21 | `fl_arm` | Bras avant | bras | `chest` | box | taper=0.9 | [0.52, -0.42, 0.98] | [0.32, 0.36, 0.55] | [-20, 0, 0] | oui | `body_dark` | Bras épais qui descend de l'épaule, coude plié vers l'arrière (copie miroir à gauche). |
| 22 | `fl_forearm` | Avant-bras | bras | `fl_arm` | box | — | [0.58, -0.6, 0.6] | [0.28, 0.3, 0.5] | [-10, 0, 0] | oui | `body_dark` | Avant-bras vertical, légèrement plus fin que le bras. |
| 23 | `fl_hand` | Main avant | bras | `fl_forearm` | box | — | [0.6, -0.72, 0.32] | [0.34, 0.42, 0.22] | [0, 0, 0] | oui | `body_dark` | Main plate noire qui dépasse vers l'avant (-Y), à environ 0.3 m du sol (miroir à gauche). |
| 24 | `fl_claw_in` | Griffe de main interne | bras | `fl_hand` | cone | sides=4 | [0.46, -0.97, 0.3] | [0.09, 0.09, 0.2] | [90, 0, 0] | oui | `horn_red` | Griffe rouge pointant vers l'avant (-Y), côté interne, à 4 côtés. |
| 25 | `fl_claw_out` | Griffe de main externe | bras | `fl_hand` | cone | sides=4 | [0.72, -0.95, 0.3] | [0.09, 0.09, 0.2] | [90, 0, 0] | oui | `horn_red` | Griffe rouge externe, pointant vers l'avant (-Y), à 4 côtés, miroir. |
| 26 | `rl_thigh` | Cuisse arrière | pattes | `torso_core` | box | taper=0.85 | [0.5, 0.35, 0.5] | [0.44, 0.66, 0.9] | [0, 0, 0] | oui | `body_dark` | Cuisse trapue qui part de la croupe et descend au sol, un peu plus étroite en haut (taper 0.85) ; copie miroir à gauche. |
| 27 | `rl_foot` | Pied arrière | pattes | `rl_thigh` | box | — | [0.5, -0.05, 0.12] | [0.5, 0.72, 0.24] | [0, 0, 0] | oui | `body_dark` | Pied large et plat posé sur le sol, dépasse vers l'avant (-Y) ; copie miroir à gauche. |
| 28 | `rl_claw_in` | Griffe de pied interne | pattes | `rl_foot` | cone | sides=4 | [0.32, -0.5, 0.12] | [0.12, 0.12, 0.22] | [90, 0, 0] | oui | `horn_red` | Griffe rouge interne pointant vers l'avant, à 4 côtés. |
| 29 | `rl_claw_mid` | Griffe de pied centrale | pattes | `rl_foot` | cone | sides=4 | [0.5, -0.54, 0.12] | [0.13, 0.13, 0.26] | [90, 0, 0] | oui | `horn_red` | Griffe centrale, la plus longue, pointant vers l'avant ; copie miroir. |
| 30 | `rl_claw_out` | Griffe de pied externe | pattes | `rl_foot` | cone | sides=4 | [0.68, -0.5, 0.12] | [0.12, 0.12, 0.22] | [90, 0, 0] | oui | `horn_red` | Griffe rouge externe, légèrement écartée ; copie miroir. |
| 31 | `ground_halo` | Halo au sol | vfx | `torso_core` | torus | sides=24, ring_ratio=0.12 | [0, -0.2, 0.03] | [2.4, 2.6, 0.05] | [0, 0, 0] | non | `glow_pink` | Anneau plat rose émissif posé au sol, très fin (ring_ratio 0.12), autour des pattes ; axe vertical. |
| 32 | `glow_spot_a` | Tache lumineuse avant gauche | vfx | `torso_core` | octa | — | [-0.95, -0.85, 0.1] | [0.2, 0.2, 0.2] | [0, 0, 0] | non | `glow_pink` | Petite gemme rose émissive posée au sol devant la patte avant, côté gauche de l'image (position déduite). |
| 33 | `glow_spot_b` | Tache lumineuse avant droite | vfx | `torso_core` | octa | — | [-0.55, -1.15, 0.1] | [0.18, 0.18, 0.18] | [0, 0, 0] | non | `glow_pink` | Seconde tache rose plus petite, un peu plus avancée au sol (position déduite). |

## 6. Étapes de construction (dans l'ordre)
1. Préparer la scène : unités en mètres, caméra orthographique Front (Num1), collection `monster_29_dino_noir_croissants`. Importer `refs/29.jpg` en image de fond (vue Front) uniquement pour contrôle. Créer les 8 matériaux de la palette (`mat_body_dark`, `mat_body_mid`, `mat_horn_red`, `mat_belly_pink`, `mat_mouth_red`, `mat_tooth`, `mat_eye_orange`, `mat_glow_pink`) avant tout objet.
2. Créer `torso_core` (icosphère subdiv 1, échelle 1.0×1.1×0.8, centre (0,0.1,0.95)). Appliquer l'échelle (Ctrl+A), shading Flat. C'est la racine : tous les autres objets seront parentés (Ctrl+P, Keep Transform) à leur `parent` du tableau.
3. Créer `chest` (icosphère subdiv 1, 0.9×0.8×0.9 à (0,-0.3,1.05)) puis `back_ridge` (prisme triangulaire, pointe vers l'arrière, rot [-20,0,0]) sur le dos de `torso_core`. Vérifier que `chest` dépasse vers -Y.
4. Poser le ventre : `belly_1`, `belly_2` et `belly_3` (boîtes rouge-rose de 0.16 m d'épaisseur, rot [-8,0,0]) empilées sous `chest`, en cascade de la plus large (`belly_2`) vers les bords. Elles doivent dépasser du poitrail d'environ 2 cm.
5. Ajouter les épaulières `shoulder_plate` (boîte gris anthracite, rot [0,0,-12], x=+0.42) avec leur copie miroir à x=-0.42, posées sur le haut de `chest`.
6. Construire le cou `neck` (boîte taper 0.85, rot [-35,0,0]) puis la tête `head` (icosphère subdiv 1, 0.62×0.66×0.5 à (0,-0.72,1.68)), tous deux noirs. `neck` doit rentrer dans `chest` et dans `head`.
7. Ajouter les détails de tête : `brow_ridge` (arcade gris anthracite, rot [0,0,-15], x=+0.2, miroir) et `eye` (fente orange émissive 0.14×0.05×0.07, rot [0,12,-10], x=+0.18, miroir). Les deux sont parentés à `head`.
8. Construire le museau `snout` (boîte taper 0.8, rot [-8,0,0], centre (0,-1.08,1.5)) et la gueule `mouth_inner` (boîte rouge foncé 0.34×0.34×0.12 au bas du museau). Les deux sont parentés à `head`.
9. Ajouter la mâchoire `lower_jaw` (boîte noire rot [12,0,0] sous la gueule, parentée à `head`) puis les crocs : `tooth_up` (cône 4 côtés, rot [180,0,0], crème, miroir, parent `snout`) et `tooth_low` (cône 4 côtés pointe vers le haut, crème, miroir, parent `lower_jaw`).
10. Construire les cornes en croissant : `horn_base` (prisme triangulaire rouge, rot [-10,35,0], x=+0.3) puis `horn_tip` (prisme plus fin, rot [15,-25,0], parenté à `horn_base`, recourbé vers l'intérieur), avec copie miroir des deux. Vérifier que les deux cornes encadrent le crâne en V ouvert.
11. Construire le bras avant `fl_arm` (boîte taper 0.9, rot [-20,0,0], x=+0.52, parent `chest`), puis `fl_forearm` (avant-bras vertical, parent `fl_arm`) et `fl_hand` (main plate qui dépasse vers -Y, parent `fl_forearm`). Miroir à x=-0.52 pour chaque élément.
12. Ajouter les griffes de main `fl_claw_in` et `fl_claw_out` (cônes 4 côtés, rot [90,0,0] pour pointer vers -Y, rouges, parent `fl_hand`), avec leurs miroirs. Deux griffes par main suffisent pour la capture ; la troisième est déduite au centre.
13. Construire les cuisses arrière `rl_thigh` (boîte taper 0.85 à x=+0.5, y=0.35, miroir) puis les pieds `rl_foot` (boîte plate parentée à la cuisse, dépasse vers -Y). Vérifier que les pieds touchent exactement z=0.
14. Ajouter les griffes de pied `rl_claw_in`, `rl_claw_mid` et `rl_claw_out` (cônes 4 côtés, rot [90,0,0], rouges, parent `rl_foot`), trois par pied, `rl_claw_mid` la plus longue (0.26 contre 0.22).
15. Construire la queue : `tail_base` (cône 6 côtés, rot [-75,0,0], sort de la croupe) puis `tail_tip` (prisme triangulaire en lame, même rotation, parent `tail_base`). La queue doit remonter légèrement vers l'arrière.
16. Ajouter les éléments visuels au sol : `ground_halo` (tore plat rose émissif, size 2.4×2.6×0.05, ring_ratio 0.12, 24 segments) puis les deux gemmes roses `glow_spot_a` et `glow_spot_b` (octaèdres émissifs posés au sol devant les pattes avant). Ces trois pièces ne doivent pas toucher les pieds.
17. Contrôle d'ensemble : comparer Front, Profil et Dessus à la capture (superposer les vues), vérifier que tout est en shading Flat, appliquer échelles et rotations (Ctrl+A), vérifier les normales (Shift+N), nommer chaque objet exactement par son id (suffixe `.L` ou `.R` pour les miroirs) et hiérarchiser selon la colonne `parent`.

## 7. Contraintes et règles à respecter
- Style low-poly facetté : ombrage Flat partout, aucun modificateur Subdivision, aucun Smooth shading, aucune texture image.
- Toutes les formes sont composées des 10 primitives de `primitives.py` (ico, box, cone, cylinder, pyramid, crystal, wedge, triprism, torus, octa) : pas de sculpture, pas de détail au-delà de la liste.
- Le monstre regarde vers -Y, centré en X=0, pieds posés exactement sur z=0 ; symétrie parfaite en X pour toutes les pièces marquées `mirror_x`.
- Respecter les couleurs hex de la palette à l'identique ; un matériau par couleur, partagé entre tous les objets.
- Les éléments `emissive` (yeux orange, halo rose, taches au sol) utilisent Emission (strength 2.0), pas de lumière de scène.
- Les cornes rouges sont les seules pièces rouges vives avec les griffes : ne pas les teinter en rose ; le ventre reste rose-rouge plus sombre (`belly_pink`).
- Les deux cornes ont une hauteur ≈ 2.5 m à leur sommet, le crâne est à ≈ 1.9 m ; le dos noir culmine à ≈ 1.4 m au niveau de `chest`.
- Les pièces se chevauchent volontairement (cou, tête et poitrail sans espace visible) ; aucune géométrie n'est détachée du parent sans raison.
- Budget : ≤ 1800 triangles au total ; une icosphère = subdiv 1 maximum.
- Chaque objet porte le nom de son `id` de pièce ; hiérarchie conforme à la colonne `parent`.
- Griffes : cônes 4 côtés pointant vers -Y (rot [90,0,0]) ; crocs : cônes 4 côtés, pointe en bas (supérieurs) ou en haut (inférieurs).
- Livrer le modèle avec origine au sol (0,0,0) et rotation/échelle appliquées (Ctrl+A) sur tous les objets.

## 8. Pose, rig et animation
- **Pose de référence (celle de la capture)** : Pose neutre statique, monstre tourné vers la caméra en trois-quarts. Tête basse et avancée, cornes rouges dressées, gueule ouverte ; bras avant repliés, pieds arrière écartés.
- **Idle** : Respiration : `chest` ±2 % en Z sur 1.6 s ; `head` oscille ±4° en Z ; `tail_base` balance ±6° en Z en décalé de 0.3 s ; halo `ground_halo` pulse en opacité de 60 % à 100 %.
- **Attaque / action** : `lower_jaw` s'ouvre à +25° en 0.15 s, `head` avance de 0.25 m vers -Y, cornes basculent de +10° en X ; `eye` et `glow_spot_a` / `glow_spot_b` passent en émission 2 → 6.

## 9. Éléments flottants et effets visuels
- Aucun objet flottant. Option VFX (moteur de jeu, pas Blender) : petites étincelles roses autour du halo au sol.

## 10. Pièges fréquents
- Oublier que `size` est donné AVANT rotation : ne pas échanger X/Z après avoir tourné un cône (rot [90,0,0] pour pointer vers -Y).
- Copies miroir : ne pas simplement mettre l'échelle X à -1 sans recalculer les normales ; utiliser la formule rot = [rx,-ry,-rz].
- Ne pas lisser les icosphères : le côté facetté est l'identité visuelle du modèle.
- Les cornes ne doivent pas être des tubes : ce sont des prismes triangulaires plats, sinon la silhouette en croissant est perdue.
- Le halo au sol est un tore très fin : s'il est trop épais il masque les pieds.

## 11. Checklist de validation (comparer au rendu Front / Profil / Dessus de la fiche)
- [ ] Vue Front : les deux cornes rouges encadrent la tête en V ouvert, symétrie parfaite.
- [ ] Vue Front : ventre rouge-rose visible sous le poitrail, en trois plaques.
- [ ] Vue Profil : la tête est la partie la plus avancée (-Y) ; la queue est la plus reculée (+Y).
- [ ] Vue Dessus : tête et museau forment la pointe avant, la queue prolonge l'arrière.
- [ ] Les 4 pieds touchent z=0 ; aucune pièce n'est sous le sol, le halo reste à z≈0.
- [ ] Toutes les griffes sont rouges et pointent vers l'avant (-Y) ; crocs crème, supérieurs vers le bas, inférieurs vers le haut.
- [ ] Palette identique à la fiche (8 matériaux, 2 émissifs).
- [ ] Shading Flat, 0 modificateur, ≤ 1800 triangles, noms d'objets = ids.
