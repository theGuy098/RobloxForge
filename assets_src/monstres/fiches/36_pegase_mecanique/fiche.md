# Fiche 36 — Pégase mécanique

![fiche](fiche.png)

> Source : capture `reference.jpg` (modèle low-poly style Roblox). Données machine : `spec.json` (mêmes valeurs que ce document).

## 1. Identité
- **Slug** : `pegase_mecanique`   **Catégorie** : volant
- **Résumé** : Créature blanche et noire en vol stationnaire, vue de face, avec deux ailes mécaniques articulées dorées et blanches : deux bras dorés (épaule, coude, avant-bras) portent des panneaux de plumes plats superposés. Corps noir et blanc, ceinture dorée en V sur le poitrail, tête blanche à crête grise, queue en plumes blanches pointant vers le bas.
- **Budget polygones** : ~1200 triangles cible ; ~1378 triangles avec les primitives de la liste (33 pièces)

## 2. Repère, échelle et conventions
- Unités Blender = mètres. Origine = centre du monstre **au sol** (plan z=0). Le monstre **regarde vers -Y** (vue Front Num1 = on voit son visage).
- X = droite (vue de face), Y = profondeur (avant = -Y), Z = haut. `pos` = centre de la pièce en coordonnées **monde** ; `size` = dimensions de la boîte englobante (X,Y,Z locaux) **avant** rotation ; `rot` = Euler XYZ en degrés (ordre Blender XYZ) autour du centre de la pièce.
- `mirror_x: true` ⇒ créer aussi la copie miroir (x → -x ; rot = [rx, -ry, -rz]) : ne PAS la modéliser à la main.
- Dimensions déclarées : L(X) 3.00 × P(Y) 1.00 × H(Z) 1.70 m — mesurées sur les pièces : 3.16 × 0.82 × 1.80 m (z min 1.00).
- Primitives (définies dans `primitives.py` du zip) : box, ico (icosphère facettée, `subdiv` 0 ou 1), cone/cylinder/crystal (`sides`), pyramid, wedge (rampe), triprism (triangle extrudé : épines/plumes/ailerons), octa, torus (`ring_ratio`). `taper` = échelle XY du haut relatif au bas (z local +). Ombrage plat, pas de lissage, pas de subsurf.

## 3. Silhouette par vue
- **Face (Num1)** : Envergure d'environ 3.0 m, presque symétrique : deux bras dorés qui montent légèrement vers l'extérieur (≈ 15-20°), trois panneaux de plumes blancs superposés par aile (haut, milieu, bas) et une pointe blanche au bout. Corps étroit au centre (≈ 0.5 m), tête blanche au sommet (≈ 2.6 m), queue en pointe vers le bas (≈ 1.0 m).
- **Profil gauche (Ctrl+Num3, tête à droite)** : Corps allongé, tête légèrement avancée vers -Y avec un bec gris pointu, poitrail noir qui bombe, dos arrondi (déduit), queue en plumes triangulaires qui pendent vers le bas et légèrement vers l'arrière (déduit).
- **Dos (Ctrl+Num1)** : Dos noir arrondi (déduit), deux épaulières noires symétriques, les bras dorés se prolongent en travers, la queue blanche dépasse vers le bas, la crête grise se voit au sommet de la tête (déduit).
- **Dessus (Num7)** : Forme en X : les deux ailes déployées forment une ligne horizontale de 3.0 m, les panneaux blancs se chevauchent en éventail vers -Y, le corps est une petite ellipse noire au centre avec la tête blanche à l'avant.

## 4. Palette & matériaux
| id | nom | hex | finition | usage |
|---|---|---|---|---|
| `white_plate` | Blanc plume | `#EDF0F3` | matte | Panneaux d'ailes, tête, plumes de queue, ventre |
| `grey_shade` | Gris ardoise | `#9AA3B0` | matte | Crête, bec, panneau d'aile inférieur (ombre) |
| `black_navy` | Noir bleuté | `#1B2130` | matte | Corps, poitrail, épaulières, plaque noire d'aile |
| `visor_dark` | Visière sombre | `#262B38` | matte | Visière de la tête |
| `gold` | Or | `#E8B43A` | metal | Bras, coudes, nervures, ceinture en V, collier, griffes et pointe de queue |

Règles matériaux : un matériau Principled par id de palette (nom `mat_<id>`), Base Color = hex (en sRGB), Roughness 0.85 (matte) / 0.35 (glossy) / 0.25 + Metallic 0.8 (metal), `emissive` = Emission même couleur, strength 2.0. Aucune texture image, aucun vertex color.

## 5. Pièces (ordre = ordre de construction ; parent avant enfant)
| # | id | nom | groupe | parent | primitive | opts | pos (x,y,z) | size (x,y,z) | rot (deg) | miroir | couleur | détail |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | `torso` | Torse | corps | — | ico | subdiv=1 | [0, 0, 1.95] | [0.5, 0.38, 0.75] | [0, 0, 0] | non | `black_navy` | Masse centrale noire bleutée, icosphère facettée allongée en hauteur : racine de la hiérarchie. |
| 2 | `torso_back` | Dos | corps | `torso` | ico | subdiv=1 | [0, 0.22, 2] | [0.44, 0.28, 0.6] | [0, 0, 0] | non | `black_navy` | Masse arrière qui arrondit le dos, décalée vers +Y (non visible sur la capture, déduite). |
| 3 | `hips` | Bassin | corps | `torso` | ico | subdiv=1 | [0, 0.02, 1.62] | [0.34, 0.3, 0.3] | [0, 0, 0] | non | `black_navy` | Bassin noir sous le torse, point d'attache de la queue. |
| 4 | `belly` | Ventre blanc | corps | `hips` | box | — | [0, -0.12, 1.6] | [0.2, 0.1, 0.25] | [0, 0, 0] | non | `white_plate` | Petite plaque blanche sous le poitrail, visible entre les plumes de queue. |
| 5 | `chest_plate` | Plastron | corps | `torso` | box | — | [0, -0.2, 2.02] | [0.38, 0.2, 0.5] | [0, 0, 0] | non | `black_navy` | Plastron noir qui bombe vers -Y, support de la ceinture dorée. |
| 6 | `belt_disc` | Médaillon de poitrail | ceinture | `chest_plate` | cylinder | sides=8 | [0, -0.32, 1.92] | [0.2, 0.2, 0.06] | [90, 0, 0] | non | `gold` | Disque doré à 8 côtés, axe vers -Y, au centre du plastron, point bas du V. |
| 7 | `belt_band` | Bande de ceinture | ceinture | `chest_plate` | box | — | [0.13, -0.27, 2.02] | [0.42, 0.06, 0.07] | [0, 0, 55] | oui | `gold` | Bande dorée qui monte en diagonale depuis le médaillon vers l'épaule (copie miroir) : forme le V de la ceinture. |
| 8 | `neck` | Cou | tete | `torso` | box | — | [0, -0.04, 2.3] | [0.22, 0.2, 0.3] | [0, 0, 0] | non | `black_navy` | Cou court et noir qui relie le torse à la tête. |
| 9 | `neck_collar` | Collier du cou | tete | `neck` | torus | sides=10, ring_ratio=0.3 | [0, -0.06, 2.2] | [0.3, 0.3, 0.06] | [90, 0, 0] | non | `gold` | Anneau doré autour du cou, axe vers -Y, légèrement plus grand que le cou. |
| 10 | `head` | Tête | tete | `neck` | ico | subdiv=1 | [0, -0.03, 2.44] | [0.28, 0.28, 0.34] | [0, 0, 0] | non | `white_plate` | Tête blanche facettée, légèrement plus haute que large. |
| 11 | `crest` | Crête | tete | `head` | triprism | — | [0, 0.02, 2.6] | [0.1, 0.3, 0.22] | [0, 0, 0] | non | `grey_shade` | Crête grise en triangle dressé sur le sommet du crâne, allongée vers l'arrière. |
| 12 | `crest_side` | Plume de crête | tete | `head` | triprism | — | [0.12, 0, 2.46] | [0.1, 0.22, 0.2] | [0, 0, -20] | oui | `grey_shade` | Petite plume grise latérale, inclinée vers l'extérieur (copie miroir). |
| 13 | `visor` | Visière | tete | `head` | box | — | [0, -0.16, 2.46] | [0.22, 0.05, 0.07] | [0, 0, 0] | non | `visor_dark` | Bande sombre horizontale sur le front, qui fait le regard. |
| 14 | `beak` | Bec | tete | `head` | cone | sides=4 | [0, -0.3, 2.4] | [0.1, 0.1, 0.2] | [90, 0, 0] | non | `grey_shade` | Bec pyramidal à 4 côtés pointant vers -Y. |
| 15 | `shoulder_pad` | Épaulière | epaules | `torso` | ico | subdiv=1 | [0.36, 0, 2.14] | [0.2, 0.22, 0.2] | [0, 0, 0] | oui | `black_navy` | Épaulière noire facettée, à la base du bras (copie miroir). |
| 16 | `shoulder_mount` | Articulation d'épaule | ailes | `torso` | cylinder | sides=8 | [0.36, 0, 2.2] | [0.14, 0.14, 0.14] | [90, 0, 0] | oui | `gold` | Disque doré à 8 côtés, axe vers -Y, qui fixe le bras sur l'épaulière. |
| 17 | `arm_upper` | Bras supérieur | ailes | `shoulder_mount` | box | — | [0.52, 0, 2.25] | [0.5, 0.05, 0.06] | [0, -14, 0] | oui | `gold` | Bras doré mécanique qui monte de 14° vers l'extérieur (copie miroir). |
| 18 | `wing_black` | Plaque noire d'aile | ailes | `arm_upper` | box | — | [0.55, 0, 2.36] | [0.4, 0.05, 0.12] | [0, -14, 0] | oui | `black_navy` | Plaque noire courte collée au-dessus du bras près de l'épaule, qui casse le blanc. |
| 19 | `wing_upper_feather` | Plume haute | ailes | `arm_upper` | wedge | — | [0.6, 0, 2.62] | [0.3, 0.035, 0.16] | [0, -22, 0] | oui | `white_plate` | Plume blanche en biseau, pointe vers l'extérieur, au-dessus du bras. |
| 20 | `elbow` | Coude | ailes | `arm_upper` | torus | sides=10, ring_ratio=0.35 | [0.78, 0, 2.32] | [0.2, 0.2, 0.07] | [90, 0, 0] | oui | `gold` | Anneau doré du coude, axe vers -Y, visible de face comme un cercle. |
| 21 | `elbow_pin` | Axe du coude | ailes | `elbow` | cylinder | sides=8 | [0.78, 0, 2.32] | [0.07, 0.07, 0.1] | [90, 0, 0] | oui | `gold` | Petit cylindre doré au centre du coude, axe vers -Y. |
| 22 | `arm_lower` | Avant-bras | ailes | `elbow` | box | — | [1.12, 0, 2.42] | [0.7, 0.05, 0.05] | [0, -20, 0] | oui | `gold` | Avant-bras doré qui monte de 20° jusqu'à l'extrémité de l'aile (copie miroir). |
| 23 | `wing_top` | Panneau d'aile haut | ailes | `arm_lower` | box | — | [0.98, 0, 2.52] | [0.8, 0.035, 0.26] | [0, -20, 0] | oui | `white_plate` | Grand panneau de plumes blanc plat, posé au-dessus de l'avant-bras, qui suit sa pente. |
| 24 | `wing_rib_top` | Nervure du panneau haut | ailes | `arm_lower` | box | — | [0.98, -0.01, 2.65] | [0.8, 0.03, 0.03] | [0, -20, 0] | oui | `gold` | Fine nervure dorée le long du bord supérieur du panneau haut. |
| 25 | `wing_tip` | Pointe d'aile | ailes | `arm_lower` | wedge | — | [1.42, 0, 2.46] | [0.26, 0.035, 0.22] | [0, -20, 0] | oui | `white_plate` | Plume en biseau au bout de l'aile, qui prolonge l'avant-bras. |
| 26 | `strut_down` | Tirant d'aile | ailes | `elbow` | box | — | [0.82, 0, 2.05] | [0.04, 0.04, 0.36] | [0, 0, -15] | oui | `gold` | Fin tirant doré qui descend du coude vers le panneau bas. |
| 27 | `wing_mid` | Panneau d'aile milieu | ailes | `elbow` | box | — | [0.95, 0, 2.24] | [0.82, 0.035, 0.22] | [0, 8, 0] | oui | `white_plate` | Panneau blanc du milieu, légèrement incliné vers le bas vers l'extérieur. |
| 28 | `wing_rib_mid` | Nervure du panneau milieu | ailes | `elbow` | box | — | [0.95, -0.01, 2.27] | [0.82, 0.03, 0.03] | [0, 12, 0] | oui | `gold` | Nervure dorée sur le bord supérieur du panneau milieu. |
| 29 | `wing_low` | Panneau d'aile bas | ailes | `elbow` | box | — | [0.7, 0, 2.02] | [0.6, 0.035, 0.2] | [0, 12, 0] | oui | `grey_shade` | Panneau gris ardoise plus sombre sous le panneau milieu (ombre), plus incliné vers le bas. |
| 30 | `wing_feather_low` | Plume basse | ailes | `wing_low` | triprism | — | [0.55, 0, 1.72] | [0.2, 0.04, 0.3] | [180, 0, 0] | oui | `white_plate` | Petite plume blanche triangulaire qui pointe vers le bas sous le panneau bas. |
| 31 | `tail_center` | Queue centrale | queue | `hips` | triprism | — | [0, 0.1, 1.42] | [0.24, 0.12, 0.5] | [180, 0, 0] | non | `white_plate` | Plume de queue blanche centrale en triangle, pointe vers le bas. |
| 32 | `tail_side` | Queue latérale | queue | `hips` | triprism | — | [0.16, 0.05, 1.45] | [0.2, 0.1, 0.42] | [180, 0, -18] | oui | `white_plate` | Plume de queue latérale inclinée vers l'extérieur (copie miroir). |
| 33 | `tail_tip` | Pointe de queue | queue | `tail_center` | cone | sides=5 | [0, 0.1, 1.1] | [0.08, 0.08, 0.2] | [180, 0, 0] | non | `gold` | Petite pointe dorée au bout de la queue, pointe vers le bas. |

## 6. Étapes de construction (dans l'ordre)
1. Préparer la scène : unités métriques, grille 0.25 m, caméra orthographique Front (Num1), image de référence `refs/36.jpg` en fond (contrôle uniquement). Créer une collection `monster_36_pegase_mecanique` et les 5 matériaux de la palette (`mat_white_plate`, `mat_grey_shade`, `mat_black_navy`, `mat_visor_dark`, `mat_gold`) avant tout objet.
2. Créer `torso` (icosphère subdiv 1, mise à l'échelle 0.5×0.38×0.75, centre (0,0,1.95)). Appliquer l'échelle (Ctrl+A), shading Flat. C'est la racine : tous les autres objets seront parentés (Ctrl+P, Keep Transform) à leur `parent`.
3. Ajouter `torso_back` (icosphère, 0.44×0.28×0.6, y=+0.22) et `hips` (icosphère 0.34×0.3×0.3 à z=1.62), puis `belly` (boîte blanche, enfant de `hips`).
4. Poser le poitrail : `chest_plate` (boîte noire 0.38×0.2×0.5, enfant de `torso`) puis `belt_disc` (cylindre 8 côtés, rot [90,0,0], doré, au point bas du V).
5. Ceinture en V : `belt_band` (boîte dorée 0.42×0.06×0.07, rot [0,0,55], x=+0.13, z=2.02) avec sa copie miroir en x=-0.13 (rot Z négatif). Les deux bandes se rejoignent au médaillon.
6. Construire le cou et le collier : `neck` (boîte noire 0.22×0.2×0.3 à z=2.3, enfant de `torso`) puis `neck_collar` (tore doré 10 côtés, ring_ratio 0.3, rot [90,0,0], z=2.2).
7. Construire la tête : `head` (icosphère subdiv 1, 0.28×0.28×0.34 à (0,-0.03,2.44), enfant de `neck`). Ajouter `visor` (boîte sombre 0.22×0.05×0.07 au front, y=-0.16).
8. Crête et bec : `crest` (prisme triangulaire gris 0.1×0.3×0.22 au sommet du crâne, z=2.6), `crest_side` (même prisme, rot [0,0,-20], x=+0.12, copie miroir) et `beak` (cône 4 côtés gris, rot [90,0,0], pointe vers -Y à y=-0.3).
9. Épaulières et articulations : `shoulder_pad` (icosphère noire 0.2×0.22×0.2 à x=+0.36, z=2.14, miroir) puis `shoulder_mount` (cylindre doré 8 côtés, rot [90,0,0], x=+0.36, z=2.2, miroir).
10. Bras supérieur : `arm_upper` (boîte dorée 0.5×0.05×0.06, rot [0,-14,0], centre (0.52,0,2.25), miroir), puis `wing_black` (plaque noire 0.4×0.05×0.12, enfant de `arm_upper`) et `wing_upper_feather` (biseau blanc 0.3×0.035×0.16, rot [0,-22,0], enfant de `arm_upper`).
11. Coude : `elbow` (tore doré ring_ratio 0.35, rot [90,0,0], à (0.78,0,2.32), miroir) et `elbow_pin` (petit cylindre doré au centre du coude, enfant de `elbow`).
12. Avant-bras : `arm_lower` (boîte dorée 0.7×0.05×0.05, rot [0,-20,0], centre (1.12,0,2.42), enfant de `elbow`, miroir). Vérifier que son extrémité est vers x≈1.45, z≈2.54.
13. Panneaux du haut : `wing_top` (boîte blanche 0.8×0.035×0.26, rot [0,-20,0], enfant de `arm_lower`), `wing_rib_top` (nervure dorée 0.8×0.03×0.03 sur son bord supérieur) et `wing_tip` (biseau blanc 0.26×0.035×0.22 au bout, x=1.42).
14. Panneaux du milieu : `wing_mid` (boîte blanche 0.82×0.035×0.22, rot [0,12,0], enfant de `elbow`) et `wing_rib_mid` (nervure dorée 0.82×0.03×0.03 sur son bord supérieur, même rotation).
15. Panneau du bas et tirant : `wing_low` (boîte gris ardoise 0.6×0.035×0.2, rot [0,22,0], enfant de `elbow`), `wing_feather_low` (prisme blanc rot [180,0,0] sous le panneau) et `strut_down` (fin tirant doré 0.04×0.04×0.36, rot [0,0,-15], enfant de `elbow`).
16. Queue : `tail_center` (prisme blanc 0.24×0.12×0.5, rot [180,0,0], enfant de `hips`), `tail_side` (prisme blanc, rot [180,0,-18], x=+0.16, miroir) puis `tail_tip` (cône doré 5 côtés, rot [180,0,0], enfant de `tail_center`).
17. Contrôle d'ensemble : comparer Front et Profil à la capture (envergure ≈ 3.0 m, tête ≈ 2.6 m, queue ≈ 1.0 m), appliquer rotations et échelles (Ctrl+A), shading Flat partout, vérifier que les miroirs sont en place et que chaque objet porte le nom de son `id`.

## 7. Contraintes et règles à respecter
- Style low-poly facetté : ombrage Flat partout, aucun modificateur Subdivision, aucun Smooth shading, aucune texture image.
- Toutes les formes sont composées des 10 primitives de `primitives.py` (ico, box, cone, cylinder, pyramid, crystal, wedge, triprism, torus, octa) : ne pas sculpter, ne pas ajouter de détails au-delà de la liste.
- Le monstre regarde vers -Y, centré en X=0 ; symétrie parfaite en X pour toutes les pièces marquées `mirror_x` (les ailes gauche et droite sont identiques, la capture est légèrement inclinée).
- Respecter les couleurs hex de la palette à l'identique ; un matériau par couleur, partagé entre tous les objets.
- Les deux ailes sont déployées à plat dans le plan XZ : les bras dorés montent de 14° (bras supérieur) et 20° (avant-bras), les panneaux suivent la même pente.
- Les panneaux d'aile sont des boîtes très fines (épaisseur 0.035 m) : ne jamais les mettre en épaisseur sur Y.
- Le corps reste compact : largeur du torse 0.5 m, aucune pièce du corps ne dépasse la largeur des épaulières (x ≤ 0.46).
- Budget : ≤ 1200 triangles au total ; une icosphère = subdiv 1 maximum.
- Chaque objet porte le nom de son `id` de pièce ; hiérarchie conforme à la colonne `parent`.
- Pas d'élément émissif : aucune gemme, aucun œil lumineux dans la capture ; ne pas ajouter de lumière de scène.
- Livrer le modèle centré sur X=0, avec rotation et échelle appliquées (Ctrl+A) sur tous les objets.

## 8. Pose, rig et animation
- **Pose de référence (celle de la capture)** : Pose de vol stationnaire, face caméra : ailes déployées à plat, tête droite, queue pendante. Le modèle est présenté en l'air (pas de contact avec le sol).
- **Idle** : Battement lent : les bras (`arm_upper`, `arm_lower`) et les panneaux montent et descendent de ±6° autour de l'articulation d'épaule (`shoulder_mount`) sur 1.2 s ; les panneaux `wing_mid` et `wing_low` suivent avec 0.15 s de retard ; la queue (`tail_center`, `tail_side`) oscille de ±4° en Z.
- **Attaque / action** : Les ailes se replient : `elbow` et `arm_lower` pivotent vers le corps de 30° en 0.2 s, `wing_top`, `wing_mid` et `wing_low` se redressent pour former une lame avant (`head` avance de 0.2 m vers -Y).

## 9. Éléments flottants et effets visuels
- Aucun objet flottant. Option VFX (moteur de jeu, pas Blender) : traînées blanches légères derrière les bouts d'aile lors du battement.

## 10. Pièges fréquents
- Oublier que `size` est donné AVANT rotation : pour les bras et panneaux inclinés, vérifier la pente après rotation Y (ry négatif pour monter vers +X).
- Copies miroir : ne pas simplement mettre l'échelle X à -1 sans recalculer les normales ; utiliser la formule rot = [rx,-ry,-rz].
- Les panneaux d'aile ne doivent pas être plus épais que 0.035 m, sinon ils paraissent pleins de profil.
- Ne pas confondre les panneaux blancs du haut et du milieu avec le panneau gris du bas : le gris est l'ombre, le blanc est la lumière.
- La capture est légèrement inclinée : la symétrie est un choix de modélisation, pas une mesure exacte.

## 11. Checklist de validation (comparer au rendu Front / Profil / Dessus de la fiche)
- [ ] Vue Front : envergure ≈ 3.0 m, symétrie parfaite des deux ailes, tête blanche au sommet avec crête grise.
- [ ] Vue Front : ceinture dorée en V centrée en X=0 avec médaillon doré au point bas.
- [ ] Vue Front : trois panneaux blancs par aile (haut, milieu, bas) avec le panneau bas en gris ardoise.
- [ ] Vue Profil : bec gris pointé vers -Y, queue blanche pendante vers le bas, bassin noir au centre.
- [ ] Vue Dessus : ailes en ligne horizontale, panneaux qui se chevauchent légèrement en éventail vers -Y.
- [ ] Palette identique à la fiche (5 couleurs, aucune émissive), shading Flat, 0 modificateur, ≤ 1200 triangles.
- [ ] Noms d'objets = ids, miroirs nommés avec le suffixe `.L` ou `.R`.
- [ ] Vue 3/4 : les panneaux se superposent sans se traverser, les bras restent visibles devant les panneaux.
