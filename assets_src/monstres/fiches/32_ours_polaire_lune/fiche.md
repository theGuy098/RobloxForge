# Fiche 32 — Ours polaire croissant de lune

![fiche](fiche.png)

> Source : capture `reference.jpg` (modèle low-poly style Roblox). Données machine : `spec.json` (mêmes valeurs que ce document).

## 1. Identité
- **Slug** : `ours_polaire_lune`   **Catégorie** : quadrupede
- **Résumé** : Gros ours polaire trapu, fourrure blanche sur le dessus et les épaules, poitrail et pattes bleu clair, pieds, museau et oreilles bleu marine. Croissant de lune cyan sur le front, yeux cyan lumineux, bande cyan sur l'épaule, griffes blanches (3 par patte).
- **Budget polygones** : ~1500 triangles cible ; ~1236 triangles avec les primitives de la liste (28 pièces)

## 2. Repère, échelle et conventions
- Unités Blender = mètres. Origine = centre du monstre **au sol** (plan z=0). Le monstre **regarde vers -Y** (vue Front Num1 = on voit son visage).
- X = droite (vue de face), Y = profondeur (avant = -Y), Z = haut. `pos` = centre de la pièce en coordonnées **monde** ; `size` = dimensions de la boîte englobante (X,Y,Z locaux) **avant** rotation ; `rot` = Euler XYZ en degrés (ordre Blender XYZ) autour du centre de la pièce.
- `mirror_x: true` ⇒ créer aussi la copie miroir (x → -x ; rot = [rx, -ry, -rz]) : ne PAS la modéliser à la main.
- Dimensions déclarées : L(X) 2.00 × P(Y) 2.30 × H(Z) 1.80 m — mesurées sur les pièces : 2.13 × 2.76 × 1.77 m (z min 0.00).
- Primitives (définies dans `primitives.py` du zip) : box, ico (icosphère facettée, `subdiv` 0 ou 1), cone/cylinder/crystal (`sides`), pyramid, wedge (rampe), triprism (triangle extrudé : épines/plumes/ailerons), octa, torus (`ring_ratio`). `taper` = échelle XY du haut relatif au bas (z local +). Ombrage plat, pas de lissage, pas de subsurf.

## 3. Silhouette par vue
- **Face (Num1)** : Tête large posée sur un dos bombé ; le museau bleu marine dépasse sous le front blanc ; épaules blanches en plaques qui débordent sur les côtés ; deux oreilles hexagonales bleu marine dressées sur le crâne ; pattes avant bleu clair terminées par des pieds bleu marine larges, dont trois griffes blanches pointent vers l'avant.
- **Profil gauche (Ctrl+Num3, tête à droite)** : Corps allongé et bas, dos en trois lobes blancs successifs (épaules, milieu, croupe), tête légèrement avancée par rapport au poitrail, pattes avant verticales à peine tapées, pattes arrière en retrait ; le pied arrière dépasse vers l'avant avec ses griffes blanches. Queue courte blanche (déduite).
- **Dos (Ctrl+Num1)** : Masse blanche arrondie en trois lobes alignés, plaques d'épaules symétriques débordant vers l'extérieur, croupe blanche, petite queue blanche relevée (déduite, non visible sur la capture). Les oreilles bleu marine sont visibles sur le crâne.
- **Dessus (Num7)** : Ovale large et trapu : corps bleu clair/blanc entouré des plaques d'épaules, tête blanche au centre avant avec museau bleu marine qui sort vers -Y, croissant cyan au front, deux oreilles arrondies de chaque côté du crâne ; les 4 pieds bleu marine débordent aux 4 coins.

## 4. Palette & matériaux
| id | nom | hex | finition | usage |
|---|---|---|---|---|
| `fur_white` | Blanc givré | `#F4F8FC` | matte | Crâne, dos, lobes de fourrure, plaques d'épaules |
| `fur_ice` | Bleu glace | `#A9DDF5` | matte | Poitrail, ventre, pattes avant et arrière |
| `bear_navy` | Bleu marine | `#2C4C94` | matte | Pieds, museau, mâchoire, oreilles |
| `navy_deep` | Bleu nuit | `#1F2F63` | matte | Truffe, sourcils, contours des yeux |
| `cyan_glow` | Cyan lumineux | `#35E6F2` | emissive | Croissant de lune, yeux, bande d'épaule |
| `claw_white` | Blanc griffe | `#FFFFFF` | matte | Griffes des 4 pattes |

Règles matériaux : un matériau Principled par id de palette (nom `mat_<id>`), Base Color = hex (en sRGB), Roughness 0.85 (matte) / 0.35 (glossy) / 0.25 + Metallic 0.8 (metal), `emissive` = Emission même couleur, strength 2.0. Aucune texture image, aucun vertex color.

## 5. Pièces (ordre = ordre de construction ; parent avant enfant)
| # | id | nom | groupe | parent | primitive | opts | pos (x,y,z) | size (x,y,z) | rot (deg) | miroir | couleur | détail |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | `body_core` | Corps central | corps | — | ico | subdiv=1 | [0, 0.1, 0.95] | [1.3, 1.3, 0.95] | [0, 0, 0] | non | `fur_white` | Masse blanche trapue, icosphère facettée aplatie : racine de toute la hiérarchie. |
| 2 | `belly` | Ventre | corps | `body_core` | ico | subdiv=1 | [0, 0.1, 0.6] | [1.1, 1.1, 0.55] | [0, 0, 0] | non | `fur_ice` | Ventre bleu clair sous la masse blanche ; il ressort entre les pattes. |
| 3 | `chest` | Poitrail | corps | `body_core` | ico | subdiv=1 | [0, -0.5, 0.7] | [1, 0.8, 0.7] | [0, 0, 0] | non | `fur_ice` | Poitrail bleu clair qui avance vers -Y sous la tête. |
| 4 | `rump` | Croupe | corps | `body_core` | ico | subdiv=1 | [0, 0.65, 0.85] | [1.2, 0.8, 0.8] | [0, 0, 0] | non | `fur_white` | Croupe blanche arrondie, légèrement plus basse que le dos. |
| 5 | `fluff_1` | Lobe de fourrure avant | pelage | `body_core` | ico | subdiv=1 | [0, 0, 1.3] | [0.9, 0.8, 0.5] | [0, 0, 0] | non | `fur_white` | Premier lobe blanc du dos, entre le cou et le milieu du dos (déduit pour la vue de dos). |
| 6 | `fluff_2` | Lobe de fourrure arrière | pelage | `body_core` | ico | subdiv=1 | [0, 0.6, 1.25] | [0.9, 0.6, 0.45] | [0, 0, 0] | non | `fur_white` | Second lobe blanc, décalé vers la croupe ; les trois lobes forment la bosse du dos. |
| 7 | `shoulder_ball` | Épaule | pelage | `body_core` | ico | subdiv=1 | [0.6, -0.2, 1.05] | [0.6, 0.7, 0.6] | [0, 0, 0] | oui | `fur_white` | Masse d'épaule blanche qui déborde du corps (copie miroir à gauche). |
| 8 | `shoulder_plate` | Plaque d'épaule | pelage | `body_core` | box | — | [0.72, -0.1, 0.95] | [0.36, 0.9, 0.5] | [0, 0, -12] | oui | `fur_white` | Plaque blanche en pan incliné qui descend du dos sur le flanc (miroir à gauche). |
| 9 | `shoulder_stripe` | Bande cyan d'épaule | pelage | `shoulder_plate` | box | — | [0.92, -0.2, 1] | [0.06, 0.55, 0.2] | [0, 0, -25] | oui | `cyan_glow` | Fine bande émissive cyan, inclinée sur la plaque, longue d'environ 60 % de la plaque (miroir). |
| 10 | `tail_stub` | Queue | corps | `rump` | cone | sides=5 | [0, 1.1, 0.95] | [0.22, 0.22, 0.4] | [-90, 0, 0] | non | `fur_white` | Petite queue blanche pointée vers +Y (non visible sur la capture, déduite). |
| 11 | `head_c` | Tête | tete | `body_core` | ico | subdiv=1 | [0, -0.9, 1.3] | [0.9, 0.8, 0.75] | [0, 0, 0] | non | `fur_white` | Crâne blanc, large et un peu plus haut que la largeur du poitrail ; icosphère facettée. |
| 12 | `jaw_navy` | Mâchoire bleu marine | tete | `head_c` | box | — | [0, -1, 1] | [0.8, 0.5, 0.3] | [0, 0, 0] | non | `bear_navy` | Bas du visage bleu marine : joues et mâchoire forment un bloc sous le museau. |
| 13 | `muzzle` | Museau | tete | `head_c` | box | taper=0.9 | [0, -1.2, 1.05] | [0.5, 0.4, 0.36] | [0, 0, 0] | non | `bear_navy` | Museau bleu marine en tronc de pyramide, légèrement rétréci vers l'avant. |
| 14 | `nose` | Truffe | tete | `muzzle` | box | — | [0, -1.42, 1.15] | [0.2, 0.08, 0.12] | [0, 0, 0] | non | `navy_deep` | Truffe bleu nuit, épaisse de 8 cm, posée sur le bout du museau. |
| 15 | `brow_dark` | Sourcil bleu nuit | tete | `head_c` | box | — | [0.22, -1.12, 1.42] | [0.24, 0.07, 0.1] | [0, 12, -8] | oui | `navy_deep` | Bande bleu nuit au-dessus de l'œil, légèrement inclinée vers l'intérieur (miroir à gauche). |
| 16 | `eye` | Œil cyan | tete | `head_c` | box | — | [0.2, -1.22, 1.3] | [0.16, 0.05, 0.12] | [0, 12, 0] | oui | `cyan_glow` | Œil cyan émissif en fente, incliné de 12° vers l'intérieur (miroir à gauche). |
| 17 | `moon` | Croissant de lune | tete | `head_c` | torus | sides=12, ring_ratio=0.22 | [0, -1.2, 1.52] | [0.32, 0.32, 0.06] | [90, 0, 0] | non | `cyan_glow` | Marque cyan émissive sur le front, centrée sur l'axe X=0 ; approximée par un anneau fin (un vrai croissant demanderait un masque). |
| 18 | `ear` | Oreille | tete | `head_c` | cylinder | sides=6 | [0.32, -0.85, 1.7] | [0.26, 0.24, 0.14] | [0, 0, 0] | oui | `bear_navy` | Oreille ronde à 6 côtés, bleu marine, posée sur le crâne (miroir à gauche). |
| 19 | `fl_leg` | Patte avant | pattes | `body_core` | box | taper=0.85 | [0.55, -0.45, 0.3] | [0.5, 0.55, 0.6] | [0, 0, 0] | oui | `fur_ice` | Patte bleu clair, légèrement plus fine en haut (taper 0.85), descend jusqu'au sol (miroir à gauche). |
| 20 | `fl_paw` | Pied avant | pattes | `fl_leg` | box | — | [0.55, -0.6, 0.14] | [0.6, 0.75, 0.28] | [0, 0, 0] | oui | `bear_navy` | Gros pied bleu marine, large et plat, qui dépasse vers l'avant (-Y) (miroir à gauche). |
| 21 | `fl_claw_in` | Griffe avant interne | pattes | `fl_paw` | cone | sides=5 | [0.36, -1.04, 0.12] | [0.12, 0.12, 0.28] | [120, 0, 0] | oui | `claw_white` | Griffe blanche, pointe vers l'avant et un peu vers le bas (rot X=120). |
| 22 | `fl_claw_mid` | Griffe avant centrale | pattes | `fl_paw` | cone | sides=5 | [0.55, -1.08, 0.12] | [0.13, 0.13, 0.32] | [120, 0, 0] | oui | `claw_white` | Griffe centrale, la plus longue (0.32 contre 0.28 pour les autres), rot X=120. |
| 23 | `fl_claw_out` | Griffe avant externe | pattes | `fl_paw` | cone | sides=5 | [0.74, -1.04, 0.12] | [0.12, 0.12, 0.28] | [120, 0, 0] | oui | `claw_white` | Griffe externe, même angle que l'interne. |
| 24 | `rl_leg` | Patte arrière | pattes | `rump` | box | taper=0.85 | [0.5, 0.7, 0.3] | [0.5, 0.55, 0.6] | [0, 0, 0] | oui | `fur_ice` | Patte arrière bleu clair, taper 0.85, en retrait par rapport aux pattes avant (miroir à gauche). |
| 25 | `rl_paw` | Pied arrière | pattes | `rl_leg` | box | — | [0.5, 0.55, 0.14] | [0.6, 0.65, 0.28] | [0, 0, 0] | oui | `bear_navy` | Pied arrière bleu marine, plat, sa face avant affleure à y ≈ 0.22 (miroir à gauche). |
| 26 | `rl_claw_in` | Griffe arrière interne | pattes | `rl_paw` | cone | sides=5 | [0.36, 0.12, 0.12] | [0.11, 0.11, 0.24] | [90, 0, 0] | oui | `claw_white` | Griffe blanche dépassant vers -Y (rot X=90). |
| 27 | `rl_claw_mid` | Griffe arrière centrale | pattes | `rl_paw` | cone | sides=5 | [0.5, 0.12, 0.12] | [0.12, 0.12, 0.27] | [90, 0, 0] | oui | `claw_white` | Griffe arrière centrale, légèrement plus longue que les deux autres. |
| 28 | `rl_claw_out` | Griffe arrière externe | pattes | `rl_paw` | cone | sides=5 | [0.64, 0.12, 0.12] | [0.11, 0.11, 0.24] | [90, 0, 0] | oui | `claw_white` | Griffe blanche externe, rot X=90. |

## 6. Étapes de construction (dans l'ordre)
1. Préparer la scène : unités métriques, grille 0.1 m, caméra orthographique Front (Num1). Créer une collection `monster_32_ours_polaire_lune`. Importer `reference.jpg` en image de fond (Front) uniquement pour le contrôle visuel. Créer les 6 matériaux de la palette (`mat_fur_white`, `mat_fur_ice`, `mat_bear_navy`, `mat_navy_deep`, `mat_cyan_glow`, `mat_claw_white`) avant tout objet.
2. Créer `body_core` (icosphère subdiv 1, mise à l'échelle 1.3×1.3×0.95, centre (0,0.1,0.95)). Appliquer l'échelle (Ctrl+A), shading **Flat**. C'est la racine : tous les autres objets sont parentés (Ctrl+P, Keep Transform) à leur `parent` du tableau.
3. Créer `belly` (icosphère, bleu clair, centre (0,0.1,0.6)) puis `chest` (icosphère bleu clair, avance vers -Y, centre (0,-0.5,0.7)). Les deux se chevauchent volontairement avec `body_core` pour ne laisser aucun vide visible.
4. Créer `rump` (icosphère blanche, centre (0,0.65,0.85)), puis les lobes du dos `fluff_1` (centre (0,0,1.3)) et `fluff_2` (centre (0,0.6,1.25)), icosphères blanches plus petites qui gonflent la ligne du dos.
5. Poser les épaules : `shoulder_ball` (icosphère blanche à x=+0.6, centre (0.6,-0.2,1.05)) puis `shoulder_plate` (boîte blanche à x=+0.72, rot Z=-12°) ; créer la copie miroir X en utilisant la formule de `fiche.md` (rot = [rx,-ry,-rz]).
6. Ajouter `shoulder_stripe` (boîte fine 0.06×0.55×0.2, émissive `mat_cyan_glow`, rot Z=-25°) collée sur la face externe de `shoulder_plate`, puis sa copie miroir. Elle sert de repère visuel : sa longueur vaut environ 60 % de la plaque.
7. Créer `tail_stub` (cône 5 côtés blanc, rot [-90,0,0] : pointe vers +Y) à l'arrière de `rump`. Précision : la queue est déduite, car la capture ne la montre pas.
8. Construire la tête : `head_c` (icosphère blanche 0.9×0.8×0.75 à (0,-0.9,1.3)) en tant que pièce de référence du visage. Vérifier que le sommet du crâne est à z≈1.68 et que le front est à y≈-1.3.
9. Ajouter le bas du visage : `jaw_navy` (boîte bleu marine 0.8×0.5×0.3 à (0,-1.0,1.0)), puis `muzzle` (boîte bleu marine taper 0.9 à (0,-1.2,1.05)) et `nose` (petite boîte bleu nuit 0.2×0.08×0.12 au bout du museau, enfant de `muzzle`).
10. Poser les sourcils et les yeux : `brow_dark` (boîte bleu nuit, rot [0,12,-8], miroir), `eye` (boîte cyan émissive 0.16×0.05×0.12 à x=±0.2, rot Z=12°, miroir). Les sourcils doivent couvrir le haut de chaque œil.
11. Marquer le front : `moon` (tore cyan émissif, ring_ratio 0.22, 12 côtés, rot [90,0,0], centre (0,-1.2,1.52)). Il est approximé par un anneau, ce qui suffit pour la capture. Puis `ear` (cylindre 6 côtés bleu marine à x=±0.32, z=1.7) sur le crâne.
12. Construire les pattes avant : `fl_leg` (boîte bleu clair taper 0.85 à x=±0.55, z 0→0.9), puis `fl_paw` (boîte bleu marine plate 0.6×0.75×0.28 qui dépasse vers -Y). Toujours créer le côté +X d'abord, puis la copie miroir.
13. Poser les griffes avant : `fl_claw_in` (x=±0.36), `fl_claw_mid` (x=±0.55, la plus longue, 0.32) et `fl_claw_out` (x=±0.74), cônes 5 côtés blancs, rot [120,0,0] pour pointer vers l'avant et un peu vers le bas. Elles sont enfants de `fl_paw`.
14. Construire les pattes arrière : `rl_leg` (boîte bleu clair taper 0.85 à x=±0.5, y=0.7), puis `rl_paw` (boîte bleu marine plate à x=±0.5, y=0.55). Vérifier que les 4 pieds touchent exactement z=0.
15. Poser les griffes arrière : `rl_claw_in` (x=±0.36), `rl_claw_mid` (x=±0.5, légèrement plus longue) et `rl_claw_out` (x=±0.64), cônes 5 côtés blancs, rot [90,0,0] ; elles dépassent de la face avant de `rl_paw`.
16. Contrôle d'ensemble : comparer Front, Profil gauche, Dessus et Dos à la capture ; vérifier que tous les objets sont en shading Flat, appliquer échelles et rotations (Ctrl+A), vérifier les normales (Shift+N), nommer chaque objet exactement par son id (suffixe `.L`/`.R` pour les miroirs) et hiérarchiser selon la colonne parent.

## 7. Contraintes et règles à respecter
- Style low-poly facetté : ombrage Flat partout, aucun modificateur Subdivision, aucun Smooth shading, aucune texture image.
- Toutes les formes sont composées des 10 primitives de `primitives.py` (ico, box, cone, cylinder, pyramid, crystal, wedge, triprism, torus, octa) : ne pas sculpter, ne rien ajouter au-delà de cette liste.
- Le monstre regarde vers -Y, centré en X=0, pieds posés exactement sur z=0 ; symétrie parfaite en X pour toutes les pièces marquées `mirror_x`.
- Respecter les couleurs hex de la palette à l'identique ; un matériau par couleur, partagé entre tous les objets.
- Les éléments `emissive` (croissant, yeux, bande d'épaule) utilisent Emission (strength 2.0), pas de lumière de scène.
- Les deux pattes avant et les deux pattes arrière sont de même taille et de même couleur : seul leur placement change (avant en y≈-0.6, arrière en y≈0.55).
- Les pieds bleu marine dépassent toujours de la patte bleu clair ; les pattes bleu clair ne doivent jamais être plus foncées que le poitrail.
- Budget : ≤ 1500 triangles au total ; une icosphère = subdiv 1 maximum.
- Chaque objet porte le nom de son `id` de pièce ; hiérarchie conforme à la colonne `parent`.
- Les pièces se chevauchent volontairement (pas d'espace visible entre cou, tête et poitrail) ; aucune géométrie n'est détachée du parent sans raison.
- Les griffes sont des cônes 5 côtés blancs, pas de dents séparées ni de crocs.
- Livrer le modèle avec origine au sol (0,0,0) et rotation/échelle appliquées (Ctrl+A) sur tous les objets.

## 8. Pose, rig et animation
- **Pose de référence (celle de la capture)** : Pose neutre statique face caméra, museau légèrement baissé, pattes avant écartées, griffes vers l'avant.
- **Idle** : Respiration : poitrail (`chest`) ±2 % en Z sur 1.6 s ; la tête (`head_c`) oscille ±3° en Z ; le croissant (`moon`) et les yeux (`eye`) pulsent très légèrement (emission 2→2.5).
- **Attaque / action** : `head_c` s'abaisse de 10° en X et avance de 0.2 m vers -Y, la mâchoire (`jaw_navy`) suit ; les griffes `fl_claw_mid` et `rl_claw_mid` pointent davantage vers le bas ; l'émission des yeux et de `shoulder_stripe` monte de 2 à 6.

## 9. Éléments flottants et effets visuels
- Aucun objet flottant. Option VFX (moteur de jeu, pas Blender) : petits éclats de givre cyan autour du croissant de lune.

## 10. Pièges fréquents
- Oublier que `size` est donné AVANT rotation : ne pas échanger X/Z après avoir tourné un cône (rot [120,0,0] ou [90,0,0] pour pointer vers l'avant).
- Copies miroir : ne pas simplement mettre l'échelle X à -1 sans recalculer les normales ; utiliser la formule rot = [rx,-ry,-rz].
- Le croissant de lune est approximé par un anneau : un vrai croissant (anneau partiellement masqué) n'est pas reproductible avec les 10 primitives.
- Ne pas lisser les icosphères : le côté facetté est l'identité visuelle du modèle.
- Ne pas confondre le bleu clair (poitrail, pattes) et le blanc (dos, plaques) : le bleu clair ne doit apparaître que sous le corps et sur les pattes.

## 11. Checklist de validation (comparer au rendu Front / Profil / Dessus de la fiche)
- [ ] Vue Front : tête centrale visible, oreilles bleu marine symétriques de chaque côté du crâne, croissant cyan centré sur X=0.
- [ ] Vue Front : yeux cyan symétriques, sourcils bleu nuit au-dessus, truffe bleu nuit au centre du museau.
- [ ] Vue Profil : tête légèrement en avant du poitrail, trois lobes blancs visibles sur le dos.
- [ ] Vue Dessus : plaques d'épaules blanches qui débordent, bande cyan visible sur chaque plaque.
- [ ] Les 4 pieds bleu marine touchent z=0 ; aucune pièce n'est sous le sol.
- [ ] Toutes les griffes sont blanches : 3 par pied avant, 3 par pied arrière.
- [ ] Palette identique à la fiche (6 matériaux, 3 émissifs : croissant, yeux, bande d'épaule).
- [ ] Shading Flat, 0 modificateur, ≤ 1500 triangles, noms d'objets = ids.
