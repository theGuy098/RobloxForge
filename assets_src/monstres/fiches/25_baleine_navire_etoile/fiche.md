# Fiche 25 — Baleine-navire étoilée

![fiche](fiche.png)

> Source : capture `reference.jpg` (modèle low-poly style Roblox). Données machine : `spec.json` (mêmes valeurs que ce document).

## 1. Identité
- **Slug** : `baleine_navire_etoile`   **Catégorie** : volant
- **Résumé** : Baleine bleu nuit flottant au-dessus du sol, à crâne blanc facetté, gueule ouverte garnie de dents turquoise émissives et œil cyan. Sur le dos, un pont violet bordé de rambardes dorées, un mât doré portant une voile violette à emblème doré en queue de baleine, et des épines violettes en dents de scie. Queue à deux nageoires bleues.
- **Budget polygones** : ~1800 triangles cible ; ~610 triangles avec les primitives de la liste (30 pièces)

## 2. Repère, échelle et conventions
- Unités Blender = mètres. Origine = centre du monstre **au sol** (plan z=0). Le monstre **regarde vers -Y** (vue Front Num1 = on voit son visage).
- X = droite (vue de face), Y = profondeur (avant = -Y), Z = haut. `pos` = centre de la pièce en coordonnées **monde** ; `size` = dimensions de la boîte englobante (X,Y,Z locaux) **avant** rotation ; `rot` = Euler XYZ en degrés (ordre Blender XYZ) autour du centre de la pièce.
- `mirror_x: true` ⇒ créer aussi la copie miroir (x → -x ; rot = [rx, -ry, -rz]) : ne PAS la modéliser à la main.
- Dimensions déclarées : L(X) 2.00 × P(Y) 3.40 × H(Z) 3.45 m — mesurées sur les pièces : 2.09 × 3.81 × 2.89 m (z min 0.56).
- Primitives (définies dans `primitives.py` du zip) : box, ico (icosphère facettée, `subdiv` 0 ou 1), cone/cylinder/crystal (`sides`), pyramid, wedge (rampe), triprism (triangle extrudé : épines/plumes/ailerons), octa, torus (`ring_ratio`). `taper` = échelle XY du haut relatif au bas (z local +). Ombrage plat, pas de lissage, pas de subsurf.

## 3. Silhouette par vue
- **Face (Num1)** : Crâne blanc large et plat au sommet, mâchoire basse bleu nuit ouverte, dents turquoise alignées sur les deux mâchoires ; au-dessus, le mât doré et la voile violette en triangle, pointe dorée au sommet ; poignées de nageoires qui s'étalent de chaque côté du corps.
- **Profil gauche (Ctrl+Num3, tête à droite)** : Corps allongé horizontal en forme de baleine : tête haute et arrondie à l'avant (-Y), dos qui s'abaisse vers la queue, pont violet posé sur le dos, voile au-dessus du milieu, queue fine relevée à l'arrière (+Y) terminée par deux nageoires en éventail.
- **Dos (Ctrl+Num1)** : Déduit : dos bleu nuit barré par le pont violet et les rambardes dorées, voile triangulaire centrale, épines violettes alignées de chaque côté, nageoires caudales bleues qui dépassent de part et d'autre de la queue.
- **Dessus (Num7)** : Déduit : corps en forme de fuseau légèrement élargi au centre ; le crâne blanc occupe la pointe avant, le pont violet et la voile forment un axe central, les deux nageoires pectorales sortent en arrière-côté, la queue s'élargit en V à l'arrière.

## 4. Palette & matériaux
| id | nom | hex | finition | usage |
|---|---|---|---|---|
| `navy_mid` | Bleu nuit | `#243F96` | matte | Corps, mâchoire inférieure, pédoncule de queue |
| `navy_dark` | Bleu nuit profond | `#15265E` | matte | Ventre, dessous des nageoires |
| `white_skin` | Blanc crâne | `#E6EEF8` | matte | Crâne et museau blancs facettés |
| `mouth_dark` | Gueule sombre | `#0B1538` | matte | Intérieur de la gueule |
| `tooth_cyan` | Dent turquoise | `#7CF5E6` | emissive | Dents des deux mâchoires |
| `eye_cyan` | Œil cyan | `#3EE8DA` | emissive | Yeux |
| `purple_hull` | Violet pont | `#5B3DC6` | glossy | Pont, voile, nageoires pectorales et épines |
| `purple_dark` | Violet sombre | `#3A1F8C` | glossy | Épines dorsales, pectorales arrière |
| `gold` | Or | `#E9B93E` | metal | Rambardes, mât, emblème de voile, pointe |
| `blue_fluke` | Bleu nageoire | `#2F6BE0` | glossy | Nageoires caudales |

Règles matériaux : un matériau Principled par id de palette (nom `mat_<id>`), Base Color = hex (en sRGB), Roughness 0.85 (matte) / 0.35 (glossy) / 0.25 + Metallic 0.8 (metal), `emissive` = Emission même couleur, strength 2.0. Aucune texture image, aucun vertex color.

## 5. Pièces (ordre = ordre de construction ; parent avant enfant)
| # | id | nom | groupe | parent | primitive | opts | pos (x,y,z) | size (x,y,z) | rot (deg) | miroir | couleur | détail |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | `body_core` | Corps | corps | — | ico | subdiv=1 | [0, 0.3, 1.2] | [1.15, 2.6, 1.05] | [0, 0, 0] | non | `navy_mid` | Corps en fuseau facetté, racine de la hiérarchie ; centre à z=1.2 pour laisser le monstre flotter à environ 0.68 m du sol. |
| 2 | `belly` | Ventre | corps | `body_core` | ico | subdiv=1 | [0, 0.2, 0.95] | [1, 2.3, 0.55] | [0, 0, 0] | non | `navy_dark` | Ventre plus sombre sous le corps, aplati, pour que la partie basse paraisse plus foncée que les flancs. |
| 3 | `head_top` | Crâne blanc | tete | `body_core` | ico | subdiv=1 | [0, -0.85, 1.3] | [1.1, 1, 0.8] | [0, 0, 0] | non | `white_skin` | Grosse calotte blanche qui couvre la tête avant ; c'est la partie la plus claire de la baleine. |
| 4 | `snout` | Museau | tete | `head_top` | box | taper=0.8 | [0, -1.25, 1.1] | [0.85, 0.5, 0.45] | [0, 0, 0] | non | `white_skin` | Museau blanc en tronc de pyramide, rétréci vers l'avant (-Y), prolonge le crâne. |
| 5 | `lower_jaw` | Mâchoire inférieure | tete | `head_top` | box | — | [0, -1.15, 0.78] | [0.8, 0.75, 0.3] | [12, 0, 0] | non | `navy_mid` | Mâchoire bleu nuit basculée de 12° vers le bas : bouche ouverte, l'avant descend. |
| 6 | `mouth_gap` | Intérieur de gueule | tete | `lower_jaw` | box | — | [0, -1.12, 0.96] | [0.72, 0.6, 0.06] | [0, 0, 0] | non | `mouth_dark` | Plaque sombre entre les deux mâchoires, visible gueule ouverte, sert de fond aux dents. |
| 7 | `tooth_low_1` | Dent basse 1 | dents | `lower_jaw` | cone | sides=4 | [0.25, -1.3, 1.06] | [0.12, 0.12, 0.24] | [0, 0, 0] | oui | `tooth_cyan` | Dent turquoise pointue vers le haut, la plus à l'avant de la mâchoire basse ; copie miroir. |
| 8 | `tooth_low_2` | Dent basse 2 | dents | `lower_jaw` | cone | sides=4 | [0.42, -1.02, 1] | [0.11, 0.11, 0.2] | [0, 0, 0] | oui | `tooth_cyan` | Dent turquoise intermédiaire, un peu plus courte que la première ; copie miroir. |
| 9 | `tooth_low_3` | Dent basse 3 | dents | `lower_jaw` | cone | sides=4 | [0.5, -0.75, 1] | [0.1, 0.1, 0.18] | [0, 0, 0] | oui | `tooth_cyan` | Dent turquoise la plus courte, au fond de la mâchoire ; copie miroir. |
| 10 | `tooth_up_1` | Dent haute 1 | dents | `snout` | cone | sides=4 | [0.25, -1.3, 0.9] | [0.12, 0.12, 0.24] | [180, 0, 0] | oui | `tooth_cyan` | Dent turquoise pendante vers le bas (rot x=180), accrochée sous le museau blanc ; copie miroir. |
| 11 | `tooth_up_2` | Dent haute 2 | dents | `snout` | cone | sides=4 | [0.42, -1.05, 0.92] | [0.11, 0.11, 0.2] | [180, 0, 0] | oui | `tooth_cyan` | Dent turquoise pendante intermédiaire ; copie miroir. |
| 12 | `tooth_up_3` | Dent haute 3 | dents | `snout` | cone | sides=4 | [0.5, -0.8, 0.92] | [0.1, 0.1, 0.18] | [180, 0, 0] | oui | `tooth_cyan` | Dent pendante la plus courte, au fond du museau ; copie miroir. |
| 13 | `eye` | Œil | tete | `head_top` | box | — | [0.5, -0.75, 1.4] | [0.18, 0.08, 0.16] | [0, 15, 0] | oui | `eye_cyan` | Œil cyan émissif en fente, légèrement incliné ; copie miroir. |
| 14 | `back_deck` | Pont violet | pont | `body_core` | box | — | [0, 0.2, 1.8] | [0.95, 2.1, 0.2] | [0, 0, 0] | non | `purple_hull` | Plateau violet posé sur le dos, s'étend de la nuque à la queue ; support de toutes les rambardes et du mât. |
| 15 | `deck_rail` | Rambarde latérale | pont | `back_deck` | box | — | [0.47, 0.2, 2] | [0.06, 2.1, 0.22] | [0, 0, 0] | oui | `gold` | Rambarde dorée le long du bord du pont ; copie miroir. |
| 16 | `rail_rung_1` | Traverse de rambarde 1 | pont | `back_deck` | box | — | [0, -0.75, 2] | [0.94, 0.06, 0.22] | [0, 0, 0] | non | `gold` | Traverse dorée à l'avant du pont, qui relie les deux rambardes. |
| 17 | `rail_rung_2` | Traverse de rambarde 2 | pont | `back_deck` | box | — | [0, 0.2, 2] | [0.94, 0.06, 0.22] | [0, 0, 0] | non | `gold` | Traverse centrale, au pied du mât. |
| 18 | `rail_rung_3` | Traverse de rambarde 3 | pont | `back_deck` | box | — | [0, 1.15, 2] | [0.94, 0.06, 0.22] | [0, 0, 0] | non | `gold` | Traverse arrière, qui ferme le pont côté queue. |
| 19 | `mast` | Mât doré | voile | `back_deck` | cylinder | sides=6 | [0, 0.5, 2.5] | [0.1, 0.1, 1.1] | [0, 0, 0] | non | `gold` | Mât hexagonal doré, dressé à z=2.5 au centre du pont. |
| 20 | `sail` | Voile violette | voile | `mast` | triprism | — | [0, 0.4, 2.7] | [0.7, 0.12, 0.55] | [0, 0, 0] | non | `purple_hull` | Voile triangulaire épaisse de 25 cm, base horizontale, pointe vers le haut, accrochée au mât. |
| 21 | `sail_emblem` | Emblème de voile | voile | `sail` | triprism | — | [0, 0.22, 2.7] | [0.5, 0.05, 0.35] | [0, 0, 0] | non | `gold` | Emblème doré en queue de baleine collé sur la face avant de la voile (sur la capture, il est en haut de la voile). |
| 22 | `sail_spire` | Pointe dorée | voile | `mast` | cone | sides=4 | [0, 0.5, 3.25] | [0.16, 0.16, 0.4] | [0, 0, 0] | non | `gold` | Petite pointe dorée au sommet du mât, pyramide à 4 côtés. |
| 23 | `sail_wing` | Aile de voile | voile | `sail` | triprism | — | [0.5, 0.4, 2.45] | [0.4, 0.1, 0.3] | [0, 0, -25] | oui | `purple_hull` | Pan latéral violet incliné vers l'extérieur de 25° ; copie miroir. |
| 24 | `dorsal_spike_1` | Épine dorsale 1 | epines | `body_core` | cone | sides=5 | [0.3, -0.2, 1.85] | [0.28, 0.28, 0.6] | [0, 0, 0] | oui | `purple_dark` | Épine violette sombre en pyramide à 5 côtés, pointe vers le haut, près de la nuque ; copie miroir. |
| 25 | `dorsal_spike_2` | Épine dorsale 2 | epines | `body_core` | cone | sides=5 | [0.32, 0.6, 1.8] | [0.26, 0.26, 0.5] | [0, 0, 0] | oui | `purple_dark` | Épine dorsale plus petite, au milieu du dos ; copie miroir. |
| 26 | `fin_jag_1` | Ailette dentelée 1 | epines | `body_core` | triprism | — | [0.7, -0.1, 1.45] | [0.55, 0.1, 0.45] | [0, 0, -35] | oui | `purple_hull` | Ailette violette en dents de scie, inclinée de 35° vers l'extérieur, placée sur les flancs de la nuque ; copie miroir. |
| 27 | `fin_jag_2` | Ailette dentelée 2 | epines | `body_core` | triprism | — | [0.72, 0.7, 1.35] | [0.45, 0.1, 0.35] | [0, 0, -30] | oui | `purple_hull` | Deuxième ailette, plus basse et plus courte, placée en arrière de la première ; copie miroir. |
| 28 | `pec_fin` | Nageoire pectorale | nageoires | `body_core` | triprism | — | [0.8, -0.25, 0.95] | [0.5, 0.12, 0.25] | [0, -10, -40] | oui | `purple_dark` | Nageoire pectorale violette sombre, plate, dépliée vers l'extérieur et l'avant ; copie miroir. Déduite sur la face opposée. |
| 29 | `tail_stock` | Pédoncule de queue | queue | `body_core` | box | — | [0, 1.7, 1.15] | [0.5, 0.75, 0.55] | [0, 0, 0] | non | `navy_mid` | Queue fine qui sort de l'arrière du corps, légèrement relevée, base des deux nageoires caudales. |
| 30 | `fluke` | Nageoire caudale | queue | `tail_stock` | triprism | — | [0.5, 2.05, 1.2] | [0.85, 0.22, 0.5] | [0, 0, -15] | oui | `blue_fluke` | Nageoire caudale bleue en éventail, inclinée de 15° ; copie miroir pour former la queue de baleine. |

## 6. Étapes de construction (dans l'ordre)
1. Préparer la scène : unités métriques, grille 0.5 m, caméra orthographique Front (Num1). Créer une collection `monster_25_baleine_navire_etoile`. Importer `reference.jpg` comme image de fond (Front) uniquement pour contrôle visuel. Créer les 10 matériaux de la palette (`mat_navy_mid`, `mat_navy_dark`, `mat_white_skin`, `mat_mouth_dark`, `mat_tooth_cyan`, `mat_eye_cyan`, `mat_purple_hull`, `mat_purple_dark`, `mat_gold`, `mat_blue_fluke`) avant tout objet.
2. Créer `body_core` (icosphère subdiv 1, mise à l'échelle 1.15×2.6×1.05, centre (0,0.3,1.2)). Appliquer l'échelle (Ctrl+A), shading **Flat**. C'est la racine : tous les autres objets seront parentés (Ctrl+P, Keep Transform) à leur `parent` du tableau. Puis créer `belly` (icosphère aplatie, mat `navy_dark`) sous le corps.
3. Créer `head_top` (icosphère subdiv 1, 1.1×1.0×0.8 à (0,-0.85,1.3), mat blanc crâne) puis `snout` (boîte taper 0.8, blanche, vers -Y). Ajouter `lower_jaw` (boîte bleue, rot [12,0,0] pour que l'avant s'abaisse) et `mouth_gap` (plaque sombre entre les mâchoires, enfant de `lower_jaw`).
4. Dents de la mâchoire basse : `tooth_low_1`, `tooth_low_2`, `tooth_low_3` (cônes 4 côtés turquoise émissifs, pointe vers +Z), chacun parenté à `lower_jaw` et dupliqué en miroir X. Elles diminuent de taille vers le fond de la gueule.
5. Dents du museau : `tooth_up_1`, `tooth_up_2`, `tooth_up_3` (cônes 4 côtés turquoise, rot [180,0,0] = pointe vers le bas), parentées à `snout`, copies miroir X. Vérifier qu'elles se croisent avec les dents basses quand la gueule est fermée.
6. Créer `eye` (boîte cyan émissive 0.18×0.08×0.16 à (0.5,-0.75,1.4), rot [0,15,0]), enfant de `head_top`, avec sa copie miroir. Elle doit rester dans la calotte blanche, sans dépasser de plus de 1 cm.
7. Construire le pont : `back_deck` (boîte violette 0.95×2.1×0.2 à (0,0.2,1.8), enfant de `body_core`), puis `deck_rail` (rambardes dorées en miroir X le long des bords) et les traverses `rail_rung_1`, `rail_rung_2`, `rail_rung_3` (boîtes dorées fines à y=-0.75, 0.2, 1.15).
8. Monter le mât : `mast` (cylindre 6 côtés doré, 0.1×0.1×1.1, centre (0,0.5,2.5), enfant de `back_deck`) et sa `sail_spire` (cône 4 côtés doré à z=3.25, sommet du mât).
9. Poser la voile : `sail` (prisme triangulaire violet 0.95×0.25×0.9 à (0,0.4,2.75), enfant de `mast`), `sail_emblem` (prisme doré fin collé sur la face avant de la voile, enfant de `sail`) et `sail_wing` (pans violets inclinés de -25° en Z, enfant de `sail`, copie miroir X).
10. Épines dorsales : `dorsal_spike_1` (cône 5 côtés violet sombre à x=±0.3, z=1.85) puis `dorsal_spike_2` (plus petit, à y=0.6), tous deux enfants de `body_core`, avec copies miroir X.
11. Ailettes dentelées : `fin_jag_1` (prisme violet incliné de -35° en Z à x=±0.7) puis `fin_jag_2` (plus basse, rot Z=-30°, à y=0.7). Elles se posent sur les flancs du dos, derrière la nuque.
12. Nageoire pectorale : `pec_fin` (prisme violet sombre plat à x=±0.8, z=0.95, enfant de `body_core`, rot [0,-10,-40]). La face opposée est déduite par la copie miroir.
13. Queue : `tail_stock` (boîte bleu nuit 0.5×0.75×0.55 à (0,1.7,1.15), enfant de `body_core`) puis `fluke` (prisme bleu incliné de -15° en Z à x=±0.5, enfant de `tail_stock`, copie miroir) pour former les deux nageoires caudales.
14. Vérifier que `body_core`, `belly` et `tail_stock` sont bien jointifs : aucun vide visible entre le corps et la queue ; les nageoires `fluke` doivent partir de `tail_stock`, pas flotter.
15. Contrôle de forme : comparer Front, Profil gauche et Dessus à la capture. Vérifier la position haute du mât (`mast`, `sail_spire`) et la largeur des `fluke` (≈ 2.0 m au total). Corriger les rotations avant de passer aux finitions.
16. Finitions : appliquer échelles et rotations (Ctrl+A) sur toutes les pièces, shading Flat partout, aucun modificateur Subdivision, normales vérifiées (Shift+N). Régler l'émission des matériaux `mat_tooth_cyan` et `mat_eye_cyan` à 2.0.
17. Nommer chaque objet exactement par son id (suffixe `.L`/`.R` pour les copies miroir) et hiérarchiser selon la colonne `parent`. Vérifier que le monstre a son point d'origine au centre du corps, z=0 au sol, et que le dessous de `belly` est à environ 0.68 m du sol.

## 7. Contraintes et règles à respecter
- Style low-poly facetté : ombrage Flat partout, aucun modificateur Subdivision, aucun Smooth shading, aucune texture image.
- Toutes les formes sont composées des 10 primitives de `primitives.py` (ico, box, cone, cylinder, pyramid, crystal, wedge, triprism, torus, octa) : ne pas sculpter, ne pas ajouter de détails au-delà de la liste.
- Le monstre regarde vers -Y, centré en X=0, flottant : le dessous du corps est à environ z=0.68 m ; symétrie parfaite en X pour toutes les pièces marquées `mirror_x`.
- Respecter les couleurs hex de la palette à l'identique ; un matériau par couleur, partagé entre tous les objets.
- Les éléments `emissive` (dents turquoise, yeux cyan) utilisent Emission (strength 2.0), pas de lumière de scène.
- Le crâne blanc (`head_top`) doit rester la partie la plus claire ; la mâchoire `lower_jaw` est bleu nuit, jamais blanche.
- Les dents sont des cônes 4 côtés : 3 dents par mâchoire et par côté, dégressives de l'avant vers le fond de la gueule.
- Le pont violet et les rambardes dorées forment un bloc unique sur le dos ; le mât doré dépasse au-dessus de la voile d'environ 0.4 m.
- Budget : ≤ 1800 triangles au total ; une icosphère = subdiv 1 maximum.
- Chaque objet porte le nom de son `id` de pièce ; hiérarchie conforme à la colonne `parent`.
- Livrer le modèle avec origine au centre du corps (0,0,0) et rotation/échelle appliquées (Ctrl+A) sur tous les objets.

## 8. Pose, rig et animation
- **Pose de référence (celle de la capture)** : Pose neutre statique face caméra 3/4 : gueule ouverte, dents turquoise visibles, voile dressée, nageoires caudales déployées ; le monstre flotte sans contact avec le sol.
- **Idle** : Flottement : `body_core` monte et descend de ±0.05 m en Z sur 2.0 s ; la queue (`tail_stock`, `fluke`) oscille ±5° en Z en décalé de 0.3 s ; la voile (`sail`) ondule ±3° en Y.
- **Attaque / action** : La `lower_jaw` s'ouvre à +25° en 0.2 s ; les dents `tooth_low_*` et `tooth_up_*` s'écartent de 0.04 m ; les `eye` pulsent (emission 2→6).

## 9. Éléments flottants et effets visuels
- Le monstre flotte au-dessus du sol : ombre portée sous le corps. Option VFX (moteur de jeu, pas Blender) : petites particules blanches autour du crâne et des nageoires.

## 10. Pièges fréquents
- Oublier que `size` est donné AVANT rotation : ne pas échanger X/Z après avoir tourné un cône ou un prisme (rot [180,0,0] pour pointer les dents vers le bas).
- Copies miroir : ne pas simplement mettre l'échelle X à -1 sans recalculer les normales ; utiliser la formule rot = [rx,-ry,-rz].
- Ne pas lisser les icosphères : le côté facetté est l'identité visuelle du modèle.
- Le crâne est blanc et la mâchoire bleue : ne pas inverser les couleurs de `head_top` et `lower_jaw`, c'est ce contraste qui fait lire la gueule.

## 11. Checklist de validation (comparer au rendu Front / Profil / Dessus de la fiche)
- [ ] Vue Front : mât doré centré en X=0, voile violette en triangle, pointe dorée au sommet, symétrie parfaite.
- [ ] Vue Front : crâne blanc au-dessus, gueule bleue ouverte avec dents turquoise visibles sur les deux mâchoires.
- [ ] Vue Profil : tête à l'avant (-Y), corps horizontal, queue relevée à l'arrière (+Y) avec deux nageoires.
- [ ] Vue Dessus : pont violet central bordé de rambardes dorées, épines et ailettes de chaque côté.
- [ ] Le monstre flotte : dessous du corps à environ z=0.68 m, ombre visible sous le corps.
- [ ] Yeux cyan émissifs de chaque côté du crâne, bien symétriques.
- [ ] Palette identique à la fiche (10 matériaux, 2 émissifs turquoise et cyan).
- [ ] Shading Flat, 0 modificateur, ≤ 1800 triangles, noms d'objets = ids.
