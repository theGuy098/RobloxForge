# Fiche 22 — T-Rex rouge flamme

![fiche](fiche.png)

> Source : capture `reference.jpg` (modèle low-poly style Roblox). Données machine : `spec.json` (mêmes valeurs que ce document).

## 1. Identité
- **Slug** : `trex_rouge_flamme`   **Catégorie** : quadrupede
- **Résumé** : Petit T-Rex trapu rouge vif, mâchoire et gorge jaune or, griffes et dents crème, yeux turquoise émissifs. Deux grosses pattes arrière à trois griffes par pied, deux petits bras à deux griffes. Anneau de sept éclats dorés émissifs flottant au-dessus de la tête (halo).
- **Budget polygones** : ~1800 triangles cible ; ~770 triangles avec les primitives de la liste (36 pièces)

## 2. Repère, échelle et conventions
- Unités Blender = mètres. Origine = centre du monstre **au sol** (plan z=0). Le monstre **regarde vers -Y** (vue Front Num1 = on voit son visage).
- X = droite (vue de face), Y = profondeur (avant = -Y), Z = haut. `pos` = centre de la pièce en coordonnées **monde** ; `size` = dimensions de la boîte englobante (X,Y,Z locaux) **avant** rotation ; `rot` = Euler XYZ en degrés (ordre Blender XYZ) autour du centre de la pièce.
- `mirror_x: true` ⇒ créer aussi la copie miroir (x → -x ; rot = [rx, -ry, -rz]) : ne PAS la modéliser à la main.
- Dimensions déclarées : L(X) 1.50 × P(Y) 2.90 × H(Z) 2.90 m — mesurées sur les pièces : 1.38 × 2.99 × 2.84 m (z min 0.00).
- Primitives (définies dans `primitives.py` du zip) : box, ico (icosphère facettée, `subdiv` 0 ou 1), cone/cylinder/crystal (`sides`), pyramid, wedge (rampe), triprism (triangle extrudé : épines/plumes/ailerons), octa, torus (`ring_ratio`). `taper` = échelle XY du haut relatif au bas (z local +). Ombrage plat, pas de lissage, pas de subsurf.

## 3. Silhouette par vue
- **Face (Num1)** : Crâne large et plat au-dessus d'une gueule ouverte ; mâchoire inférieure jaune qui se voit sous le museau ; gorge jaune sur le poitrail ; deux grosses pattes courtes et écartées, deux petits bras repliés contre la poitrine ; halo de sept éclats dorés en demi-cercle au-dessus de la tête.
- **Profil gauche (Ctrl+Num3, tête à droite)** : Corps en poire incliné vers l'avant, tête basse et avancée (environ 1.2 m devant le centre), crête triangulaire sur le crâne, trois épines dorsales décroissantes, queue courte relevée à l'arrière, pieds larges qui dépassent vers l'avant.
- **Dos (Ctrl+Num1)** : Masse rouge arrondie, trois épines dorsales alignées sur l'axe X=0 et croupe rouge sombre ; la queue dépasse à l'arrière (déduite, non visible sur la capture) ; le halo est vu de dessous et se réduit à une ligne de sept éclats.
- **Dessus (Num7)** : Ovale rouge (≈ 1.3 × 2.6 m) avec le crâne large à l'avant et la queue étroite à l'arrière ; les deux pattes et les bras dépassent légèrement de part et d'autre ; l'anneau doré forme un arc de sept éclats au-dessus du crâne (déduit).

## 4. Palette & matériaux
| id | nom | hex | finition | usage |
|---|---|---|---|---|
| `red_main` | Rouge vif | `#C9262E` | matte | Corps, crâne, pattes, bras, mains |
| `red_dark` | Rouge sombre | `#8E1A24` | matte | Croupe, épines dorsales, crête, queue |
| `gold_yellow` | Jaune or | `#F5C518` | glossy | Mâchoire inférieure, gorge |
| `cream_claw` | Crème griffe | `#F3E6C6` | matte | Griffes des pieds et des bras, dents |
| `cream_belly` | Crème ventre | `#EADBB8` | matte | Plaque de ventre |
| `mouth_dark` | Rouge gueule | `#5C0F1C` | matte | Intérieur de la gueule |
| `eye_teal` | Turquoise œil | `#2FE0C8` | emissive | Yeux |
| `gold_glow` | Or éclats | `#FFD84A` | emissive | Éclats du halo au-dessus de la tête |

Règles matériaux : un matériau Principled par id de palette (nom `mat_<id>`), Base Color = hex (en sRGB), Roughness 0.85 (matte) / 0.35 (glossy) / 0.25 + Metallic 0.8 (metal), `emissive` = Emission même couleur, strength 2.0. Aucune texture image, aucun vertex color.

## 5. Pièces (ordre = ordre de construction ; parent avant enfant)
| # | id | nom | groupe | parent | primitive | opts | pos (x,y,z) | size (x,y,z) | rot (deg) | miroir | couleur | détail |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | `torso` | Torse | corps | — | ico | subdiv=1 | [0, 0.2, 1] | [1.05, 1.2, 0.95] | [0, 0, 0] | non | `red_main` | Masse principale en poire, racine de toute la hiérarchie ; icosphère facettée. |
| 2 | `rump` | Croupe | corps | `torso` | ico | subdiv=1 | [0, 0.75, 0.95] | [0.9, 0.75, 0.8] | [0, 0, 0] | non | `red_dark` | Arrière du corps, un peu plus sombre pour casser le rouge. |
| 3 | `throat` | Gorge jaune | corps | `torso` | ico | subdiv=1 | [0, -0.5, 1.05] | [0.6, 0.5, 0.7] | [0, 0, 0] | non | `gold_yellow` | Gorge et haut du poitrail en jaune or, prolonge la mâchoire vers le bas. |
| 4 | `belly_plate` | Plaque de ventre | corps | `throat` | box | — | [0, -0.52, 0.72] | [0.4, 0.1, 0.32] | [-20, 0, 0] | non | `cream_belly` | Plaque crème inclinée au milieu du ventre, visible sous la gorge. |
| 5 | `tail` | Queue | corps | `rump` | cone | sides=5 | [0, 1.15, 0.85] | [0.42, 0.42, 0.8] | [-75, 0, 0] | non | `red_dark` | Queue courte à 5 côtés, inclinée vers +Y et légèrement relevée (déduite, non visible sur la capture). |
| 6 | `spine_1` | Épine dorsale 1 | pelage | `torso` | cone | sides=4 | [0, 0.05, 1.62] | [0.26, 0.26, 0.4] | [-15, 0, 0] | non | `red_dark` | Première épine dorsale, pointe vers le haut et l'arrière. |
| 7 | `spine_2` | Épine dorsale 2 | pelage | `torso` | cone | sides=4 | [0, 0.55, 1.55] | [0.24, 0.24, 0.36] | [-20, 0, 0] | non | `red_dark` | Deuxième épine, un peu plus petite que la première. |
| 8 | `spine_3` | Épine dorsale 3 | pelage | `rump` | cone | sides=4 | [0, 0.95, 1.35] | [0.2, 0.2, 0.3] | [-30, 0, 0] | non | `red_dark` | Dernière épine, la plus petite, avant la queue. |
| 9 | `hind_leg` | Grosse patte | pattes | `torso` | box | taper=0.85 | [0.42, 0.35, 0.42] | [0.5, 0.72, 0.84] | [0, 0, 0] | oui | `red_main` | Patte trapue légèrement plus étroite en haut (taper 0.85), descend du ventre au sol (miroir à gauche). |
| 10 | `hind_foot` | Pied | pattes | `hind_leg` | box | — | [0.42, -0.04, 0.1] | [0.52, 0.6, 0.2] | [0, 0, 0] | oui | `red_main` | Pied plat qui dépasse vers l'avant (-Y), posé à z=0 (miroir à gauche). |
| 11 | `claw_f_a` | Griffe de pied, côté intérieur | pattes | `hind_foot` | cone | sides=5 | [0.26, -0.48, 0.08] | [0.13, 0.13, 0.28] | [90, 0, 0] | oui | `cream_claw` | Griffe crème pointant vers -Y, côté intérieur du pied (miroir à gauche). |
| 12 | `claw_f_b` | Griffe de pied, centrale | pattes | `hind_foot` | cone | sides=5 | [0.42, -0.5, 0.08] | [0.14, 0.14, 0.32] | [90, 0, 0] | oui | `cream_claw` | Griffe centrale, la plus longue des trois. |
| 13 | `claw_f_c` | Griffe de pied, côté extérieur | pattes | `hind_foot` | cone | sides=5 | [0.58, -0.48, 0.08] | [0.13, 0.13, 0.28] | [90, 0, 0] | oui | `cream_claw` | Griffe extérieure, symétrique de claw_f_a. |
| 14 | `arm` | Petit bras | bras | `torso` | box | — | [0.55, -0.25, 0.95] | [0.2, 0.26, 0.4] | [20, 0, 0] | oui | `red_main` | Petit bras replié, incliné vers l'avant (miroir à gauche). |
| 15 | `hand` | Main | bras | `arm` | box | — | [0.56, -0.42, 0.74] | [0.26, 0.28, 0.2] | [0, 0, 0] | oui | `red_main` | Main courte au bout du bras (miroir à gauche). |
| 16 | `claw_arm_a` | Griffe de main, intérieure | bras | `hand` | cone | sides=5 | [0.5, -0.65, 0.7] | [0.08, 0.08, 0.18] | [90, 0, 0] | oui | `cream_claw` | Petite griffe crème pointant vers -Y (miroir à gauche). |
| 17 | `claw_arm_b` | Griffe de main, extérieure | bras | `hand` | cone | sides=5 | [0.62, -0.65, 0.7] | [0.08, 0.08, 0.18] | [90, 0, 0] | oui | `cream_claw` | Deuxième petite griffe, à côté de claw_arm_a (miroir à gauche). |
| 18 | `skull` | Crâne | tete | `torso` | ico | subdiv=1 | [0, -0.45, 1.55] | [0.8, 0.75, 0.62] | [0, 0, 0] | non | `red_main` | Crâne large et plat, racine de la tête ; icosphère facettée. |
| 19 | `crest` | Crête | tete | `skull` | triprism | — | [0, -0.4, 1.95] | [0.16, 0.8, 0.22] | [0, 0, 0] | non | `red_dark` | Petite crête triangulaire sur le sommet du crâne, extrudée le long de Y. |
| 20 | `brow` | Arcade sourcilière | tete | `skull` | box | — | [0.26, -0.5, 1.8] | [0.32, 0.4, 0.14] | [0, 0, -8] | oui | `red_dark` | Arcade épaisse au-dessus de l'œil, inclinée vers l'intérieur (miroir à gauche). |
| 21 | `snout` | Museau | tete | `skull` | box | taper=[0.85, 0.9] | [0, -1, 1.42] | [0.5, 0.9, 0.36] | [0, 0, 0] | non | `red_main` | Mâchoire supérieure en tronc de pyramide, rétrécie vers l'avant (taper 0.85 en X, 0.9 en Y). |
| 22 | `jaw_lower` | Mâchoire inférieure | tete | `skull` | box | — | [0, -0.95, 1.1] | [0.46, 0.85, 0.18] | [10, 0, 0] | non | `gold_yellow` | Mâchoire jaune, basculée de 10° pour garder la gueule ouverte. |
| 23 | `mouth_inside` | Intérieur de gueule | tete | `snout` | box | — | [0, -0.85, 1.22] | [0.4, 0.7, 0.06] | [0, 0, 0] | non | `mouth_dark` | Plaque rouge foncé entre mâchoire haute et basse, visible gueule ouverte. |
| 24 | `tooth_u_1` | Dent haute 1 | tete | `snout` | cone | sides=4 | [0.15, -0.72, 1.16] | [0.08, 0.08, 0.2] | [180, 0, 0] | oui | `cream_claw` | Dent crème pointant vers le bas, première près du fond de la gueule (miroir à gauche). |
| 25 | `tooth_u_2` | Dent haute 2 | tete | `snout` | cone | sides=4 | [0.15, -0.96, 1.16] | [0.08, 0.08, 0.2] | [180, 0, 0] | oui | `cream_claw` | Dent crème du milieu de la mâchoire haute (miroir à gauche). |
| 26 | `tooth_u_3` | Dent haute 3 | tete | `snout` | cone | sides=4 | [0.14, -1.18, 1.18] | [0.07, 0.07, 0.17] | [180, 0, 0] | oui | `cream_claw` | Petite dent crème près du bout du museau (miroir à gauche). |
| 27 | `tooth_l_1` | Dent basse 1 | tete | `jaw_lower` | cone | sides=4 | [0.15, -0.8, 1.2] | [0.07, 0.07, 0.16] | [0, 0, 0] | oui | `cream_claw` | Dent crème pointant vers le haut sur la mâchoire jaune (miroir à gauche). |
| 28 | `tooth_l_2` | Dent basse 2 | tete | `jaw_lower` | cone | sides=4 | [0.15, -1.02, 1.2] | [0.07, 0.07, 0.16] | [0, 0, 0] | oui | `cream_claw` | Dent crème basse vers l'avant (miroir à gauche). |
| 29 | `eye` | Œil turquoise | tete | `skull` | box | — | [0.27, -0.7, 1.6] | [0.14, 0.06, 0.12] | [0, 12, 0] | oui | `eye_teal` | Œil turquoise émissif, légèrement incliné (miroir à gauche). |
| 30 | `halo_1` | Éclat de halo 1 | halo | `skull` | box | — | [0.6, -0.2, 2.2] | [0.08, 0.05, 0.22] | [0, 0, 0] | non | `gold_glow` | Éclat doré à θ=0°, côté droit du halo, long axe vertical (tangent au cercle). |
| 31 | `halo_2` | Éclat de halo 2 | halo | `skull` | box | — | [0.52, -0.2, 2.5] | [0.08, 0.05, 0.22] | [0, -30, 0] | non | `gold_glow` | Éclat doré à θ=30°, tangent au cercle du halo. |
| 32 | `halo_3` | Éclat de halo 3 | halo | `skull` | box | — | [0.3, -0.2, 2.72] | [0.08, 0.05, 0.22] | [0, -60, 0] | non | `gold_glow` | Éclat doré à θ=60°, tangent au cercle du halo. |
| 33 | `halo_4` | Éclat de halo 4 | halo | `skull` | box | — | [0, -0.2, 2.8] | [0.08, 0.05, 0.22] | [0, -90, 0] | non | `gold_glow` | Éclat doré au sommet (θ=90°), long axe horizontal. |
| 34 | `halo_5` | Éclat de halo 5 | halo | `skull` | box | — | [-0.3, -0.2, 2.72] | [0.08, 0.05, 0.22] | [0, -120, 0] | non | `gold_glow` | Éclat doré à θ=120°, tangent au cercle du halo. |
| 35 | `halo_6` | Éclat de halo 6 | halo | `skull` | box | — | [-0.52, -0.2, 2.5] | [0.08, 0.05, 0.22] | [0, -150, 0] | non | `gold_glow` | Éclat doré à θ=150°, tangent au cercle du halo. |
| 36 | `halo_7` | Éclat de halo 7 | halo | `skull` | box | — | [-0.6, -0.2, 2.2] | [0.08, 0.05, 0.22] | [0, -180, 0] | non | `gold_glow` | Éclat doré à θ=180°, côté gauche du halo, long axe vertical. |

## 6. Étapes de construction (dans l'ordre)
1. Préparer la scène : unités métriques, grille 0.5 m, caméra orthographique Front (Num1), collection `monster_22_trex_rouge_flamme`. Importer `reference.jpg` en fond (Front) pour contrôle visuel seulement. Créer les 8 matériaux de la palette (`mat_red_main`, `mat_red_dark`, `mat_gold_yellow`, `mat_cream_claw`, `mat_cream_belly`, `mat_mouth_dark`, `mat_eye_teal`, `mat_gold_glow`) avant tout objet.
2. Créer `torso` en premier (icosphère subdiv 1, échelle 1.05×1.2×0.95, centre (0,0.2,1.0)). Appliquer l'échelle (Ctrl+A), shading Flat. C'est la racine : tout le reste est parenté (Ctrl+P, Keep Transform) à son `parent`.
3. Ajouter `rump` (icosphère, croupe sombre, parent `torso`), `throat` (icosphère jaune, centre (0,-0.5,1.05), parent `torso`) puis `belly_plate` (boîte crème inclinée de -20° sur X, parent `throat`).
4. Poser la queue `tail` (cône 5 côtés, rot [-75,0,0], parent `rump`) puis les trois épines `spine_1`, `spine_2`, `spine_3` (cônes 4 côtés rouge sombre, de plus en plus petits, parent `torso` sauf `spine_3` parent `rump`).
5. Construire la grosse patte `hind_leg` (boîte taper 0.85 à x=+0.42, parent `torso`), puis `hind_foot` (boîte plate qui dépasse vers -Y, parent `hind_leg`). Créer le côté +X d'abord puis la copie miroir X.
6. Ajouter les trois griffes crème de chaque pied : `claw_f_a` (x=0.26), `claw_f_b` (x=0.42, la plus longue) et `claw_f_c` (x=0.58), cônes 5 côtés rot [90,0,0] pointant vers -Y, avec copie miroir. Vérifier que les pieds touchent z=0.
7. Poser les petits bras : `arm` (boîte rot [20,0,0] à x=0.55, parent `torso`), `hand` (boîte courte, parent `arm`), puis les deux griffes `claw_arm_a` (x=0.5) et `claw_arm_b` (x=0.62), cônes crème 5 côtés, avec miroir.
8. Construire le crâne `skull` (icosphère subdiv 1, 0.8×0.75×0.62 à (0,-0.45,1.55), parent `torso`). Ajouter la crête `crest` (prisme triangulaire, parent `skull`) et les arcades `brow` (boîtes rouge sombre inclinées de -8°, miroir).
9. Former le museau `snout` (boîte taper [0.85,0.9], centre (0,-1.0,1.42), parent `skull`), puis la plaque `mouth_inside` (rouge foncé, parent `snout`) qui fait le fond de la gueule.
10. Poser la mâchoire inférieure `jaw_lower` (boîte jaune, rot [10,0,0], centre (0,-0.95,1.1), parent `skull`) pour que la gueule reste ouverte.
11. Ajouter les dents du haut `tooth_u_1`, `tooth_u_2`, `tooth_u_3` (cônes crème rot [180,0,0], pointe vers le bas, parent `snout`, miroir) et les dents du bas `tooth_l_1` et `tooth_l_2` (cônes crème pointe vers le haut, parent `jaw_lower`, miroir).
12. Placer les yeux `eye` (boîte turquoise émissive, rot [0,12,0], parent `skull`, miroir) de part et d'autre du crâne, à z=1.6.
13. Construire l'anneau de halo : `halo_1` (θ=0°), `halo_2` (30°), `halo_3` (60°), `halo_4` (90°), `halo_5` (120°), `halo_6` (150°) et `halo_7` (180°). Chaque éclat est une boîte dorée émissive, positionnée sur un cercle de rayon 0.6 centré en (0,-0.2,2.2), orientée tangente au cercle (rot [0,-θ,0]), parent `skull`. Pas de miroir : les sept sont posés explicitement.
14. Contrôle de forme : comparer la vue Front avec la capture (halo au-dessus de la tête, gueule ouverte, trois griffes par pied), puis la vue Profil (museau avancé, queue reculée). Vérifier le shading Flat, appliquer échelles et rotations (Ctrl+A), recalculer les normales (Shift+N) et nommer chaque objet exactement par son id.
15. Contrôle des parents : vérifier que la hiérarchie suit la colonne `parent` (torso racine ; rump, throat, hind_leg, arm, skull sous torso ; snout, jaw_lower, eye, crest, brow, halo_1 à halo_7 sous skull). Pas de pièce détachée visible.

## 7. Contraintes et règles à respecter
- Style low-poly facetté : ombrage Flat partout, aucun modificateur Subdivision, aucun Smooth shading, aucune texture image.
- Toutes les formes sont composées des 10 primitives de `primitives.py` (ico, box, cone, cylinder, pyramid, crystal, wedge, triprism, torus, octa) : pas de sculpture, pas de détail hors liste.
- Le monstre regarde vers -Y, centré en X=0, pieds posés sur z=0 ; symétrie parfaite en X pour toutes les pièces marquées `mirror_x`.
- Respecter les hex de la palette à l'identique ; un matériau par couleur, partagé entre tous les objets.
- Les éléments émissifs (`eye`, `halo_1` à `halo_7`) utilisent Emission (strength 2.0), sans lumière de scène supplémentaire.
- Le halo `halo_1` à `halo_7` ne touche pas le crâne : sept éclats seulement, sur un cercle de rayon 0.6 m, centre (0,-0.2,2.2).
- La couleur jaune ne sert qu'à la mâchoire `jaw_lower` et à la gorge `throat` : le reste du corps est rouge.
- Les griffes et dents sont toutes crème (`cream_claw`) ; les griffes de pied ont 0.28 à 0.32 m de long, les griffes de main 0.18 m.
- Le sommet du crâne (crête `crest`) est vers z≈2.06 ; le halo le dépasse jusqu'à z≈2.9 : la hauteur totale est fixée par le halo.
- Budget : ≤ 1800 triangles au total ; une icosphère = subdiv 1 maximum.
- Chaque objet porte le nom de son `id` de pièce ; hiérarchie conforme à la colonne `parent`.
- Livrer le modèle avec origine au sol (0,0,0) et rotation/échelle appliquées (Ctrl+A) sur tous les objets.

## 8. Pose, rig et animation
- **Pose de référence (celle de la capture)** : Pose neutre statique face caméra, gueule ouverte, deux pieds écartés, bras repliés contre la poitrine, halo flottant au-dessus de la tête.
- **Idle** : Respiration : `torso` ±2 % en Z sur 1.6 s ; `skull` oscille de ±3° en Z ; le halo (`halo_1` à `halo_7`) tourne lentement autour de l'axe Z du crâne (une révolution en 8 s).
- **Attaque / action** : La mâchoire `jaw_lower` s'ouvre de +20° en 0.15 s, `skull` avance de 0.25 m en -Y ; `eye` et les éclats du halo passent en émission 2 à 6.

## 9. Éléments flottants et effets visuels
- Le halo `halo_1` à `halo_7` est la seule partie flottante de la fiche, il reste attaché au crâne. Hors modèle (scène de jeu, pas Blender) : la comète blanche, l'orbe blanc et le losange turquoise visibles sur la capture ne font pas partie du monstre et ne sont pas modélisés.

## 10. Pièges fréquents
- Oublier que `size` est donné AVANT rotation : pour pointer un cône vers -Y, utiliser rot [90,0,0] et ne pas échanger X/Z.
- Copies miroir : ne pas simplement mettre l'échelle X à -1 sans recalculer les normales ; utiliser rot = [rx,-ry,-rz] comme dans `fiche.md`.
- Ne pas lisser les icosphères : le côté facetté est l'identité visuelle du modèle.
- Le halo est orienté par pièce : chaque `halo_n` a sa propre rotation Y (-θ) ; ne pas le faire pivoter en bloc sinon les éclats ne suivent plus le cercle.
- La queue et le ventre ne sont pas visibles sur la capture : ils sont déduits (voir les mentions « déduit » dans `silhouette`).

## 11. Checklist de validation (comparer au rendu Front / Profil / Dessus de la fiche)
- [ ] Vue Front : sept éclats dorés forment un demi-cercle au-dessus du crâne, symétrie parfaite.
- [ ] Vue Front : la mâchoire `jaw_lower` et la gorge `throat` sont jaunes ; le reste du corps est rouge.
- [ ] Vue Front : deux pattes écartées, trois griffes crème par pied (`claw_f_a`, `claw_f_b`, `claw_f_c`).
- [ ] Vue Profil : le museau `snout` est la partie la plus avancée (-Y) ; la queue `tail` est la plus reculée.
- [ ] Vue Profil : trois épines `spine_1`, `spine_2`, `spine_3` décroissantes le long du dos.
- [ ] Les 4 pieds touchent z=0 ; aucune pièce n'est sous le sol.
- [ ] Palette identique à la fiche : 8 matériaux, 3 émissifs (`eye_teal`, `gold_glow`, et l'éclat des yeux).
- [ ] Shading Flat, 0 modificateur, ≤ 1800 triangles, noms d'objets = ids.
