# Fiche 24 — Loup étoile bleu

![fiche](fiche.png)

> Source : capture `reference.jpg` (modèle low-poly style Roblox). Données machine : `spec.json` (mêmes valeurs que ce document).

## 1. Identité
- **Slug** : `loup_etoile_bleu`   **Catégorie** : quadrupede
- **Résumé** : Loup-dragon bleu nuit sur quatre pattes, crinière et queue de cristaux cyan, museau et crête dorés, poitrail blanc glacé, pattes violettes, griffes crème et étoile lumineuse au bout de la queue.
- **Budget polygones** : ~1800 triangles cible ; ~1014 triangles avec les primitives de la liste (34 pièces)

## 2. Repère, échelle et conventions
- Unités Blender = mètres. Origine = centre du monstre **au sol** (plan z=0). Le monstre **regarde vers -Y** (vue Front Num1 = on voit son visage).
- X = droite (vue de face), Y = profondeur (avant = -Y), Z = haut. `pos` = centre de la pièce en coordonnées **monde** ; `size` = dimensions de la boîte englobante (X,Y,Z locaux) **avant** rotation ; `rot` = Euler XYZ en degrés (ordre Blender XYZ) autour du centre de la pièce.
- `mirror_x: true` ⇒ créer aussi la copie miroir (x → -x ; rot = [rx, -ry, -rz]) : ne PAS la modéliser à la main.
- Dimensions déclarées : L(X) 1.30 × P(Y) 3.70 × H(Z) 2.00 m — mesurées sur les pièces : 1.31 × 3.71 × 2.09 m (z min 0.00).
- Primitives (définies dans `primitives.py` du zip) : box, ico (icosphère facettée, `subdiv` 0 ou 1), cone/cylinder/crystal (`sides`), pyramid, wedge (rampe), triprism (triangle extrudé : épines/plumes/ailerons), octa, torus (`ring_ratio`). `taper` = échelle XY du haut relatif au bas (z local +). Ombrage plat, pas de lissage, pas de subsurf.

## 3. Silhouette par vue
- **Face (Num1)** : Tête large et allongée à gueule ouverte au centre, crinière de cristaux cyan en éventail derrière la tête, poitrail blanc glacé au centre, deux pattes avant écartées avec griffes crème.
- **Profil gauche (Ctrl+Num3, tête à droite)** : Profil de loup allongé : museau vers -Y, nuque relevée par une crinière de cristaux, dos incliné vers l'arrière, queue en éventail de cristaux relevée à l'arrière avec une étoile blanche au bout.
- **Dos (Ctrl+Num1)** : Dos bleu nuit barré d'une rangée de cristaux cyan qui s'élèvent du garrot jusqu'à la queue, deux épaules hérissées de cristaux symétriques, croupe violette, queue en éventail.
- **Dessus (Num7)** : Corps trapu en ovale allongé ; la tête et le museau dépassent vers -Y, la queue vers +Y ; crinière cyan visible de chaque côté du cou ; queue en éventail visible à l'arrière.

## 4. Palette & matériaux
| id | nom | hex | finition | usage |
|---|---|---|---|---|
| `body_dark` | Bleu nuit | `#262A6E` | matte | Corps, tête, cou, pattes avant |
| `body_blue` | Bleu roi | `#3A3BA8` | matte | Croupe, flancs, museau |
| `chest_ice` | Blanc glacé | `#D6EEF8` | glossy | Poitrail et bavette |
| `mane_cyan` | Cristal cyan | `#3FD3F0` | glossy | Crinière, épaules, queue de cristaux |
| `gold` | Or | `#E8B53A` | metal | Crête du museau, piquants de queue |
| `eye_gold` | Or lumineux | `#FFD35A` | emissive | Yeux |
| `paw_violet` | Violet | `#7A4FD0` | glossy | Pieds et flancs |
| `fang_cream` | Crème | `#F5EEDD` | matte | Crocs et griffes |
| `mouth_red` | Rose gueule | `#C2456A` | matte | Intérieur de la gueule |
| `star_white` | Étoile blanche | `#F4FBFF` | emissive | Étoile au bout de la queue |

Règles matériaux : un matériau Principled par id de palette (nom `mat_<id>`), Base Color = hex (en sRGB), Roughness 0.85 (matte) / 0.35 (glossy) / 0.25 + Metallic 0.8 (metal), `emissive` = Emission même couleur, strength 2.0. Aucune texture image, aucun vertex color.

## 5. Pièces (ordre = ordre de construction ; parent avant enfant)
| # | id | nom | groupe | parent | primitive | opts | pos (x,y,z) | size (x,y,z) | rot (deg) | miroir | couleur | détail |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | `body_core` | Corps central | corps | — | ico | subdiv=1 | [0, 0.2, 0.85] | [1.1, 1.5, 0.8] | [0, 0, 0] | non | `body_dark` | Masse centrale trapue, icosphère facettée aplatie : racine de toute la hiérarchie. |
| 2 | `chest` | Poitrail | corps | `body_core` | ico | subdiv=1 | [0, -0.4, 0.95] | [1, 0.8, 0.8] | [0, 0, 0] | non | `body_dark` | Poitrail large qui avance vers -Y et porte le cou, la bavette et les pattes avant. |
| 3 | `chest_bib` | Bavette glacée | corps | `chest` | ico | subdiv=1 | [0, -0.72, 0.8] | [0.6, 0.4, 0.75] | [0, 0, 0] | non | `chest_ice` | Plaque blanche glacée au centre du poitrail, légèrement en avant du poitrail. |
| 4 | `rump` | Croupe | corps | `body_core` | ico | subdiv=1 | [0, 0.7, 0.85] | [0.95, 0.7, 0.8] | [0, 0, 0] | non | `body_blue` | Croupe bleu roi plus claire pour casser le bleu nuit du corps. |
| 5 | `flank_plate` | Plaque de flanc | corps | `body_core` | triprism | — | [0.55, 0.15, 1] | [0.14, 0.9, 0.4] | [0, 0, 0] | oui | `paw_violet` | Lame violette en triangle sur le flanc, base vers le bas, pointe vers le haut (miroir). |
| 6 | `neck` | Cou | tete | `chest` | box | taper=0.9 | [0, -0.75, 1.35] | [0.5, 0.5, 0.6] | [25, 0, 0] | non | `body_dark` | Cou épais incliné vers l'avant (+25° sur X), relie le poitrail à la tête. |
| 7 | `head` | Tête | tete | `neck` | ico | subdiv=1 | [0, -1.05, 1.6] | [0.6, 0.7, 0.55] | [10, 0, 0] | non | `body_dark` | Crâne facetté, légèrement incliné vers le bas, porte le museau et la crinière. |
| 8 | `snout` | Museau | tete | `head` | box | taper=0.75 | [0, -1.5, 1.5] | [0.38, 0.55, 0.3] | [0, 0, 0] | non | `body_blue` | Museau long en tronc de pyramide, rétréci vers la pointe (-Y), bleu roi. |
| 9 | `mouth_red` | Intérieur de gueule | tete | `snout` | box | — | [0, -1.4, 1.36] | [0.3, 0.5, 0.06] | [0, 0, 0] | non | `mouth_red` | Plaque rose entre museau et mâchoire, visible gueule ouverte. |
| 10 | `jaw` | Mâchoire | tete | `head` | box | — | [0, -1.45, 1.22] | [0.34, 0.5, 0.1] | [15, 0, 0] | non | `body_dark` | Mâchoire inférieure basculée de +15° sur X (la pointe descend), gueule ouverte. |
| 11 | `fang_up` | Croc supérieur | tete | `snout` | cone | sides=4 | [0.12, -1.6, 1.36] | [0.05, 0.05, 0.14] | [180, 0, 0] | oui | `fang_cream` | Petit croc crème pointant vers le bas, pyramide à 4 côtés (miroir à gauche). |
| 12 | `fang_low` | Croc inférieur | tete | `jaw` | cone | sides=4 | [0.1, -1.6, 1.15] | [0.05, 0.05, 0.13] | [0, 0, 0] | oui | `fang_cream` | Croc crème pointant vers le haut, sur le bord de la mâchoire (miroir à gauche). |
| 13 | `eye_head` | Œil | tete | `head` | box | — | [0.22, -1.2, 1.68] | [0.14, 0.08, 0.1] | [0, 15, 0] | oui | `eye_gold` | Œil doré en fente, légèrement incliné vers l'intérieur (miroir à gauche). |
| 14 | `brow_gold` | Crête dorée du museau | tete | `head` | triprism | — | [0, -1.28, 1.78] | [0.14, 0.55, 0.22] | [0, 0, 0] | non | `gold` | Crête triangulaire dorée posée sur le front, pointe vers le haut, allongée vers l'avant (-Y). |
| 15 | `ear_head` | Oreille | tete | `head` | cone | sides=4 | [0.25, -0.85, 1.95] | [0.16, 0.14, 0.3] | [0, 15, 0] | oui | `body_dark` | Petite oreille pyramidale dressée, inclinée vers l'extérieur (miroir à gauche). |
| 16 | `mane_head` | Cristal de tête | cristaux | `head` | crystal | sides=6 | [0.3, -0.75, 1.72] | [0.22, 0.22, 0.5] | [-25, 20, 0] | oui | `mane_cyan` | Cristal hexagonal cyan, pointe vers le haut et l'arrière, posé sur le crâne (miroir à gauche). |
| 17 | `mane_neck` | Cristal de nuque | cristaux | `neck` | crystal | sides=6 | [0.35, -0.55, 1.5] | [0.28, 0.3, 0.72] | [-20, 25, 0] | oui | `mane_cyan` | Grand cristal de crinière qui s'éventaille vers l'arrière et vers l'extérieur (miroir à gauche). |
| 18 | `mane_neck_mid` | Cristal de garrot | cristaux | `body_core` | crystal | sides=6 | [0, -0.2, 1.7] | [0.26, 0.3, 0.7] | [-25, 0, 0] | non | `mane_cyan` | Cristal central du garrot, pointe vers l'arrière, dans l'axe du cou. |
| 19 | `shoulder_crystal` | Cristal d'épaule | cristaux | `chest` | crystal | sides=6 | [0.5, -0.2, 1.3] | [0.26, 0.26, 0.7] | [-15, 20, 0] | oui | `mane_cyan` | Cristal d'épaule incliné vers l'extérieur et l'arrière (miroir à gauche). |
| 20 | `spine_mid` | Cristal dorsal central | cristaux | `body_core` | crystal | sides=6 | [0, 0.55, 1.6] | [0.26, 0.26, 0.6] | [-25, 0, 0] | non | `mane_cyan` | Cristal dorsal central, dans l'axe du dos, pointe vers l'arrière. |
| 21 | `mane_back_1` | Cristal dorsal latéral | cristaux | `body_core` | crystal | sides=6 | [0.3, 0.2, 1.5] | [0.3, 0.3, 0.7] | [-25, 0, 0] | oui | `mane_cyan` | Cristal dorsal latéral, plus grand que le central, incliné vers l'arrière (miroir à gauche). |
| 22 | `mane_back_2` | Cristal de croupe | cristaux | `rump` | crystal | sides=6 | [0.3, 0.8, 1.45] | [0.28, 0.28, 0.6] | [-30, 10, 0] | oui | `mane_cyan` | Cristal de croupe incliné vers l'arrière, qui précède la queue (miroir à gauche). |
| 23 | `tail_base` | Base de queue | queue | `rump` | box | taper=0.8 | [0, 1.25, 1.25] | [0.28, 0.5, 0.28] | [-40, 0, 0] | non | `body_blue` | Base de queue relevée de -40° sur X, qui part de la croupe vers l'arrière et le haut. |
| 24 | `tail_tip` | Éventail de queue | queue | `tail_base` | crystal | sides=6 | [0, 1.6, 1.55] | [0.3, 0.3, 0.6] | [-55, 0, 0] | non | `mane_cyan` | Gros cristal cyan en éventail au bout de la base de queue, pointe vers l'arrière. |
| 25 | `tail_spike` | Piquant de queue | queue | `tail_base` | triprism | — | [0.22, 1.5, 1.35] | [0.12, 0.3, 0.22] | [-20, 30, 0] | oui | `gold` | Piquant doré triangulaire sur le côté de la queue (miroir à gauche). |
| 26 | `tail_star` | Étoile de queue | queue | `tail_tip` | octa | — | [0, 1.85, 1.8] | [0.3, 0.16, 0.3] | [0, 0, 0] | non | `star_white` | Octaèdre blanc émissif, étoile lumineuse plantée au bout de la queue. |
| 27 | `fl_leg` | Patte avant | pattes | `chest` | box | taper=0.85 | [0.4, -0.5, 0.35] | [0.32, 0.36, 0.7] | [0, 0, 0] | oui | `body_dark` | Patte avant fine légèrement conique, descend du poitrail au sol (miroir à gauche). |
| 28 | `fl_paw` | Pied avant | pattes | `fl_leg` | box | — | [0.4, -0.68, 0.1] | [0.36, 0.55, 0.2] | [0, 0, 0] | oui | `paw_violet` | Pied violet plat qui dépasse vers l'avant (-Y) (miroir à gauche). |
| 29 | `fl_claw_a` | Griffe avant interne | pattes | `fl_paw` | cone | sides=5 | [0.3, -1, 0.09] | [0.09, 0.09, 0.22] | [90, 0, 0] | oui | `fang_cream` | Griffe crème pointant vers l'avant (-Y), côté interne (miroir à gauche). |
| 30 | `fl_claw_b` | Griffe avant externe | pattes | `fl_paw` | cone | sides=5 | [0.5, -0.98, 0.09] | [0.09, 0.09, 0.22] | [90, 0, 0] | oui | `fang_cream` | Griffe crème externe, pointant vers l'avant (-Y) (miroir à gauche). |
| 31 | `rl_leg` | Patte arrière | pattes | `rump` | box | taper=0.85 | [0.42, 0.75, 0.35] | [0.36, 0.45, 0.7] | [0, 0, 0] | oui | `body_dark` | Patte arrière trapue, légèrement plus courte visuellement (miroir à gauche). |
| 32 | `rl_paw` | Pied arrière | pattes | `rl_leg` | box | — | [0.42, 0.6, 0.1] | [0.4, 0.6, 0.2] | [0, 0, 0] | oui | `paw_violet` | Pied arrière violet plat (miroir à gauche). |
| 33 | `rl_claw` | Griffe arrière centrale | pattes | `rl_paw` | cone | sides=5 | [0.42, 0.22, 0.09] | [0.1, 0.1, 0.22] | [90, 0, 0] | oui | `fang_cream` | Griffe crème centrale du pied arrière, pointant vers l'avant (-Y) (miroir à gauche). |
| 34 | `rl_claw_out` | Griffe arrière externe | pattes | `rl_paw` | cone | sides=5 | [0.6, 0.26, 0.09] | [0.09, 0.09, 0.2] | [90, 0, 0] | oui | `fang_cream` | Griffe crème externe du pied arrière, pointant vers l'avant (-Y) (miroir à gauche). |

## 6. Étapes de construction (dans l'ordre)
1. Préparer la scène : unités métriques, grille 0.5 m, caméra orthographique Front (Num1). Créer une collection `monster_24_loup_etoile_bleu`. Importer `reference.jpg` comme image de fond (Front) uniquement pour contrôle visuel. Créer les 10 matériaux de la palette (`mat_body_dark`, …) avant tout objet.
2. Créer `body_core` (icosphère subdiv 1, échelle 1.1×1.5×0.8, centre (0,0.2,0.85)). Appliquer l'échelle (Ctrl+A), shading Flat. C'est la racine : tous les autres objets seront parentés (Ctrl+P, Keep Transform) à leur `parent` du tableau.
3. Créer `chest` (icosphère 1.0×0.8×0.8 vers -Y) puis `chest_bib` (icosphère blanche glacée 0.6×0.4×0.75 posée devant le poitrail), et `rump` (icosphère bleu roi 0.95×0.7×0.8 à y=0.7).
4. Créer `flank_plate` (prisme triangulaire violet 0.14×0.9×0.4 à x=+0.55) puis sa copie miroir X en x=-0.55 avec la formule de `fiche.md` (rot = [rx,-ry,-rz]).
5. Construire le cou `neck` (boîte taper 0.9, rot [25,0,0], vers l'avant) puis la tête `head` (icosphère 0.6×0.7×0.55 à (0,-1.05,1.6), rot [10,0,0]).
6. Ajouter le museau `snout` (boîte taper 0.75, 0.38×0.55×0.3, bleu roi) et `mouth_red` (plaque rose entre museau et mâchoire). Ajouter `jaw` (boîte 0.34×0.5×0.1, rot [15,0,0] : la pointe descend).
7. Dents : `fang_up` (cône 4 côtés, rot [180,0,0], pointe vers le bas, miroir X) sur le museau et `fang_low` (cône 4 côtés pointe vers le haut, miroir X) sur la mâchoire.
8. Yeux et crête : `eye_head` (boîte dorée émissive 0.14×0.08×0.1, rot [0,15,0], miroir X) sur le front, puis `brow_gold` (prisme triangulaire doré 0.14×0.55×0.22 posé sur le front, pointe vers le haut).
9. Oreilles et cristal de tête : `ear_head` (cône 4 côtés dressé, rot [0,15,0], miroir X), puis `mane_head` (cristal cyan 0.22×0.22×0.5, rot [-25,20,0], miroir X) posé sur le crâne.
10. Crinière du cou : `mane_neck` (cristal cyan 0.28×0.3×0.72, rot [-20,25,0], miroir X) fixé sur le cou, `mane_neck_mid` (cristal central 0.26×0.3×0.7, rot [-25,0,0]) sur le garrot. Vérifier que les cristaux ne traversent pas la tête.
11. Crête d'épaule et dorsale : `shoulder_crystal` (cristal 0.26×0.26×0.7, rot [-15,20,0], miroir X) sur l'épaule, `spine_mid` (cristal central 0.26×0.26×0.6, rot [-25,0,0]) dans l'axe du dos, `mane_back_1` (cristal latéral 0.3×0.3×0.7, miroir X) plus grand que le central.
12. Cristal de croupe `mane_back_2` (cristal 0.28×0.28×0.6, rot [-30,10,0], miroir X) fixé sur la croupe, juste avant la queue.
13. Queue : `tail_base` (boîte taper 0.8, 0.28×0.5×0.28, rot [-40,0,0], pointe vers le haut et l'arrière) sur la croupe, puis `tail_tip` (gros cristal cyan 0.3×0.3×0.6, rot [-55,0,0]) au bout de la base.
14. Finitions de la queue : `tail_spike` (prisme doré 0.12×0.3×0.22, rot [-20,30,0], miroir X) sur le côté de la base, et `tail_star` (octaèdre blanc émissif 0.3×0.16×0.3) planté au bout de `tail_tip`.
15. Pattes avant : `fl_leg` (boîte taper 0.85, 0.32×0.36×0.9 à x=±0.4, mirror), `fl_paw` (boîte violette 0.36×0.55×0.2 qui dépasse vers -Y), puis les griffes `fl_claw_a` et `fl_claw_b` (cônes 5 côtés crème, rot [90,0,0], pointe vers -Y).
16. Pattes arrière : `rl_leg` (boîte taper 0.85, 0.36×0.45×0.9 à x=±0.42, y=0.75), `rl_paw` (boîte violette 0.4×0.6×0.2), puis `rl_claw` (griffe centrale crème, rot [90,0,0]) et `rl_claw_out` (griffe externe crème, miroir X). Vérifier que les 4 pieds touchent z=0.
17. Contrôle d'ensemble : comparer Front, Profil et Dessus à la capture (superposer les vues), vérifier que tout est en shading Flat, appliquer échelles et rotations (Ctrl+A), vérifier les normales (Shift+N), nommer chaque objet exactement par son id (suffixe `.L`/`.R` pour les miroirs) et hiérarchiser selon la colonne parent.

## 7. Contraintes et règles à respecter
- Style low-poly facetté : ombrage Flat partout, aucun modificateur Subdivision, aucun Smooth shading, aucune texture image.
- Toutes les formes sont composées des 10 primitives de `primitives.py` (ico, box, cone, cylinder, pyramid, crystal, wedge, triprism, torus, octa) : ne pas sculpter ni ajouter de détail hors liste.
- Le monstre regarde vers -Y, centré en X=0, pieds posés exactement sur z=0 ; symétrie parfaite en X pour toutes les pièces marquées `mirror_x`.
- Respecter les couleurs hex de la palette à l'identique ; un matériau par couleur, partagé entre tous les objets.
- Les éléments émissifs (yeux, étoile de queue) utilisent Emission (strength 2.0), pas de lumière de scène.
- Les cristaux cyan (`crystal`) sont toujours en matériau glossy ; la couleur cyan ne doit pas dépasser sur le corps bleu nuit.
- La tête est la plus haute après la crinière ; son sommet (crête dorée comprise) ≈ 1.9 m, le garrot ≈ 1.4 m.
- Les pièces se chevauchent volontairement (cou, tête et museau sans espace visible) ; aucune géométrie n'est détachée du parent sans raison.
- Budget : ≤ 1800 triangles au total ; une icosphère = subdiv 1 maximum.
- Chaque objet porte le nom de son `id` de pièce ; hiérarchie conforme à la colonne `parent`.
- Les griffes et crocs sont des cônes 4 ou 5 côtés crème ; les pieds sont violets et ne portent aucun cristal.

## 8. Pose, rig et animation
- **Pose de référence (celle de la capture)** : Pose statique de marche (trot figé) : patte avant gauche levée, museau tourné vers la caméra, queue relevée en éventail, crinière cyan dressée.
- **Idle** : Respiration : poitrail (`chest`) ±2 % en Z sur 1.6 s ; crinière (`mane_neck`, `mane_back_1`) en oscillation ±5° décalée de 0.2 s ; étoile (`tail_star`) qui tourne lentement sur Z.
- **Attaque / action** : Mâchoire (`jaw`) qui s'ouvre à +35° en 0.15 s, tête (`head`) projetée de 0.3 m vers -Y, cristaux de crinière dressés de 15°, yeux (`eye_head`) émissifs 2→6.

## 9. Éléments flottants et effets visuels
- Aucun objet flottant. Option VFX (moteur de jeu, pas Blender) : petites particules cyan qui se détachent des cristaux de la crinière.

## 10. Pièges fréquents
- Oublier que `size` est donné AVANT rotation : ne pas échanger X et Z après avoir tourné un cristal ou un cône (rot [90,0,0] pour pointer vers -Y).
- Copies miroir : ne pas simplement mettre l'échelle X à -1 sans recalculer les normales ; utiliser la formule rot = [rx,-ry,-rz].
- Ne pas lisser les icosphères : le côté facetté est l'identité visuelle du modèle.
- Ne pas confondre le cristal cyan (`mane_cyan`) et le bleu nuit du corps : les cristaux sont plus clairs et brillants, le corps reste sombre.
- Les cristaux centraux (`mane_neck_mid`, `spine_mid`) n'ont pas de miroir : un mirror_x sur x=0 double la pièce au même endroit.

## 11. Checklist de validation (comparer au rendu Front / Profil / Dessus de la fiche)
- [ ] Vue Front : la crinière cyan dépasse de chaque côté de la tête, symétrie parfaite en X.
- [ ] Vue Front : bavette blanche glacée centrée sur le poitrail, avec les deux pattes avant écartées.
- [ ] Vue Profil : le museau est la partie la plus avancée (-Y), la queue est la plus reculée (+Y) et relevée.
- [ ] Vue Dessus : crête dorée visible au milieu du front, cristaux dorsaux alignés sur l'axe X=0.
- [ ] Les 4 pieds touchent z=0 ; aucune pièce n'est sous le sol.
- [ ] Les griffes sont crème et pointent vers l'avant (-Y) ; les pieds sont violets.
- [ ] Palette identique à la fiche (10 matériaux, 2 émissifs : or et blanc).
- [ ] Shading Flat, 0 modificateur, ≤ 1800 triangles, noms d'objets = ids.
