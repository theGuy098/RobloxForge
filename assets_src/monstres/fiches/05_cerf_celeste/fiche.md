# Fiche 05 — Cerf céleste

![fiche](fiche.png)

> Source : capture `reference.jpg` (modèle low-poly style Roblox). Données machine : `spec.json` (mêmes valeurs que ce document).

## 1. Identité
- **Slug** : `cerf_celeste`   **Catégorie** : quadrupede
- **Résumé** : Cerf quadrupède violet et blanc, corps trapu à crinière lavande, tête blanche au masque violet, bois dorés en anneau horizontal au-dessus de la tête, planète violette à anneau en sommet, sabots cyan lumineux, constellation dorée sur le flanc et longue queue flottante.
- **Budget polygones** : ~1800 triangles cible ; ~1212 triangles avec les primitives de la liste (33 pièces)

## 2. Repère, échelle et conventions
- Unités Blender = mètres. Origine = centre du monstre **au sol** (plan z=0). Le monstre **regarde vers -Y** (vue Front Num1 = on voit son visage).
- X = droite (vue de face), Y = profondeur (avant = -Y), Z = haut. `pos` = centre de la pièce en coordonnées **monde** ; `size` = dimensions de la boîte englobante (X,Y,Z locaux) **avant** rotation ; `rot` = Euler XYZ en degrés (ordre Blender XYZ) autour du centre de la pièce.
- `mirror_x: true` ⇒ créer aussi la copie miroir (x → -x ; rot = [rx, -ry, -rz]) : ne PAS la modéliser à la main.
- Dimensions déclarées : L(X) 1.40 × P(Y) 3.00 × H(Z) 2.60 m — mesurées sur les pièces : 1.40 × 3.27 × 2.71 m (z min 0.00).
- Primitives (définies dans `primitives.py` du zip) : box, ico (icosphère facettée, `subdiv` 0 ou 1), cone/cylinder/crystal (`sides`), pyramid, wedge (rampe), triprism (triangle extrudé : épines/plumes/ailerons), octa, torus (`ring_ratio`). `taper` = échelle XY du haut relatif au bas (z local +). Ombrage plat, pas de lissage, pas de subsurf.

## 3. Silhouette par vue
- **Face (Num1)** : Tête blanche étroite portée haut, oreilles violettes dressées vers l'extérieur, large anneau doré horizontal au-dessus de la tête (bois en arc) avec la planète violette au centre ; poitrail blanc-lavande, pattes avant fines et violet sombre qui finissent en sabots cyan.
- **Profil gauche (Ctrl+Num3, tête à droite)** : Corps horizontal allongé, dos bombé par la crinière lavande qui monte à l'épaule, croupe sombre plus basse, longue queue qui se relève en flamme vers l'arrière ; tête avancée vers -Y, museau fin incliné vers le bas ; quatre pattes fines, sabots cyan à la base.
- **Dos (Ctrl+Num1)** : Croupe violet très sombre, crinière lavande en S sur les épaules, queue en flamme qui remonte d'un côté ; l'anneau doré et la planète se lisent au-dessus de la tête, les oreilles violettes dépassent de chaque côté. Dos et dessous déduits de la capture (non visibles).
- **Dessus (Num7)** : Corps en ellipse allongée ; tête étroite en pointe vers -Y, anneau doré circulaire de 1.5 m de diamètre centré sur la tête, planète au centre de l'anneau, queue en flamme qui sort latéralement sur +X. Vue de dessus déduite.

## 4. Palette & matériaux
| id | nom | hex | finition | usage |
|---|---|---|---|---|
| `fur_dark` | Violet nuit | `#3A2764` | matte | Corps arrière, croupe, pattes arrière, bas des pattes avant |
| `fur_purple` | Lavande violette | `#7B55B8` | matte | Crinière, oreilles, queue, pattes avant hautes, masque |
| `fur_light` | Blanc lavande | `#E9E1F6` | matte | Poitrail, cou, tête |
| `gold` | Or des bois | `#E9B23C` | metal | Bois en anneau, prongs, petite boule dorée |
| `planet_purple` | Planète violette | `#8A5BD0` | glossy | Sphère de la planète au sommet |
| `planet_ring` | Anneau lilas | `#CDB8F5` | glossy | Anneau autour de la planète |
| `hoof_cyan` | Cyan sabot | `#8FEFF7` | emissive | Sabots et bas de pattes |
| `orb_cyan` | Orbe cyan | `#66E0F2` | emissive | Petite orbe au bout du bois droit |
| `constel_gold` | Étoile dorée | `#FFE07A` | emissive | Étoiles et traits de constellation sur le flanc |
| `eye_dark` | Trait d'œil | `#2A1E45` | matte | Yeux mi-clos |
| `nose_dark` | Truffe sombre | `#1E1430` | matte | Truffe |
| `sparkle_white` | Éclat blanc | `#FFFFFF` | emissive | Étincelle blanche à côté de la patte arrière |

Règles matériaux : un matériau Principled par id de palette (nom `mat_<id>`), Base Color = hex (en sRGB), Roughness 0.85 (matte) / 0.35 (glossy) / 0.25 + Metallic 0.8 (metal), `emissive` = Emission même couleur, strength 2.0. Aucune texture image, aucun vertex color.

## 5. Pièces (ordre = ordre de construction ; parent avant enfant)
| # | id | nom | groupe | parent | primitive | opts | pos (x,y,z) | size (x,y,z) | rot (deg) | miroir | couleur | détail |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | `body_core` | Corps central | corps | — | ico | subdiv=1 | [0, 0.1, 0.95] | [0.8, 1.5, 0.8] | [0, 0, 0] | non | `fur_dark` | Masse centrale allongée en Y, icosphère facettée ; racine de toute la hiérarchie. Centre à 0.95 m, base vers z≈0.55. |
| 2 | `chest` | Poitrail | corps | `body_core` | ico | subdiv=1 | [0, -0.6, 0.95] | [0.8, 0.65, 0.8] | [0, 0, 0] | non | `fur_light` | Poitrail blanc-lavande qui avance vers -Y, porte le cou et les pattes avant. |
| 3 | `mane_back` | Crinière d'épaule | corps | `body_core` | ico | subdiv=1 | [0, -0.15, 1.22] | [0.9, 0.7, 0.55] | [0, 0, 0] | non | `fur_purple` | Grosse masse lavande posée sur le dos des épaules : c'est la crinière qui fait la bosse de la silhouette. |
| 4 | `rump` | Croupe | corps | `body_core` | ico | subdiv=1 | [0, 0.65, 0.95] | [0.85, 0.6, 0.7] | [0, 0, 0] | non | `fur_dark` | Croupe violet nuit, plus basse que l'épaule, sert d'attache aux pattes arrière. |
| 5 | `tail_flow_1` | Queue en flamme 1 | queue | `rump` | triprism | — | [0.1, 0.95, 1.25] | [0.22, 0.6, 0.3] | [-50, 0, -20] | non | `fur_purple` | Premier pan de la queue, prisme triangulaire qui part de la croupe et s'élève vers l'arrière. |
| 6 | `tail_flow_2` | Queue en flamme 2 | queue | `tail_flow_1` | triprism | — | [0.35, 1.25, 1.45] | [0.18, 0.5, 0.25] | [-70, 0, -35] | non | `fur_purple` | Second pan, plus petit, qui se courbe vers le côté droit en pointe (déduit pour la partie arrière). |
| 7 | `crest_1` | Épine de crinière 1 | crinière | `mane_back` | cone | sides=4 | [0, -0.25, 1.55] | [0.24, 0.26, 0.42] | [-15, 0, 0] | non | `fur_purple` | Pointe de fourrure dressée sur le dos des épaules, pointe vers le haut et l'arrière. |
| 8 | `crest_2` | Épine de crinière 2 | crinière | `mane_back` | cone | sides=4 | [0.15, 0.1, 1.5] | [0.2, 0.22, 0.34] | [-20, 0, 0] | non | `fur_purple` | Seconde pointe, plus petite, décalée vers la croupe. |
| 9 | `neck` | Cou | tete | `chest` | ico | subdiv=1 | [0, -0.95, 1.5] | [0.6, 0.55, 0.7] | [0, 0, 0] | non | `fur_light` | Cou blanc-lavande incliné ; relie le poitrail à la tête portée haut. |
| 10 | `head` | Tête | tete | `neck` | ico | subdiv=1 | [0, -1.25, 1.72] | [0.5, 0.62, 0.46] | [0, 0, 0] | non | `fur_light` | Tête blanche allongée, facettée, plus haute que le cou ; ancre de l'anneau doré. |
| 11 | `muzzle` | Museau | tete | `head` | box | taper=0.8 | [0, -1.6, 1.62] | [0.22, 0.4, 0.22] | [10, 0, 0] | non | `fur_light` | Museau fin en tronc de pyramide, pointe vers -Y, légèrement incliné vers le bas. |
| 12 | `nose` | Truffe | tete | `muzzle` | octa | — | [0, -1.82, 1.62] | [0.08, 0.06, 0.07] | [0, 0, 0] | non | `nose_dark` | Petite truffe sombre au bout du museau. |
| 13 | `face_mask` | Masque violet | tete | `head` | box | — | [0.13, -1.38, 1.8] | [0.18, 0.22, 0.1] | [0, 0, 12] | oui | `fur_purple` | Plaque violette qui couvre le haut de la joue et l'arcade, de chaque côté. |
| 14 | `eye` | Œil mi-clos | tete | `head` | box | — | [0.14, -1.5, 1.8] | [0.12, 0.04, 0.04] | [0, 10, 0] | oui | `eye_dark` | Œil fermé en trait fin, légèrement incliné vers le bas à l'intérieur (miroir à gauche). |
| 15 | `ear` | Oreille | tete | `head` | triprism | — | [0.18, -1.2, 2.02] | [0.16, 0.12, 0.32] | [-25, 0, 12] | oui | `fur_purple` | Oreille violette en pointe, dressée et tournée vers l'extérieur (miroir à gauche). |
| 16 | `antler_halo` | Anneau des bois | bois | `head` | torus | sides=12, ring_ratio=0.1 | [0, -0.9, 2.1] | [1.1, 1, 0.1] | [0, 0, 0] | non | `gold` | Arc doré horizontal de 1.5 m de diamètre qui entoure la tête par-dessus, ring_ratio 0.1 pour un fil fin. |
| 17 | `antler_prong_f` | Dard de bois avant | bois | `antler_halo` | cone | sides=5 | [0.45, -1.05, 2.25] | [0.12, 0.12, 0.45] | [0, 35, 0] | oui | `gold` | Dard doré sorti de l'anneau vers l'avant, incliné vers l'extérieur (miroir à gauche). |
| 18 | `antler_prong_b` | Dard de bois arrière | bois | `antler_halo` | cone | sides=5 | [0.38, -0.5, 2.2] | [0.11, 0.11, 0.4] | [-20, 30, 0] | oui | `gold` | Dard doré arrière, plus court, qui pointe vers l'extérieur et un peu vers l'arrière (miroir à gauche). |
| 19 | `planet_core` | Planète | planète | `antler_halo` | ico | subdiv=1 | [0, -0.9, 2.45] | [0.36, 0.36, 0.36] | [0, 0, 0] | non | `planet_purple` | Sphère violette au sommet, au centre exact de l'anneau doré. |
| 20 | `planet_ring` | Anneau de la planète | planète | `planet_core` | torus | sides=12, ring_ratio=0.2 | [0, -0.9, 2.45] | [0.55, 0.55, 0.08] | [70, 0, 0] | non | `planet_ring` | Anneau lilas incliné autour de la planète, ring_ratio 0.2, rotation X de 70° pour le voir en biais. |
| 21 | `orb_cyan` | Orbe cyan | planète | `antler_halo` | ico | subdiv=0 | [0.5, -0.6, 2.25] | [0.14, 0.14, 0.14] | [0, 0, 0] | non | `orb_cyan` | Petite orbe cyan émissive posée sur le bord droit de l'anneau, à mi-chemin du dard arrière. |
| 22 | `fl_upper` | Patte avant haute | pattes | `chest` | box | taper=0.85 | [0.36, -0.72, 0.5] | [0.24, 0.26, 0.7] | [0, 0, 0] | oui | `fur_purple` | Haut de patte avant violet, fin, légèrement conique (miroir à gauche). |
| 23 | `fl_lower` | Patte avant basse | pattes | `fl_upper` | box | taper=0.85 | [0.36, -0.74, 0.18] | [0.2, 0.22, 0.36] | [0, 0, 0] | oui | `fur_dark` | Bas de patte violet nuit qui s'affine vers le sabot. |
| 24 | `fl_hoof` | Sabot avant | pattes | `fl_lower` | box | — | [0.36, -0.78, 0.07] | [0.24, 0.28, 0.14] | [0, 0, 0] | oui | `hoof_cyan` | Sabot cyan lumineux posé au sol (z=0), miroir à gauche. |
| 25 | `rl_upper` | Patte arrière haute | pattes | `rump` | box | taper=0.85 | [0.36, 0.8, 0.5] | [0.26, 0.3, 0.7] | [0, 0, 0] | oui | `fur_dark` | Cuisse violet nuit de la patte arrière, plus large en haut (miroir à gauche). |
| 26 | `rl_lower` | Patte arrière basse | pattes | `rl_upper` | box | taper=0.85 | [0.36, 0.82, 0.18] | [0.2, 0.24, 0.36] | [0, 0, 0] | oui | `fur_dark` | Canon fin de la patte arrière qui descend vers le sabot. |
| 27 | `rl_hoof` | Sabot arrière | pattes | `rl_lower` | box | — | [0.36, 0.84, 0.07] | [0.22, 0.26, 0.14] | [0, 0, 0] | oui | `hoof_cyan` | Sabot cyan lumineux au sol, miroir à gauche. |
| 28 | `star_a` | Étoile A | constellation | `body_core` | octa | — | [0.46, 0.1, 1.02] | [0.08, 0.08, 0.08] | [0, 0, 0] | non | `constel_gold` | Petite étoile dorée émissive sur le flanc droit, côté +X seulement. |
| 29 | `constel_line_1` | Trait de constellation 1 | constellation | `star_a` | box | — | [0.48, 0.2, 1.05] | [0.015, 0.22, 0.015] | [0, 0, -20] | non | `constel_gold` | Trait fin doré qui relie les étoiles A et B, incliné d'environ 20° par rapport au flanc. |
| 30 | `star_b` | Étoile B | constellation | `star_a` | octa | — | [0.5, 0.3, 1.1] | [0.08, 0.08, 0.08] | [0, 0, 0] | non | `constel_gold` | Étoile dorée émissive, un peu plus haute sur le flanc. |
| 31 | `star_c` | Étoile C | constellation | `star_b` | octa | — | [0.48, 0.45, 1] | [0.07, 0.07, 0.07] | [0, 0, 0] | non | `constel_gold` | Étoile dorée émissive, en bas de la constellation vers le ventre. |
| 32 | `constel_line_2` | Trait de constellation 2 | constellation | `star_c` | box | — | [0.49, 0.38, 1.05] | [0.015, 0.2, 0.015] | [0, 0, 35] | non | `constel_gold` | Trait fin doré qui relie les étoiles B et C. |
| 33 | `sparkle_1` | Éclat blanc | effets | `rl_lower` | octa | — | [0.75, 0.8, 0.72] | [0.14, 0.14, 0.14] | [0, 0, 0] | non | `sparkle_white` | Étincelle blanche émissive à côté de la patte arrière droite, hors du corps. |

## 6. Étapes de construction (dans l'ordre)
1. Préparer la scène : unités métriques, grille 0.5 m, caméra orthographique Front (Num1). Créer une collection `monster_05_cerf_celeste`. Importer `reference.jpg` comme image de fond (Front) uniquement pour contrôle visuel. Créer les 12 matériaux de la palette (`mat_fur_dark`, `mat_fur_purple`, …) avant tout objet.
2. Créer `body_core` (icosphère subdiv 1, mise à l'échelle 0.8×1.5×0.8, centre (0,0.1,0.95)). Appliquer l'échelle (Ctrl+A) ; shading Flat. C'est la racine : tous les autres objets seront parentés (Ctrl+P, Keep Transform) à leur `parent` du tableau.
3. Créer `chest` (icosphère, 0.8×0.65×0.8, centre (0,-0.6,0.95)) puis `rump` (icosphère, 0.85×0.6×0.7, centre (0,0.65,0.95)). Les deux se chevauchent volontairement avec `body_core`. Puis `mane_back` (icosphère 0.9×0.7×0.55 posée sur les épaules) pour la bosse lavande.
4. Poser la queue : `tail_flow_1` (prisme triangulaire, rot [-50,0,-20], attaché à `rump`) puis `tail_flow_2` (prisme plus petit, rot [-70,0,-35], attaché à `tail_flow_1`). La queue doit se relever en flamme vers l'arrière-droite.
5. Ajouter les deux épines de crinière `crest_1` (cône 4 côtés, pointe vers le haut, sur `mane_back`) et `crest_2` (plus petite, décalée vers la croupe, sur `mane_back`).
6. Construire le cou `neck` (icosphère 0.6×0.55×0.7, centre (0,-0.95,1.5)), puis la tête `head` (icosphère 0.5×0.62×0.46, centre (0,-1.25,1.72)). Le cou doit être incliné et la tête portée haut, plus haute que le poitrail.
7. Museau : `muzzle` (boîte taper 0.8, rot [10,0,0], vers -Y), puis la truffe `nose` (octaèdre sombre au bout du museau). Le museau est fin, pas plus large que 0.22 m.
8. Masque et yeux : `face_mask` (boîte violette à rot Z=12°, miroir), `eye` (trait sombre 0.12×0.04×0.04, rot [0,10,0], miroir). Les yeux sont mi-clos, pas ouverts.
9. Oreilles : `ear` (prisme triangulaire violet, rot [-25,0,12], miroir) attaché à `head`. Elles sont dressées et tournées vers l'extérieur, pas plates sur le crâne.
10. Anneau doré : `antler_halo` (tore horizontal 1.5×1.4×0.14, ring_ratio 0.1, 12 côtés) placé au-dessus de la tête à z=2.2, parenté à `head`. C'est le repère de tous les dards dorés.
11. Dards dorés : `antler_prong_f` (cône 5 côtés, rot [0,35,0], miroir) puis `antler_prong_b` (cône plus court, rot [-20,30,0], miroir), tous deux parentés à `antler_halo` pour que le bois suive l'anneau.
12. Planète : `planet_core` (icosphère 0.36 cubes, centre (0,-0.9,2.6), parentée à `antler_halo`) puis `planet_ring` (tore lilas ring_ratio 0.2, rot [70,0,0], parenté à `planet_core`). Le tout est centré sur l'anneau doré.
13. Orbe : `orb_cyan` (petite icosphère subdiv 0, 0.14 m, émissive cyan) posée sur le bord droit de `antler_halo` à (0.7,-0.6,2.35). Une seule orbe, pas de copie miroir.
14. Pattes avant : `fl_upper` (boîte taper 0.85, x=+0.36, z=0.5, miroir) sur `chest`, puis `fl_lower` (plus fine, sur `fl_upper`) puis `fl_hoof` (boîte cyan émissive posée à z=0, sur `fl_lower`). Créer le côté +X puis le miroir.
15. Pattes arrière : `rl_upper` (boîte taper 0.85, x=+0.36, y=0.8, sur `rump`, miroir), `rl_lower` (sur `rl_upper`) et `rl_hoof` (sabot cyan à z=0, sur `rl_lower`). Vérifier que les quatre sabots touchent exactement z=0.
16. Constellation sur le flanc droit : `star_a` (octaèdre doré à (0.46,0.1,1.02)), `constel_line_1` (trait fin rot Z=-20° relié à `star_a`), `star_b` (à (0.5,0.3,1.1)), `star_c` (à (0.48,0.45,1.0)) et `constel_line_2` (trait rot Z=35°). Un seul côté, pas de miroir.
17. Éclat blanc : `sparkle_1` (petite octaèdre blanche émissive à (0.75,0.8,0.72), hors du corps, parentée à `rl_lower`). Une seule étincelle.
18. Contrôle d'ensemble : comparer Front, Profil et Dessus à la fiche, vérifier shading Flat, appliquer échelles/rotations (Ctrl+A), vérifier les normales (Shift+N), nommer chaque objet par son id (suffixe `.L`/`.R` pour les miroirs) et hiérarchiser selon la colonne parent.

## 7. Contraintes et règles à respecter
- Style low-poly facetté : ombrage Flat partout, aucun modificateur Subdivision, aucun Smooth shading, aucune texture image.
- Toutes les formes sont composées des 10 primitives de `primitives.py` (ico, box, cone, cylinder, pyramid, crystal, wedge, triprism, torus, octa) : pas de sculpture, pas de détail hors de cette liste.
- Le cerf regarde vers -Y, centré en X=0, sabots posés exactement sur z=0 ; symétrie parfaite en X pour toutes les pièces marquées `mirror_x`.
- Respecter les couleurs hex de la palette à l'identique ; un matériau par couleur, partagé entre tous les objets.
- Les éléments émissifs (`orb_cyan`, `hoof_cyan`, `constel_gold`, `sparkle_1`) utilisent Emission (strength 2.0), pas de lumière de scène.
- L'anneau doré `antler_halo` a un diamètre de 1.5 m et reste horizontal : il ne doit jamais être incliné de plus de 5°.
- La planète `planet_core` est au centre exact de l'anneau doré (x=0, y=-0.9) ; le sommet de la planète reste la pièce la plus haute, environ 2.6 m.
- Les constellations sont uniquement sur le flanc +X ; le côté -X reste uni.
- Les pièces se chevauchent volontairement (pas d'espace visible entre cou/tête, poitrail/corps) ; aucune géométrie détachée sans raison.
- Budget : ≤ 1800 triangles au total ; une icosphère = subdiv 1 maximum.
- Chaque objet porte le nom de son `id` de pièce ; hiérarchie conforme à la colonne `parent`.

## 8. Pose, rig et animation
- **Pose de référence (celle de la capture)** : Pose statique de trois-quarts face caméra, tête portée haut, anneau doré horizontal au-dessus, queue en flamme relevée, sabots cyan au sol.
- **Idle** : Respiration : `chest` ±2 % en Z sur 1.8 s ; la planète `planet_core` tourne sur Z à 20°/s ; l'anneau `planet_ring` oscille de ±5° en X ; les étoiles `star_a`, `star_b`, `star_c` pulsent (emission 1 → 2).
- **Attaque / action** : La tête `head` s'abaisse de 15° sur X ; l'anneau `antler_halo` se dresse de 10 cm en Z ; `orb_cyan` et `planet_core` s'allument (emission 2 → 6) ; la queue `tail_flow_1` et `tail_flow_2` se déploie vers l'arrière.

## 9. Éléments flottants et effets visuels
- Aucun objet flottant au sens strict ; la planète `planet_core` est portée par l'anneau. Option VFX (moteur de jeu, pas Blender) : petites étincelles blanches autour de `antler_halo`.

## 10. Pièges fréquents
- Oublier que `size` est donné AVANT rotation : un prisme `tail_flow_1` tourné de -50° n'a plus sa base horizontale.
- Copies miroir : ne pas mettre l'échelle X à -1 sans recalculer les normales ; utiliser la formule rot = [rx,-ry,-rz] de `primitives.py`.
- Ne pas lisser les icosphères : le côté facetté est l'identité visuelle du modèle.
- Ne pas poser l'anneau `antler_halo` en cylindre plat : c'est un tore fin, sinon la silhouette devient un disque opaque.
- Les étoiles de `constellation` ne sont pas des points lumineux posés au hasard : elles doivent suivre le tracé des deux traits.

## 11. Checklist de validation (comparer au rendu Front / Profil / Dessus de la fiche)
- [ ] Vue Front : anneau doré horizontal bien centré au-dessus de la tête, planète au centre, symétrie parfaite.
- [ ] Vue Front : orbe cyan visible sur le bord droit de l'anneau, pas de copie à gauche.
- [ ] Vue Profil : tête portée haut et avancée vers -Y ; queue en flamme relevée vers l'arrière.
- [ ] Vue Dessus : anneau circulaire, planète au centre, queue qui sort vers +X.
- [ ] Les 4 sabots cyan touchent z=0 ; aucune pièce n'est sous le sol.
- [ ] Constellation présente sur le flanc +X seulement, 4 étoiles et 2 traits.
- [ ] Palette identique à la fiche (12 matériaux, 5 émissifs).
- [ ] Shading Flat, 0 modificateur, ≤ 1800 triangles, noms d'objets = ids.
