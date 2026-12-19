# Fiche 07 — Dinosaure champignon

![fiche](fiche.png)

> Source : capture `reference.jpg` (modèle low-poly style Roblox). Données machine : `spec.json` (mêmes valeurs que ce document).

## 1. Identité
- **Slug** : `dino_champignon`   **Catégorie** : quadrupede
- **Résumé** : Quadrupède violet trapu à crête de trois grands champignons orange sur le dos, chacun avec un bord jaune et une jupe vert-jaune en dessous. Gueule ouverte à intérieur vert lumineux, crocs crème, griffes crème aux quatre pattes, rayures jaunes sur le flanc et deux cornes jaunes courbées au-dessus des yeux.
- **Budget polygones** : ~1400 triangles cible ; ~1202 triangles avec les primitives de la liste (34 pièces)

## 2. Repère, échelle et conventions
- Unités Blender = mètres. Origine = centre du monstre **au sol** (plan z=0). Le monstre **regarde vers -Y** (vue Front Num1 = on voit son visage).
- X = droite (vue de face), Y = profondeur (avant = -Y), Z = haut. `pos` = centre de la pièce en coordonnées **monde** ; `size` = dimensions de la boîte englobante (X,Y,Z locaux) **avant** rotation ; `rot` = Euler XYZ en degrés (ordre Blender XYZ) autour du centre de la pièce.
- `mirror_x: true` ⇒ créer aussi la copie miroir (x → -x ; rot = [rx, -ry, -rz]) : ne PAS la modéliser à la main.
- Dimensions déclarées : L(X) 1.60 × P(Y) 3.20 × H(Z) 2.15 m — mesurées sur les pièces : 1.54 × 3.14 × 2.20 m (z min -0.02).
- Primitives (définies dans `primitives.py` du zip) : box, ico (icosphère facettée, `subdiv` 0 ou 1), cone/cylinder/crystal (`sides`), pyramid, wedge (rampe), triprism (triangle extrudé : épines/plumes/ailerons), octa, torus (`ring_ratio`). `taper` = échelle XY du haut relatif au bas (z local +). Ombrage plat, pas de lissage, pas de subsurf.

## 3. Silhouette par vue
- **Face (Num1)** : Tête large et basse au centre, museau sombre qui sort vers l'avant ; deux cornes jaunes en crochet au-dessus des yeux ; trois champignons en escalier vus de face, le plus grand à gauche (x<0), le second décalé à droite, le troisième derrière, qui débordent des deux côtés (largeur des chapeaux ≈ 1.25 m, soit ≈ 78 % de la largeur totale). Quatre pattes courtes et trapues, pieds larges.
- **Profil gauche (Ctrl+Num3, tête à droite)** : Corps bas et allongé en tonneau : poitrail qui avance vers -Y, croupe plus haute et plus claire, bande bordeaux sous la crête de champignons. Les trois chapeaux sont alignés en escalier, du plus haut à l'avant au plus bas à l'arrière. Tête basse, gueule ouverte qui dépasse de ≈ 0.4 m le poitrail. Queue courte relevée à l'arrière.
- **Dos (Ctrl+Num1)** : Masse violette arrondie coupée par une bande bordeaux horizontale ; les trois champignons orange forment une crête en éventail, leurs jupes vert-jaune descendent sur le dos. Deux queues de cornes jaunes visibles de chaque côté de la tête. Queue courte relevée (déduit : non visible sur la capture).
- **Dessus (Num7)** : Ovale allongé, dos couvert par les trois chapeaux orange disposés en diagonale (du coin avant gauche au coin arrière droit, ≈ 15° sur l'axe Y). Tête et museau pointent vers -Y. Pattes invisibles, débordées par le corps (déduit).

## 4. Palette & matériaux
| id | nom | hex | finition | usage |
|---|---|---|---|---|
| `fur_dark` | Violet nuit | `#4E2270` | matte | Corps, tête, pattes, museau |
| `fur_light` | Violet clair | `#7B3FA0` | matte | Croupe plus claire |
| `stripe_yellow` | Jaune rayure | `#E9D12E` | glossy | Cornes, rayures du flanc |
| `cap_orange` | Orange champignon | `#F28C28` | glossy | Dessus des trois chapeaux |
| `cap_rim` | Jaune bord | `#F8D24A` | glossy | Bord ondulé des chapeaux |
| `stem_green` | Vert-jaune jupe | `#A8D94A` | glossy | Jupes sous les chapeaux |
| `maroon` | Bordeaux collier | `#6E1E33` | matte | Bande sous la crête |
| `cream` | Crème griffe | `#F4E6C4` | matte | Griffes et crocs |
| `mouth_glow` | Vert gueule | `#B8F55A` | emissive | Intérieur de la gueule (lumière) |
| `eye_yellow` | Jaune œil | `#E6F24C` | emissive | Yeux |

Règles matériaux : un matériau Principled par id de palette (nom `mat_<id>`), Base Color = hex (en sRGB), Roughness 0.85 (matte) / 0.35 (glossy) / 0.25 + Metallic 0.8 (metal), `emissive` = Emission même couleur, strength 2.0. Aucune texture image, aucun vertex color.

## 5. Pièces (ordre = ordre de construction ; parent avant enfant)
| # | id | nom | groupe | parent | primitive | opts | pos (x,y,z) | size (x,y,z) | rot (deg) | miroir | couleur | détail |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | `body_core` | Corps central | corps | — | ico | subdiv=1 | [0, 0.05, 0.9] | [1.2, 1.6, 0.9] | [0, 0, 0] | non | `fur_dark` | Masse centrale en tonneau, icosphère facettée aplatie ; racine de toute la hiérarchie. Centre à z=0.9, bas du corps ≈ 0.45 m. |
| 2 | `chest` | Poitrail | corps | `body_core` | ico | subdiv=1 | [0, -0.55, 0.85] | [1.15, 0.9, 0.95] | [0, 0, 0] | non | `fur_dark` | Poitrail qui avance vers -Y ; porte la tête et les pattes avant. |
| 3 | `haunch` | Croupe | corps | `body_core` | ico | subdiv=1 | [0, 0.55, 0.9] | [1.25, 0.85, 0.95] | [0, 0, 0] | non | `fur_light` | Croupe violet clair (plus claire que le reste) qui porte les pattes arrière et la queue. |
| 4 | `tail` | Queue courte | corps | `haunch` | cone | sides=5 | [0, 1.2, 1] | [0.22, 0.22, 0.6] | [-70, 0, 0] | non | `fur_light` | Petite queue relevée vers l'arrière (non visible sur la capture, déduite). |
| 5 | `back_band` | Bande bordeaux | corps | `body_core` | box | — | [0, 0.05, 1.4] | [0.9, 1.7, 0.16] | [0, 0, 0] | non | `maroon` | Bande bordeaux horizontale qui sert de collier sous les trois champignons ; à demi enfoncée dans le dos. |
| 6 | `cap_front` | Chapeau avant | champignons | `body_core` | cylinder | sides=10 | [-0.25, -0.35, 2.05] | [1, 1, 0.16] | [0, 0, -8] | non | `cap_orange` | Chapeau orange en disque à 10 côtés, légèrement incliné (-8° sur Z), le plus à gauche sur la capture. |
| 7 | `cap_front_rim` | Bord du chapeau avant | champignons | `cap_front` | torus | sides=10, ring_ratio=0.12 | [-0.25, -0.35, 2.05] | [1, 1, 0.14] | [0, 0, -8] | non | `cap_rim` | Liseré jaune ondulé autour du chapeau avant (tore fin à 10 segments). |
| 8 | `cap_front_skirt` | Jupe du chapeau avant | champignons | `cap_front` | cone | sides=10 | [-0.25, -0.35, 1.8] | [0.6, 0.6, 0.35] | [180, 0, -8] | non | `stem_green` | Cône retourné (base large en haut, pointe vers le dos) : jupe vert-jaune sous le chapeau avant. |
| 9 | `cap_mid` | Chapeau central | champignons | `body_core` | cylinder | sides=10 | [0.2, 0.45, 2.1] | [1.2, 1.2, 0.16] | [0, 0, 6] | non | `cap_orange` | Le plus grand chapeau (≈ 1.2 m), au centre de la crête, décalé à droite (x>0), incliné de +6° sur Z. |
| 10 | `cap_mid_rim` | Bord du chapeau central | champignons | `cap_mid` | torus | sides=10, ring_ratio=0.1 | [0.2, 0.45, 2.1] | [1.2, 1.2, 0.14] | [0, 0, 6] | non | `cap_rim` | Liseré jaune du chapeau central. |
| 11 | `cap_mid_skirt` | Jupe du chapeau central | champignons | `cap_mid` | cone | sides=10 | [0.2, 0.45, 1.85] | [0.72, 0.72, 0.35] | [180, 0, 6] | non | `stem_green` | Jupe vert-jaune retournée sous le chapeau central. |
| 12 | `cap_back` | Chapeau arrière | champignons | `body_core` | cylinder | sides=10 | [0.05, 1, 1.95] | [0.95, 0.95, 0.14] | [0, 0, -5] | non | `cap_orange` | Chapeau arrière le plus petit (≈ 0.95 m), au-dessus de la croupe, incliné de -5° sur Z. |
| 13 | `cap_back_rim` | Bord du chapeau arrière | champignons | `cap_back` | torus | sides=10, ring_ratio=0.12 | [0.05, 1, 1.95] | [0.95, 0.95, 0.12] | [0, 0, -5] | non | `cap_rim` | Liseré jaune du chapeau arrière. |
| 14 | `cap_back_skirt` | Jupe du chapeau arrière | champignons | `cap_back` | cone | sides=10 | [0.05, 1, 1.7] | [0.58, 0.58, 0.35] | [180, 0, -5] | non | `stem_green` | Jupe vert-jaune retournée sous le chapeau arrière. |
| 15 | `head` | Tête | tete | `chest` | ico | subdiv=1 | [0, -1, 1.2] | [0.9, 0.85, 0.8] | [0, 0, 0] | non | `fur_dark` | Tête large et basse, icosphère facettée ; porte cornes, museau, mâchoire et yeux. |
| 16 | `brow_horn` | Corne jaune | tete | `head` | triprism | — | [0.3, -0.9, 1.6] | [0.12, 0.4, 0.22] | [-20, 0, 15] | oui | `stripe_yellow` | Corne jaune en lame triangulaire, posée sur l'arcade et courbée vers l'arrière (miroir à gauche). |
| 17 | `snout` | Museau | tete | `head` | box | taper=0.85 | [0, -1.4, 1.12] | [0.6, 0.5, 0.4] | [0, 0, 0] | non | `fur_dark` | Museau en tronc de pyramide qui sort vers -Y, rétréci vers le haut. |
| 18 | `jaw` | Mâchoire | tete | `head` | box | — | [0, -1.35, 0.9] | [0.5, 0.6, 0.1] | [15, 0, 0] | non | `fur_dark` | Mâchoire inférieure basculée de 15° vers le bas (gueule ouverte). |
| 19 | `mouth_inner` | Intérieur de gueule | tete | `snout` | box | — | [0, -1.38, 1] | [0.4, 0.45, 0.08] | [0, 0, 0] | non | `mouth_glow` | Plaque vert lumineux entre museau et mâchoire, visible gueule ouverte. |
| 20 | `fang_upper` | Croc supérieur | tete | `snout` | cone | sides=4 | [0.2, -1.62, 0.98] | [0.07, 0.07, 0.18] | [180, 0, 0] | oui | `cream` | Croc crème pointant vers le bas (rot x=180), miroir à gauche. |
| 21 | `fang_lower` | Croc inférieur | tete | `jaw` | cone | sides=4 | [0.18, -1.55, 0.93] | [0.06, 0.06, 0.14] | [0, 0, 0] | oui | `cream` | Croc crème pointant vers le haut, sur la mâchoire. |
| 22 | `eye` | Œil | tete | `head` | box | — | [0.26, -1, 1.3] | [0.14, 0.06, 0.1] | [0, 10, 0] | oui | `eye_yellow` | Œil jaune-vert lumineux en fente, légèrement tourné vers l'avant (miroir à gauche). |
| 23 | `flank_stripe_1` | Rayure du flanc haute | rayures | `body_core` | box | — | [0.6, -0.2, 1] | [0.06, 0.16, 0.6] | [0, 0, -15] | oui | `stripe_yellow` | Première rayure jaune verticale sur le flanc, inclinée de 15°, à l'aplomb du poitrail (miroir à gauche). |
| 24 | `flank_stripe_2` | Rayure du flanc arrière | rayures | `body_core` | box | — | [0.6, 0.25, 1.05] | [0.06, 0.16, 0.5] | [0, 0, -10] | oui | `stripe_yellow` | Seconde rayure jaune plus courte, derrière la première, inclinée de 10°. |
| 25 | `fl_leg` | Patte avant | pattes | `chest` | box | taper=0.85 | [0.42, -0.6, 0.27] | [0.36, 0.4, 0.55] | [0, 0, 0] | oui | `fur_dark` | Patte avant trapue, légèrement conique (haut plus étroit), descend du poitrail au sol (miroir à gauche). |
| 26 | `fl_paw` | Pied avant | pattes | `fl_leg` | box | — | [0.42, -0.8, 0.07] | [0.42, 0.5, 0.14] | [0, 0, 0] | oui | `fur_dark` | Pied large et plat qui dépasse vers l'avant (-Y), posé à z=0 (miroir à gauche). |
| 27 | `fl_claw_in` | Griffe avant interne | pattes | `fl_paw` | cone | sides=5 | [0.28, -1.1, 0.05] | [0.1, 0.1, 0.24] | [120, 0, 0] | oui | `cream` | Griffe crème pointant vers l'avant et vers le bas (rot x=120), côté interne (miroir à gauche). |
| 28 | `fl_claw_mid` | Griffe avant centrale | pattes | `fl_paw` | cone | sides=5 | [0.42, -1.12, 0.05] | [0.11, 0.11, 0.28] | [120, 0, 0] | oui | `cream` | Griffe centrale, la plus longue (0.28 contre 0.24 pour les autres). |
| 29 | `fl_claw_out` | Griffe avant externe | pattes | `fl_paw` | cone | sides=5 | [0.56, -1.1, 0.05] | [0.1, 0.1, 0.24] | [120, 0, 0] | oui | `cream` | Griffe externe, même orientation que l'interne (miroir à gauche). |
| 30 | `rl_leg` | Patte arrière | pattes | `haunch` | box | taper=0.85 | [0.45, 0.7, 0.25] | [0.4, 0.5, 0.5] | [0, 0, 0] | oui | `fur_dark` | Patte arrière trapue sous la croupe, légèrement conique (miroir à gauche). |
| 31 | `rl_paw` | Pied arrière | pattes | `rl_leg` | box | — | [0.45, 0.85, 0.07] | [0.44, 0.5, 0.14] | [0, 0, 0] | oui | `fur_dark` | Pied arrière plat, posé à z=0 (miroir à gauche). |
| 32 | `rl_claw_in` | Griffe arrière interne | pattes | `rl_paw` | cone | sides=5 | [0.33, 0.62, 0.05] | [0.1, 0.1, 0.24] | [120, 0, 0] | oui | `cream` | Griffe crème vers l'avant et le bas, côté interne (miroir à gauche). |
| 33 | `rl_claw_mid` | Griffe arrière centrale | pattes | `rl_paw` | cone | sides=5 | [0.45, 0.6, 0.05] | [0.11, 0.11, 0.28] | [120, 0, 0] | oui | `cream` | Griffe arrière centrale, la plus longue (miroir à gauche). |
| 34 | `rl_claw_out` | Griffe arrière externe | pattes | `rl_paw` | cone | sides=5 | [0.57, 0.62, 0.05] | [0.1, 0.1, 0.24] | [120, 0, 0] | oui | `cream` | Griffe arrière externe (miroir à gauche). |

## 6. Étapes de construction (dans l'ordre)
1. Préparer la scène : unités métriques, grille 0.1 m, caméra orthographique Front (Num1), profil (Num3) et dessus (Num7). Créer une collection `monster_07_dino_champignon`. Importer `reference.jpg` comme image de fond uniquement pour contrôle visuel. Créer les 10 matériaux de la palette (`mat_fur_dark`, `mat_fur_light`, `mat_stripe_yellow`, `mat_cap_orange`, `mat_cap_rim`, `mat_stem_green`, `mat_maroon`, `mat_cream`, `mat_mouth_glow`, `mat_eye_yellow`) avant tout objet.
2. Créer `body_core` (icosphère subdiv 1, échelle 1.2×1.6×0.9, centre (0,0.05,0.9)). Appliquer l'échelle (Ctrl+A) ; shading Flat. C'est la racine : tous les autres objets seront parentés (Ctrl+P, Keep Transform) à leur `parent` du tableau.
3. Créer `chest` (poitrail, avance vers -Y), puis `haunch` (croupe violet clair, vers +Y) : icosphères subdiv 1, mêmes réglages. `chest` et `haunch` se chevauchent volontairement avec `body_core`. Ajouter `tail` (cône 5 côtés, rot [-70,0,0], pointe vers +Y et vers le haut) parenté à `haunch`.
4. Poser la bande bordeaux `back_band` (boîte 0.9×1.7×0.16 à z=1.4) : elle sert de collier sous les trois chapeaux et doit rester à demi enfoncée dans le dos.
5. Construire le chapeau avant : `cap_front` (cylindre 10 côtés, 1.0 m, rot [0,0,-8], à x=-0.25, y=-0.35, z=2.05), puis son liseré `cap_front_rim` (tore ring_ratio 0.12, même position) et sa jupe `cap_front_skirt` (cône 10 côtés retourné, rot [180,0,-8], base large vers le haut).
6. Construire le chapeau central : `cap_mid` (cylindre 10 côtés, 1.2 m, rot [0,0,6], à x=0.2, y=0.45, z=2.1), puis `cap_mid_rim` (tore ring_ratio 0.1) et `cap_mid_skirt` (cône retourné 0.95 m, rot [180,0,6]). C'est le plus grand chapeau, il déborde à droite.
7. Construire le chapeau arrière : `cap_back` (cylindre 10 côtés, 0.95 m, rot [0,0,-5], à x=0.05, y=1.0, z=1.95), `cap_back_rim` (tore ring_ratio 0.12) et `cap_back_skirt` (cône retourné 0.75 m, rot [180,0,-5]). Vérifier en profil que les trois chapeaux forment un escalier descendant vers l'arrière.
8. Poser les rayures du flanc : `flank_stripe_1` (boîte jaune 0.06×0.16×0.6, rot [0,0,-15], à x=0.6, y=-0.2, z=1.0) et `flank_stripe_2` (boîte plus courte 0.5, rot [0,0,-10], y=0.25, z=1.05), chacune avec sa copie miroir en x<0. Elles doivent dépasser le flanc d'environ 3 cm seulement.
9. Construire la tête : `head` (icosphère subdiv 1, 0.9×0.85×0.8 à (0,-1.0,1.2), parent `chest`), `snout` (boîte taper 0.85 vers -Y, centre (0,-1.4,1.12)), `jaw` (boîte fine basculée de +15° sur X, centre (0,-1.35,0.9)) et `mouth_inner` (plaque vert lumineux entre museau et mâchoire).
10. Dents et yeux : `fang_upper` (cône 4 côtés, rot [180,0,0], pointe vers le bas, miroir), `fang_lower` (cône 4 côtés pointe vers le haut, parent `jaw`, miroir) et `eye` (boîte jaune émissive 0.14×0.06×0.1, rot [0,10,0], miroir). Les yeux sont posés sur la tête à z=1.3.
11. Cornes jaunes : `brow_horn` (prisme triangulaire 0.16×0.6×0.3, rot [-20,0,15], posé sur l'arcade au-dessus de chaque œil, miroir). Elles doivent se courber vers l'arrière, pas vers l'avant.
12. Construire la patte avant : `fl_leg` (boîte taper 0.85 à x=0.42, y=-0.6, z=0.27, parent `chest`), puis `fl_paw` (boîte plate qui dépasse vers -Y, z=0.07, parent `fl_leg`), miroir en x<0. Toujours créer le côté +X d'abord.
13. Griffes avant : `fl_claw_in` (x=0.28), `fl_claw_mid` (x=0.42, la plus longue : 0.28) et `fl_claw_out` (x=0.56), trois cônes 5 côtés crème, rot [120,0,0] pour pointer vers l'avant et le bas, parentés à `fl_paw`, miroirs en x<0.
14. Construire la patte arrière : `rl_leg` (boîte taper 0.85 à x=0.45, y=0.7, z=0.25, parent `haunch`), puis `rl_paw` (boîte plate, y=0.85, parent `rl_leg`), miroir en x<0. Vérifier que les quatre pieds touchent exactement z=0.
15. Griffes arrière : `rl_claw_in` (x=0.33), `rl_claw_mid` (x=0.45, la plus longue) et `rl_claw_out` (x=0.57), cônes 5 côtés crème, rot [120,0,0], parentés à `rl_paw`, miroirs en x<0.
16. Contrôle d'ensemble : comparer Front, Profil gauche et Dessus à la fiche (superposer les vues). Vérifier que les trois chapeaux restent alignés en escalier et que tout est en shading Flat. Appliquer échelles et rotations (Ctrl+A), vérifier les normales (Shift+N), nommer chaque objet exactement par son id (suffixe `.L`/`.R` pour les miroirs) et hiérarchiser selon la colonne parent.

## 7. Contraintes et règles à respecter
- Style low-poly facetté : ombrage Flat partout, aucun modificateur Subdivision, aucun Smooth shading, aucune texture image.
- Toutes les formes sont composées des 10 primitives de `primitives.py` (ico, box, cone, cylinder, pyramid, crystal, wedge, triprism, torus, octa) : ne pas sculpter, ne pas ajouter de détail au-delà de la liste.
- Le monstre regarde vers -Y, centré en X=0, pieds posés exactement sur z=0 ; symétrie parfaite en X pour toutes les pièces marquées `mirror_x`, sauf les trois chapeaux qui sont volontairement décalés (x=-0.25, 0.2, 0.05).
- Respecter les couleurs hex de la palette à l'identique ; un matériau par couleur, partagé entre tous les objets.
- Les éléments émissifs (`mouth_inner`, `eye`) utilisent Emission (strength 2.0), pas de lumière de scène.
- Les trois chapeaux ont des diamètres décroissants proportionnels : chapeau central = 1.2 m (100 %), avant = 1.0 m (83 %), arrière = 0.95 m (79 %). Les jupes font 65 à 80 % du diamètre de leur chapeau.
- Le chapeau central est le plus haut à l'arrière de la crête ; le sommet des chapeaux ≈ 2.15 m, le sommet de la tête (cornes) ≈ 1.6 m.
- Les pièces se chevauchent volontairement (pas d'espace visible entre corps, cou et tête) ; aucune géométrie n'est détachée de son parent.
- Budget : ≤ 1400 triangles au total ; une icosphère = subdiv 1 maximum.
- Chaque objet porte le nom de son `id` de pièce ; hiérarchie conforme à la colonne `parent`.
- Griffes et crocs = cônes à 4 ou 5 côtés, couleur crème ; les cornes = prismes triangulaires jaunes.
- Livrer le modèle avec origine au sol (0,0,0) et rotation/échelle appliquées (Ctrl+A) sur tous les objets.

## 8. Pose, rig et animation
- **Pose de référence (celle de la capture)** : Pose neutre statique, face caméra en 3/4 : gueule entrouverte, pattes avant légèrement écartées, chapeaux immobiles.
- **Idle** : Respiration : `chest` ±2 % en Z sur 1.6 s ; les trois chapeaux oscillent de ±3° en Z, décalés de 0.2 s ; `eye` et `mouth_inner` pulsent doucement en émission (1.5→2.5).
- **Attaque / action** : `jaw` s'ouvre de +35° en 0.15 s, `head` avance de 0.3 m vers -Y, `mouth_inner` monte en émission (2→6), les chapeaux se soulèvent de 0.05 m.

## 9. Éléments flottants et effets visuels
- Aucun objet flottant. Option VFX (moteur de jeu, pas Blender) : petites particules de spores jaunes qui tombent des bords des chapeaux `cap_rim`.

## 10. Pièges fréquents
- Oublier que `size` est donné AVANT rotation : ne pas échanger X/Z après avoir tourné un cône ou un cylindre (rot [120,0,0] pour les griffes, [180,0,0] pour les jupes retournées).
- Copies miroir : ne pas simplement mettre l'échelle X à -1 sans recalculer les normales ; utiliser la formule rot = [rx,-ry,-rz].
- Les trois chapeaux ne sont PAS symétriques : le central est le plus grand et décalé vers +X, l'arrière est plus petit ; ne pas les copier-miroir.
- Les jupes vert-jaune sont des cônes retournés (rot x=180) : sans retournement, elles pointent vers le haut et traversent le chapeau.

## 11. Checklist de validation (comparer au rendu Front / Profil / Dessus de la fiche)
- [ ] Vue Front : les trois chapeaux sont visibles en escalier, le central le plus large, symétrie du reste parfaite.
- [ ] Vue Front : les deux cornes jaunes sont au-dessus des yeux et se courbent vers l'arrière.
- [ ] Vue Profil : la gueule est la partie la plus avancée (-Y) ; la queue est la plus reculée ; les chapeaux descendent vers l'arrière.
- [ ] Vue Dessus : les trois chapeaux forment une diagonale d'environ 15° sur l'axe Y.
- [ ] Les quatre pieds touchent z=0 ; aucune pièce n'est sous le sol.
- [ ] Toutes les griffes sont crème et pointent vers l'avant-bas ; les crocs sont crème, supérieurs vers le bas, inférieurs vers le haut.
- [ ] Palette identique à la fiche (10 matériaux, 2 émissifs).
- [ ] Shading Flat, 0 modificateur, ≤ 1400 triangles, noms d'objets = ids.
