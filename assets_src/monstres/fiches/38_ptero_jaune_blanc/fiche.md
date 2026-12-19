# Fiche 38 — Ptéro jaune/blanc

![fiche](fiche.png)

> Source : capture `reference.jpg` (modèle low-poly style Roblox). Données machine : `spec.json` (mêmes valeurs que ce document).

## 1. Identité
- **Slug** : `ptero_jaune_blanc`   **Catégorie** : volant
- **Résumé** : Ptérodactyle blanc crème à ailes jaune doré tachetées de blanc, en vol. Bec turquoise recourbé, crête jaune à taches blanches, pattes blanches aux pieds turquoise, petite queue en éventail jaune. Éclats lumineux autour des ailes.
- **Budget polygones** : ~1500 triangles cible ; ~796 triangles avec les primitives de la liste (29 pièces)

## 2. Repère, échelle et conventions
- Unités Blender = mètres. Origine = centre du monstre **au sol** (plan z=0). Le monstre **regarde vers -Y** (vue Front Num1 = on voit son visage).
- X = droite (vue de face), Y = profondeur (avant = -Y), Z = haut. `pos` = centre de la pièce en coordonnées **monde** ; `size` = dimensions de la boîte englobante (X,Y,Z locaux) **avant** rotation ; `rot` = Euler XYZ en degrés (ordre Blender XYZ) autour du centre de la pièce.
- `mirror_x: true` ⇒ créer aussi la copie miroir (x → -x ; rot = [rx, -ry, -rz]) : ne PAS la modéliser à la main.
- Dimensions déclarées : L(X) 4.10 × P(Y) 3.10 × H(Z) 1.73 m — mesurées sur les pièces : 4.02 × 3.09 × 1.73 m (z min 0.72).
- Primitives (définies dans `primitives.py` du zip) : box, ico (icosphère facettée, `subdiv` 0 ou 1), cone/cylinder/crystal (`sides`), pyramid, wedge (rampe), triprism (triangle extrudé : épines/plumes/ailerons), octa, torus (`ring_ratio`). `taper` = échelle XY du haut relatif au bas (z local +). Ombrage plat, pas de lissage, pas de subsurf.

## 3. Silhouette par vue
- **Face (Num1)** : Corps blanc en poire étroite, cou court qui tient une tête ronde ; deux ailes larges tenues en V légèrement relevé (bout des ailes plus haut que l'épaule) ; crête jaune qui dépasse au-dessus de la tête ; bec turquoise pointé vers le bas-avant.
- **Profil gauche (Ctrl+Num3, tête à droite)** : Tête avancée à -Y avec bec long et fin, corps horizontal, queue en éventail jaune à +Y, pattes repliées sous le ventre avec pieds turquoise. Ailes vues en biais, bord d'attaque jaune.
- **Dos (Ctrl+Num1)** : Dos blanc arrondi, deux ailes jaunes qui s'étendent de chaque côté avec des taches blanches, crête jaune dressée au-dessus de la nuque, queue en éventail à l'arrière. (déduit)
- **Dessus (Num7)** : Forme en croix : corps central court, ailes qui s'ouvrent à ±20° par rapport à l'axe X, bec pointé vers -Y, queue vers +Y. Crête visible au centre sur la tête.

## 4. Palette & matériaux
| id | nom | hex | finition | usage |
|---|---|---|---|---|
| `white_body` | Blanc crème | `#FFFBEA` | matte | Corps, tête, cou, bras des ailes, shoulders, pattes |
| `cream_belly` | Crème ventre | `#F6EBC4` | matte | Ventre et arrière-train, légèrement plus chaud que le dos |
| `yellow_wing` | Jaune doré | `#F7C93B` | glossy | Membranes des ailes, pointes d'ailes, queue |
| `yellow_crest` | Jaune crête | `#F2D23C` | glossy | Crête, sourcils, éventail de queue |
| `white_spot` | Tache blanche | `#FFFFFF` | matte | Taches sur ailes et crête |
| `beak_teal` | Turquoise bec | `#4DC3BE` | glossy | Bec supérieur et inférieur |
| `feet_teal` | Turquoise pied | `#3FB39A` | matte | Pieds et griffes |
| `eye_amber` | Ambre œil | `#E8A030` | glossy | Iris des yeux |
| `pupil_dark` | Pupille sombre | `#1C1C1C` | matte | Pupilles |
| `spark_glow` | Éclat jaune pâle | `#FFF6C2` | emissive | Éclats lumineux autour des ailes et de la crête |

Règles matériaux : un matériau Principled par id de palette (nom `mat_<id>`), Base Color = hex (en sRGB), Roughness 0.85 (matte) / 0.35 (glossy) / 0.25 + Metallic 0.8 (metal), `emissive` = Emission même couleur, strength 2.0. Aucune texture image, aucun vertex color.

## 5. Pièces (ordre = ordre de construction ; parent avant enfant)
| # | id | nom | groupe | parent | primitive | opts | pos (x,y,z) | size (x,y,z) | rot (deg) | miroir | couleur | détail |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | `body_core` | Corps central | corps | — | ico | subdiv=1 | [0, 0.1, 1.7] | [0.7, 1.3, 0.62] | [0, 0, 0] | non | `white_body` | Corps en poire allongé d'avant en arrière, icosphère facettée : racine de toute la hiérarchie. |
| 2 | `belly` | Ventre | corps | `body_core` | ico | subdiv=1 | [0, 0.05, 1.5] | [0.56, 1, 0.5] | [0, 0, 0] | non | `cream_belly` | Ventre légèrement plus bas et plus crème que le dos, qui casse le blanc. |
| 3 | `rump` | Arrière-train | corps | `body_core` | ico | subdiv=1 | [0, 0.65, 1.72] | [0.5, 0.5, 0.5] | [0, 0, 0] | non | `white_body` | Croupe ronde qui fait la transition vers la queue. |
| 4 | `tail_fin` | Éventail de queue | queue | `rump` | triprism | — | [0, 1.2, 1.72] | [0.34, 0.1, 0.7] | [-90, 0, 0] | non | `yellow_crest` | Plume de queue triangulaire, pointe vers +Y, fine et plate (déduite, non visible). |
| 5 | `neck` | Cou | tete | `body_core` | box | taper=0.9 | [0, -0.55, 1.8] | [0.34, 0.4, 0.36] | [-35, 0, 0] | non | `white_body` | Cou court incliné vers l'avant-haut, de même largeur que la tête. |
| 6 | `head` | Tête | tete | `neck` | ico | subdiv=1 | [0, -0.85, 1.9] | [0.48, 0.52, 0.46] | [0, 0, 0] | non | `white_body` | Tête ronde plus haute que large, sert de support au bec, aux yeux et à la crête. |
| 7 | `beak_up` | Bec supérieur | tete | `head` | triprism | — | [0, -1.18, 1.93] | [0.16, 0.22, 0.72] | [90, 0, 0] | non | `beak_teal` | Bec long et fin turquoise, pointe vers -Y ; épaisseur verticale plus grande que la largeur. |
| 8 | `beak_low` | Bec inférieur | tete | `head` | triprism | — | [0, -1.1, 1.8] | [0.13, 0.16, 0.5] | [90, 0, 0] | non | `beak_teal` | Mandibule plus courte, entrouverte d'environ 10°, même turquoise. |
| 9 | `eye` | Œil | tete | `head` | box | — | [0.2, -0.99, 2] | [0.12, 0.05, 0.1] | [0, 10, 0] | oui | `eye_amber` | Œil ambre en amande, légèrement incliné vers l'arrière. |
| 10 | `pupil` | Pupille | tete | `head` | box | — | [0.22, -1.015, 2] | [0.05, 0.02, 0.06] | [0, 0, 0] | oui | `pupil_dark` | Pupille noire posée sur l'iris, côté avant de l'œil. |
| 11 | `brow` | Sourcil jaune | tete | `head` | box | — | [0.18, -0.97, 2.1] | [0.2, 0.1, 0.07] | [0, 10, 0] | oui | `yellow_crest` | Bande jaune au-dessus de l'œil, prolonge la crête vers l'avant. |
| 12 | `crest` | Crête | tete | `head` | triprism | — | [0, -0.72, 2.2] | [0.62, 0.12, 0.5] | [0, 0, 90] | non | `yellow_crest` | Crête dressée en lame jaune, base le long de la tête, pointe vers le haut ; fine dans l'axe X. |
| 13 | `crest_spot_a` | Tache de crête A | tete | `head` | octa | — | [0.06, -0.7, 2.25] | [0.08, 0.1, 0.08] | [0, 0, 0] | oui | `white_spot` | Tache blanche sur la crête, première moitié. |
| 14 | `crest_spot_b` | Tache de crête B | tete | `head` | octa | — | [0.06, -0.9, 2.15] | [0.08, 0.1, 0.08] | [0, 0, 0] | oui | `white_spot` | Tache blanche sur la crête, plus basse et plus arrière. |
| 15 | `shoulder` | Épaule | ailes | `body_core` | ico | subdiv=0 | [0.25, -0.2, 1.78] | [0.3, 0.36, 0.3] | [0, 0, 0] | oui | `white_body` | Petite masse d'épaule qui porte l'attache de l'aile, icosphère basse résolution. |
| 16 | `wing_arm_1` | Bras d'aile | ailes | `shoulder` | box | — | [0.62, -0.05, 1.8] | [0.74, 0.08, 0.08] | [0, -22, 0] | oui | `white_body` | Os du bras, monte d'environ 10° vers le poignet. |
| 17 | `wing_arm_2` | Avant-bras d'aile | ailes | `wing_arm_1` | box | — | [1.3, 0, 2] | [0.72, 0.07, 0.07] | [0, -32, 0] | oui | `white_body` | Avant-bras plus fin, monte d'environ 18° jusqu'au bout de l'aile. |
| 18 | `wing_finger` | Doigt d'aile | ailes | `wing_arm_2` | box | — | [1.25, 0.62, 2] | [0.85, 0.05, 0.05] | [0, -26, 0] | oui | `white_body` | Long doigt blanc qui tend la membrane vers l'arrière (+Y). |
| 19 | `wing_membrane_in` | Membrane interne | ailes | `body_core` | box | — | [0.85, 0.32, 1.85] | [1, 0.62, 0.025] | [0, -24, 0] | oui | `yellow_wing` | Membrane jaune doré entre le corps et le bras, fine (2.5 cm), inclinée comme l'aile. |
| 20 | `wing_membrane_out` | Membrane externe | ailes | `wing_arm_2` | box | — | [1.4, 0.42, 2] | [0.6, 0.55, 0.025] | [0, -32, 0] | oui | `yellow_wing` | Membrane externe jaune, plus étroite, qui va jusqu'au bout de l'aile. |
| 21 | `wing_membrane_low` | Membrane basse | ailes | `body_core` | box | — | [0.55, 0.8, 1.72] | [0.55, 0.3, 0.02] | [0, -8, 0] | oui | `yellow_wing` | Bord arrière de la membrane, jaune, qui retombe vers l'arrière-train. |
| 22 | `wing_tip` | Pointe d'aile | ailes | `wing_arm_2` | triprism | — | [1.8, 0.25, 2.12] | [0.26, 0.34, 0.5] | [0, 58, 0] | oui | `yellow_wing` | Pointe triangulaire jaune qui termine l'aile, orientée dans l'axe de l'aile. |
| 23 | `wing_spot_a` | Tache d'aile A | ailes | `wing_membrane_in` | octa | — | [0.7, 0.28, 1.9] | [0.14, 0.14, 0.05] | [0, 0, 0] | oui | `white_spot` | Tache blanche ronde sur la membrane interne, posée légèrement au-dessus. |
| 24 | `wing_spot_b` | Tache d'aile B | ailes | `wing_membrane_out` | octa | — | [1.35, 0.3, 2.08] | [0.12, 0.12, 0.05] | [0, 0, 0] | oui | `white_spot` | Tache blanche plus petite sur la membrane externe. |
| 25 | `spark_1` | Éclat d'aile | effets | `wing_tip` | octa | — | [1.92, 0.2, 2.25] | [0.1, 0.1, 0.1] | [0, 0, 0] | oui | `spark_glow` | Petit éclat émissif près de la pointe d'aile (effet, faible taille). |
| 26 | `spark_2` | Éclat de crête | effets | `crest` | octa | — | [0.9, -0.4, 2.35] | [0.08, 0.08, 0.08] | [0, 0, 0] | oui | `spark_glow` | Éclat émissif au-dessus de la crête, côté aile (effet, faible taille). |
| 27 | `leg` | Patte | pattes | `body_core` | box | — | [0.22, 0.02, 1.2] | [0.12, 0.14, 0.5] | [0, 0, 0] | oui | `white_body` | Patte repliée sous le ventre, blanche, un peu plus courte que la hauteur du corps. |
| 28 | `foot` | Pied | pattes | `leg` | box | — | [0.22, -0.1, 0.9] | [0.16, 0.28, 0.12] | [0, 0, 0] | oui | `feet_teal` | Pied turquoise plat qui dépasse vers l'avant (-Y). |
| 29 | `claw` | Griffe | pattes | `foot` | cone | sides=5 | [0.22, -0.2, 0.8] | [0.06, 0.06, 0.16] | [180, 0, 0] | oui | `feet_teal` | Griffe turquoise pointant vers le bas, à 5 côtés. |

## 6. Étapes de construction (dans l'ordre)
1. Préparer la scène : unités métriques, grille 0.5 m, caméra orthographique Front (Num1). Créer une collection `monster_38_ptero_jaune_blanc`. Importer `reference.jpg` comme image de fond (Front) pour contrôle visuel. Créer les 10 matériaux de la palette (`mat_white_body`, `mat_cream_belly`, …) avant tout objet.
2. Créer `body_core` (icosphère subdiv 1, mise à l'échelle 0.7×1.3×0.62, centre (0,0.1,1.7)). Appliquer l'échelle (Ctrl+A) ; shading **Flat**. C'est la racine : tous les autres objets seront parentés (Ctrl+P, Keep Transform) à leur `parent` du tableau.
3. Créer `belly` (icosphère crème, 0.56×1.0×0.5 à (0,0.05,1.5)) puis `rump` (icosphère blanche 0.5 cube à (0,0.65,1.72)). Le ventre est un peu plus bas que le dos pour garder le contraste.
4. Ajouter `tail_fin` (prisme triangulaire jaune, rot [-90,0,0], pointe vers +Y) accrochée à `rump`. Elle reste fine : épaisseur 0.1 m.
5. Construire le cou `neck` (boîte blanche, rot [-35,0,0], taper 0.9) puis la tête `head` (icosphère 0.48×0.52×0.46 à (0,-0.85,1.9)). La tête doit dépasser du cou vers -Y.
6. Ajouter le bec : `beak_up` (prisme triangulaire turquoise 0.16×0.22×0.72, rot [90,0,0], pointe vers -Y) puis `beak_low` (plus court, 0.13×0.16×0.5, légèrement plus bas).
7. Yeux : `eye` (boîte ambre 0.12×0.05×0.1 à x=+0.2, rot [0,10,0], miroir), `pupil` (boîte noire 0.05×0.02×0.06 posée devant l'iris) et `brow` (sourcil jaune au-dessus de l'œil). Chaque élément est mis en miroir X.
8. Crête : `crest` (prisme triangulaire jaune 0.62×0.12×0.5, rot [0,0,90]) sur le dessus de la tête. Puis `crest_spot_a` et `crest_spot_b` (octaèdres blancs 0.08×0.1×0.08, miroir X) posés sur la crête.
9. Épaules : `shoulder` (icosphère basse subdiv 0, 0.3×0.36×0.3 à x=+0.25, miroir X), attachée au corps. Vérifier qu'elle dépasse légèrement du flanc.
10. Bras d'aile : `wing_arm_1` (boîte blanche 0.74×0.08×0.08, rot [0,-10,0]) puis `wing_arm_2` (boîte blanche 0.72×0.07×0.07, rot [0,-18,0]) qui prolonge le bras jusqu'au poignet. Le bout des ailes doit être plus haut que l'épaule.
11. Doigt et membranes : `wing_finger` (doigt blanc 0.85 m, rot [0,-14,0]), `wing_membrane_in` (membrane jaune 1.0×0.62×0.025 entre corps et bras), `wing_membrane_out` (membrane externe 0.6×0.55×0.025) et `wing_membrane_low` (bord arrière 0.55×0.3×0.02, rot [0,-8,0]). Toutes en miroir X, épaisseur fine.
12. Pointes et taches d'aile : `wing_tip` (prisme jaune 0.26×0.34×0.5, rot [0,72,0], dans l'axe de l'aile), puis `wing_spot_a` (octaèdre blanc sur la membrane interne) et `wing_spot_b` (plus petit, sur la membrane externe). Tous en miroir X.
13. Éclats : `spark_1` (petit octaèdre émissif près de la pointe d'aile, parenté à `wing_tip`) et `spark_2` (octaèdre émissif au-dessus de la crête, parenté à `crest`). Ces deux pièces sont des effets : taille 0.08 à 0.1 m, pas plus.
14. Pattes : `leg` (boîte blanche 0.12×0.14×0.5 repliée sous le ventre, miroir X), `foot` (pied turquoise plat qui dépasse vers -Y) et `claw` (cône turquoise à 5 côtés, rot [180,0,0], pointe vers le bas). Vérifier que les pieds sont au-dessus de z=0.7.
15. Contrôle d'ensemble : comparer Front, Profil et Dessus à la capture ; vérifier que tout est en shading Flat, appliquer échelles et rotations (Ctrl+A), vérifier les normales (Shift+N), nommer chaque objet exactement par son id (suffixe `.L`/`.R` pour les miroirs) et hiérarchiser selon la colonne parent. Le monstre vole : base des pieds à z≈0.7, pas au sol.

## 7. Contraintes et règles à respecter
- Style low-poly facetté : ombrage Flat partout, aucun modificateur Subdivision, aucun Smooth shading, aucune texture image.
- Toutes les formes sont composées des 10 primitives de `primitives.py` (ico, box, cone, cylinder, pyramid, crystal, wedge, triprism, torus, octa) : ne pas sculpter, ne pas ajouter de détails au-delà de la liste.
- Le monstre regarde vers -Y, centré en X=0, corps en vol à z≈1.7 ; symétrie parfaite en X pour toutes les pièces marquées `mirror_x`.
- Respecter les couleurs hex de la palette à l'identique ; un matériau par couleur, partagé entre tous les objets.
- Les éléments `spark_glow` (éclats) utilisent Emission (strength 2.0), pas de lumière de scène.
- Les membranes d'aile ont une épaisseur de 2 à 3 cm maximum ; les ailes restent planes et symétriques.
- Envergure totale ≈ 4.1 m (pointes d'aile à ±2.05 m) ; corps (du bec à la queue) ≈ 3.1 m de long.
- Le bec est plus haut que large : épaisseur verticale ≈ 0.2 m pour une largeur ≈ 0.15 m à la base.
- Budget : ≤ 1500 triangles au total ; une icosphère = subdiv 1 maximum, l'épaule est en subdiv 0.
- Chaque objet porte le nom de son `id` de pièce ; hiérarchie conforme à la colonne `parent`.
- Les pieds et griffes sont turquoise, les griffes dirigées vers le bas ; aucune patte n'est plus basse que z=0.7.
- Livrer le modèle avec rotation/échelle appliquées (Ctrl+A) sur tous les objets, origine au centre du corps.

## 8. Pose, rig et animation
- **Pose de référence (celle de la capture)** : Pose de vol statique, ailes déployées en V à environ 20° au-dessus de l'horizontale, bec pointé vers l'avant, queue en éventail, pieds repliés sous le ventre.
- **Idle** : Battement lent : ailes (`wing_arm_1`, `wing_arm_2`) en rotation Y de ±8° sur 1.6 s, membranes suivent avec 0.1 s de retard ; crête et sourcils oscillent de ±3° en Z ; éclats (`spark_1`, `spark_2`) clignotent en émission 1→3.
- **Attaque / action** : Piqué : tout le corps (`body_core`) tourne de 25° en X pour pointer le bec (`beak_up`, `beak_low`) vers le bas-avant ; ailes repliées de 30° en Y ; pieds (`foot`, `claw`) s'ouvrent vers l'avant en 0.2 s.

## 9. Éléments flottants et effets visuels
- Vol en l'air : le monstre flotte à z≈1.7 m, pas de contact avec le sol. Option VFX (moteur de jeu, pas Blender) : traînées jaunes très courtes derrière les pointes d'aile et petites étincelles blanches au-dessus de la crête.

## 10. Pièges fréquents
- Oublier que `size` est donné AVANT rotation : pour le prisme triangulaire du bec, l'épaisseur est en Y avant rotation et devient verticale après rot [90,0,0].
- Copies miroir : ne pas simplement mettre l'échelle X à -1 sans recalculer les normales ; utiliser la formule rot = [rx,-ry,-rz].
- Ne pas lisser les icosphères : le côté facetté est l'identité visuelle du modèle.
- Les membranes jaunes doivent rester fines (≈ 2.5 cm) : une membrane trop épaisse fait disparaître le bras et casse le profil de l'aile.
- Le blanc du corps et le blanc des taches sont distincts : le corps est crème-blanc (#FFFBEA), les taches sont blanc pur (#FFFFFF).

## 11. Checklist de validation (comparer au rendu Front / Profil / Dessus de la fiche)
- [ ] Vue Front : ailes en V relevé, pointes d'aile plus hautes que les épaules, symétrie parfaite.
- [ ] Vue Front : crête jaune centrée en X=0, avec deux taches blanches visibles.
- [ ] Vue Profil : bec turquoise pointé vers -Y, queue en éventail vers +Y, pieds turquoise sous le ventre.
- [ ] Vue Dessus : envergure ≈ 4.1 m, corps court et large au centre, bec fin devant.
- [ ] Pieds au-dessus de z≈0.7 ; aucune pièce sous z=0 (le monstre vole).
- [ ] Palette identique à la fiche (10 matériaux, 1 émissif pour les éclats).
- [ ] Shading Flat, 0 modificateur, ≤ 1500 triangles, noms d'objets = ids.
- [ ] Crête et sourcils jaunes distincts du corps blanc ; taches blanches sur la crête et les membranes.
