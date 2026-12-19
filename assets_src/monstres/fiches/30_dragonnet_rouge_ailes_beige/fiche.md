# Fiche 30 — Dragonnet rouge ailes beige

![fiche](fiche.png)

> Source : capture `reference.jpg` (modèle low-poly style Roblox). Données machine : `spec.json` (mêmes valeurs que ce document).

## 1. Identité
- **Slug** : `dragonnet_rouge_ailes_beige`   **Catégorie** : volant
- **Résumé** : Petit dragon rouge trapu à col et poitrail blancs, deux grandes ailes beige à membrane bleue dressées, mitaines blanches aux pattes avant, trois petites cornes blanches sur le crâne, queue courte relevée.
- **Budget polygones** : ~1200 triangles cible ; ~1036 triangles avec les primitives de la liste (33 pièces)

## 2. Repère, échelle et conventions
- Unités Blender = mètres. Origine = centre du monstre **au sol** (plan z=0). Le monstre **regarde vers -Y** (vue Front Num1 = on voit son visage).
- X = droite (vue de face), Y = profondeur (avant = -Y), Z = haut. `pos` = centre de la pièce en coordonnées **monde** ; `size` = dimensions de la boîte englobante (X,Y,Z locaux) **avant** rotation ; `rot` = Euler XYZ en degrés (ordre Blender XYZ) autour du centre de la pièce.
- `mirror_x: true` ⇒ créer aussi la copie miroir (x → -x ; rot = [rx, -ry, -rz]) : ne PAS la modéliser à la main.
- Dimensions déclarées : L(X) 2.20 × P(Y) 2.56 × H(Z) 1.90 m — mesurées sur les pièces : 1.95 × 2.56 × 2.00 m (z min -0.01).
- Primitives (définies dans `primitives.py` du zip) : box, ico (icosphère facettée, `subdiv` 0 ou 1), cone/cylinder/crystal (`sides`), pyramid, wedge (rampe), triprism (triangle extrudé : épines/plumes/ailerons), octa, torus (`ring_ratio`). `taper` = échelle XY du haut relatif au bas (z local +). Ombrage plat, pas de lissage, pas de subsurf.

## 3. Silhouette par vue
- **Face (Num1)** : Tête rouge au centre, petite crête de deux cornes blanches vers le haut ; col et poitrail blancs en bande verticale ; deux ailes beige qui montent en triangle à partir des épaules jusqu'à environ 1.9 m, avec la membrane bleue visible derrière le bord beige ; mitaines blanches larges au sol.
- **Profil gauche (Ctrl+Num3, tête à droite)** : Corps horizontal trapu, tête et cou inclinés vers l'avant (-Y) à environ 25° ; pattes avant droites et courtes ; aile beige dressée presque verticale, pointe au-dessus du dos ; queue courte qui remonte vers l'arrière.
- **Dos (Ctrl+Num1)** : Dos rouge foncé avec trois petites épines alignées, deux grandes ailes beige en V à partir des omoplates, membrane bleue dépassant derrière le bord des ailes, queue courte relevée (déduite, non visible sur la capture).
- **Dessus (Num7)** : Corps en ovale allongé (≈ 0.8 × 1.0 m) ; tête centrale avancée vers -Y ; ailes en V ouvertes à environ ±15° de chaque côté de l'axe, débordant de 0.4 m de chaque flanc du corps.

## 4. Palette & matériaux
| id | nom | hex | finition | usage |
|---|---|---|---|---|
| `red` | Rouge dragon | `#C8353D` | matte | Corps, cou, tête, pattes, queue |
| `red_dark` | Rouge sombre | `#8E1F2B` | matte | Épines dorsales, arcades sourcilières, intérieur de gueule |
| `white` | Blanc crème | `#F4F1EA` | matte | Col, poitrail, mitaines, mâchoire, cornes, crocs, griffes |
| `beige` | Beige doré | `#E2BE7A` | matte | Ailes (voiles et bords) |
| `blue` | Bleu membrane | `#2A4FC7` | matte | Membrane intérieure des ailes |
| `eye_gold` | Œil doré | `#C9A24A` | glossy | Iris des yeux |
| `ink` | Noir | `#1B1B22` | matte | Pupilles |

Règles matériaux : un matériau Principled par id de palette (nom `mat_<id>`), Base Color = hex (en sRGB), Roughness 0.85 (matte) / 0.35 (glossy) / 0.25 + Metallic 0.8 (metal), `emissive` = Emission même couleur, strength 2.0. Aucune texture image, aucun vertex color.

## 5. Pièces (ordre = ordre de construction ; parent avant enfant)
| # | id | nom | groupe | parent | primitive | opts | pos (x,y,z) | size (x,y,z) | rot (deg) | miroir | couleur | détail |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | `body_core` | Corps central | corps | — | ico | subdiv=1 | [0, 0.1, 0.8] | [0.8, 1, 0.65] | [0, 0, 0] | non | `red` | Masse du tronc trapu, icosphère facettée aplatie en hauteur ; racine de toute la hiérarchie. |
| 2 | `chest` | Poitrail | corps | `body_core` | ico | subdiv=1 | [0, -0.32, 0.9] | [0.66, 0.55, 0.62] | [0, 0, 0] | non | `red` | Poitrine large qui avance vers -Y et porte le col et la bande blanche. |
| 3 | `belly` | Ventre blanc | corps | `chest` | ico | subdiv=1 | [0, -0.42, 0.72] | [0.44, 0.36, 0.48] | [0, 0, 0] | non | `white` | Plastron blanc qui descend du menton à la poitrine ; bombé vers l'avant. |
| 4 | `collar` | Collier blanc | corps | `chest` | box | — | [0, -0.58, 1] | [0.42, 0.16, 0.26] | [25, 0, 0] | non | `white` | Bande blanche inclinée de 25° qui sépare la tête rouge du poitrail. |
| 5 | `neck` | Cou | tete | `chest` | box | taper=0.9 | [0, -0.55, 1.25] | [0.38, 0.38, 0.5] | [25, 0, 0] | non | `red` | Cou court incliné de 25° vers l'avant, plus fin que le poitrail. |
| 6 | `ruff` | Ruff blanc | tete | `neck` | triprism | — | [0, -0.5, 1.42] | [0.4, 0.14, 0.22] | [0, 0, 0] | non | `white` | Petit pli blanc triangulaire sous la gorge, pointe vers le haut. |
| 7 | `ruff_side` | Ruff latéral | tete | `neck` | triprism | — | [0.2, -0.52, 1.3] | [0.2, 0.1, 0.2] | [-25, 0, -20] | oui | `white` | Pli blanc latéral sur la joue, copie miroir à gauche. |
| 8 | `head` | Tête | tete | `neck` | ico | subdiv=1 | [0, -0.66, 1.58] | [0.5, 0.5, 0.42] | [0, 0, 0] | non | `red` | Tête ronde et facettée, légèrement plus large que haute. |
| 9 | `snout` | Museau | tete | `head` | box | taper=0.8 | [0, -1.02, 1.5] | [0.26, 0.36, 0.22] | [0, 0, 0] | non | `red` | Museau en tronc de pyramide, rétréci vers l'avant. |
| 10 | `jaw` | Mâchoire | tete | `head` | box | — | [0, -0.95, 1.36] | [0.22, 0.3, 0.07] | [10, 0, 0] | non | `white` | Mâchoire blanche basculée de 10°, dessous du museau. |
| 11 | `mouth` | Intérieur de gueule | tete | `snout` | box | — | [0, -0.98, 1.42] | [0.2, 0.28, 0.04] | [0, 0, 0] | non | `red_dark` | Plaque rouge sombre entre museau et mâchoire, visible entrouverte. |
| 12 | `horn` | Corne blanche | tete | `head` | cone | sides=4 | [0.13, -0.62, 1.85] | [0.1, 0.1, 0.28] | [-10, 0, 12] | oui | `white` | Petite corne blanche pyramidale dressée et inclinée de 12° vers l'extérieur, copie miroir. |
| 13 | `crest` | Crête frontale | tete | `head` | triprism | — | [0, -0.66, 1.82] | [0.36, 0.12, 0.16] | [0, 0, 0] | non | `white` | Crête blanche triangulaire qui relie les deux cornes sur le front. |
| 14 | `eye` | Œil | tete | `head` | box | — | [0.16, -0.9, 1.62] | [0.1, 0.04, 0.08] | [0, 12, 0] | oui | `eye_gold` | Œil doré en fente, légèrement incliné vers l'intérieur, copie miroir. |
| 15 | `pupil` | Pupille | tete | `eye` | box | — | [0.17, -0.915, 1.62] | [0.04, 0.02, 0.06] | [0, 0, 0] | oui | `ink` | Petite pupille noire au centre de l'œil, copie miroir. |
| 16 | `brow` | Arcade sourcilière | tete | `head` | box | — | [0.16, -0.87, 1.7] | [0.14, 0.06, 0.04] | [0, 10, -15] | oui | `red_dark` | Arcade rouge sombre qui fronce le regard, inclinée de -15°, copie miroir. |
| 17 | `fang` | Croc | tete | `snout` | cone | sides=4 | [0.07, -1.04, 1.38] | [0.05, 0.05, 0.1] | [180, 0, 0] | oui | `white` | Petit croc blanc pointant vers le bas (rot x=180), copie miroir. |
| 18 | `wing_sail` | Voile d'aile | ailes | `body_core` | triprism | — | [0.6, 0.2, 1] | [0.8, 0.12, 1.2] | [0, 15, 0] | oui | `beige` | Grande voile beige en triangle, pointe vers le haut, inclinée de 15° vers l'extérieur ; copie miroir à gauche. |
| 19 | `wing_membrane` | Membrane bleue | ailes | `body_core` | triprism | — | [0.62, 0.42, 0.9] | [0.5, 0.06, 0.8] | [0, 15, 0] | oui | `blue` | Membrane bleue plus basse et plus en arrière que la voile, visible entre les bords beige. |
| 20 | `wing_arm` | Bord d'aile | ailes | `wing_sail` | box | — | [0.55, 0.14, 1.25] | [0.06, 0.1, 1.3] | [0, 15, 0] | oui | `beige` | Bord d'attaque fin qui va de l'épaule jusqu'à la pointe de l'aile. |
| 21 | `wing_low` | Base d'aile | ailes | `wing_sail` | box | — | [0.6, 0.14, 0.62] | [0.7, 0.08, 0.3] | [0, 15, 0] | oui | `beige` | Bande basse beige qui relie la voile au flanc, copie miroir. |
| 22 | `wing_hand` | Articulation d'aile | ailes | `body_core` | ico | subdiv=1 | [0.78, 0.02, 0.6] | [0.2, 0.2, 0.2] | [0, 0, 0] | oui | `white` | Petite boule blanche à la racine de l'aile, copie miroir. |
| 23 | `spine_1` | Épine dorsale 1 | pelage | `body_core` | cone | sides=4 | [0, 0.2, 1.42] | [0.22, 0.22, 0.36] | [-15, 0, 0] | non | `red_dark` | Épine pyramidale rouge sombre, pointe vers le haut et légèrement vers l'arrière. |
| 24 | `spine_2` | Épine dorsale 2 | pelage | `body_core` | cone | sides=4 | [0, 0.6, 1.32] | [0.2, 0.2, 0.3] | [-25, 0, 0] | non | `red_dark` | Épine plus petite, derrière la première. |
| 25 | `spine_3` | Épine dorsale 3 | pelage | `body_core` | cone | sides=4 | [0, 0.4, 1.4] | [0.18, 0.18, 0.26] | [-20, 0, 0] | non | `red_dark` | Épine intermédiaire entre les deux autres, alignée sur l'axe X=0. |
| 26 | `fl_leg` | Patte avant | pattes | `body_core` | box | taper=0.85 | [0.3, -0.3, 0.3] | [0.28, 0.32, 0.5] | [0, 0, 0] | oui | `red` | Patte avant courte, légèrement conique (haut plus fin), descend du poitrail au sol ; copie miroir. |
| 27 | `fl_paw` | Mitaine avant | pattes | `fl_leg` | ico | subdiv=1 | [0.3, -0.4, 0.12] | [0.36, 0.44, 0.26] | [0, 0, 0] | oui | `white` | Mitaine blanche arrondie et facettée, dépasse vers l'avant (-Y) ; copie miroir. |
| 28 | `fl_claw` | Griffe avant | pattes | `fl_paw` | cone | sides=4 | [0.3, -0.66, 0.1] | [0.07, 0.07, 0.16] | [90, 0, 0] | oui | `white` | Petite griffe blanche pointant vers l'avant (-Y), rot [90,0,0] ; copie miroir. |
| 29 | `rl_leg` | Patte arrière | pattes | `body_core` | box | taper=0.85 | [0.36, 0.35, 0.28] | [0.34, 0.42, 0.5] | [0, 0, 0] | oui | `red` | Patte arrière trapue, légèrement plus courte que l'avant ; copie miroir. |
| 30 | `rl_paw` | Pied arrière | pattes | `rl_leg` | box | — | [0.36, 0.2, 0.1] | [0.38, 0.4, 0.2] | [0, 0, 0] | oui | `white` | Pied blanc plat posé au sol, copie miroir. |
| 31 | `rl_claw` | Griffe arrière | pattes | `rl_paw` | cone | sides=4 | [0.36, -0.04, 0.08] | [0.06, 0.06, 0.12] | [90, 0, 0] | oui | `white` | Griffe blanche pointant vers -Y, copie miroir. |
| 32 | `tail` | Queue | queue | `body_core` | cone | sides=5 | [0, 0.85, 0.75] | [0.2, 0.2, 0.85] | [-65, 0, 0] | non | `red` | Queue courte conique à 5 côtés, inclinée de -65° pour remonter vers l'arrière (déduite). |
| 33 | `tail_tip` | Pointe de queue | queue | `tail` | cone | sides=4 | [0, 1.26, 0.98] | [0.08, 0.08, 0.22] | [-65, 0, 0] | non | `beige` | Petite pointe beige au bout de la queue (déduite). |

## 6. Étapes de construction (dans l'ordre)
1. Préparer la scène : unités métriques, grille 0.5 m, caméra orthographique Front (Num1). Créer une collection `monster_30_dragonnet_rouge_ailes_beige`. Importer `reference.jpg` comme image de fond (Front) uniquement pour contrôle visuel. Créer les 7 matériaux de la palette (`mat_red`, `mat_red_dark`, `mat_white`, `mat_beige`, `mat_blue`, `mat_eye_gold`, `mat_ink`) avant tout objet.
2. Créer `body_core` (icosphère subdiv 1, mise à l'échelle 0.8×1.0×0.65, centre (0,0.1,0.8)). Appliquer l'échelle (Ctrl+A), shading **Flat**. C'est la racine : tous les autres objets seront parentés (Ctrl+P, Keep Transform) à leur `parent` du tableau.
3. Construire le poitrail : `chest` (icosphère, 0.66×0.55×0.62 à (0,-0.32,0.9)) puis `belly` (icosphère blanche 0.44×0.36×0.48, à (0,-0.42,0.72)) pour le plastron ; `collar` (boîte blanche rot [25,0,0]) fermé la base du cou.
4. Construire le cou : `neck` (boîte rot [25,0,0], taper 0.9, à (0,-0.55,1.25)), puis les plis blancs `ruff` (triprism sous la gorge) et `ruff_side` (triprism latéral, copie miroir).
5. Construire la tête : `head` (icosphère subdiv 1, 0.5×0.5×0.42 à (0,-0.66,1.58)), puis `snout` (boîte taper 0.8, vers -Y), `jaw` (boîte blanche rot [10,0,0]) et `mouth` (plaque rouge sombre entre museau et mâchoire).
6. Dents et crête : `fang` (cône 4 côtés rot [180,0,0], pointe vers le bas, copie miroir) et `crest` (triprism blanc qui relie les deux cornes sur le front).
7. Cornes : `horn` (cône 4 côtés blanc, rot [-10,0,12], copie miroir), qui dépasse de la tête d'environ 0.2 m vers le haut.
8. Yeux : `eye` (boîte dorée émissive-brillante 0.1×0.04×0.08, rot [0,12,0], copie miroir), `pupil` (petite boîte noire au centre de l'œil) et `brow` (arcade rouge sombre rot [0,10,-15], copie miroir).
9. Ailes : `wing_sail` (triprism beige 0.8×0.12×1.4, rot [0,15,0], copie miroir), puis `wing_membrane` (triprism bleu plus bas et plus arrière), `wing_arm` (bord beige fin sur la voile) et `wing_low` (bande beige basse).
10. Articulations d'aile : `wing_hand` (petite icosphère blanche 0.2 m à la racine de chaque aile, copie miroir) pour marquer l'attache sur le flanc.
11. Épines dorsales : `spine_1`, `spine_2`, `spine_3` (cônes 4 côtés rouge sombre, pointe vers le haut et l'arrière, de plus en plus petits).
12. Pattes avant : `fl_leg` (boîte taper 0.85 à x=±0.3, y=-0.3), `fl_paw` (icosphère blanche 0.36×0.44×0.26 qui dépasse vers -Y) puis `fl_claw` (cône blanc rot [90,0,0]). Toujours créer le côté +X puis la copie miroir.
13. Pattes arrière : `rl_leg` (boîte taper 0.85 à x=±0.36, y=0.35), `rl_paw` (boîte blanche plate posée au sol) et `rl_claw` (cône blanc rot [90,0,0]). Vérifier que les 4 pieds touchent exactement z=0.
14. Queue : `tail` (cône 5 côtés rouge, rot [-65,0,0], parenté à `body_core`) puis `tail_tip` (petit cône beige au bout, parenté à `tail`).
15. Contrôle d'ensemble : comparer Front, Profil gauche et Dessus à la capture (superposer les vues), vérifier shading Flat, appliquer échelles/rotations (Ctrl+A), vérifier les normales (Shift+N) et nommer chaque objet exactement par son id (suffixe `.L`/`.R` pour les miroirs) en respectant la colonne parent.

## 7. Contraintes et règles à respecter
- Style low-poly facetté : ombrage Flat partout, aucun modificateur Subdivision, aucun Smooth shading, aucune texture image.
- Toutes les formes sont composées des 10 primitives de `primitives.py` (ico, box, cone, cylinder, pyramid, crystal, wedge, triprism, torus, octa) : ne pas sculpter, ne pas ajouter de détails au-delà de la liste.
- Le monstre regarde vers -Y, centré en X=0, pieds posés exactement sur z=0 ; symétrie parfaite en X pour toutes les pièces marquées `mirror_x`.
- Respecter les couleurs hex de la palette à l'identique ; un matériau par couleur, partagé entre tous les objets.
- Les ailes restent beige sur la voile et bleues sur la membrane : la membrane ne doit jamais dépasser de plus de 0.1 m du bord beige.
- Les pattes avant se terminent par des mitaines blanches plus larges (0.36 m) que les pattes (0.28 m) ; les pieds arrière sont plats et blancs.
- La tête fait environ 0.5 m de large ; les cornes dépassent d'environ 0.2 m au-dessus du crâne, le sommet de la crête ≈ 1.9 m.
- Les pièces se chevauchent volontairement (pas d'espace visible entre cou, tête et poitrail) ; aucune géométrie n'est détachée du parent sans raison.
- Budget : ≤ 1200 triangles au total ; une icosphère = subdiv 1 maximum.
- Chaque objet porte le nom de son `id` de pièce ; hiérarchie conforme à la colonne `parent`.
- Les épines et griffes sont des cônes 4 ou 5 côtés (pyramides) ; aucune pièce ne dépasse sous le sol.

## 8. Pose, rig et animation
- **Pose de référence (celle de la capture)** : Pose neutre statique, dragon posé sur ses quatre pattes, face caméra en trois-quarts, ailes dressées en V, tête légèrement baissée vers -Y.
- **Idle** : Respiration : poitrail (`chest`) ±2 % en Z sur 1.6 s ; tête (`head`) oscille ±3° en Z ; ailes (`wing_sail`) battent doucement ±4° en rotation Y.
- **Attaque / action** : Mâchoire (`jaw`) s'ouvre à +25° en 0.15 s, tête en avant de 0.2 m, ailes se déploient de +10° en Y, cornes en avant.

## 9. Éléments flottants et effets visuels
- Aucun objet flottant. Option VFX (moteur de jeu, pas Blender) : petites étincelles dorées autour des ailes lors de l'attaque.

## 10. Pièges fréquents
- Oublier que `size` est donné AVANT rotation : ne pas échanger X/Z après avoir tourné un cône (rot [90,0,0] pour pointer vers -Y).
- Copies miroir : ne pas simplement mettre l'échelle X à -1 sans recalculer les normales ; utiliser la formule rot = [rx,-ry,-rz].
- Les voiles triangulaires ont leur base selon X : pour une aile dressée, garder la pointe vers +Z et tourner seulement de 15° sur Y.
- Ne pas lisser les icosphères : le côté facetté est l'identité visuelle du modèle.

## 11. Checklist de validation (comparer au rendu Front / Profil / Dessus de la fiche)
- [ ] Vue Front : tête rouge centrale avec deux cornes blanches, col et poitrail blancs, deux ailes beige symétriques.
- [ ] Vue Front : les mitaines avant sont blanches, plus larges que les pattes, posées au sol.
- [ ] Vue Profil : la tête est la partie la plus avancée (-Y), la queue la plus reculée et relevée.
- [ ] Vue Dessus : ailes en V ouvertes à environ ±15°, membrane bleue visible derrière le bord beige.
- [ ] Les 4 pieds touchent z=0 ; aucune pièce n'est sous le sol.
- [ ] Palette identique à la fiche (7 matériaux, 1 émissif-brillant pour les yeux).
- [ ] Shading Flat, 0 modificateur, ≤ 1200 triangles, noms d'objets = ids.
- [ ] Vue 3/4 : les deux mitaines blanches avant et les deux pieds arrière sont visibles et symétriques.
- [ ] Vue Front : les épines dorsales ne dépassent pas la ligne du dos au-delà de 0.2 m.
