# Fiche 37 — Golem de pierre bleu

![fiche](fiche.png)

> Source : capture `reference.jpg` (modèle low-poly style Roblox). Données machine : `spec.json` (mêmes valeurs que ce document).

## 1. Identité
- **Slug** : `golem_pierre_bleu`   **Catégorie** : bipede
- **Résumé** : Golem trapu crème à épaules bleues, poings gris-violet, yeux jaunes émissifs dans une arcade sombre, et grand bloc de pierre crème collé au dos. Pattes sombres violettes avec plaques crème sur les genoux et griffes crème aux pieds.
- **Budget polygones** : ~1200 triangles cible ; ~916 triangles avec les primitives de la liste (32 pièces)

## 2. Repère, échelle et conventions
- Unités Blender = mètres. Origine = centre du monstre **au sol** (plan z=0). Le monstre **regarde vers -Y** (vue Front Num1 = on voit son visage).
- X = droite (vue de face), Y = profondeur (avant = -Y), Z = haut. `pos` = centre de la pièce en coordonnées **monde** ; `size` = dimensions de la boîte englobante (X,Y,Z locaux) **avant** rotation ; `rot` = Euler XYZ en degrés (ordre Blender XYZ) autour du centre de la pièce.
- `mirror_x: true` ⇒ créer aussi la copie miroir (x → -x ; rot = [rx, -ry, -rz]) : ne PAS la modéliser à la main.
- Dimensions déclarées : L(X) 1.80 × P(Y) 1.60 × H(Z) 2.10 m — mesurées sur les pièces : 2.16 × 1.49 × 2.10 m (z min 0.00).
- Primitives (définies dans `primitives.py` du zip) : box, ico (icosphère facettée, `subdiv` 0 ou 1), cone/cylinder/crystal (`sides`), pyramid, wedge (rampe), triprism (triangle extrudé : épines/plumes/ailerons), octa, torus (`ring_ratio`). `taper` = échelle XY du haut relatif au bas (z local +). Ombrage plat, pas de lissage, pas de subsurf.

## 3. Silhouette par vue
- **Face (Num1)** : Tête carrée crème très large, légèrement plus haute que les épaules, arcade sombre horizontale avec deux yeux jaunes ; épaules bleues rondes qui débordent nettement du torse ; bras sombres pendants avec poings grisés ; large bloc de pierre crème visible derrière l'épaule gauche de l'image.
- **Profil gauche (Ctrl+Num3, tête à droite)** : Corps trapu et compact, tête avancée vers -Y, mâchoire en saillie ; bloc de pierre dorsal qui remonte jusqu'au niveau du sommet de la tête ; jambes courtes sombres avec plaque crème sur le genou et pied qui dépasse vers l'avant avec griffes.
- **Dos (Ctrl+Num1)** : Grand bloc de pierre crème occupant presque toute la largeur du dos, à facettes planes ; une bande gris-beige sur la face arrière (déduit) ; épaules bleues visibles de part et d'autre ; tête crème sans détail.
- **Dessus (Num7)** : Silhouette en rectangle arrondi : tête et torse alignés sur l'axe central, épaules bleues en saillie de chaque côté, bloc de pierre qui déborde vers +Y au-delà du torse ; poings en retrait de chaque côté.

## 4. Palette & matériaux
| id | nom | hex | finition | usage |
|---|---|---|---|---|
| `stone_cream` | Crème pierre | `#EFE6CF` | matte | Torse, tête, mâchoire, bloc dorsal, plaques de genou, bracelets d'avant-bras |
| `stone_shade` | Beige ombré | `#D5C8A8` | matte | Faces ombrées, ventre, cou, fissure du bloc, plaque de hanche |
| `armor_blue` | Bleu épaule | `#4F7FD8` | glossy | Épaulières et crête d'épaule, plaque haute du bras |
| `fist_dark` | Gris-violet poing | `#5A5470` | matte | Bras, avant-bras, poings |
| `leg_dark` | Violet nuit | `#3B3650` | matte | Hanches, jambes, pieds, recess de l'arcade |
| `brow_dark` | Ombre d'arcade | `#2B2638` | matte | Fente de l'arcade et de la bouche |
| `eye_yellow` | Jaune œil | `#FFD21F` | emissive | Yeux |
| `claw_cream` | Crème griffe | `#E9DFC4` | matte | Griffes des pieds |

Règles matériaux : un matériau Principled par id de palette (nom `mat_<id>`), Base Color = hex (en sRGB), Roughness 0.85 (matte) / 0.35 (glossy) / 0.25 + Metallic 0.8 (metal), `emissive` = Emission même couleur, strength 2.0. Aucune texture image, aucun vertex color.

## 5. Pièces (ordre = ordre de construction ; parent avant enfant)
| # | id | nom | groupe | parent | primitive | opts | pos (x,y,z) | size (x,y,z) | rot (deg) | miroir | couleur | détail |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | `torso` | Torse | corps | — | ico | subdiv=1 | [0, 0.05, 1] | [1, 0.9, 0.95] | [0, 0, 0] | non | `stone_cream` | Masse de pierre trapue, icosphère facettée aplatie : racine de la hiérarchie. |
| 2 | `belly` | Ventre | corps | `torso` | box | — | [0, -0.32, 0.95] | [0.7, 0.22, 0.6] | [0, 0, 0] | non | `stone_shade` | Plaque ventrale plus ombrée, avance vers -Y sous la poitrine. |
| 3 | `chest_crack` | Fissure de poitrine | corps | `torso` | box | — | [0, -0.46, 1.1] | [0.2, 0.04, 0.4] | [0, 0, 0] | non | `stone_shade` | Petite fente beige en relief sur le plastron, dans l'axe central. |
| 4 | `neck` | Cou | corps | `torso` | box | taper=0.9 | [0, -0.15, 1.45] | [0.5, 0.45, 0.3] | [0, 0, 0] | non | `stone_shade` | Cou court et plus étroit que la tête, relie le torse au bloc de tête. |
| 5 | `neck_ring` | Collerette du cou | corps | `torso` | torus | sides=10, ring_ratio=0.2 | [0, -0.15, 1.25] | [0.62, 0.62, 0.1] | [90, 0, 0] | non | `stone_shade` | Anneau beige qui marque la jonction torse / cou (aucune trace nette sur la capture, déduit). |
| 6 | `hips` | Bassin | corps | `torso` | box | — | [0, 0, 0.45] | [0.8, 0.6, 0.3] | [0, 0, 0] | non | `leg_dark` | Bloc sombre sous le torse qui fait la transition vers les jambes. |
| 7 | `hip_plate` | Plaque de hanche | corps | `hips` | box | — | [0, -0.25, 0.62] | [0.7, 0.1, 0.14] | [0, 0, 0] | non | `stone_shade` | Lisière beige sur le devant du bassin, sous le ventre. |
| 8 | `back_stone` | Bloc de pierre dorsal | dos | `torso` | box | taper=[0.85, 1.0] | [0, 0.5, 1.2] | [0.9, 0.4, 1.3] | [0, 0, 0] | non | `stone_cream` | Grand bloc de pierre collé au dos, plus haut que les épaules ; légèrement rétréci vers le haut (déduit, dos non visible). |
| 9 | `back_stone_base` | Socle du bloc | dos | `back_stone` | box | — | [0, 0.5, 0.62] | [1, 0.5, 0.18] | [0, 0, 0] | non | `stone_shade` | Lisière basse du bloc, un peu plus large que lui (déduit). |
| 10 | `back_stone_cap` | Chapeau du bloc | dos | `back_stone` | wedge | — | [0, 0.5, 1.76] | [0.9, 0.4, 0.18] | [0, 0, 0] | non | `stone_cream` | Biseau plat qui casse l'arête supérieure du bloc (déduit). |
| 11 | `stone_crack` | Fissure du bloc | dos | `back_stone` | box | — | [0.15, 0.71, 1.2] | [0.4, 0.04, 0.9] | [0, 0, 0] | non | `stone_shade` | Panneau beige en relief sur la face arrière du bloc, décalé vers la droite. |
| 12 | `head` | Tête | tete | `torso` | ico | subdiv=1 | [0, -0.3, 1.72] | [0.74, 0.68, 0.6] | [0, 0, 0] | non | `stone_cream` | Tête carrée facettée, la plus large du monstre après les épaules. |
| 13 | `head_cap` | Dessus de tête | tete | `head` | box | taper=0.9 | [0, -0.25, 2.02] | [0.62, 0.55, 0.16] | [0, 0, 0] | non | `stone_cream` | Dalle plate sur le sommet du crâne qui rend la tête carrée. |
| 14 | `head_back_plate` | Plaque arrière de tête | tete | `head` | box | — | [0, 0.2, 1.7] | [0.6, 0.2, 0.5] | [0, 0, 0] | non | `stone_shade` | Bloc beige à l'arrière du crâne, dans la continuité de la nuque. |
| 15 | `brow_recess` | Recess de l'arcade | tete | `head` | box | — | [0, -0.6, 1.86] | [0.6, 0.08, 0.18] | [0, 0, 0] | non | `brow_dark` | Bande sombre horizontale dans laquelle se logent les yeux. |
| 16 | `brow` | Arcade crème | tete | `head` | box | — | [0, -0.62, 1.97] | [0.62, 0.14, 0.1] | [-10, 0, 0] | non | `stone_cream` | Surplomb crème au-dessus de la bande sombre, légèrement incliné vers le bas. |
| 17 | `jaw` | Mâchoire | tete | `head` | box | taper=0.85 | [0, -0.6, 1.5] | [0.42, 0.22, 0.22] | [0, 0, 0] | non | `stone_cream` | Bloc de menton crème sous le visage, rétréci vers le bas. |
| 18 | `mouth_slit` | Fente de bouche | tete | `jaw` | box | — | [0, -0.72, 1.6] | [0.3, 0.04, 0.05] | [0, 0, 0] | non | `brow_dark` | Fente sombre horizontale sur le devant du menton. |
| 19 | `eye` | Œil | tete | `head` | box | — | [0.17, -0.66, 1.76] | [0.16, 0.05, 0.09] | [0, 0, -8] | oui | `eye_yellow` | Œil jaune émissif en fente, incliné vers le centre (copie miroir). |
| 20 | `shoulder` | Épaulière | bras | `torso` | ico | subdiv=1 | [0.62, -0.02, 1.4] | [0.5, 0.55, 0.42] | [0, 0, 0] | oui | `armor_blue` | Épaulière bleue arrondie, plus haute que le torse à la jonction ; copie miroir à gauche. |
| 21 | `shoulder_ridge` | Crête d'épaulière | bras | `shoulder` | box | — | [0.66, 0, 1.62] | [0.34, 0.42, 0.1] | [0, 0, 0] | oui | `armor_blue` | Crête plate qui couronne l'épaulière bleue. |
| 22 | `upper_arm` | Bras supérieur | bras | `torso` | box | taper=0.9 | [0.8, -0.05, 1] | [0.34, 0.36, 0.62] | [0, 0, -8] | oui | `fist_dark` | Bras sombre qui descend de l'épaule, légèrement rétréci vers le coude (copie miroir). |
| 23 | `upper_arm_plate` | Plaque de bras | bras | `upper_arm` | box | — | [0.82, -0.05, 1.14] | [0.36, 0.38, 0.14] | [0, 0, 0] | oui | `armor_blue` | Petite plaque bleue sur le dessus du bras, prolonge l'épaulière. |
| 24 | `forearm` | Avant-bras | bras | `upper_arm` | box | — | [0.84, -0.12, 0.66] | [0.32, 0.34, 0.42] | [-25, 0, -6] | oui | `fist_dark` | Avant-bras plus fin, légèrement incliné vers l'avant (copie miroir). |
| 25 | `forearm_cuff` | Bracelet crème | bras | `forearm` | box | — | [0.86, -0.2, 0.64] | [0.36, 0.16, 0.3] | [0, 0, 0] | oui | `stone_cream` | Brassard crème qui marque le poignet, visible sous le coude. |
| 26 | `fist` | Poing | bras | `forearm` | box | taper=0.9 | [0.88, -0.26, 0.42] | [0.4, 0.4, 0.36] | [0, 0, 0] | oui | `fist_dark` | Gros poing gris-violet facetté, un peu plus large que l'avant-bras (copie miroir). |
| 27 | `knuckle` | Jointures du poing | bras | `fist` | box | — | [0.88, -0.46, 0.46] | [0.38, 0.08, 0.24] | [0, 0, 0] | oui | `leg_dark` | Bande sombre des jointures, en saillie vers -Y. |
| 28 | `leg` | Jambe | jambes | `hips` | box | taper=0.9 | [0.3, 0, 0.42] | [0.36, 0.38, 0.84] | [0, 0, 0] | oui | `leg_dark` | Jambe courte et trapue qui descend jusqu'au sol (copie miroir). |
| 29 | `leg_calf` | Mollet | jambes | `leg` | box | — | [0.3, 0.22, 0.5] | [0.32, 0.2, 0.6] | [0, 0, 0] | oui | `leg_dark` | Masse de mollet à l'arrière de la jambe, pour épaissir le profil. |
| 30 | `knee_plate` | Plaque de genou | jambes | `leg` | box | — | [0.3, -0.22, 0.6] | [0.4, 0.14, 0.36] | [0, 0, 0] | oui | `stone_cream` | Plaque crème sur le devant du genou, dépasse vers -Y (copie miroir). |
| 31 | `foot` | Pied | jambes | `leg` | box | — | [0.3, -0.12, 0.1] | [0.42, 0.56, 0.2] | [0, 0, 0] | oui | `leg_dark` | Pied sombre plat qui touche le sol à z=0 et dépasse vers l'avant (copie miroir). |
| 32 | `foot_claw` | Griffe de pied | jambes | `foot` | cone | sides=4 | [0.3, -0.5, 0.12] | [0.1, 0.1, 0.2] | [90, 0, 0] | oui | `claw_cream` | Pointe crème dirigée vers -Y au bout du pied (copie miroir). |

## 6. Étapes de construction (dans l'ordre)
1. Préparer la scène : unités métriques, grille 0.5 m, caméra orthographique Front (Num1). Créer une collection `monster_37_golem_pierre_bleu`. Importer `reference.jpg` comme image de fond (Front) uniquement pour contrôle visuel. Créer les 8 matériaux de la palette (`mat_stone_cream`, `mat_stone_shade`, `mat_armor_blue`, `mat_fist_dark`, `mat_leg_dark`, `mat_brow_dark`, `mat_eye_yellow` émissif, `mat_claw_cream`) avant tout objet.
2. Créer `torso` (icosphère subdiv 1, échelle 1.0×0.9×0.95, centre (0,0.05,1.0)). Appliquer l'échelle (Ctrl+A) ; shading **Flat**. C'est la racine : tous les autres objets seront parentés (Ctrl+P, Keep Transform) à leur `parent` du tableau.
3. Créer `belly`, `chest_crack` et `neck` (boîtes) puis `neck_ring` (tore 10 segments, ring_ratio 0.2, rot [90,0,0]) autour du cou. `neck` est légèrement rétréci vers le haut (taper 0.9).
4. Construire le bassin : `hips` (boîte sombre à z=0.45), puis `hip_plate` (lisière beige sur le devant) et `leg_calf` ; les deux sont enfants de leurs parents respectifs.
5. Construire les jambes : `leg` (boîte taper 0.9, x=+0.3, z centre 0.42, sol à z=0), `leg_calf` à l'arrière, `knee_plate` sur le devant du genou, puis `foot` (plat, pointe vers -Y) et `foot_claw` (cône 4 côtés, rot [90,0,0]). Créer le côté +X d'abord puis la copie miroir X. Vérifier que les pieds touchent exactement z=0.
6. Créer le bloc dorsal : `back_stone` (boîte 1.1×0.5×1.5 à (0,0.6,1.3), taper [0.85,1.0]), `back_stone_base` (lisière basse), `back_stone_cap` (biseau wedge au sommet) et `stone_crack` (panneau beige en relief sur la face arrière). Le bloc doit dépasser nettement la hauteur des épaules.
7. Construire la tête : `head` (icosphère subdiv 1, 0.74×0.68×0.6 à (0,-0.3,1.72)), puis `head_cap` (dalle plate du dessus), `head_back_plate` (bloc arrière) et `jaw` (menton taper 0.85 sous le visage).
8. Dessiner l'arcade : `brow_recess` (bande sombre à z=1.86), `brow` (surplomb crème incliné de -10° sur X) et `mouth_slit` (fente sombre, enfant de `jaw`).
9. Poser les yeux : `eye` (boîte jaune émissive 0.16×0.05×0.09, rot [0,0,-8], à x=0.17, z=1.76, copie miroir), à l'intérieur de la bande `brow_recess`.
10. Construire l'épaulière : `shoulder` (icosphère subdiv 1, 0.5×0.55×0.42 à (0.62,-0.02,1.4), bleu), puis `shoulder_ridge` (crête plate qui la couronne). Créer le côté +X et la copie miroir X.
11. Construire le bras : `upper_arm` (boîte taper 0.9 à (0.8,-0.05,1.0), rot [0,0,-8]), `upper_arm_plate` (plaque bleue sur le dessus), `forearm` (rot [-25,0,-6]) et `forearm_cuff` (bracelet crème au poignet). Miroir X sur chacun.
12. Construire les poings : `fist` (boîte taper 0.9 à (0.88,-0.26,0.42), enfant de `forearm`) puis `knuckle` (bande sombre des jointures, en saillie vers -Y). Les poings doivent être plus larges que l'avant-bras.
13. Vérifier la symétrie : tous les objets marqués `mirror_x` doivent exister en +X et -X avec `shoulder`, `shoulder_ridge`, `upper_arm`, `upper_arm_plate`, `forearm`, `forearm_cuff`, `fist`, `knuckle`, `leg`, `leg_calf`, `knee_plate`, `foot`, `foot_claw`, `eye`.
14. Contrôle d'ensemble : comparer Front, Profil gauche, Dessus et Dos à la fiche (superposer les vues), vérifier que tout est en shading Flat, appliquer échelles/rotations (Ctrl+A), vérifier les normales (Shift+N), nommer chaque objet exactement par son id (suffixe `.L`/`.R` pour les miroirs) et hiérarchiser selon la colonne parent.

## 7. Contraintes et règles à respecter
- Style low-poly facetté : ombrage Flat partout, aucun modificateur Subdivision, aucun Smooth shading, aucune texture image.
- Toutes les formes sont composées des 10 primitives de `primitives.py` (ico, box, cone, cylinder, pyramid, crystal, wedge, triprism, torus, octa) : ne pas sculpter, ne pas ajouter de détails au-delà de la liste.
- Le monstre regarde vers -Y, centré en X=0, pieds posés exactement sur z=0 ; symétrie parfaite en X pour toutes les pièces marquées `mirror_x`.
- Respecter les couleurs hex de la palette à l'identique ; un matériau par couleur, partagé entre tous les objets.
- Les éléments `emissive` (yeux uniquement) utilisent Emission (strength 2.0), pas de lumière de scène.
- La tête est plus large que haute : largeur ≈ 0.74 m pour une hauteur de 0.68 m ; les épaulières dépassent de la tête d'environ 0.15 m de chaque côté.
- Le bloc dorsal est le plus haut élément : son sommet (≈ 2.1 m) doit égaler ou dépasser la dalle de tête (≈ 2.1 m).
- Les pièces se chevauchent volontairement (pas d'espace visible entre cou, tête et torse) ; aucune géométrie n'est détachée du parent sans raison.
- Budget : ≤ 1200 triangles au total ; une icosphère = subdiv 1 maximum.
- Chaque objet porte le nom de son `id` de pièce ; hiérarchie conforme à la colonne `parent`.

## 8. Pose, rig et animation
- **Pose de référence (celle de la capture)** : Pose neutre statique face caméra, bras pendants légèrement écartés, poings au niveau des cuisses, pieds écartés à ±0.3 m.
- **Idle** : Respiration : torse ±2 % en Z sur 1.8 s ; tête oscille de ±3° en Z ; bloc dorsal reste fixe.
- **Attaque / action** : Coup de poing : `forearm` et `fist` du bras droit tournent de -40° sur X en 0.2 s vers -Y ; les yeux `eye` passent de 2 à 6 en émission.

## 9. Éléments flottants et effets visuels
- Aucun objet flottant. Option VFX (moteur de jeu, pas Blender) : poussière beige au sol sous les pieds à chaque pas.

## 10. Pièges fréquents
- Oublier que `size` est donné AVANT rotation : pour les pièces inclinées (`upper_arm`, `forearm`), ne pas échanger X/Z après rotation.
- Copies miroir : ne pas simplement mettre l'échelle X à -1 sans recalculer les normales ; utiliser la formule rot = [rx,-ry,-rz].
- Ne pas lisser les icosphères : le côté facetté est l'identité visuelle du modèle.
- Le bloc dorsal n'est visible que de côté sur la capture : son dos et son dessous sont déduits, à vérifier sur la vue Dos avant de figer les dimensions.

## 11. Checklist de validation (comparer au rendu Front / Profil / Dessus de la fiche)
- [ ] Vue Front : tête crème carrée au-dessus des épaules bleues, arcade sombre et deux yeux jaunes visibles, symétrie parfaite.
- [ ] Vue Front : épaulières bleues arrondies de chaque côté, bras sombres pendant jusqu'aux poings gris-violet.
- [ ] Vue Profil : le bloc dorsal crème occupe tout le dos et dépasse la tête en hauteur ; le menton est la partie la plus avancée (-Y).
- [ ] Vue Dessus : torse large avec épaulières bleues en saillie, bloc dorsal qui déborde vers +Y.
- [ ] Les 4 pieds touchent z=0 ; aucune pièce n'est sous le sol.
- [ ] Les pieds portent des griffes crème pointant vers -Y ; les plaques de genou crème sont visibles sur le devant.
- [ ] Palette identique à la fiche (8 matériaux, 1 émissif).
- [ ] Shading Flat, 0 modificateur, ≤ 1200 triangles, noms d'objets = ids.
