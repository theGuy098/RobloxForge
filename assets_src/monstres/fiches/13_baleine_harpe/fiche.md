# Fiche 13 — Baleine harpe

![fiche](fiche.png)

> Source : capture `reference.jpg` (modèle low-poly style Roblox). Données machine : `spec.json` (mêmes valeurs que ce document).

## 1. Identité
- **Slug** : `baleine_harpe`   **Catégorie** : volant
- **Résumé** : Baleine volante blanche à ventre rayé turquoise, nageoires et queue turquoise, deux harpes roses sur le dos dont les cordes sont dorées, œil turquoise et perle dorée pendue sous la mâchoire.
- **Budget polygones** : ~1500 triangles cible ; ~1260 triangles avec les primitives de la liste (30 pièces)

## 2. Repère, échelle et conventions
- Unités Blender = mètres. Origine = centre du monstre **au sol** (plan z=0). Le monstre **regarde vers -Y** (vue Front Num1 = on voit son visage).
- X = droite (vue de face), Y = profondeur (avant = -Y), Z = haut. `pos` = centre de la pièce en coordonnées **monde** ; `size` = dimensions de la boîte englobante (X,Y,Z locaux) **avant** rotation ; `rot` = Euler XYZ en degrés (ordre Blender XYZ) autour du centre de la pièce.
- `mirror_x: true` ⇒ créer aussi la copie miroir (x → -x ; rot = [rx, -ry, -rz]) : ne PAS la modéliser à la main.
- Dimensions déclarées : L(X) 1.85 × P(Y) 4.11 × H(Z) 2.44 m — mesurées sur les pièces : 1.85 × 4.11 × 2.44 m (z min 0.86).
- Primitives (définies dans `primitives.py` du zip) : box, ico (icosphère facettée, `subdiv` 0 ou 1), cone/cylinder/crystal (`sides`), pyramid, wedge (rampe), triprism (triangle extrudé : épines/plumes/ailerons), octa, torus (`ring_ratio`). `taper` = échelle XY du haut relatif au bas (z local +). Ombrage plat, pas de lissage, pas de subsurf.

## 3. Silhouette par vue
- **Face (Num1)** : Tête large et arrondie, blanche, qui occupe presque la moitié de la hauteur ; deux harpes roses en arc qui s'écartent vers l'extérieur au-dessus des épaules ; ventre turquoise visible sous la tête, perle dorée à gauche du menton.
- **Profil gauche (Ctrl+Num3, tête à droite)** : Corps allongé en fuseau : tête haute et arrondie à l'avant (-Y), dos blanc quasi droit, ventre turquoise qui descend sous le corps, queue qui s'effile vers l'arrière (+Y) et se relève en pointe turquoise.
- **Dos (Ctrl+Num1)** : Dos blanc lisse et large, deux harpes roses en boucle symétriques dépassent de chaque côté, la queue turquoise se détache à l'arrière bas. Dorsale basse en léger relief (déduite).
- **Dessus (Num7)** : Forme de fuseau : tête élargie à l'avant (-Y), corps étroit qui s'effile vers +Y ; les harpes forment deux boucles qui s'ouvrent vers l'extérieur à ±30° ; nageoires pectorales sur les flancs (déduites).

## 4. Palette & matériaux
| id | nom | hex | finition | usage |
|---|---|---|---|---|
| `white` | Blanc baleine | `#F3F6F8` | matte | Tête, dos, corps, cône de queue |
| `teal` | Turquoise profond | `#2E9E98` | matte | Ventre, nageoires, queue, menton |
| `teal_light` | Turquoise clair | `#8BEAE2` | matte | Rayures du ventre |
| `eye_turq` | Turquoise œil | `#3FE0D0` | glossy | Œil |
| `harp_pink` | Rose harpe | `#E8908A` | matte | Cadres des harpes, nœuds de base |
| `gold` | Or crochet | `#E0B458` | metal | Crochet de la perle, nœuds dorés |
| `string_gold` | Or cordes | `#F2D27A` | metal | Cordes des harpes |
| `pearl` | Perle nacrée | `#FAFBFF` | glossy | Perle sous la mâchoire, reflets de l'œil |

Règles matériaux : un matériau Principled par id de palette (nom `mat_<id>`), Base Color = hex (en sRGB), Roughness 0.85 (matte) / 0.35 (glossy) / 0.25 + Metallic 0.8 (metal), `emissive` = Emission même couleur, strength 2.0. Aucune texture image, aucun vertex color.

## 5. Pièces (ordre = ordre de construction ; parent avant enfant)
| # | id | nom | groupe | parent | primitive | opts | pos (x,y,z) | size (x,y,z) | rot (deg) | miroir | couleur | détail |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | `body_core` | Corps central | corps | — | ico | subdiv=1 | [0, 0.1, 1.7] | [0.95, 2, 0.95] | [0, 0, 0] | non | `white` | Corps en fuseau facetté, allongé sur Y ; racine de toute la hiérarchie. Centre à z=1.7 (vol, le ventre est à z≈1.0). |
| 2 | `belly` | Ventre turquoise | corps | `body_core` | ico | subdiv=1 | [0, 0, 1.3] | [0.85, 1.9, 0.55] | [0, 0, 0] | non | `teal` | Masse turquoise sous le corps, plus étroite que le dos, qui déborde vers le bas (z≈1.0). |
| 3 | `neck_join` | Jonction cou | corps | `body_core` | ico | subdiv=1 | [0, -0.55, 1.95] | [0.85, 0.7, 0.7] | [0, 0, 0] | non | `white` | Bourrelet blanc qui relie la tête au dos sans cassure visible. |
| 4 | `head` | Tête | tete | `body_core` | ico | subdiv=1 | [0, -1, 1.75] | [1, 0.95, 0.9] | [0, 0, 0] | non | `white` | Tête large, la partie la plus haute du corps après les harpes ; facettée, légèrement plus large que le corps. |
| 5 | `snout` | Museau | tete | `head` | pyramid | — | [0, -1.5, 1.6] | [0.55, 0.6, 0.75] | [90, 0, 0] | non | `white` | Pyramide dont la pointe va vers -Y (rot X 90) : museau pointu qui prolonge la tête vers l'avant. |
| 6 | `head_top` | Crête du crâne | tete | `head` | box | taper=0.85 | [0, -0.85, 2.15] | [0.7, 0.8, 0.2] | [-10, 0, 0] | non | `white` | Plaque plate facettée sur le dessus du crâne, légèrement inclinée vers l'avant. |
| 7 | `brow` | Arcade | tete | `head` | box | — | [0.42, -0.72, 2] | [0.3, 0.3, 0.1] | [0, 0, -15] | oui | `white` | Petit bourrelet blanc au-dessus de l'œil, incliné vers le bas à l'avant (copie miroir). |
| 8 | `eye` | Œil turquoise | tete | `head` | box | — | [0.43, -0.72, 1.9] | [0.2, 0.06, 0.16] | [0, 10, 0] | oui | `eye_turq` | Œil en amande turquoise sur le flanc de la tête (copie miroir). |
| 9 | `eye_glint` | Reflet de l'œil | tete | `eye` | box | — | [0.47, -0.74, 1.93] | [0.05, 0.02, 0.05] | [0, 0, 0] | oui | `pearl` | Minuscule reflet blanc nacré dans le coin de l'œil (copie miroir). |
| 10 | `mouth_line` | Commissure de la gueule | tete | `head` | box | — | [0, -1.3, 1.48] | [0.7, 0.06, 0.08] | [0, 0, 0] | non | `teal` | Fine ligne turquoise horizontale sur la face avant, sépare la tête du menton. |
| 11 | `chin_teal` | Menton turquoise | tete | `head` | box | — | [0, -0.95, 1.3] | [0.6, 0.8, 0.14] | [0, 0, 0] | non | `teal` | Bande turquoise sous la tête qui prolonge le ventre rayé. |
| 12 | `belly_stripe_a` | Rayure ventre A | rayures | `belly` | box | — | [0.3, 0, 1.2] | [0.05, 1.6, 0.04] | [0, 0, 0] | oui | `teal_light` | Rayure claire longue sur le flanc du ventre, parallèle à Y (copie miroir). |
| 13 | `belly_stripe_b` | Rayure ventre B | rayures | `belly` | box | — | [0.24, 0, 1.05] | [0.05, 1.5, 0.04] | [0, 0, 0] | oui | `teal_light` | Deuxième rayure, plus basse et plus courte, sous la A (copie miroir). |
| 14 | `belly_stripe_c` | Rayure ventre C | rayures | `belly` | box | — | [0.36, 0.1, 1.35] | [0.05, 1.2, 0.04] | [0, 0, 0] | oui | `teal_light` | Rayure haute, près de la limite blanc/turquoise (copie miroir). |
| 15 | `pectoral_fin` | Nageoire pectorale | nageoires | `body_core` | wedge | — | [0.55, -0.3, 1.1] | [0.5, 0.6, 0.1] | [0, 0, -35] | oui | `teal` | Nageoire turquoise plate qui pend sur le flanc, sous la tête (copie miroir). |
| 16 | `belly_fin` | Nageoire ventrale | nageoires | `belly` | wedge | — | [0.45, 0.5, 0.95] | [0.4, 0.5, 0.1] | [0, 0, -40] | oui | `teal` | Petite nageoire turquoise sur le ventre, à l'arrière du poitrail (copie miroir). |
| 17 | `back_ridge` | Crête dorsale | corps | `body_core` | triprism | — | [0, 0.2, 2.3] | [0.25, 1, 0.25] | [0, 0, 0] | non | `white` | Léger relief triangulaire sur le dos, très bas (déduit, peu visible sur la capture). |
| 18 | `tail_root` | Pédoncule de queue | queue | `body_core` | cone | sides=6 | [0, 1.45, 1.75] | [0.7, 0.7, 1] | [-90, 0, 0] | non | `white` | Cône à 6 côtés couché sur Y : la queue s'effile depuis le corps vers +Y. |
| 19 | `tail_fin_up` | Lobe de queue haut | queue | `tail_root` | triprism | — | [0.15, 2, 1.95] | [0.5, 0.15, 0.45] | [0, 0, -35] | non | `teal` | Lobe turquoise en pointe qui remonte vers le haut et vers la droite de la capture. |
| 20 | `tail_fin_low` | Lobe de queue bas | queue | `tail_root` | triprism | — | [0.1, 2, 1.45] | [0.7, 0.2, 0.6] | [180, 0, -25] | non | `teal` | Lobe turquoise inversé (apex vers le bas), c'est la pointe qui pend sous la queue dans la capture. |
| 21 | `harp_base` | Base de harpe | harpes | `body_core` | ico | subdiv=0 | [0.45, 0.2, 2.3] | [0.26, 0.3, 0.26] | [0, 0, 0] | oui | `harp_pink` | Petite icosphère rose fixée sur le dos, point d'ancrage de la harpe (copie miroir). |
| 22 | `harp_neck` | Col de harpe | harpes | `harp_base` | box | — | [0.5, 0.15, 2.65] | [0.12, 0.12, 0.6] | [0, 0, -20] | oui | `harp_pink` | Tige rose qui monte du dos vers la boucle, légèrement inclinée vers l'extérieur (copie miroir). |
| 23 | `harp_loop` | Boucle de harpe | harpes | `harp_base` | torus | sides=12, ring_ratio=0.22 | [0.62, 0.1, 3] | [0.6, 0.6, 0.16] | [90, 0, -25] | oui | `harp_pink` | Anneau rose dont le plan est ≈ XZ (rot X 90), incliné de 25° vers l'extérieur : c'est le cadre en boucle de la harpe (copie miroir). |
| 24 | `harp_knob` | Nœud doré de harpe | harpes | `harp_base` | ico | subdiv=0 | [0.42, 0.12, 2.3] | [0.14, 0.14, 0.14] | [0, 0, 0] | oui | `gold` | Petit bouton doré à la base de chaque harpe (copie miroir). |
| 25 | `harp_string_1` | Corde de harpe 1 | harpes | `harp_loop` | box | — | [0.4, 0.1, 2.7] | [0.02, 0.02, 0.6] | [0, 0, -15] | oui | `string_gold` | Corde dorée fine, tendue entre le col et la boucle, côté intérieur (copie miroir). |
| 26 | `harp_string_2` | Corde de harpe 2 | harpes | `harp_loop` | box | — | [0.5, 0.1, 2.8] | [0.02, 0.02, 0.6] | [0, 0, -15] | oui | `string_gold` | Corde dorée centrale (copie miroir). |
| 27 | `harp_string_3` | Corde de harpe 3 | harpes | `harp_loop` | box | — | [0.6, 0.1, 2.85] | [0.02, 0.02, 0.55] | [0, 0, -25] | oui | `string_gold` | Corde dorée externe, plus courte car elle suit la boucle (copie miroir). |
| 28 | `harp_string_4` | Corde de harpe 4 | harpes | `harp_loop` | box | — | [0.3, 0.1, 2.6] | [0.02, 0.02, 0.5] | [0, 0, -10] | oui | `string_gold` | Corde dorée la plus proche du dos, la plus courte (copie miroir). |
| 29 | `hook_arc` | Crochet de la perle | perle | `head` | torus | sides=10, ring_ratio=0.2 | [0.25, -1.2, 1.3] | [0.45, 0.45, 0.1] | [90, 0, -30] | non | `gold` | Demi-anneau doré qui pend sous la mâchoire à gauche de la capture (côté +X) et porte la perle. |
| 30 | `pearl` | Perle | perle | `hook_arc` | ico | subdiv=1 | [0.25, -1.25, 1] | [0.28, 0.28, 0.28] | [0, 0, 0] | non | `pearl` | Grosse perle blanche nacrée au bout du crochet, sphère facettée. |

## 6. Étapes de construction (dans l'ordre)
1. Préparer la scène : unités métriques, grille 0.5 m, caméra orthographique Front (Num1). Créer une collection `monster_13_baleine_harpe`. Importer `reference.jpg` comme image de fond (Front) uniquement pour contrôle visuel. Créer les 8 matériaux de la palette (`mat_white`, `mat_teal`, `mat_teal_light`, `mat_eye_turq`, `mat_harp_pink`, `mat_gold`, `mat_string_gold`, `mat_pearl`) avant tout objet.
2. Créer `body_core` (icosphère subdiv 1, mise à l'échelle 0.95×2.0×0.95, centre (0,0.1,1.7)). Appliquer l'échelle (Ctrl+A) ; shading Flat. C'est la racine : tous les autres objets seront parentés (Ctrl+P, Keep Transform) à leur `parent` du tableau.
3. Créer `belly` (icosphère, 0.85×1.9×0.55, centre (0,0,1.3), matériau teal) puis `neck_join` (icosphère blanche 0.85×0.7×0.7 à (0,-0.55,1.95)) pour raccorder le dos à la tête sans cassure.
4. Construire `head` (icosphère subdiv 1, 1.0×0.95×0.9 à (0,-1.0,1.75)), puis `snout` (pyramide rot [90,0,0], pointe vers -Y) et `head_top` (boîte plate rot [-10,0,0]) : ces trois pièces forment la tête blanche.
5. Poser les yeux : `eye` (boîte turquoise 0.2×0.06×0.16 à (0.43,-0.72,1.9), rot [0,10,0]), son miroir X, puis `eye_glint` (petit reflet nacré 0.05×0.02×0.05 dans le coin de l'œil) et `brow` (arcade blanche, rot [0,0,-15], miroir).
6. Ajouter `mouth_line` (fine boîte turquoise horizontale à y=-1.3 sur la face avant) et `chin_teal` (bande turquoise 0.6×0.8×0.14 sous la tête) : ils rattachent la tête au ventre rayé.
7. Rayures du ventre : `belly_stripe_a` (x=0.3, z=1.2), `belly_stripe_b` (x=0.24, z=1.05), `belly_stripe_c` (x=0.36, z=1.35), toutes en turquoise clair, longues de 1.2 à 1.6 m selon la pièce, avec leur copie miroir en x<0.
8. Nageoires : `pectoral_fin` (cale turquoise rot [0,0,-35] sur le flanc, sous la tête, miroir) puis `belly_fin` (petite cale turquoise sur le ventre, rot [0,0,-40], miroir).
9. Dos : `back_ridge` (prisme triangulaire blanc très bas, centre (0,0.2,2.3)) ; vérifier qu'il reste sous le plan des harpes.
10. Queue : `tail_root` (cône 6 côtés, rot [-90,0,0], base dans le corps, pointe vers +Y à y≈1.95), puis les deux lobes turquoise `tail_fin_up` (rot [0,0,-35]) et `tail_fin_low` (apex vers le bas, rot [180,0,-25]), tous deux enfants de `tail_root`.
11. Harpes (côté +X d'abord, puis miroir) : `harp_base` (petite icosphère rose subdiv 0 à (0.45,0.2,2.3)), `harp_knob` (bouton doré 0.14 à (0.42,0.12,2.3)) puis `harp_neck` (tige rose rot [0,0,-20]).
12. Boucle de harpe : `harp_loop` (tore 12 segments, ring_ratio 0.22, rot [90,0,-25], centre (0.62,0.1,3.0)) ; vérifier que son plan est ≈ XZ et que l'ouverture regarde vers l'extérieur.
13. Cordes : `harp_string_1` (x=0.4), `harp_string_2` (x=0.5), `harp_string_3` (x=0.6, plus courte) et `harp_string_4` (x=0.3, la plus proche du dos) : fines boîtes dorées tendues entre le col et la boucle, avec leurs copies miroir.
14. Crochet et perle : `hook_arc` (tore doré 10 segments, rot [90,0,-30], pendu sous la mâchoire à (0.25,-1.2,1.3)) puis `pearl` (icosphère nacrée 0.28 à (0.25,-1.25,1.0)), enfant de `hook_arc`.
15. Contrôle d'ensemble : comparer Front, Profil et Dessus à la capture ; vérifier que les 2 harpes sont symétriques, que la perle est bien du côté +X, que la queue remonte. Appliquer Ctrl+A sur toutes les pièces, vérifier les normales (Shift+N), nommer chaque objet exactement par son id (suffixe `.L`/`.R` pour les miroirs) et hiérarchiser selon la colonne parent.

## 7. Contraintes et règles à respecter
- Style low-poly facetté : ombrage Flat partout, aucun modificateur Subdivision, aucun Smooth shading, aucune texture image.
- Toutes les formes sont composées des 10 primitives de `primitives.py` (ico, box, cone, cylinder, pyramid, crystal, wedge, triprism, torus, octa) : ne pas sculpter, ne pas ajouter de détails au-delà de la liste.
- Le monstre vole : le ventre reste à z≈1.0 m du sol, rien ne touche z=0 ; il regarde vers -Y, symétrie parfaite en X pour toutes les pièces marquées `mirror_x`.
- Respecter les couleurs hex de la palette à l'identique ; un matériau par couleur, partagé entre tous les objets.
- Les éléments `metal` (crochet, cordes, nœuds) utilisent un shader métallique doré ; la perle et l'œil utilisent un shader brillant (glossy), pas d'émission.
- Les deux harpes ont exactement les mêmes proportions : boucle de 0.6 m, col de 0.6 m, cordes de 0.5 à 0.6 m.
- La tête est plus large que le corps (≈1.0 m contre 0.95 m) et sa hauteur totale ≈ 1.8 m ; les boucles des harpes culminent ≈ 3.3 m.
- Les pièces se chevauchent volontairement (pas d'espace visible entre tête/cou/corps, entre lobes et tige de queue) ; aucune géométrie n'est détachée du parent sans raison.
- Budget : ≤ 1500 triangles au total ; une icosphère = subdiv 1 maximum, les boucles = 12 segments maximum.
- Chaque objet porte le nom de son `id` de pièce ; hiérarchie conforme à la colonne `parent`.
- Les cordes sont des boîtes très fines (0.02 m) : pas de cylindres, pour rester dans le style plat de la capture.

## 8. Pose, rig et animation
- **Pose de référence (celle de la capture)** : Pose neutre statique en vol, face caméra légèrement de côté ; harpes ouvertes à 25°, queue relevée, perle pendue.
- **Idle** : Battement léger : corps et tête oscillent de ±2 % en Z sur 2.0 s ; les harpes pivotent de ±5° en Z en décalé de 0.3 s ; la perle oscille en pendule de ±10° autour de `hook_arc`.
- **Attaque / action** : Gueule qui s'ouvre (`head` et `chin_teal` légèrement décalés vers -Y de 0.2 m), harpes qui se redressent de +15° en Z, cordes vibrantes (oscillation ±3° en 0.1 s).

## 9. Éléments flottants et effets visuels
- Objet flottant : toute la baleine vole, le ventre est à z≈1.0 m. Option VFX (moteur de jeu, pas Blender) : petites notes dorées qui s'échappent des cordes.

## 10. Pièges fréquents
- Oublier que `size` est donné AVANT rotation : pour le museau, la pyramide doit être tournée de 90° en X pour pointer vers -Y, pas l'inverse.
- Copies miroir : ne pas simplement mettre l'échelle X à -1 sans recalculer les normales ; utiliser la formule rot = [rx,-ry,-rz].
- Ne pas lisser les icosphères : le côté facetté est l'identité visuelle du modèle.
- Les deux harpes ne sont PAS dans le même plan que la tête : elles sont tournées de 25° vers l'extérieur et leur boucle est sur un plan ≈ XZ.
- Le ventre turquoise est sous le corps blanc : ne pas le confondre avec le menton, c'est deux pièces distinctes (`belly`, `chin_teal`).

## 11. Checklist de validation (comparer au rendu Front / Profil / Dessus de la fiche)
- [ ] Vue Front : deux harpes roses symétriques, boucles ouvertes vers l'extérieur, tête blanche large au centre.
- [ ] Vue Front : perle nacrée visible à gauche de la tête (côté +X), crochet doré autour.
- [ ] Vue Profil : tête à l'avant (-Y), queue turquoise qui remonte vers +Y, ventre turquoise sous le corps.
- [ ] Vue Dessus : corps en fuseau, harpes visibles de part et d'autre du dos, lobes de queue à l'arrière.
- [ ] Le ventre ne touche pas le sol : rien n'est en dessous de z≈1.0 m.
- [ ] Palette identique à la fiche (8 matériaux, aucun émissif).
- [ ] Shading Flat, 0 modificateur, ≤ 1500 triangles, noms d'objets = ids.
- [ ] Les 4 cordes sont dorées et les 2 harpes ont 4 cordes chacune.
