# Fiche 08 — Dragon lune et soleil

![fiche](fiche.png)

> Source : capture `reference.jpg` (modèle low-poly style Roblox). Données machine : `spec.json` (mêmes valeurs que ce document).

## 1. Identité
- **Slug** : `dragon_lune_orange`   **Catégorie** : volant
- **Résumé** : Dragon bipède debout, corps violet à ventre crème en losange, cornes crème recourbées, tête violette à masque crème. Grandes ailes orange à croissant de lune crème et liserés rouge-orangé, queue violette à pointe-gemme ambre, pieds en cloche orange cerclés d'or.
- **Budget polygones** : ~1500 triangles cible ; ~1850 triangles avec les primitives de la liste (30 pièces)

## 2. Repère, échelle et conventions
- Unités Blender = mètres. Origine = centre du monstre **au sol** (plan z=0). Le monstre **regarde vers -Y** (vue Front Num1 = on voit son visage).
- X = droite (vue de face), Y = profondeur (avant = -Y), Z = haut. `pos` = centre de la pièce en coordonnées **monde** ; `size` = dimensions de la boîte englobante (X,Y,Z locaux) **avant** rotation ; `rot` = Euler XYZ en degrés (ordre Blender XYZ) autour du centre de la pièce.
- `mirror_x: true` ⇒ créer aussi la copie miroir (x → -x ; rot = [rx, -ry, -rz]) : ne PAS la modéliser à la main.
- Dimensions déclarées : L(X) 2.70 × P(Y) 2.60 × H(Z) 2.40 m — mesurées sur les pièces : 3.21 × 2.94 × 2.31 m (z min 0.00).
- Primitives (définies dans `primitives.py` du zip) : box, ico (icosphère facettée, `subdiv` 0 ou 1), cone/cylinder/crystal (`sides`), pyramid, wedge (rampe), triprism (triangle extrudé : épines/plumes/ailerons), octa, torus (`ring_ratio`). `taper` = échelle XY du haut relatif au bas (z local +). Ombrage plat, pas de lissage, pas de subsurf.

## 3. Silhouette par vue
- **Face (Num1)** : Corps en V ouvert : ailes déployées vers l'extérieur et vers le haut jusqu'à ±1.35 m, tête centrale au-dessus du torse avec deux cornes crème qui s'écartent en S, bras repliés devant le torse avec une gemme ambre au centre, deux pieds en cloche orange au sol.
- **Profil gauche (Ctrl+Num3, tête à droite)** : Torse incliné vers l'avant (-Y), tête légèrement avancée, aile vue en biais qui monte derrière les épaules, queue qui remonte à l'arrière (+Y) puis se termine par une pointe-gemme ambre à mi-hauteur.
- **Dos (Ctrl+Num1)** : Déduit : masse violette dominée par les deux ailes orange qui débordent des épaules, crêtes dorsales orange sur les côtés de la tête, queue fine qui s'enroule vers le haut.
- **Dessus (Num7)** : Déduit : ovale violet centré, ailes en forme d'éventail de part et d'autre, tête et cornes au milieu de l'ovale, queue qui sort vers +Y et se termine en pointe.

## 4. Palette & matériaux
| id | nom | hex | finition | usage |
|---|---|---|---|---|
| `fur_dark` | Violet nuit | `#3E1F6B` | matte | Corps, tête, bras, pattes, cadre des ailes |
| `fur_mid` | Violet vif | `#6B3FA8` | matte | Bras, queue, crête, rump |
| `cream` | Crème | `#F4E6C8` | matte | Cornes, masque, ventre, croissants de lune, liserés, griffes |
| `orange` | Orange vif | `#F28A2E` | matte | Membranes des ailes, crêtes latérales, cloches des pieds |
| `red_orange` | Rouge orangé | `#D9442A` | matte | Lobes inférieurs des ailes |
| `gold` | Or doux | `#E8C36A` | metal | Anneaux de cheville, bandes des pieds, anneau de bras |
| `gem_amber` | Ambre | `#FFB347` | emissive | Gemme de poitrine, pointe de queue, étoiles des ailes |
| `ink` | Encre violette | `#2A1645` | matte | Yeux fermés en fente |

Règles matériaux : un matériau Principled par id de palette (nom `mat_<id>`), Base Color = hex (en sRGB), Roughness 0.85 (matte) / 0.35 (glossy) / 0.25 + Metallic 0.8 (metal), `emissive` = Emission même couleur, strength 2.0. Aucune texture image, aucun vertex color.

## 5. Pièces (ordre = ordre de construction ; parent avant enfant)
| # | id | nom | groupe | parent | primitive | opts | pos (x,y,z) | size (x,y,z) | rot (deg) | miroir | couleur | détail |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | `body_core` | Torse | corps | — | ico | subdiv=1 | [0, 0.1, 1.15] | [0.9, 0.75, 1] | [0, 0, 0] | non | `fur_dark` | Masse centrale ovoïde, icosphère facettée ; racine de toute la hiérarchie. Plus large que haute. |
| 2 | `belly_diamond` | Losange de ventre | corps | `body_core` | box | — | [0, -0.42, 0.9] | [0.36, 0.08, 0.36] | [0, 45, 0] | non | `cream` | Plaque crème en losange posée à plat sur le devant du torse (rot Y 45°), bas du ventre. |
| 3 | `chest` | Poitrail | corps | `body_core` | ico | subdiv=1 | [0, -0.22, 1.2] | [0.85, 0.6, 0.78] | [0, 0, 0] | non | `fur_dark` | Poitrail légèrement avancé vers -Y, porte les bras et la gemme. |
| 4 | `rump` | Arrière-train | corps | `body_core` | ico | subdiv=1 | [0, 0.5, 1] | [0.8, 0.6, 0.7] | [0, 0, 0] | non | `fur_mid` | Croupe violet vif, un ton plus claire que le torse, racine de la queue. |
| 5 | `arm_upper` | Bras replié | bras | `chest` | cylinder | sides=8 | [0.36, -0.35, 1.05] | [0.2, 0.2, 0.75] | [90, 0, 0] | oui | `fur_mid` | Bras cylindrique à 8 côtés, dirigé vers l'avant (-Y) depuis l'épaule ; miroir à gauche. |
| 6 | `arm_ring` | Anneau de bras | bras | `arm_upper` | torus | sides=10, ring_ratio=0.35 | [0.36, -0.5, 1.05] | [0.3, 0.3, 0.12] | [90, 0, 0] | oui | `gold` | Anneau doré qui cercle le bras au tiers avant ; axe selon Y. |
| 7 | `fist` | Poing | bras | `arm_upper` | ico | subdiv=1 | [0.36, -0.72, 1.06] | [0.22, 0.2, 0.22] | [0, 0, 0] | oui | `fur_dark` | Petit poing facetté au bout du bras, serre la gemme vers le centre. |
| 8 | `gem_core` | Gemme de poitrine | bras | `chest` | octa | — | [0, -0.6, 1.22] | [0.22, 0.16, 0.3] | [0, 0, 0] | non | `gem_amber` | Gemme ambre émissive entre les deux poings, au centre du poitrail (soleil de la fiche). |
| 9 | `head` | Tête | tete | `body_core` | ico | subdiv=1 | [0, -0.1, 1.85] | [0.5, 0.46, 0.42] | [0, 0, 0] | non | `fur_dark` | Tête violette légèrement allongée vers l'avant, icosphère facettée. |
| 10 | `face` | Masque crème | tete | `head` | box | — | [0, -0.33, 1.8] | [0.34, 0.06, 0.26] | [0, 0, 0] | non | `cream` | Masque crème posé sur le visage, plus clair que la tête, sert de support aux yeux. |
| 11 | `eye` | Œil fermé | tete | `head` | box | — | [0.1, -0.37, 1.84] | [0.1, 0.03, 0.04] | [0, 0, -10] | oui | `ink` | Fente sombre, yeux mi-clos légèrement inclinés vers le bas à l'intérieur ; miroir à gauche. |
| 12 | `horn` | Corne | tete | `head` | cone | sides=5 | [0.2, -0.02, 2.1] | [0.12, 0.12, 0.5] | [-15, 30, 0] | oui | `cream` | Corne crème à 5 côtés, inclinée vers l'extérieur (+X) et vers l'arrière ; miroir à gauche. |
| 13 | `horn_tip` | Pointe de corne | tete | `horn` | cone | sides=5 | [0.36, 0, 2.26] | [0.08, 0.08, 0.22] | [-15, 70, 0] | oui | `cream` | Pointe fine qui prolonge la corne en se recourbant davantage vers l'extérieur. |
| 14 | `horn_curl` | Boucle de corne | tete | `head` | torus | sides=10, ring_ratio=0.3 | [0.42, 0, 1.98] | [0.22, 0.22, 0.1] | [0, 90, 0] | oui | `cream` | Anneau crème en relief sur le côté de la corne, donne l'effet de corne recourbée vue de face. |
| 15 | `crest_spike` | Crête centrale | tete | `head` | cone | sides=4 | [0, 0.1, 2.12] | [0.14, 0.14, 0.4] | [-25, 0, 0] | non | `fur_mid` | Pic violet au sommet du crâne, incliné légèrement vers l'arrière. |
| 16 | `crest_fin` | Crête latérale | tete | `head` | cone | sides=4 | [0.3, 0.02, 1.9] | [0.1, 0.1, 0.32] | [0, 80, 0] | oui | `orange` | Petit pic orange qui pointe vers l'extérieur sur le côté de la tête ; miroir à gauche. |
| 17 | `wing_frame` | Os d'aile | ailes | `body_core` | box | — | [0.8, 0.12, 1.45] | [1.2, 0.06, 0.1] | [0, 35, 0] | oui | `fur_dark` | Bord supérieur violet de l'aile, incliné de 40° depuis l'épaule vers l'extérieur et le bas ; miroir à gauche. |
| 18 | `wing_membrane` | Membrane d'aile | ailes | `wing_frame` | box | — | [0.85, 0.16, 1.2] | [1.05, 0.04, 1.2] | [0, 30, 0] | oui | `orange` | Grande membrane orange, plane, dans le plan XZ, sous l'os d'aile ; miroir à gauche. |
| 19 | `wing_lower` | Lobe inférieur | ailes | `wing_membrane` | triprism | — | [0.95, 0.14, 0.75] | [0.7, 0.04, 0.45] | [180, 30, 0] | oui | `red_orange` | Pointe rouge-orangé qui termine le bas de l'aile, dirigée vers le bas ; miroir à gauche. |
| 20 | `wing_crescent` | Croissant de lune | ailes | `wing_membrane` | torus | sides=10, ring_ratio=0.2 | [0.92, -0.02, 1.35] | [0.34, 0.34, 0.05] | [90, 0, 0] | oui | `cream` | Arc crème en forme de croissant de lune posé sur la membrane (approximé par un tore fin, ring_ratio 0.2) ; c'est le motif signature de l'aile. |
| 21 | `wing_star` | Étoile d'aile | ailes | `wing_membrane` | octa | — | [1.15, -0.02, 1.5] | [0.1, 0.03, 0.1] | [0, 0, 0] | oui | `cream` | Petite étoile crème à 4 pointes près du bord extérieur ; miroir à gauche. |
| 22 | `wing_stripe` | Liseré d'aile | ailes | `wing_membrane` | box | — | [0.85, -0.02, 0.95] | [0.9, 0.03, 0.04] | [0, 15, 0] | oui | `cream` | Fin liseré crème en diagonale qui traverse la membrane, légèrement incliné ; miroir à gauche. |
| 23 | `wing_claw` | Pointe d'épaule | ailes | `wing_frame` | cone | sides=4 | [0.45, 0.1, 2.12] | [0.16, 0.16, 0.4] | [0, 20, 0] | oui | `cream` | Pointe crème au coin supérieur de l'aile, vers le haut et l'extérieur ; miroir à gauche. |
| 24 | `tail_seg1` | Queue, segment 1 | queue | `rump` | cylinder | sides=6 | [0, 1.2, 0.95] | [0.2, 0.2, 0.9] | [-80, 0, 0] | non | `fur_mid` | Premier segment de queue, part de la croupe vers l'arrière (+Y) en remontant de 10°. |
| 25 | `tail_seg2` | Queue, segment 2 | queue | `tail_seg1` | cylinder | sides=6 | [0, 1.78, 1.2] | [0.14, 0.14, 0.7] | [-50, 0, 0] | non | `fur_mid` | Segment plus fin qui se courbe vers le haut ; prolonge la queue jusqu'à la gemme. |
| 26 | `tail_tip` | Gemme de queue | queue | `tail_seg2` | octa | — | [-0.2, 2.05, 1.15] | [0.22, 0.16, 0.3] | [0, 0, 25] | non | `gem_amber` | Pointe-gemme ambre émissive au bout de la queue, inclinée de 25°. |
| 27 | `leg` | Patte | pattes | `body_core` | box | taper=0.85 | [0.22, 0, 0.4] | [0.22, 0.22, 0.8] | [0, 0, 0] | oui | `fur_dark` | Patte fine conique, le haut est plus large que le bas (taper 0.85 inversé en pratique : bas plus fin) ; miroir à gauche. |
| 28 | `foot` | Pied en cloche | pattes | `leg` | cone | sides=6 | [0.22, -0.02, 0.15] | [0.42, 0.38, 0.3] | [0, 0, 0] | oui | `orange` | Pied orange en cloche, large en bas, posé exactement sur z=0 ; miroir à gauche. |
| 29 | `foot_band` | Bande de pied | pattes | `foot` | cylinder | sides=6 | [0.22, -0.02, 0.24] | [0.44, 0.4, 0.05] | [0, 0, 0] | oui | `gold` | Bande dorée à 6 côtés qui ceint le pied vers le haut de la cloche ; miroir à gauche. |
| 30 | `ankle_ring` | Anneau de cheville | pattes | `leg` | torus | sides=10, ring_ratio=0.35 | [0.22, 0, 0.6] | [0.26, 0.26, 0.08] | [0, 0, 0] | oui | `gold` | Anneau doré autour de la patte, juste au-dessus du pied ; miroir à gauche. |

## 6. Étapes de construction (dans l'ordre)
1. Préparer la scène : unités métriques, grille 0.5 m, caméra orthographique Front (Num1). Créer une collection `monster_08_dragon_lune_orange`. Importer `reference.jpg` en fond (Front) uniquement pour contrôle visuel. Créer les 8 matériaux de la palette (`mat_fur_dark`, `mat_fur_mid`, `mat_cream`, `mat_orange`, `mat_red_orange`, `mat_gold`, `mat_gem_amber`, `mat_ink`) avant tout objet.
2. Créer `body_core` (icosphère subdiv 1, mise à l'échelle 0.9×0.75×1.0, centre (0,0.1,1.15)). Appliquer l'échelle (Ctrl+A), shading Flat. C'est la racine : tous les autres objets seront parentés (Ctrl+P, Keep Transform) à leur `parent` du tableau.
3. Créer `chest` puis `rump` (icosphères subdiv 1). `chest` avance vers -Y ; `rump` est en `fur_mid` et sert de base à la queue. Créer ensuite `belly_diamond` (boîte crème 0.36×0.08×0.36, rot [0,45,0]) posée à plat sur le devant du poitrail.
4. Construire les bras : `arm_upper` (cylindre 8 côtés, rot [90,0,0], x=+0.36) puis sa copie miroir X en x=-0.36. Ajouter `arm_ring` (tore doré ring_ratio 0.35, axe Y) autour de chaque bras, et `fist` (icosphère) au bout du bras.
5. Poser la gemme centrale `gem_core` (octaèdre ambre émissif, 0.22×0.16×0.3, centre (0,-0.6,1.22)) entre les deux poings. Vérifier qu'elle dépasse légèrement des poings sans les traverser.
6. Créer la tête : `head` (icosphère subdiv 1, 0.5×0.46×0.42 à (0,-0.1,1.85)) puis `face` (boîte crème 0.34×0.06×0.26) collée sur l'avant du crâne.
7. Placer les yeux `eye` (boîte encre 0.1×0.03×0.04, rot [0,0,-10], x=+0.1, miroir) sur le masque crème, en fentes fermées légèrement inclinées vers le bas à l'intérieur.
8. Construire les cornes : `horn` (cône 5 côtés crème, rot [-15,30,0], x=+0.2, miroir), puis `horn_tip` (cône fin, rot [-15,70,0]) enfilé au bout de chaque corne, puis `horn_curl` (tore crème ring_ratio 0.3, axe X) sur le côté de la tête.
9. Poser les crêtes : `crest_spike` (cône 4 côtés violet au sommet du crâne, rot [-25,0,0], centre) et `crest_fin` (cône 4 côtés orange, rot [0,80,0], x=+0.3, miroir) sur les flancs de la tête.
10. Construire l'os d'aile `wing_frame` (boîte violette 1.2×0.06×0.1, rot [0,0,-40], x=+0.8, miroir) depuis l'épaule, puis `wing_claw` (cône 4 côtés crème, rot [0,20,0], x=+0.45, miroir) à son coin supérieur.
11. Créer la membrane `wing_membrane` (boîte orange 1.05×0.04×1.2, rot [0,0,-25], x=+0.85, miroir), parentée à `wing_frame`. Elle doit être plane et orientée dans le plan XZ.
12. Ajouter les détails de la membrane : `wing_crescent` (tore crème ring_ratio 0.2, rot [90,0,0], x=+0.92, miroir) qui forme le croissant de lune, `wing_star` (octaèdre crème, x=+1.15, miroir) et `wing_stripe` (liseré crème 0.9×0.03×0.04, rot [0,0,-15], x=+0.85, miroir).
13. Finir le bas de l'aile avec `wing_lower` (prisme triangulaire rouge-orangé 0.7×0.04×0.45, rot [180,0,-35], x=+0.95, miroir) qui pointe vers le bas, parenté à `wing_membrane`.
14. Construire la queue : `tail_seg1` (cylindre 6 côtés violet vif, rot [-80,0,0], part de `rump`), puis `tail_seg2` (cylindre plus fin, rot [-50,0,0]) qui se courbe vers le haut, et enfin `tail_tip` (octaèdre ambre émissif, rot [0,0,25]) au bout de la queue.
15. Construire les pattes : `leg` (boîte taper 0.85, x=+0.22, miroir), puis `foot` (cône 6 côtés orange en cloche, base vers le bas, z=0), `foot_band` (cylindre 6 côtés doré, z=0.24) et `ankle_ring` (tore doré, z=0.6) pour chaque patte. Vérifier que les deux pieds touchent exactement z=0.
16. Contrôle d'ensemble : comparer Front, Profil gauche, Dessus et Dos à la capture (superposer les vues), vérifier que tout est en shading Flat, appliquer échelles et rotations (Ctrl+A), vérifier les normales (Shift+N), nommer chaque objet exactement par son id (suffixe `.L`/`.R` pour les miroirs) et hiérarchiser selon la colonne parent.

## 7. Contraintes et règles à respecter
- Style low-poly facetté : ombrage Flat partout, aucun modificateur Subdivision, aucun Smooth shading, aucune texture image.
- Toutes les formes sont composées des 10 primitives de `primitives.py` (ico, box, cone, cylinder, pyramid, crystal, wedge, triprism, torus, octa) : ne pas sculpter, ne pas ajouter de détails au-delà de la liste.
- Le dragon regarde vers -Y, centré en X=0, pieds posés exactement sur z=0 ; symétrie parfaite en X pour toutes les pièces marquées `mirror_x`.
- Respecter les couleurs hex de la palette à l'identique ; un matériau par couleur, partagé entre tous les objets.
- Les éléments `emissive` (gemme de poitrine, pointe de queue) utilisent Emission (strength 2.0), pas de lumière de scène.
- Les ailes sont symétriques : la membrane et son croissant sont à x=±0.85 et ±0.92 ; l'envergure totale ≈ 2.7 m (±1.35 m) et la pointe de l'aile ne dépasse pas ce gabarit.
- Le dragon mesure ≈ 2.4 m au sommet des cornes ; la tête (`head`) est la partie la plus haute du torse, les cornes et l'extrémité des pointes d'épaule culminent à z≈2.3-2.4.
- Les pièces se chevauchent volontairement (pas d'espace visible entre épaule, bras et poitrail, ni entre tête et torse) ; aucune géométrie n'est détachée du parent sans raison.
- Budget : ≤ 1500 triangles au total ; une icosphère = subdiv 1 maximum, tores à 10 segments.
- Chaque objet porte le nom de son `id` de pièce ; hiérarchie conforme à la colonne `parent`.
- Ailes, cornes et queue sont en faces planes nettes ; aucune courbe lissée (les croissants sont approximés par tores fins).

## 8. Pose, rig et animation
- **Pose de référence (celle de la capture)** : Pose statique debout face caméra, ailes à demi déployées, bras repliés devant le poitrail, gemme ambre bien visible au centre.
- **Idle** : Battement léger des ailes : `wing_frame` et `wing_membrane` tournent de ±5° en Z sur 2 s ; la queue (`tail_seg1`, `tail_seg2`) oscille ±6° en X en décalé ; la gemme `gem_core` pulse (emission 1.5 → 3).
- **Attaque / action** : Ailes ouvertes à +25° en Z en 0.2 s, `head` penchée de 0.2 m vers -Y, `gem_core` et `tail_tip` passent à emission 6 pendant le mouvement.

## 9. Éléments flottants et effets visuels
- Aucun objet flottant : le dragon reste debout sur ses deux pieds. Option VFX (moteur de jeu, pas Blender) : petites étincelles ambre autour de `gem_core` et de `tail_tip`.

## 10. Pièges fréquents
- Oublier que `size` est donné AVANT rotation : pour pointer une corne vers l'extérieur, utiliser rot Y (+30°) et non rot Z, car Z ne change pas l'axe d'un cône.
- Copies miroir : ne pas simplement mettre l'échelle X à -1 sans recalculer les normales ; utiliser la formule rot = [rx,-ry,-rz].
- Ne pas lisser les icosphères : le côté facetté est l'identité visuelle du modèle.
- Les ailes sont plates : ne pas leur donner d'épaisseur en Y, sinon elles paraissent des planches. Garder y entre 0.12 et 0.16 et une épaisseur de 0.04.
- Les croissants crème sont des tores ; ne pas les confondre avec les anneaux dorés des bras et des pieds (couleur différente : crème vs or).

## 11. Checklist de validation (comparer au rendu Front / Profil / Dessus de la fiche)
- [ ] Vue Front : ailes déployées symétriques, croissants crème bien visibles sur les deux membranes, cornes en S écartées.
- [ ] Vue Front : gemme ambre centrée en X=0 entre les deux poings, sous le masque crème.
- [ ] Vue Profil : torse légèrement incliné vers -Y, queue qui remonte à l'arrière et se termine par la gemme ambre.
- [ ] Vue Dessus : tête centrale, cornes et crêtes au milieu, ailes en éventail de chaque côté.
- [ ] Les deux pieds en cloche touchent z=0 ; aucune pièce sous le sol.
- [ ] Palette identique à la capture (8 matériaux, 2 émissifs).
- [ ] Shading Flat, 0 modificateur, ≤ 1500 triangles, noms d'objets = ids.
- [ ] Bandes dorées des pieds et anneaux de bras présents des deux côtés.
