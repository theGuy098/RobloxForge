# Fiche 35 — Sanglier-taupe aux oreilles géode

![fiche](fiche.png)

> Source : capture `reference.jpg` (modèle low-poly style Roblox). Données machine : `spec.json` (mêmes valeurs que ce document).

## 1. Identité
- **Slug** : `taupe_geode_violette`   **Catégorie** : quadrupede
- **Résumé** : Quadrupède trapu rose-marron, museau rose, couché bas sur ses pattes ; deux énormes oreilles de roche violette dressées à l'arrière du crâne, avec un intérieur de géode en anneaux rose pâle, magenta puis violet profond. Griffes et crocs crème, yeux jaunes, blocs de roche violet sombre sur les épaules et les hanches.
- **Budget polygones** : ~1500 triangles cible ; ~1700 triangles avec les primitives de la liste (29 pièces)

## 2. Repère, échelle et conventions
- Unités Blender = mètres. Origine = centre du monstre **au sol** (plan z=0). Le monstre **regarde vers -Y** (vue Front Num1 = on voit son visage).
- X = droite (vue de face), Y = profondeur (avant = -Y), Z = haut. `pos` = centre de la pièce en coordonnées **monde** ; `size` = dimensions de la boîte englobante (X,Y,Z locaux) **avant** rotation ; `rot` = Euler XYZ en degrés (ordre Blender XYZ) autour du centre de la pièce.
- `mirror_x: true` ⇒ créer aussi la copie miroir (x → -x ; rot = [rx, -ry, -rz]) : ne PAS la modéliser à la main.
- Dimensions déclarées : L(X) 2.20 × P(Y) 3.00 × H(Z) 1.90 m — mesurées sur les pièces : 1.90 × 3.17 × 1.75 m (z min -0.00).
- Primitives (définies dans `primitives.py` du zip) : box, ico (icosphère facettée, `subdiv` 0 ou 1), cone/cylinder/crystal (`sides`), pyramid, wedge (rampe), triprism (triangle extrudé : épines/plumes/ailerons), octa, torus (`ring_ratio`). `taper` = échelle XY du haut relatif au bas (z local +). Ombrage plat, pas de lissage, pas de subsurf.

## 3. Silhouette par vue
- **Face (Num1)** : Tête large et basse au centre, museau rose qui pointe vers le spectateur ; deux oreilles en dôme violet qui dépassent largement de part et d'autre du crâne et montent plus haut que la tête ; deux blocs violets sombres sur les flancs des épaules ; pattes avant écartées avec trois griffes crème chacune.
- **Profil gauche (Ctrl+Num3, tête à droite)** : Corps long et bas, ventre presque au ras du sol ; tête avancée vers -Y avec museau rose en pointe légère ; oreille en dôme inclinée vers l'avant, dépassant du dos ; bloc violet sur l'épaule et sur la hanche ; petite queue courte relevée à l'arrière.
- **Dos (Ctrl+Num1)** : Dos brun clair très arrondi, deux oreilles violettes en dôme qui se détachent nettement sur les côtés (déduit), une bosse de fourrure claire au centre du dos ; blocs violets de hanche visibles de part et d'autre de la queue (déduit).
- **Dessus (Num7)** : Ovale allongé : tête étroite à l'avant (-Y), corps large au milieu, deux grandes oreilles violettes disposées en V vers l'arrière, leurs ouvertures géodes tournées vers l'avant et vers le haut ; queue courte à l'arrière (déduite).

## 4. Palette & matériaux
| id | nom | hex | finition | usage |
|---|---|---|---|---|
| `rock_dark` | Roche violet sombre | `#4A3B6B` | matte | Coques des oreilles, blocs d'épaule et de hanche |
| `geode_pale` | Géode rose pâle | `#F4C2DC` | matte | Anneau extérieur de l'intérieur des oreilles |
| `geode_magenta` | Géode magenta | `#D35FD0` | matte | Anneau médian de l'intérieur des oreilles |
| `geode_deep` | Géode violet profond | `#8B2FB8` | matte | Cœur de l'intérieur des oreilles |
| `fur_brown` | Brun rosé | `#C07A5E` | matte | Corps, tête, pattes |
| `fur_light` | Brun clair | `#DB9C80` | matte | Dos, arrière-train, bosse dorsale |
| `snout_pink` | Museau rose | `#D98FA3` | matte | Museau en bloc |
| `nose_dark` | Narines brun-rose foncé | `#6B3A4C` | matte | Narines |
| `cream` | Crème | `#F3E4C4` | matte | Griffes, ruff des joues et du menton |
| `eye_yellow` | Jaune œil | `#F2C12E` | emissive | Yeux |

Règles matériaux : un matériau Principled par id de palette (nom `mat_<id>`), Base Color = hex (en sRGB), Roughness 0.85 (matte) / 0.35 (glossy) / 0.25 + Metallic 0.8 (metal), `emissive` = Emission même couleur, strength 2.0. Aucune texture image, aucun vertex color.

## 5. Pièces (ordre = ordre de construction ; parent avant enfant)
| # | id | nom | groupe | parent | primitive | opts | pos (x,y,z) | size (x,y,z) | rot (deg) | miroir | couleur | détail |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | `body_core` | Corps central | corps | — | ico | subdiv=1 | [0, 0.1, 0.5] | [1.1, 1.5, 0.8] | [0, 0, 0] | non | `fur_brown` | Masse centrale trapue et plate, icosphère facettée allongée dans l'axe Y : racine de toute la hiérarchie. Le ventre frôle le sol vers z=0.3. |
| 2 | `back_bump` | Bosse dorsale | corps | `body_core` | ico | subdiv=1 | [0, 0.3, 0.95] | [0.7, 0.7, 0.3] | [0, 0, 0] | non | `fur_light` | Bosse de fourrure brun clair au centre du dos, entre les deux oreilles, légèrement moins haute que les oreilles. |
| 3 | `chest` | Poitrail | corps | `body_core` | ico | subdiv=1 | [0, -0.6, 0.5] | [1, 0.8, 0.8] | [0, 0, 0] | non | `fur_brown` | Poitrail large qui avance vers -Y et porte la tête, les épaules et les pattes avant. |
| 4 | `neck_fold` | Pli de nuque | corps | `chest` | ico | subdiv=1 | [0, -0.4, 0.8] | [0.8, 0.6, 0.5] | [0, 0, 0] | non | `fur_light` | Bourrelet clair qui fait la transition entre le poitrail et la tête, sous les oreilles. |
| 5 | `rump` | Arrière-train | corps | `body_core` | ico | subdiv=1 | [0, 0.7, 0.52] | [1, 0.8, 0.75] | [0, 0, 0] | non | `fur_light` | Croupe brun clair, un peu plus haute que le poitrail (le dos descend vers l'avant). |
| 6 | `tail_stub` | Queue courte | corps | `rump` | cone | sides=5 | [0, 1.2, 0.7] | [0.18, 0.18, 0.4] | [-70, 0, 0] | non | `fur_brown` | Petit cône de queue incliné vers l'arrière (non visible sur la capture, déduit). |
| 7 | `shoulder_rock_f` | Bloc d'épaule | roche | `chest` | ico | subdiv=1 | [0.55, -0.1, 0.7] | [0.5, 0.75, 0.6] | [0, 0, -10] | oui | `rock_dark` | Bloc de roche violet sombre posé sur le flanc de l'épaule, miroir à gauche ; il déborde du corps de quelques centimètres. |
| 8 | `haunch_rock` | Bloc de hanche | roche | `rump` | ico | subdiv=1 | [0.6, 0.6, 0.65] | [0.45, 0.7, 0.55] | [0, 0, -8] | oui | `rock_dark` | Second bloc de roche violet sombre sur le flanc arrière, miroir à gauche. |
| 9 | `head` | Tête | tete | `chest` | ico | subdiv=1 | [0, -0.95, 0.75] | [0.9, 0.8, 0.7] | [0, 0, 0] | non | `fur_brown` | Tête large et basse, icosphère facettée ; le sommet reste sous les oreilles. |
| 10 | `snout` | Museau | tete | `head` | box | taper=0.8 | [0, -1.45, 0.6] | [0.5, 0.6, 0.42] | [0, 0, 0] | non | `snout_pink` | Museau rose en tronc de pyramide, rétréci vers l'avant (-Y) ; c'est le bloc le plus avancé de la tête. |
| 11 | `nostril` | Narine | tete | `snout` | box | — | [0.12, -1.76, 0.64] | [0.1, 0.05, 0.1] | [0, 0, 0] | oui | `nose_dark` | Petite narine sombre sur la face avant du museau, miroir à gauche. |
| 12 | `eye` | Œil | tete | `head` | box | — | [0.28, -1.15, 0.92] | [0.12, 0.05, 0.1] | [0, 10, 0] | oui | `eye_yellow` | Œil jaune en fente, légèrement incliné vers l'intérieur, miroir à gauche. |
| 13 | `brow` | Arcade | tete | `head` | box | — | [0.28, -1.13, 1.02] | [0.2, 0.08, 0.08] | [0, 10, -15] | oui | `fur_brown` | Arcade brune qui surplombe l'œil et lui donne l'air fâché (inclinée vers l'intérieur), miroir à gauche. |
| 14 | `cheek_ruff` | Ruff des joues | tete | `head` | ico | subdiv=1 | [0.42, -1.1, 0.5] | [0.5, 0.5, 0.45] | [0, 0, 0] | oui | `cream` | Touffe crème facettée de chaque côté du museau, au niveau de la mâchoire, miroir à gauche. |
| 15 | `chin_ruff` | Ruff du menton | tete | `head` | ico | subdiv=1 | [0, -1.25, 0.46] | [0.45, 0.3, 0.3] | [0, 0, 0] | non | `cream` | Petite touffe crème sous le museau, entre les deux ruffs de joues. |
| 16 | `ear_dome` | Oreille en dôme | oreilles | `body_core` | ico | subdiv=1 | [0.55, 0.45, 1.25] | [0.85, 0.7, 0.85] | [20, 0, 20] | oui | `rock_dark` | Coque de roche violet sombre de l'oreille, en dôme incliné vers l'extérieur et l'avant ; miroir à gauche. |
| 17 | `geode_pale` | Géode extérieure | oreilles | `ear_dome` | cylinder | sides=10 | [0.55, 0.25, 1.52] | [0.7, 0.7, 0.1] | [35, 0, 20] | oui | `geode_pale` | Premier anneau rose pâle de la géode, disque à 10 côtés posé face à l'avant-haut (rot X=+35°) ; miroir à gauche. |
| 18 | `geode_magenta` | Géode médiane | oreilles | `geode_pale` | cylinder | sides=10 | [0.55, 0.22, 1.55] | [0.5, 0.5, 0.1] | [35, 0, 20] | oui | `geode_magenta` | Anneau magenta, plus petit, collé devant l'anneau rose pâle ; miroir à gauche. |
| 19 | `geode_deep` | Cœur de géode | oreilles | `geode_magenta` | cylinder | sides=10 | [0.55, 0.19, 1.58] | [0.3, 0.3, 0.1] | [35, 0, 20] | oui | `geode_deep` | Cœur violet profond au centre de l'oreille, le plus petit anneau ; miroir à gauche. |
| 20 | `fl_leg` | Patte avant | pattes | `chest` | box | taper=0.85 | [0.5, -0.55, 0.2] | [0.42, 0.45, 0.4] | [0, 0, 0] | oui | `fur_brown` | Patte avant trapue, légèrement plus étroite en haut (taper 0.85), descend du poitrail au sol ; miroir à gauche. |
| 21 | `fl_paw` | Pied avant | pattes | `fl_leg` | box | — | [0.5, -0.75, 0.07] | [0.5, 0.6, 0.14] | [0, 0, 0] | oui | `fur_brown` | Pied plat qui dépasse vers l'avant (-Y), posé à z=0 ; miroir à gauche. |
| 22 | `claw_fl_in` | Griffe avant interne | pattes | `fl_paw` | cone | sides=5 | [0.34, -1.05, 0.05] | [0.1, 0.1, 0.22] | [90, 0, 0] | oui | `cream` | Griffe crème pointant vers l'avant (-Y), côté interne ; miroir à gauche. |
| 23 | `claw_fl_mid` | Griffe avant centrale | pattes | `fl_paw` | cone | sides=5 | [0.5, -1.08, 0.05] | [0.11, 0.11, 0.26] | [90, 0, 0] | oui | `cream` | Griffe centrale, la plus longue des trois ; miroir à gauche. |
| 24 | `claw_fl_out` | Griffe avant externe | pattes | `fl_paw` | cone | sides=5 | [0.66, -1.05, 0.05] | [0.1, 0.1, 0.22] | [90, 0, 0] | oui | `cream` | Griffe externe, identique à l'interne ; miroir à gauche. |
| 25 | `rl_leg` | Patte arrière | pattes | `rump` | box | taper=0.85 | [0.5, 0.7, 0.2] | [0.5, 0.6, 0.4] | [0, 0, 0] | oui | `fur_brown` | Patte arrière trapue, taper 0.85 ; miroir à gauche. |
| 26 | `rl_paw` | Pied arrière | pattes | `rl_leg` | box | — | [0.5, 0.45, 0.07] | [0.52, 0.55, 0.14] | [0, 0, 0] | oui | `fur_brown` | Pied arrière plat posé à z=0 ; miroir à gauche. |
| 27 | `claw_rl_in` | Griffe arrière interne | pattes | `rl_paw` | cone | sides=5 | [0.36, 0.2, 0.05] | [0.1, 0.1, 0.2] | [90, 0, 0] | oui | `cream` | Griffe crème pointant vers -Y, côté interne ; miroir à gauche. |
| 28 | `claw_rl_mid` | Griffe arrière centrale | pattes | `rl_paw` | cone | sides=5 | [0.5, 0.18, 0.05] | [0.11, 0.11, 0.24] | [90, 0, 0] | oui | `cream` | Griffe centrale arrière, la plus longue ; miroir à gauche. |
| 29 | `claw_rl_out` | Griffe arrière externe | pattes | `rl_paw` | cone | sides=5 | [0.64, 0.2, 0.05] | [0.1, 0.1, 0.2] | [90, 0, 0] | oui | `cream` | Griffe externe arrière, identique à l'interne ; miroir à gauche. |

## 6. Étapes de construction (dans l'ordre)
1. Préparer la scène : unités métriques, grille 0.1 m, caméra orthographique Front (Num1) avec la capture refs/35.jpg en image de fond pour contrôle. Créer une collection `monster_35_taupe_geode_violette` et les 10 matériaux de la palette (`mat_rock_dark`, `mat_geode_pale`, `mat_geode_magenta`, `mat_geode_deep`, `mat_fur_brown`, `mat_fur_light`, `mat_snout_pink`, `mat_nose_dark`, `mat_cream`, `mat_eye_yellow`) avant tout objet.
2. Créer `body_core` (icosphère subdiv 1, mise à l'échelle 1.1×1.5×0.8, centre (0,0.1,0.7)). Appliquer l'échelle (Ctrl+A), shading Flat. C'est la racine : tous les autres objets seront parentés (Ctrl+P, Keep Transform) à leur `parent` du tableau.
3. Créer `chest` (icosphère 1.0×0.8×0.8 à (0,-0.6,0.7)), `neck_fold` (icosphère 0.8×0.6×0.5, parent `chest`) puis `rump` (icosphère 1.0×0.8×0.75 à (0,0.7,0.72)) et `back_bump` (icosphère 0.7×0.7×0.3 au centre du dos).
4. Ajouter `tail_stub` (cône 5 côtés, rot [-70,0,0], pointe vers +Y, parent `rump`) pour la queue courte, puis les blocs violets `shoulder_rock_f` (x=+0.55, rot Z=-10°) et `haunch_rock` (x=+0.6, rot Z=-8°) ; créer leurs copies miroir en x<0.
5. Construire la tête : `head` (icosphère 0.9×0.8×0.7 à (0,-0.95,0.95), parent `chest`), puis `snout` (boîte rose taper 0.8 vers -Y, parent `head`) et les deux `nostril` (petites boîtes sombres sur la face avant du museau, miroir).
6. Poser les yeux et sourcils : `eye` (boîte jaune émissive 0.12×0.05×0.1, rot [0,10,0], miroir) et `brow` (boîte brune 0.2×0.08×0.08, rot [0,10,-15], miroir) ; vérifier qu'ils sont bien sur la face avant de `head`.
7. Ajouter la crinière crème : `cheek_ruff` (icosphère 0.5×0.5×0.45 à x=+0.42, miroir) et `chin_ruff` (icosphère 0.45×0.3×0.3 au centre sous le museau), tous deux parentés à `head`.
8. Construire l'oreille gauche/droite en commençant par `ear_dome` (icosphère sombre 0.85×0.7×0.85 à (0.55,0.45,1.45), rot [20,0,20], miroir) qui sert de coque à toute la géode.
9. Créer les anneaux de géode : `geode_pale` (cylindre 10 côtés, 0.7×0.7×0.1, rot [35,0,20], face vers l'avant-haut, miroir), puis `geode_magenta` (0.5×0.5×0.1, collé devant, parent `geode_pale`) et `geode_deep` (0.3×0.3×0.1, parent `geode_magenta`), tous miroir.
10. Construire les pattes avant : `fl_leg` (boîte taper 0.85 à x=+0.5, y=-0.55, z=0.35, parent `chest`), `fl_paw` (boîte plate qui dépasse vers l'avant, z=0.1, parent `fl_leg`) ; créer ensuite la copie miroir en x<0.
11. Poser les griffes avant : `claw_fl_in`, `claw_fl_mid`, `claw_fl_out` (cônes crème 5 côtés, rot [90,0,0] pour pointer vers -Y, parent `fl_paw`), `claw_fl_mid` plus longue (0.26) que les deux autres (0.22) ; miroir.
12. Construire les pattes arrière : `rl_leg` (boîte taper 0.85 à x=+0.5, y=0.7, parent `rump`) puis `rl_paw` (boîte plate à z=0.1, parent `rl_leg`) ; vérifier que les pieds touchent exactement z=0.
13. Poser les griffes arrière : `claw_rl_in`, `claw_rl_mid`, `claw_rl_out` (cônes crème 5 côtés, rot [90,0,0], parent `rl_paw`), `claw_rl_mid` la plus longue (0.24) ; miroir.
14. Contrôle d'ensemble : comparer la vue Front, la vue Profil gauche et la vue Dessus à la capture ; vérifier que les quatre pieds touchent z=0, que les oreilles dépassent du dos et que les blocs violets sont bien sur les flancs.
15. Appliquer rotations et échelles (Ctrl+A) sur toutes les pièces, shading Flat partout (aucun Smooth), vérifier les normales (Shift+N), puis nommer chaque objet exactement par son id (suffixe `.L`/`.R` pour les miroirs) et hiérarchiser selon la colonne parent.

## 7. Contraintes et règles à respecter
- Style low-poly facetté : ombrage Flat partout, aucun modificateur Subdivision, aucun Smooth shading, aucune texture image.
- Toutes les formes sont composées des 10 primitives de `primitives.py` (ico, box, cone, cylinder, pyramid, crystal, wedge, triprism, torus, octa) : ne pas sculpter, ne pas ajouter de détails au-delà de la liste.
- Le monstre regarde vers -Y, centré en X=0, pieds posés exactement sur z=0 ; symétrie parfaite en X pour toutes les pièces marquées `mirror_x`.
- Respecter les couleurs hex de la palette à l'identique ; un matériau par couleur, partagé entre tous les objets.
- Les anneaux de géode sont des disques plats à 10 côtés : pas de bords arrondis, ils restent nets pour garder l'effet de strates.
- Les oreilles sont des coques de roche violet sombre ; les trois anneaux intérieurs ont des diamètres décroissants (0.7, 0.5, 0.3) et des couleurs qui passent du rose pâle au violet profond.
- Le museau est en tronc de pyramide (taper 0.8), jamais une sphère lisse ; les narines sont des boîtes très fines.
- Les yeux (`eye`) sont émissifs jaunes (Emission strength 2.0) ; pas de lumière de scène.
- Les pattes avant et arrière ont un taper de 0.85 (haut plus étroit que bas) et leurs pieds sont posés à z=0.
- Budget : ≤ 1500 triangles au total ; une icosphère = subdiv 1 maximum.
- Chaque objet porte le nom de son `id` de pièce ; hiérarchie conforme à la colonne `parent`.
- Livrer le modèle avec origine au sol (0,0,0) et rotation/échelle appliquées (Ctrl+A) sur tous les objets.

## 8. Pose, rig et animation
- **Pose de référence (celle de la capture)** : Pose statique couchée et basse, face caméra à trois quarts : corps bas, museau en avant, pattes avant écartées, oreilles dressées vers l'arrière-haut, griffes crème visibles.
- **Idle** : Respiration : `body_core` et `chest` ±2 % en Z sur 1.8 s ; les deux oreilles (`ear_dome`) oscillent de ±3° en Z en décalé de 0.3 s ; les anneaux de géode suivent l'oreille.
- **Attaque / action** : La tête (`head`) avance de 0.2 m vers -Y en 0.2 s, `snout` et les yeux suivent ; les oreilles se redressent de +10° en X ; les griffes avant (`claw_fl_*`) se tendent vers l'avant.

## 9. Éléments flottants et effets visuels
- Aucun objet flottant. Option VFX (moteur de jeu, pas Blender) : petits éclats de cristal violet qui tombent des bords des oreilles.

## 10. Pièges fréquents
- Oublier que `size` est donné AVANT rotation : pour pointer un cylindre vers -Y, utiliser rot [90,0,0] et ne pas échanger X/Z après rotation.
- Disques de géode : rot X=+35° oriente la face vers -Y et vers le haut ; avec -35° elle regarderait vers l'arrière et disparaîtrait de la vue Front.
- Copies miroir : utiliser la formule rot = [rx,-ry,-rz] ou le modificateur Mirror, jamais un simple scale X=-1 sans recalcul des normales.
- Ne pas lisser les icosphères : le côté facetté est l'identité visuelle du modèle.
- Les oreilles ne doivent pas être plus basses que le dos : elles doivent dépasser nettement de la bosse dorsale.

## 11. Checklist de validation (comparer au rendu Front / Profil / Dessus de la fiche)
- [ ] Vue Front : les deux oreilles violettes dépassent de chaque côté du crâne, symétrie parfaite en X=0.
- [ ] Vue Front : museau rose centré, ruffs crème visibles de part et d'autre de la mâchoire.
- [ ] Vue Profil : le museau est la partie la plus avancée (-Y) ; les oreilles sont à l'arrière du crâne.
- [ ] Vue Dessus : les deux oreilles forment un V vers l'arrière, leurs ouvertures géodes tournées vers l'avant.
- [ ] Les 4 pieds touchent z=0 ; aucune pièce n'est sous le sol.
- [ ] Toutes les griffes sont crème et pointent vers -Y.
- [ ] Palette identique à la fiche (10 matériaux, 1 émissif).
- [ ] Shading Flat, 0 modificateur, ≤ 1500 triangles, noms d'objets = ids.
