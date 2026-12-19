# Fiche 19 — Baleine-navire squelette

![fiche](fiche.png)

> Source : capture `reference.jpg` (modèle low-poly style Roblox). Données machine : `spec.json` (mêmes valeurs que ce document).

## 1. Identité
- **Slug** : `baleine_navire_squelette`   **Catégorie** : flottant
- **Résumé** : Grande baleine bleu ardoise flottante à crâne osseux blanc, gueule ouverte garnie de dents crème, yeux et lueur de gueule turquoise, côtes blanches séparées par des bandes turquoise lumineuses, et un bateau pirate en bois posé sur le dos avec une voile rouge ornée d'une queue blanche.
- **Budget polygones** : ~1800 triangles cible ; ~1508 triangles avec les primitives de la liste (33 pièces)

## 2. Repère, échelle et conventions
- Unités Blender = mètres. Origine = centre du monstre **au sol** (plan z=0). Le monstre **regarde vers -Y** (vue Front Num1 = on voit son visage).
- X = droite (vue de face), Y = profondeur (avant = -Y), Z = haut. `pos` = centre de la pièce en coordonnées **monde** ; `size` = dimensions de la boîte englobante (X,Y,Z locaux) **avant** rotation ; `rot` = Euler XYZ en degrés (ordre Blender XYZ) autour du centre de la pièce.
- `mirror_x: true` ⇒ créer aussi la copie miroir (x → -x ; rot = [rx, -ry, -rz]) : ne PAS la modéliser à la main.
- Dimensions déclarées : L(X) 2.20 × P(Y) 5.20 × H(Z) 3.20 m — mesurées sur les pièces : 2.23 × 5.26 × 2.78 m (z min 0.39).
- Primitives (définies dans `primitives.py` du zip) : box, ico (icosphère facettée, `subdiv` 0 ou 1), cone/cylinder/crystal (`sides`), pyramid, wedge (rampe), triprism (triangle extrudé : épines/plumes/ailerons), octa, torus (`ring_ratio`). `taper` = échelle XY du haut relatif au bas (z local +). Ombrage plat, pas de lissage, pas de subsurf.

## 3. Silhouette par vue
- **Face (Num1)** : Crâne blanc large et plat dessus, gueule sombre dessous avec rangée de dents ; flancs ardoise bombés ; mât central au-dessus du dos avec la voile rouge qui déborde d'un côté ; deux lobes de queue visibles seulement en partie, relevés sur les côtés.
- **Profil gauche (Ctrl+Num3, tête à droite)** : Tête blanche à gauche (vers -Y), gueule ouverte vers le bas avec dents visibles, corps ardoise allongé qui s'effile vers la queue (+Y), queue relevée à droite avec lobe incliné vers le haut, bateau en bois au-dessus du dos entre tête et queue, voile rouge au-dessus du pont, ceinture de côtes blanches et turquoise sous le bateau.
- **Dos (Ctrl+Num1)** : (déduit) Dos ardoise sombre continu, bateau en bois qui le couvre sur environ la moitié de la longueur, mât et voile rouge au centre, deux lobes de queue relevés formant un V à l'arrière.
- **Dessus (Num7)** : (déduit) Corps en fuseau allongé de 5.2 m environ ; crâne large à l'avant ; bateau en bois étroit au milieu du dos ; lobes de queue en écartement à environ 45 degrés à l'arrière.

## 4. Palette & matériaux
| id | nom | hex | finition | usage |
|---|---|---|---|---|
| `body_slate` | Ardoise bleue | `#36465C` | matte | Corps, queue, nageoires, lobes de queue |
| `body_dark` | Ardoise sombre | `#26324A` | matte | Mâchoire inférieure, intérieur de la gueule |
| `belly_grey` | Gris ventre | `#7A8699` | matte | Ventre, bande claire sous le corps |
| `bone_white` | Os blanc | `#EEEDE6` | matte | Crâne, museau, côtes |
| `tooth_white` | Dent crème | `#F4EEDC` | matte | Dents hautes et basses |
| `glow_turq` | Turquoise lumineux | `#4FF5D8` | emissive | Yeux, lueur de gueule, bandes entre les côtes |
| `wood` | Bois | `#9A6236` | matte | Coque du bateau |
| `wood_light` | Bois clair | `#B98048` | matte | Pont, pointe du mât |
| `wood_dark` | Bois sombre | `#5C3A20` | matte | Mât, bastingages |
| `sail_red` | Rouge voile | `#B8243E` | matte | Voile et lambeaux de la voile |
| `emblem_white` | Blanc emblème | `#F5F2EA` | matte | Queue de baleine blanche sur la voile |

Règles matériaux : un matériau Principled par id de palette (nom `mat_<id>`), Base Color = hex (en sRGB), Roughness 0.85 (matte) / 0.35 (glossy) / 0.25 + Metallic 0.8 (metal), `emissive` = Emission même couleur, strength 2.0. Aucune texture image, aucun vertex color.

## 5. Pièces (ordre = ordre de construction ; parent avant enfant)
| # | id | nom | groupe | parent | primitive | opts | pos (x,y,z) | size (x,y,z) | rot (deg) | miroir | couleur | détail |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | `body_core` | Corps | corps | — | ico | subdiv=1 | [0, 0.3, 1.2] | [1.3, 2.8, 1.1] | [0, 0, 0] | non | `body_slate` | Corps de baleine en fuseau, icosphère facettée : racine de toute la hiérarchie. Le centre est le plus large, il s'effile vers la queue (+Y). |
| 2 | `belly` | Ventre | corps | `body_core` | box | — | [0, 0.2, 0.55] | [0.95, 2.2, 0.3] | [0, 0, 0] | non | `belly_grey` | Bande de ventre gris plus claire, sous le corps, qui casse la masse sombre. |
| 3 | `tail_stalk` | Pédoncule de queue | queue | `body_core` | cone | sides=6 | [0, 1.95, 1.25] | [0.55, 0.55, 1.3] | [-90, 0, 0] | non | `body_slate` | Queue effilée : cône à 6 côtés dont la pointe regarde vers +Y ; sa base reste dans le corps. |
| 4 | `fluke` | Lobe de queue | queue | `tail_stalk` | triprism | — | [0.42, 2.5, 1.45] | [0.85, 0.4, 0.45] | [0, 0, 25] | oui | `body_slate` | Lobe caudal en prisme triangulaire, relevé vers l'extérieur d'environ 25 degrés (copie miroir à gauche). |
| 5 | `fin_chin` | Nageoire du menton | nageoires | `body_core` | triprism | — | [0, -1, 0.7] | [0.3, 0.4, 0.35] | [180, 0, 0] | non | `body_slate` | Petite nageoire pointue sous la mâchoire, pointe vers le bas (rot X 180). |
| 6 | `flipper` | Nageoire pectorale | nageoires | `body_core` | box | — | [0.62, -0.35, 0.42] | [0.85, 0.5, 0.06] | [0, 0, -30] | oui | `body_slate` | Nageoire plate en lame, pendante et inclinée vers le bas de 30 degrés (copie miroir à gauche). |
| 7 | `skull` | Crâne | tete | `body_core` | ico | subdiv=1 | [0, -1.45, 1.5] | [1.1, 1, 0.85] | [0, 0, 0] | non | `bone_white` | Crâne osseux blanc, grand et facetté : c'est la partie la plus claire du monstre, à l'avant (-Y). |
| 8 | `snout` | Museau osseux | tete | `skull` | box | taper=0.8 | [0, -1.95, 1.35] | [0.7, 0.5, 0.9] | [90, 0, 0] | non | `bone_white` | Museau en tronc de pyramide : la rotation X de 90 degrés envoie le rétrécissement vers -Y. |
| 9 | `jaw_low` | Mâchoire inférieure | tete | `skull` | box | — | [0, -1.85, 0.85] | [0.75, 0.9, 0.22] | [15, 0, 0] | non | `body_dark` | Mâchoire sombre basculée de 15 degrés, l'avant descend : gueule ouverte qui porte les dents du bas. |
| 10 | `mouth_dark` | Intérieur de gueule | tete | `skull` | box | — | [0, -1.8, 1] | [0.7, 0.8, 0.12] | [0, 0, 0] | non | `body_dark` | Plaque sombre entre le crâne et la mâchoire, visible quand la gueule est ouverte. |
| 11 | `mouth_glow` | Lueur de gueule | tete | `mouth_dark` | box | — | [0, -1.8, 1.06] | [0.6, 0.7, 0.04] | [0, 0, 0] | non | `glow_turq` | Fine plaque turquoise émissive au fond de la gueule, légèrement visible entre les dents. |
| 12 | `tooth_u_1` | Dent haute 1 | dents | `skull` | cone | sides=4 | [0.2, -2.25, 0.96] | [0.1, 0.1, 0.28] | [180, 0, 0] | oui | `tooth_white` | Dent osseuse à 4 côtés pointant vers le bas, rangée du haut, la plus avancée (copie miroir). |
| 13 | `tooth_u_2` | Dent haute 2 | dents | `skull` | cone | sides=4 | [0.28, -2, 0.96] | [0.1, 0.1, 0.28] | [180, 0, 0] | oui | `tooth_white` | Dent haute du milieu, légèrement plus longue que la première (copie miroir). |
| 14 | `tooth_u_3` | Dent haute 3 | dents | `skull` | cone | sides=4 | [0.3, -1.75, 0.96] | [0.1, 0.1, 0.28] | [180, 0, 0] | oui | `tooth_white` | Dent haute arrière, la plus proche de la gorge (copie miroir). |
| 15 | `tooth_l_1` | Dent basse 1 | dents | `jaw_low` | cone | sides=4 | [0.22, -2.15, 0.98] | [0.09, 0.09, 0.25] | [0, 0, 0] | oui | `tooth_white` | Dent basse à 4 côtés pointant vers le haut, enracinée dans la mâchoire (copie miroir). |
| 16 | `tooth_l_2` | Dent basse 2 | dents | `jaw_low` | cone | sides=4 | [0.3, -1.9, 0.98] | [0.09, 0.09, 0.25] | [0, 0, 0] | oui | `tooth_white` | Dent basse du milieu, alignée sur la rangée du haut (copie miroir). |
| 17 | `tooth_l_3` | Dent basse 3 | dents | `jaw_low` | cone | sides=4 | [0.28, -1.65, 0.98] | [0.09, 0.09, 0.25] | [0, 0, 0] | oui | `tooth_white` | Dent basse arrière, décalée vers l'intérieur de la gueule (copie miroir). |
| 18 | `eye` | Œil turquoise | yeux | `skull` | ico | subdiv=0 | [0.42, -1.4, 1.6] | [0.28, 0.22, 0.2] | [0, 0, 0] | oui | `glow_turq` | Œil turquoise émissif, rond et aplati, enfoncé dans l'orbite du crâne (copie miroir). |
| 19 | `rib_1` | Côte 1 | cotes | `body_core` | torus | sides=12, ring_ratio=0.28 | [0, -0.3, 1.2] | [1.24, 1.02, 0.14] | [90, 0, 0] | non | `bone_white` | Côte osseuse blanche, anneau couché dans le plan transversal (axe Y), la plus avancée. |
| 20 | `rib_2` | Côte 2 | cotes | `body_core` | torus | sides=12, ring_ratio=0.28 | [0, 0.1, 1.2] | [1.18, 1, 0.14] | [90, 0, 0] | non | `bone_white` | Deuxième côte, un peu plus étroite que la première. |
| 21 | `rib_3` | Côte 3 | cotes | `body_core` | torus | sides=12, ring_ratio=0.28 | [0, 0.5, 1.2] | [1.1, 0.94, 0.14] | [90, 0, 0] | non | `bone_white` | Troisième côte, rétrécie suivant le fuseau du corps. |
| 22 | `rib_4` | Côte 4 | cotes | `body_core` | torus | sides=12, ring_ratio=0.28 | [0, 0.9, 1.2] | [1, 0.86, 0.14] | [90, 0, 0] | non | `bone_white` | Quatrième côte, la plus petite, juste avant la queue. |
| 23 | `glow_1` | Bande lumineuse 1 | cotes | `body_core` | torus | sides=12, ring_ratio=0.28 | [0, -0.1, 1.2] | [1.2, 1, 0.12] | [90, 0, 0] | non | `glow_turq` | Bande turquoise émissive entre les côtes 1 et 2, de même diamètre que les os. |
| 24 | `glow_2` | Bande lumineuse 2 | cotes | `body_core` | torus | sides=12, ring_ratio=0.28 | [0, 0.3, 1.2] | [1.14, 0.97, 0.12] | [90, 0, 0] | non | `glow_turq` | Bande turquoise émissive entre les côtes 2 et 3. |
| 25 | `glow_3` | Bande lumineuse 3 | cotes | `body_core` | torus | sides=12, ring_ratio=0.28 | [0, 0.7, 1.2] | [1.07, 0.9, 0.12] | [90, 0, 0] | non | `glow_turq` | Bande turquoise émissive entre les côtes 3 et 4. |
| 26 | `hull` | Coque du bateau | navire | `body_core` | box | taper=0.85 | [0, 0.4, 1.95] | [0.6, 1.1, 0.3] | [0, 0, 0] | non | `wood` | Coque en bois posée sur le dos de la baleine, légèrement rétrécie vers le haut. |
| 27 | `deck` | Pont | navire | `hull` | box | — | [0, 0.4, 2.1] | [0.56, 1.05, 0.05] | [0, 0, 0] | non | `wood_light` | Pont plus clair posé sur la coque. |
| 28 | `rail` | Bastingage | navire | `hull` | box | — | [0.28, 0.4, 2.2] | [0.04, 1.05, 0.18] | [0, 0, 0] | oui | `wood_dark` | Bastingage fin le long du bord, copie miroir à gauche. |
| 29 | `mast` | Mât | voile | `hull` | cylinder | sides=6 | [0, 0.1, 2.6] | [0.06, 0.06, 0.8] | [0, 0, 0] | non | `wood_dark` | Mât fin à 6 côtés, axe vertical, planté au milieu du pont. |
| 30 | `finial` | Pointe du mât | voile | `mast` | cone | sides=4 | [0, 0.1, 3.05] | [0.12, 0.12, 0.25] | [0, 0, 0] | non | `wood_light` | Pointe en pyramide au sommet du mât. |
| 31 | `sail` | Voile | voile | `mast` | box | — | [0.12, 0.1, 2.7] | [0.75, 0.05, 0.6] | [0, 0, 0] | non | `sail_red` | Grande voile rouge plate, dans le plan XZ, déportée vers +X. |
| 32 | `sail_low` | Lambeau de voile | voile | `sail` | box | — | [0.4, 0.1, 2.35] | [0.35, 0.05, 0.3] | [0, 0, -20] | non | `sail_red` | Lambeau inférieur incliné vers le bas de 20 degrés, pour casser le bord droit de la voile. |
| 33 | `emblem` | Queue blanche | voile | `sail` | box | — | [0.12, 0.1, 2.7] | [0.3, 0.07, 0.25] | [0, 0, 0] | non | `emblem_white` | Emblème blanc au centre de la voile, en forme de queue de baleine simplifiée (boîte). |

## 6. Étapes de construction (dans l'ordre)
1. Préparer la scène : unités métriques, grille 0.5 m, caméra orthographique Front (Num1). Créer une collection `monster_19_baleine_navire_squelette`. Importer `reference.jpg` comme image de fond (Front) uniquement pour contrôle visuel. Créer les 11 matériaux de la palette (`mat_body_slate`, `mat_body_dark`, `mat_belly_grey`, `mat_bone_white`, `mat_tooth_white`, `mat_glow_turq`, `mat_wood`, `mat_wood_light`, `mat_wood_dark`, `mat_sail_red`, `mat_emblem_white`) avant tout objet.
2. Créer `body_core` (icosphère subdiv 1, mise à l'échelle 1.3×2.8×1.1, centre (0,0.3,1.2)). Appliquer l'échelle (Ctrl+A) ; shading **Flat**. C'est la racine : tous les autres objets seront parentés (Ctrl+P, Keep Transform) à leur `parent` du tableau.
3. Ajouter le ventre `belly` (boîte 0.95×2.2×0.3 à (0,0.2,0.55)) puis le pédoncule `tail_stalk` (cône 6 côtés, rot [-90,0,0], pointe vers +Y, centre (0,1.95,1.25)). Ajouter `fin_chin` (prisme triangulaire rot [180,0,0] sous la mâchoire, centre (0,-1.0,0.7)).
4. Construire les nageoires : `fluke` (prisme triangulaire rot [0,0,25], centre (0.42,2.5,1.45), enfant de `tail_stalk`) puis sa copie miroir X ; `flipper` (boîte 0.85×0.5×0.06, rot [0,0,-30], centre (0.62,-0.35,0.42), enfant de `body_core`) avec sa copie miroir.
5. Construire le crâne : `skull` (icosphère subdiv 1, 1.1×1.0×0.85 à (0,-1.45,1.5)), puis `snout` (boîte taper 0.8, rot [90,0,0] pour envoyer le rétrécissement vers -Y, centre (0,-1.95,1.35)). Le crâne est enfant de `body_core`, le museau de `skull`.
6. Monter la mâchoire : `jaw_low` (boîte sombre rot [15,0,0], centre (0,-1.85,0.85), enfant de `skull`), puis `mouth_dark` (plaque sombre à (0,-1.8,1.0)) et `mouth_glow` (fine plaque turquoise enfant de `mouth_dark`, à (0,-1.8,1.06)).
7. Dents hautes : `tooth_u_1`, `tooth_u_2`, `tooth_u_3` (cônes 4 côtés, rot [180,0,0] pour pointer vers le bas, enfants de `skull`, aux x = 0.2, 0.28, 0.3) avec leurs copies miroir X.
8. Dents basses : `tooth_l_1`, `tooth_l_2`, `tooth_l_3` (cônes 4 côtés pointant vers le haut, enfants de `jaw_low`, aux x = 0.22, 0.3, 0.28 et y = -2.15, -1.9, -1.65) avec leurs copies miroir X. Vérifier que la rangée du bas touche la rangée du haut sans se traverser.
9. Yeux : `eye` (icosphère subdiv 0, émissive `mat_glow_turq`, 0.28×0.22×0.2 à (0.42,-1.4,1.6), enfant de `skull`) puis sa copie miroir X. Les yeux restent dans l'orbite, ne pas les sortir du crâne.
10. Côtes : `rib_1`, `rib_2`, `rib_3`, `rib_4` (tores 12 côtés, ring_ratio 0.28, rot [90,0,0] pour que l'anneau soit dans le plan XZ, tailles décroissantes 1.24 → 1.0, y = -0.3, 0.1, 0.5, 0.9, z = 1.2), tous enfants de `body_core`, matériau os blanc.
11. Bandes lumineuses : `glow_1`, `glow_2`, `glow_3` (tores 12 côtés, rot [90,0,0], émissifs, placés entre les côtes à y = -0.1, 0.3, 0.7, enfants de `body_core`). Elles alternent avec les os pour reproduire le rythme blanc-turquoise du squelette.
12. Coque : `hull` (boîte 0.85×1.5×0.4 à (0,0.4,1.95), taper 0.85, enfant de `body_core`), puis le pont `deck` (boîte 0.8×1.4×0.06 à z = 2.17) et le bastingage `rail` (boîte fine à x = 0.4, copie miroir X).
13. Mât : `mast` (cylindre 6 côtés 0.08×0.08×1.1 à (0,0.1,2.75), enfant de `hull`) puis la pointe `finial` (cône 4 côtés à (0,0.1,3.4), enfant de `mast`).
14. Voile : `sail` (boîte rouge 1.1×0.05×0.9 à (0.15,0.1,2.95), enfant de `mast`), puis le lambeau `sail_low` (boîte rot [0,0,-20], enfant de `sail`) et l'emblème blanc `emblem` (boîte 0.42×0.07×0.34, enfant de `sail`, légèrement plus épais que la voile pour dépasser des deux côtés).
15. Contrôle d'ensemble : comparer Front, Profil et Dessus à la capture (superposer les vues), vérifier que le monstre regarde vers -Y, que le ventre est à z ≈ 0.4 (flotte), que tout est en shading Flat, appliquer échelles et rotations (Ctrl+A), vérifier les normales (Shift+N) et nommer chaque objet exactement par son id (les copies miroir gardent le même id avec suffixe `.L`).

## 7. Contraintes et règles à respecter
- Style low-poly facetté : ombrage Flat partout, aucun modificateur Subdivision, aucun Smooth shading, aucune texture image.
- Toutes les formes sont composées des 10 primitives de `primitives.py` (ico, box, cone, cylinder, pyramid, crystal, wedge, triprism, torus, octa) : ne pas sculpter, ne pas ajouter de détails au-delà de la liste.
- Le monstre regarde vers -Y, centré en X=0 ; la tête est à y ≈ -2.4 et la queue à y ≈ 2.6. Symétrie parfaite en X pour toutes les pièces marquées `mirror_x`.
- Flottant : le ventre est à z ≈ 0.4 m au-dessus du sol, le monstre ne touche pas le sol ; ne rien placer sous z = 0.
- Respecter les couleurs hex de la palette à l'identique ; un matériau par couleur, partagé entre tous les objets.
- Les éléments `emissive` (yeux, lueur de gueule, bandes entre les côtes) utilisent Emission (strength 2.0), pas de lumière de scène.
- Le crâne est la pièce la plus claire : `bone_white` (#EEEDE6) uniquement pour le crâne, le museau et les côtes ; la mâchoire et l'intérieur de la gueule restent `body_dark`.
- Les côtes sont des anneaux complets de 12 côtés ; leurs diamètres décroissent d'environ 20 % de l'avant vers l'arrière, les bandes turquoise ont le même diamètre que les os voisins.
- Le bateau est enfant de `body_core` (via `hull`) : il repose sur le dos (z ≈ 1.75) et ne traverse pas le corps au-delà de sa base.
- Budget : ≤ 1800 triangles au total ; une icosphère = subdiv 1 maximum, un tore = 12 côtés maximum.
- Chaque objet porte le nom de son `id` de pièce ; hiérarchie conforme à la colonne `parent`.

## 8. Pose, rig et animation
- **Pose de référence (celle de la capture)** : Pose neutre statique, trois quarts avant, gueule ouverte vers le bas, voile déployée à droite, lobes de queue relevés.
- **Idle** : Flottaison : corps (`body_core`) monte et descend de ±3 % en Z sur 2.4 s ; le bateau (`hull`) suit avec un léger décalage de 0.1 s ; les bandes turquoise (`glow_1`, `glow_2`, `glow_3`) pulsent entre émission 1 et 2.
- **Attaque / action** : La mâchoire inférieure (`jaw_low`) s'ouvre à +25° en 0.2 s, le crâne (`skull`) avance de 0.3 m vers -Y, les yeux (`eye`) et la lueur de gueule (`mouth_glow`) passent à émission 6 ; la queue (`tail_stalk`) se balance de 10° sur Z.

## 9. Éléments flottants et effets visuels
- Aucun objet flottant ajouté. Option VFX (moteur de jeu, pas Blender) : petites gouttes d'eau turquoise qui se détachent des lobes de queue (`fluke`).

## 10. Pièges fréquents
- Oublier que `size` est donné AVANT rotation : pour `snout`, le rétrécissement doit aller vers -Y, donc rot [90,0,0] et non [0,0,0].
- Copies miroir : ne pas mettre l'échelle X à -1 sans recalculer les normales ; utiliser la formule rot = [rx,-ry,-rz] (les lobes de queue et les nageoires s'inclinent du bon côté).
- Ne pas lisser les icosphères : le côté facetté est l'identité visuelle du modèle, comme pour les autres monstres de la série.
- Les côtes sont des anneaux complets et le corps est une icosphère : les côtes sortent du corps sur l'avant et l'arrière, c'est voulu, ne pas les supprimer.
- Les bandes turquoise ne doivent pas être plus larges que les côtes : sinon la silhouette du squelette disparaît.

## 11. Checklist de validation (comparer au rendu Front / Profil / Dessus de la fiche)
- [ ] Vue Profil : la tête osseuse blanche est à gauche (-Y), la queue relevée est à droite (+Y), le bateau est au-dessus du dos.
- [ ] Vue Front : la voile rouge dépasse à droite du mât, l'emblème blanc est centré sur la voile.
- [ ] Vue Front : les deux yeux turquoise sont symétriques en X et placés sur le crâne blanc.
- [ ] Vue Profil : la gueule est ouverte vers le bas, les dents hautes pointent vers le bas et les dents basses vers le haut.
- [ ] Vue Profil : les quatre côtes blanches et les trois bandes turquoise sont visibles entre le crâne et le bateau.
- [ ] Vue Dessus : le bateau en bois est centré sur le dos, la coque est plus étroite que le corps.
- [ ] Le ventre est à z ≈ 0.4, aucune pièce sous le sol ; monstre flottant.
- [ ] Palette identique à la fiche (11 matériaux, 3 émissifs).
- [ ] Shading Flat, 0 modificateur, ≤ 1800 triangles, noms d'objets = ids.
