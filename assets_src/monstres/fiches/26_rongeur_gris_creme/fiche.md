# Fiche 26 — Rongeur gris-crème

![fiche](fiche.png)

> Source : capture `reference.jpg` (modèle low-poly style Roblox). Données machine : `spec.json` (mêmes valeurs que ce document).

## 1. Identité
- **Slug** : `rongeur_gris_creme`   **Catégorie** : quadrupede
- **Résumé** : Petit rongeur crème au museau court, dos et tête couverts d'un gris-bleu, pattes et pieds bleu foncé, longues moustaches blanches fines et une queue rose qui dépasse de la croupe.
- **Budget polygones** : ~1200 triangles cible ; ~1314 triangles avec les primitives de la liste (28 pièces)

## 2. Repère, échelle et conventions
- Unités Blender = mètres. Origine = centre du monstre **au sol** (plan z=0). Le monstre **regarde vers -Y** (vue Front Num1 = on voit son visage).
- X = droite (vue de face), Y = profondeur (avant = -Y), Z = haut. `pos` = centre de la pièce en coordonnées **monde** ; `size` = dimensions de la boîte englobante (X,Y,Z locaux) **avant** rotation ; `rot` = Euler XYZ en degrés (ordre Blender XYZ) autour du centre de la pièce.
- `mirror_x: true` ⇒ créer aussi la copie miroir (x → -x ; rot = [rx, -ry, -rz]) : ne PAS la modéliser à la main.
- Dimensions déclarées : L(X) 0.85 × P(Y) 1.50 × H(Z) 1.00 m — mesurées sur les pièces : 0.84 × 1.41 × 0.99 m (z min 0.00).
- Primitives (définies dans `primitives.py` du zip) : box, ico (icosphère facettée, `subdiv` 0 ou 1), cone/cylinder/crystal (`sides`), pyramid, wedge (rampe), triprism (triangle extrudé : épines/plumes/ailerons), octa, torus (`ring_ratio`). `taper` = échelle XY du haut relatif au bas (z local +). Ombrage plat, pas de lissage, pas de subsurf.

## 3. Silhouette par vue
- **Face (Num1)** : Tête large et ronde avec une calotte gris-bleu sur le front, deux oreilles arrondies dressées sur les côtés de la calotte, museau court crème avec nez noir au centre, poitrail crème étroit et pattes avant courtes écartées ; moustaches blanches qui sortent des joues.
- **Profil gauche (Ctrl+Num3, tête à droite)** : Corps allongé et bas : tête avancée vers -Y et légèrement relevée, dos qui monte doucement jusqu'à la croupe, pattes courtes et pieds bleu foncé qui dépassent, queue rose relevée vers l'arrière-haut (non visible en totalité sur la capture, déduite).
- **Dos (Ctrl+Num1)** : Dos gris-bleu couvrant toute la largeur, du sommet de la tête jusqu'à la base de la queue ; les épaules et la croupe sont bleu-gris, les flancs crème sont visibles de part et d'autre. Pieds arrière bleu foncé visibles sous le corps (déduit).
- **Dessus (Num7)** : Forme ovale allongée : tête arrondie à l'avant, corps large au centre, croupe légèrement plus étroite ; calotte bleue au centre de la tête, oreilles en saillie sur les côtés, queue rose qui dépasse à l'arrière (déduit).

## 4. Palette & matériaux
| id | nom | hex | finition | usage |
|---|---|---|---|---|
| `cream` | Crème | `#F3E2BF` | matte | Corps, poitrail, tête, museau, pattes arrière |
| `blue_grey` | Gris-bleu | `#7074AD` | matte | Dos, calotte de la tête, croupe, épaules, cuisses |
| `paw_navy` | Bleu nuit | `#3D4280` | matte | Pattes avant, pieds, orteils |
| `rose` | Rose | `#D9456B` | matte | Queue |
| `ear_pink` | Rose pâle | `#E9B8A6` | matte | Intérieur des oreilles |
| `black` | Noir | `#1C1C26` | glossy | Nez, bouche, yeux |
| `white` | Blanc | `#F7F7F7` | emissive | Moustaches, reflet des yeux |

Règles matériaux : un matériau Principled par id de palette (nom `mat_<id>`), Base Color = hex (en sRGB), Roughness 0.85 (matte) / 0.35 (glossy) / 0.25 + Metallic 0.8 (metal), `emissive` = Emission même couleur, strength 2.0. Aucune texture image, aucun vertex color.

## 5. Pièces (ordre = ordre de construction ; parent avant enfant)
| # | id | nom | groupe | parent | primitive | opts | pos (x,y,z) | size (x,y,z) | rot (deg) | miroir | couleur | détail |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | `body` | Corps | corps | — | ico | subdiv=1 | [0, 0, 0.36] | [0.42, 0.6, 0.38] | [0, 0, 0] | non | `cream` | Masse centrale allongée, icosphère facettée aplatie ; racine de toute la hiérarchie. |
| 2 | `chest` | Poitrail | corps | `body` | ico | subdiv=1 | [0, -0.22, 0.36] | [0.36, 0.3, 0.34] | [0, 0, 0] | non | `cream` | Poitrail crème qui avance vers -Y et relie le corps à la tête. |
| 3 | `neck` | Cou | corps | `body` | ico | subdiv=1 | [0, -0.36, 0.5] | [0.3, 0.22, 0.26] | [0, 0, 0] | non | `cream` | Petit cou crème, relie la tête au poitrail sans trait visible. |
| 4 | `back_saddle` | Selle du dos | pelage | `body` | ico | subdiv=1 | [0, 0, 0.52] | [0.44, 0.62, 0.2] | [0, 0, 0] | non | `blue_grey` | Bande gris-bleu qui couvre le dessus du corps d'une épaule à l'autre, aplatie en dessus. |
| 5 | `rump` | Croupe | corps | `body` | ico | subdiv=1 | [0, 0.16, 0.4] | [0.42, 0.36, 0.34] | [0, 0, 0] | non | `blue_grey` | Arrière-train gris-bleu plus rond, qui porte la queue et les pattes arrière. |
| 6 | `shoulder` | Épaule | pelage | `chest` | ico | subdiv=1 | [0.18, -0.18, 0.46] | [0.2, 0.28, 0.22] | [0, 0, 0] | oui | `blue_grey` | Épaule gris-bleu qui descend sur le flanc avant (copie miroir à gauche). |
| 7 | `thigh` | Cuisse | pelage | `rump` | ico | subdiv=1 | [0.2, 0.18, 0.36] | [0.26, 0.36, 0.3] | [0, 0, 0] | oui | `blue_grey` | Cuisse gris-bleu arrondie qui recouvre le haut de la patte arrière (copie miroir). |
| 8 | `tail` | Queue rose | queue | `rump` | cone | sides=6 | [0, 0.36, 0.48] | [0.12, 0.12, 0.3] | [-60, 0, 0] | non | `rose` | Queue rose en pointe, inclinée de 60 degrés vers l'arrière-haut et sortie de la croupe. |
| 9 | `head` | Tête | tete | `neck` | ico | subdiv=1 | [0, -0.52, 0.66] | [0.4, 0.36, 0.34] | [0, 0, 0] | non | `cream` | Tête ronde et large, la plus grosse pièce du haut du corps ; icosphère facettée. |
| 10 | `head_cap` | Calotte | tete | `head` | ico | subdiv=1 | [0, -0.46, 0.8] | [0.4, 0.3, 0.16] | [0, 0, 0] | non | `blue_grey` | Calotte gris-bleu qui couvre le dessus et l'arrière de la tête, arrêtée au niveau des yeux. |
| 11 | `muzzle` | Museau | tete | `head` | box | taper=0.8 | [0, -0.78, 0.6] | [0.22, 0.22, 0.18] | [0, 0, 0] | non | `cream` | Museau court en tronc de pyramide, rétréci vers l'avant (-Y). |
| 12 | `nose` | Nez | tete | `muzzle` | octa | — | [0, -0.9, 0.64] | [0.08, 0.05, 0.06] | [0, 0, 0] | non | `black` | Petit nez noir en losange, planté sur le bout du museau. |
| 13 | `mouth_line` | Ligne de bouche | tete | `muzzle` | box | — | [0, -0.89, 0.56] | [0.1, 0.01, 0.01] | [0, 0, 0] | non | `black` | Trait noir fin sous le nez, qui marque la bouche fermée. |
| 14 | `eye` | Œil | tete | `head` | box | — | [0.12, -0.65, 0.74] | [0.07, 0.03, 0.09] | [0, 12, 0] | oui | `black` | Œil noir ovale, légèrement incliné ; placé sur la limite entre calotte et joue (copie miroir). |
| 15 | `eye_glint` | Reflet de l'œil | tete | `eye` | box | — | [0.14, -0.665, 0.76] | [0.025, 0.01, 0.03] | [0, 0, 0] | oui | `white` | Petit point blanc émissif en haut à l'intérieur de l'œil, donne le regard vif. |
| 16 | `ear` | Oreille | tete | `head` | ico | subdiv=0 | [0.17, -0.48, 0.9] | [0.18, 0.1, 0.18] | [0, 0, 0] | oui | `cream` | Oreille arrondie plate, posée sur le côté de la calotte (copie miroir). |
| 17 | `ear_inner` | Intérieur d'oreille | tete | `ear` | ico | subdiv=0 | [0.17, -0.5, 0.9] | [0.1, 0.04, 0.1] | [0, 0, 0] | oui | `ear_pink` | Disque rose pâle sur la face avant de l'oreille (copie miroir). |
| 18 | `whisker_a` | Moustache haute | moustaches | `muzzle` | box | — | [0.27, -0.86, 0.6] | [0.3, 0.01, 0.01] | [0, 0, 6] | oui | `white` | Moustache blanche la plus haute, fine comme un fil, qui sort de la joue vers l'extérieur (copie miroir). |
| 19 | `whisker_b` | Moustache médiane | moustaches | `muzzle` | box | — | [0.26, -0.87, 0.56] | [0.28, 0.01, 0.01] | [0, 0, -2] | oui | `white` | Moustache du milieu, quasi horizontale, légèrement plus courte que la haute (copie miroir). |
| 20 | `whisker_c` | Moustache basse | moustaches | `muzzle` | box | — | [0.25, -0.86, 0.52] | [0.26, 0.01, 0.01] | [0, 0, -12] | oui | `white` | Moustache basse, qui tombe légèrement vers le bas à l'extérieur (copie miroir). |
| 21 | `fl_leg` | Patte avant | pattes | `chest` | box | taper=0.85 | [0.2, -0.22, 0.16] | [0.16, 0.2, 0.32] | [0, 0, 0] | oui | `paw_navy` | Patte avant courte et légèrement conique, descend du poitrail au sol (copie miroir). |
| 22 | `fl_paw` | Pied avant | pattes | `fl_leg` | box | — | [0.2, -0.36, 0.06] | [0.2, 0.3, 0.12] | [0, 0, 0] | oui | `paw_navy` | Pied bleu nuit plat qui dépasse vers l'avant (copie miroir). |
| 23 | `fl_toe_1` | Orteil avant interne | pattes | `fl_paw` | box | — | [0.13, -0.5, 0.05] | [0.07, 0.06, 0.07] | [0, 0, 0] | oui | `paw_navy` | Petit bloc bleu nuit qui forme le premier orteil, côté intérieur (copie miroir). |
| 24 | `fl_toe_2` | Orteil avant externe | pattes | `fl_paw` | box | — | [0.27, -0.5, 0.05] | [0.07, 0.06, 0.07] | [0, 0, 0] | oui | `paw_navy` | Petit bloc bleu nuit qui forme le second orteil, côté extérieur (copie miroir). |
| 25 | `rl_leg` | Patte arrière | pattes | `rump` | box | taper=0.85 | [0.2, 0.2, 0.16] | [0.18, 0.24, 0.32] | [0, 0, 0] | oui | `cream` | Patte arrière crème, un peu plus fine que la patte avant (copie miroir). |
| 26 | `rl_paw` | Pied arrière | pattes | `rl_leg` | box | — | [0.2, 0.26, 0.06] | [0.22, 0.3, 0.12] | [0, 0, 0] | oui | `paw_navy` | Pied arrière bleu nuit plat, posé sous la cuisse (copie miroir). |
| 27 | `rl_toe_1` | Orteil arrière interne | pattes | `rl_paw` | box | — | [0.13, 0.12, 0.05] | [0.07, 0.05, 0.07] | [0, 0, 0] | oui | `paw_navy` | Orteil bleu nuit côté intérieur, à l'avant du pied arrière (copie miroir). |
| 28 | `rl_toe_2` | Orteil arrière externe | pattes | `rl_paw` | box | — | [0.27, 0.12, 0.05] | [0.07, 0.05, 0.07] | [0, 0, 0] | oui | `paw_navy` | Orteil bleu nuit côté extérieur, à l'avant du pied arrière (copie miroir). |

## 6. Étapes de construction (dans l'ordre)
1. Préparer la scène : unités métriques en mètres, grille 0.1 m, caméra orthographique Front (Num1) avec la capture importée en fond pour contrôle visuel. Créer une collection `monster_26_rongeur_gris_creme` et les 7 matériaux de la palette (`mat_cream`, `mat_blue_grey`, `mat_paw_navy`, `mat_rose`, `mat_ear_pink`, `mat_black`, `mat_white`) avant tout objet.
2. Créer `body` (icosphère subdiv 1, mise à l'échelle 0.42×0.6×0.38, centre (0,0,0.36)). Appliquer l'échelle (Ctrl+A) et passer le shading en Flat. C'est la racine : tous les autres objets seront parentés (Ctrl+P, Keep Transform) à leur `parent` du tableau.
3. Créer `chest` (icosphère 0.36×0.3×0.34 à y=-0.22) puis `neck` (icosphère 0.3×0.22×0.26 à y=-0.36, z=0.5) pour relier le corps à la tête, tous deux en crème.
4. Poser les volumes gris-bleu du dessus : `back_saddle` (icosphère 0.44×0.62×0.2, z=0.52) couvre le dos d'une épaule à l'autre, puis `rump` (icosphère 0.42×0.36×0.34 à y=0.16) forme la croupe.
5. Ajouter `shoulder` (icosphère 0.2×0.28×0.22 à x=+0.18, enfant de `chest`) puis sa copie miroir en x=-0.18 ; et `thigh` (icosphère 0.26×0.36×0.3 à x=+0.2, enfant de `rump`) avec sa copie miroir.
6. Créer la queue `tail` : cône 6 côtés de 0.16×0.16×0.4 centré en (0,0.38,0.5), rot [-60,0,0] pour pointer vers l'arrière-haut, couleur rose. Sa base doit être enfoncée dans `rump` d'au moins 0.05 m.
7. Construire la tête : `head` (icosphère 0.4×0.36×0.34 à (0,-0.52,0.66), enfant de `neck`), puis `head_cap` (icosphère gris-bleu 0.42×0.34×0.2 à z=0.8) pour la calotte qui couvre le dessus.
8. Ajouter le museau `muzzle` (boîte 0.22×0.22×0.18, taper 0.8, centre (0,-0.78,0.6)), puis le nez `nose` (octaèdre noir 0.08×0.05×0.06 à (0,-0.9,0.64)) et la ligne de bouche `mouth_line` (boîte noire 0.1×0.01×0.01 à y=-0.89).
9. Placer les yeux `eye` (boîte noire 0.07×0.03×0.09, rot [0,12,0], à x=0.12 et y=-0.65, miroir) et leur reflet blanc `eye_glint` (boîte émissive 0.025×0.01×0.03 collée en haut à l'intérieur de l'œil, miroir).
10. Créer les oreilles `ear` (icosphère subdiv 0, 0.18×0.1×0.18 à x=0.17, z=0.9, miroir) puis `ear_inner` (icosphère subdiv 0 rose pâle 0.1×0.04×0.1, enfant de `ear`, miroir) pour le disque intérieur.
11. Tracer les moustaches : `whisker_a` (boîte blanche fine 0.42×0.01×0.01, rot Z=+6°, à z=0.6), `whisker_b` (0.4 de long, rot Z=-2°, à z=0.56) et `whisker_c` (0.38 de long, rot Z=-12°, à z=0.52), toutes enfants de `muzzle` avec copie miroir.
12. Construire les pattes avant : `fl_leg` (boîte taper 0.85, 0.16×0.2×0.32 à x=0.2, y=-0.22, z=0.16, enfant de `chest`, miroir), puis `fl_paw` (boîte bleu nuit 0.2×0.3×0.12 à y=-0.36, z=0.06) qui dépasse vers l'avant.
13. Ajouter les orteils avant `fl_toe_1` (boîte 0.07×0.06×0.07 à x=0.13, y=-0.5) et `fl_toe_2` (même boîte à x=0.27), enfants de `fl_paw`, avec leur copie miroir ; ils doivent toucher z=0.
14. Construire les pattes arrière : `rl_leg` (boîte taper 0.85, 0.18×0.24×0.32 à x=0.2, y=0.2, enfant de `rump`, miroir) et `rl_paw` (boîte bleu nuit 0.22×0.3×0.12 à y=0.26, z=0.06, enfant de `rl_leg`).
15. Ajouter les orteils arrière `rl_toe_1` (x=0.13, y=0.12) et `rl_toe_2` (x=0.27, y=0.12), enfants de `rl_paw`, avec leur copie miroir. Vérifier que les 4 pieds touchent exactement z=0.
16. Contrôle d'ensemble : comparer Front, Profil gauche et Dessus à la capture (superposer les vues), vérifier que toutes les pièces sont en shading Flat, appliquer échelles et rotations (Ctrl+A), vérifier les normales (Shift+N), nommer chaque objet exactement par son id (suffixe `.L`/`.R` pour les miroirs) et hiérarchiser selon la colonne parent.

## 7. Contraintes et règles à respecter
- Style low-poly facetté : ombrage Flat partout, aucun modificateur Subdivision, aucun Smooth shading, aucune texture image.
- Toutes les formes sont composées des 10 primitives de `primitives.py` (ico, box, cone, cylinder, pyramid, crystal, wedge, triprism, torus, octa) : ne pas sculpter, ne pas ajouter de détails au-delà de la liste.
- Le monstre regarde vers -Y, centré en X=0, pieds posés exactement sur z=0 ; symétrie parfaite en X pour toutes les pièces marquées `mirror_x`.
- Respecter les couleurs hex de la palette à l'identique ; un matériau par couleur, partagé entre tous les objets.
- Les éléments émissifs (reflet de l'œil, moustaches blanches) utilisent Emission (strength 2.0), pas de lumière de scène.
- Les moustaches sont très fines (0.01 m) et ne doivent jamais dépasser 0.52 m de l'axe central ; elles ne sont pas parentées à la tête mais à `muzzle`.
- Les pattes avant et arrière sont courtes : la hauteur de la patte visible sous le poitrail ne dépasse pas 0.3 m, le poitrail reste à 0.15 m du sol au minimum.
- Les pieds bleu nuit touchent le sol : leur base est à z=0 exactement, et les orteils dépassent le pied vers l'avant de 0.03 m au maximum.
- Les pièces se chevauchent volontairement (pas d'espace visible entre cou, tête, corps et croupe) ; aucune géométrie n'est détachée du parent sans raison.
- Budget : ≤ 1200 triangles au total ; une icosphère = subdiv 1 maximum, les oreilles sont en subdiv 0.
- Chaque objet porte le nom de son `id` de pièce ; hiérarchie conforme à la colonne `parent`.
- Livrer le modèle avec origine au sol (0,0,0) et rotation/échelle appliquées (Ctrl+A) sur tous les objets.

## 8. Pose, rig et animation
- **Pose de référence (celle de la capture)** : Pose neutre statique, face caméra, tête légèrement relevée, moustaches tendues vers l'extérieur, queue rose relevée vers l'arrière.
- **Idle** : Respiration : poitrail (`chest`) ±2 % en Z sur 1.4 s ; tête (`head`) qui oscille de ±3° en Z ; moustaches qui vibrent de ±4° en Z avec un décalage de 0.1 s entre haute et basse.
- **Attaque / action** : Le museau (`muzzle`) s'avance de 0.05 m vers -Y, le nez `nose` se relève de 10° ; la queue (`tail`) se dresse de 20° en 0.15 s et les moustaches se déploient d'un bloc.

## 9. Éléments flottants et effets visuels
- Aucun objet flottant. Option VFX (moteur de jeu, pas Blender) : quelques particules roses autour de la queue lors de l'attaque.

## 10. Pièges fréquents
- Oublier que `size` est donné AVANT rotation : pour la queue, la rotation de -60° sur X doit être appliquée après la mise à l'échelle, sinon la pointe se retrouve à plat.
- Copies miroir : ne pas simplement mettre l'échelle X à -1 sans recalculer les normales ; utiliser la formule rot = [rx,-ry,-rz] pour les moustaches et les oreilles.
- Ne pas lisser les icosphères : le côté facetté est l'identité visuelle du modèle, et le dos gris-bleu doit rester net.
- La calotte gris-bleu ne doit pas descendre sur les joues ni couvrir les yeux : elle s'arrête à la hauteur des yeux, sinon la tête devient entièrement bleue.
- Les moustaches sont trop fines pour être vues de loin : ne pas les épaissir au-delà de 0.01 m, sinon elles donnent l'impression de barres.

## 11. Checklist de validation (comparer au rendu Front / Profil / Dessus de la fiche)
- [ ] Vue Front : la tête est large, la calotte gris-bleu est centrée et les deux oreilles sont symétriques de part et d'autre.
- [ ] Vue Front : le nez noir est centré en X=0 et les trois moustaches de chaque côté sont visibles et blanches.
- [ ] Vue Profil : le museau est la partie la plus avancée (-Y) ; la queue rose est la plus reculée et la plus haute à l'arrière.
- [ ] Vue Profil : le dos gris-bleu monte de la tête jusqu'à la croupe, les flancs crème sont visibles entre les épaules et les cuisses.
- [ ] Vue Dessus : le corps est allongé, la tête est plus étroite que la croupe n'est large, et la queue dépasse à l'arrière.
- [ ] Les 4 pieds touchent z=0 ; les orteils bleu nuit sont visibles et aucune pièce n'est sous le sol.
- [ ] Palette identique à la capture (7 matériaux, dont 2 émissifs de faible surface).
- [ ] Shading Flat, 0 modificateur, ≤ 1200 triangles, noms d'objets = ids.
