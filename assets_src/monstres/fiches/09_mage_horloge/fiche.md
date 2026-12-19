# Fiche 09 — Mage horloge flottant

![fiche](fiche.png)

> Source : capture `reference.jpg` (modèle low-poly style Roblox). Données machine : `spec.json` (mêmes valeurs que ce document).

## 1. Identité
- **Slug** : `mage_horloge`   **Catégorie** : flottant
- **Résumé** : Mage flottant en robe violette évasée, sans jambes, bas de robe à ~0.8 m du sol. Deux cadrans d'horloge crème à bordure dorée posés sur le plastron, losange central doré à gemme cyan, halo doré à pointes avec anneau cyan intérieur au-dessus de la tête, bras violets à bracelets dorés et gemmes cyan, lames dorées crème pointant vers le bas et vers l'extérieur.
- **Budget polygones** : ~1500 triangles cible ; ~1628 triangles avec les primitives de la liste (30 pièces)

## 2. Repère, échelle et conventions
- Unités Blender = mètres. Origine = centre du monstre **au sol** (plan z=0). Le monstre **regarde vers -Y** (vue Front Num1 = on voit son visage).
- X = droite (vue de face), Y = profondeur (avant = -Y), Z = haut. `pos` = centre de la pièce en coordonnées **monde** ; `size` = dimensions de la boîte englobante (X,Y,Z locaux) **avant** rotation ; `rot` = Euler XYZ en degrés (ordre Blender XYZ) autour du centre de la pièce.
- `mirror_x: true` ⇒ créer aussi la copie miroir (x → -x ; rot = [rx, -ry, -rz]) : ne PAS la modéliser à la main.
- Dimensions déclarées : L(X) 4.00 × P(Y) 1.10 × H(Z) 2.75 m — mesurées sur les pièces : 3.71 × 0.96 × 2.90 m (z min 0.60).
- Primitives (définies dans `primitives.py` du zip) : box, ico (icosphère facettée, `subdiv` 0 ou 1), cone/cylinder/crystal (`sides`), pyramid, wedge (rampe), triprism (triangle extrudé : épines/plumes/ailerons), octa, torus (`ring_ratio`). `taper` = échelle XY du haut relatif au bas (z local +). Ombrage plat, pas de lissage, pas de subsurf.

## 3. Silhouette par vue
- **Face (Num1)** : Cloche de robe qui s'évase vers le bas avec une pointe centrale ; plastron large dominé par les deux cadrans ronds ; halo doré au-dessus de la tête avec une pointe centrale plus haute et deux pointes latérales ; bras écartés en diagonale descendante, chacun terminé par une lame dorée pointue.
- **Profil gauche (Ctrl+Num3, tête à droite)** : Silhouette fine et verticale : robe étroite en haut, pointe de robe qui dépasse vers le bas ; le halo est une fine couronne posée à l'arrière, les cadrans dépassent légèrement à l'avant (-Y) ; les lames sont visibles à peu près à la hauteur du plastron.
- **Dos (Ctrl+Num1)** : Dos sombre et lisse de la robe, capuche pointue (hood_tip) qui se détache, halo doré à l'arrière avec ses pointes ; les bras et lames forment un V large (déduit, non visible sur la capture).
- **Dessus (Num7)** : Ovale de la robe avec le plastron à l'avant ; deux bras écartés en V à ±60° environ avec les lames qui pointent vers l'avant-extérieur ; le halo forme un anneau fin à l'arrière (déduit).

## 4. Palette & matériaux
| id | nom | hex | finition | usage |
|---|---|---|---|---|
| `fur_dark` | Violet nuit | `#35206E` | matte | Robe, plastron, bras, épaulières, capuche |
| `fur_mid` | Violet clair | `#5A3FA0` | matte | Plis latéraux de la robe |
| `gold` | Or | `#D9A93A` | metal | Halo, bordures des cadrans, ceinture, bracelets, bordure de robe, épaulières |
| `cream_face` | Crème cadran | `#F3E9D2` | matte | Visage des deux horloges |
| `blade_cream` | Crème lame | `#EADFB8` | metal | Lames des bras |
| `gem_cyan` | Cyan gemme | `#5CE9FF` | emissive | Gemme du plastron, gemmes des poignets, pointe de robe |
| `glow_cyan` | Cyan lumineux | `#3DDCF0` | emissive | Ligne centrale de la robe, anneau intérieur du halo, anneaux de poignet |

Règles matériaux : un matériau Principled par id de palette (nom `mat_<id>`), Base Color = hex (en sRGB), Roughness 0.85 (matte) / 0.35 (glossy) / 0.25 + Metallic 0.8 (metal), `emissive` = Emission même couleur, strength 2.0. Aucune texture image, aucun vertex color.

## 5. Pièces (ordre = ordre de construction ; parent avant enfant)
| # | id | nom | groupe | parent | primitive | opts | pos (x,y,z) | size (x,y,z) | rot (deg) | miroir | couleur | détail |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | `robe_core` | Cloche de robe | robe | — | cylinder | sides=8, taper=0.55 | [0, 0, 1.45] | [1.2, 0.8, 1.3] | [0, 0, 0] | non | `fur_dark` | Cylindre à 8 côtés, plus large en bas (taper 0.55 : le haut est deux fois plus étroit) ; base de la robe à z=0.8, haut à z=2.1. Racine de toute la hiérarchie. |
| 2 | `robe_tip` | Pointe de robe | robe | `robe_core` | pyramid | — | [0, -0.15, 0.9] | [0.5, 0.34, 0.6] | [180, 0, 0] | non | `fur_dark` | Pyramide retournée (rot X 180) : la pointe dépasse de 20 cm sous le bas de la robe, centrée devant. |
| 3 | `robe_tip_gem` | Gemme de pointe | robe | `robe_tip` | octa | — | [0, -0.3, 1] | [0.16, 0.08, 0.24] | [0, 0, 0] | non | `gem_cyan` | Petit losange cyan émissif incrusté sur la face avant de la pointe de robe. |
| 4 | `robe_hem` | Liseré de bas de robe | robe | `robe_core` | box | — | [0, -0.32, 0.86] | [0.9, 0.05, 0.06] | [0, 0, 0] | non | `gold` | Fine bande dorée horizontale qui souligne le bord bas de la robe, juste au-dessus de la pointe. |
| 5 | `robe_line` | Ligne lumineuse centrale | robe | `robe_core` | box | — | [0, -0.33, 1.3] | [0.05, 0.04, 1] | [0, 0, 0] | non | `glow_cyan` | Filet cyan émissif vertical sur l'axe X=0, de la base de la robe jusqu'au plastron ; ne dépasse que de 1 cm. |
| 6 | `robe_trim` | Liseré doré de robe | robe | `robe_core` | box | — | [0.3, -0.32, 1.45] | [0.06, 0.05, 1.1] | [0, 0, -6] | oui | `gold` | Bande dorée qui suit le bord de la robe depuis le plastron vers le bas, légèrement inclinée vers l'extérieur (copie miroir). |
| 7 | `robe_fold` | Pli latéral de robe | robe | `robe_core` | triprism | — | [0.56, -0.12, 1.3] | [0.3, 0.3, 1] | [0, 0, 0] | oui | `fur_mid` | Aileron triangulaire vertical sur le côté de la robe : apporte le pli violet clair (copie miroir). |
| 8 | `robe_fold_low` | Pli bas de robe | robe | `robe_core` | triprism | — | [0.45, -0.2, 0.95] | [0.4, 0.3, 0.4] | [180, 0, 0] | oui | `fur_dark` | Triangle retourné (pointe vers le bas) qui fait pointer la jupe sur les côtés (copie miroir). Déduit pour la largeur de la jupe. |
| 9 | `torso` | Plastron | buste | `robe_core` | ico | subdiv=1 | [0, 0, 1.9] | [0.8, 0.56, 0.7] | [0, 0, 0] | non | `fur_dark` | Icosphère facettée aplatie en avant-arrière : porte les cadrans, le losange et les épaulières. |
| 10 | `hood_tip` | Capuche pointue | buste | `torso` | cone | sides=6 | [0, 0.05, 2.3] | [0.45, 0.4, 0.55] | [0, 0, 0] | non | `fur_dark` | Cône à 6 côtés pointe vers le haut : col de capuche qui monte jusqu'au centre du halo. |
| 11 | `collar_gold` | Col doré | buste | `torso` | torus | sides=12, ring_ratio=0.2 | [0, -0.02, 2.08] | [0.7, 0.6, 0.1] | [0, 0, 0] | non | `gold` | Anneau doré horizontal qui souligne le col, sous la capuche. |
| 12 | `halo_outer` | Halo doré | halo | `torso` | torus | sides=16, ring_ratio=0.14 | [0, 0.2, 2.55] | [1.2, 1.2, 0.1] | [90, 0, 0] | non | `gold` | Anneau doré face à la caméra (rot X 90), rayon ≈ 0.6 m, placé derrière la tête (y=+0.2). |
| 13 | `halo_inner` | Anneau cyan du halo | halo | `halo_outer` | torus | sides=16, ring_ratio=0.1 | [0, 0.14, 2.55] | [0.9, 0.9, 0.06] | [90, 0, 0] | non | `glow_cyan` | Anneau fin émissif cyan, à l'intérieur du halo doré, légèrement devant lui. |
| 14 | `halo_spike_top` | Pointe centrale du halo | halo | `halo_outer` | cone | sides=5 | [0, 0.2, 3.3] | [0.2, 0.2, 0.4] | [0, 0, 0] | non | `gold` | Pointe dorée à 5 côtés qui dépasse du sommet du halo, la plus haute pièce du modèle (z≈3.5). |
| 15 | `halo_spike_side` | Pointe latérale du halo | halo | `halo_outer` | cone | sides=5 | [0.42, 0.2, 2.97] | [0.18, 0.18, 0.4] | [0, 45, 0] | oui | `gold` | Pointe à 45° sur le halo, inclinée vers l'extérieur (copie miroir). |
| 16 | `halo_spike_low` | Pointe basse du halo | halo | `halo_outer` | cone | sides=5 | [0.58, 0.2, 2.7] | [0.16, 0.16, 0.36] | [0, 75, 0] | oui | `gold` | Pointe presque horizontale à 75° sur le halo, pointe vers l'extérieur (copie miroir). |
| 17 | `clock_rim` | Bordure de cadran | cadrans | `torso` | cylinder | sides=12 | [0.42, -0.34, 1.85] | [0.76, 0.76, 0.1] | [90, 0, -12] | oui | `gold` | Disque doré à 12 côtés, axe vers -Y, incliné de 12° vers l'intérieur (copie miroir à gauche). |
| 18 | `clock_face` | Visage du cadran | cadrans | `clock_rim` | cylinder | sides=12 | [0.42, -0.44, 1.85] | [0.6, 0.6, 0.12] | [90, 0, -12] | oui | `cream_face` | Disque crème à 12 côtés, dépasse de la bordure vers l'avant (-Y) : c'est la face de l'horloge (copie miroir). |
| 19 | `clock_hand_long` | Aiguille des minutes | cadrans | `clock_face` | box | — | [0.42, -0.53, 1.9] | [0.05, 0.02, 0.26] | [0, 0, -12] | oui | `fur_dark` | Aiguille longue verticale, légèrement inclinée, posée sur le visage (copie miroir). |
| 20 | `clock_hand_short` | Aiguille des heures | cadrans | `clock_face` | box | — | [0.47, -0.53, 1.84] | [0.22, 0.02, 0.05] | [0, 0, -12] | oui | `fur_dark` | Aiguille courte presque horizontale, pointe vers la droite du cadran (copie miroir). |
| 21 | `clock_tick` | Repère de cadran | cadrans | `clock_face` | box | — | [0.42, -0.53, 2.1] | [0.06, 0.02, 0.1] | [0, 0, 0] | oui | `gold` | Petit repère doré à 12 h sur le bord du cadran (copie miroir). |
| 22 | `chest_gem_gold` | Losange doré du plastron | plastron | `torso` | octa | — | [0, -0.4, 1.85] | [0.46, 0.12, 0.6] | [0, 0, 0] | non | `gold` | Losange doré aplati posé au centre du plastron, entre les deux cadrans. |
| 23 | `chest_gem_core` | Cœur cyan du plastron | plastron | `chest_gem_gold` | octa | — | [0, -0.48, 1.85] | [0.28, 0.1, 0.38] | [0, 0, 0] | non | `gem_cyan` | Losange cyan émissif au centre du losange doré, plus étroit (environ 60 % de la taille du doré). |
| 24 | `shoulder_pad` | Épaulière | bras | `torso` | box | — | [0.6, -0.02, 2.02] | [0.46, 0.5, 0.32] | [0, 0, -25] | oui | `fur_dark` | Épaulière anguleuse inclinée de 25° vers l'extérieur (copie miroir). |
| 25 | `pad_trim` | Liseré d'épaulière | bras | `shoulder_pad` | box | — | [0.62, -0.02, 2.22] | [0.42, 0.52, 0.05] | [0, 0, -25] | oui | `gold` | Plaque dorée mince posée sur le dessus de l'épaulière (copie miroir). |
| 26 | `arm_upper` | Bras violet | bras | `shoulder_pad` | box | — | [0.9, -0.05, 1.8] | [0.4, 0.4, 0.72] | [0, 120, 0] | oui | `fur_dark` | Bras carré qui part de l'épaule et descend vers l'extérieur à 30 ° sous l'horizontale (rot Y 120) ; copie miroir. |
| 27 | `arm_band` | Anneau du poignet | bras | `arm_upper` | torus | sides=10, ring_ratio=0.3 | [1.2, -0.05, 1.62] | [0.5, 0.5, 0.14] | [0, 120, 0] | oui | `gold` | Anneau doré perpendiculaire au bras (axe dans le sens du bras), en bout de bras (copie miroir). |
| 28 | `hand_gem` | Gemme du poignet | bras | `arm_band` | octa | — | [1.2, -0.05, 1.62] | [0.2, 0.14, 0.2] | [0, 0, 0] | oui | `gem_cyan` | Petit losange cyan émissif au centre de l'anneau doré (copie miroir). |
| 29 | `wrist_glow` | Anneau cyan du bras | bras | `arm_upper` | torus | sides=10, ring_ratio=0.2 | [1.07, -0.05, 1.7] | [0.46, 0.46, 0.06] | [0, 120, 0] | oui | `glow_cyan` | Fin anneau cyan émissif qui entoure le bras, juste avant l'anneau doré (copie miroir). |
| 30 | `blade` | Lame dorée crème | lames | `arm_band` | triprism | — | [1.55, -0.05, 1.42] | [0.4, 0.08, 0.7] | [0, 120, 0] | oui | `blade_cream` | Prisme triangulaire long : la base (0.5 m) est collée à l'anneau du poignet, la pointe (1.0 m) part vers le bas et l'extérieur (rot Y 120). Copie miroir. Le trou de la lame n'est pas modélisé (voir pièges). |

## 6. Étapes de construction (dans l'ordre)
1. Préparer la scène : unités métriques, caméra orthographique Front (Num1), collection `monster_09_mage_horloge`. Importer `reference.jpg` comme image de fond (Front) uniquement pour contrôle visuel. Créer les 7 matériaux de la palette (`mat_fur_dark`, `mat_fur_mid`, `mat_gold`, `mat_cream_face`, `mat_blade_cream`, `mat_gem_cyan`, `mat_glow_cyan`) avant tout objet.
2. Créer `robe_core` (cylindre 8 côtés, taper 0.55, centre (0,0,1.45), base à z=0.8). C'est la racine : appliquer l'échelle (Ctrl+A) ; shading Flat. Toutes les autres pièces seront parentées (Ctrl+P, Keep Transform) à leur `parent` du tableau.
3. Ajouter la pointe de robe `robe_tip` (pyramide retournée, rot X 180) puis `robe_tip_gem` (losange cyan incrusté sur sa face avant), puis le liseré `robe_hem` (bande dorée) et la ligne `robe_line` (filet cyan émissif sur l'axe X=0).
4. Ajouter les liserés et plis de la robe : `robe_trim` (bande dorée, rot Z -6°, puis copie miroir), `robe_fold` (aileron triangulaire violet clair, vertical, miroir) et `robe_fold_low` (triangle retourné, pointe vers le bas, miroir).
5. Construire le plastron `torso` (icosphère subdiv 1, 0.8×0.56×0.7 à (0,0,1.9)) puis la capuche `hood_tip` (cône 6 côtés pointe vers le haut) et le col doré `collar_gold` (tore horizontal).
6. Construire le halo : `halo_outer` (tore doré 16 côtés, rot X 90, centre (0,0.2,2.55)), `halo_inner` (tore cyan fin, intérieur), `halo_spike_top` (pointe centrale, la plus haute), `halo_spike_side` (pointe à 45°, miroir) et `halo_spike_low` (pointe à 75°, miroir).
7. Poser le cadran gauche/droit : `clock_rim` (disque doré 12 côtés, rot [90,0,-12], x=+0.42, miroir) puis `clock_face` (disque crème qui dépasse de la bordure vers -Y).
8. Graver les aiguilles et repères sur chaque cadran : `clock_hand_long` (aiguille verticale), `clock_hand_short` (aiguille horizontale) et `clock_tick` (repère doré à 12 h), chacun avec sa copie miroir. Toutes ces pièces sont enfants de `clock_face`.
9. Poser le losange central du plastron : `chest_gem_gold` (octaèdre doré aplati, centre (0,-0.4,1.85)) puis `chest_gem_core` (octaèdre cyan émissif plus petit, enfant de `chest_gem_gold`).
10. Construire l'épaulière `shoulder_pad` (boîte inclinée de 25°, miroir) et son liseré doré `pad_trim` (plaque mince sur le dessus, miroir).
11. Construire le bras : `arm_upper` (boîte 0.4×0.4×0.72, rot Y 120, descend vers l'extérieur, miroir) puis l'anneau cyan `wrist_glow` (tore fin qui entoure le bras, miroir).
12. Poser l'anneau du poignet `arm_band` (tore doré perpendiculaire au bras, en bout de bras) puis `hand_gem` (losange cyan émissif dans le trou de l'anneau, miroir).
13. Ajouter les lames `blade` : prisme triangulaire crème, base collée à l'anneau, pointe qui part vers le bas et l'extérieur (rot Y 120), copie miroir.
14. Contrôle d'ensemble : comparer Front, Profil gauche, Dessus à la capture (superposer les vues), vérifier que la base de la robe est à z=0.8 et que la pointe de halo est la plus haute, shading Flat, appliquer échelles et rotations (Ctrl+A), vérifier les normales (Shift+N) et nommer chaque objet par son id (suffixe `.L`/`.R` pour les miroirs), hiérarchie selon la colonne parent.

## 7. Contraintes et règles à respecter
- Style low-poly facetté : ombrage Flat partout, aucun modificateur Subdivision, aucun Smooth shading, aucune texture image.
- Toutes les formes sont composées des 10 primitives de `primitives.py` (ico, box, cone, cylinder, pyramid, crystal, wedge, triprism, torus, octa) : ne pas sculpter, ne pas ajouter de détails au-delà de la liste.
- Le modèle flotte : la base de la robe est à z=0.8 m, rien n'est posé au sol ; aucune jambe, aucune ombre modélisée.
- Le monstre regarde vers -Y, centré en X=0 ; symétrie parfaite en X pour toutes les pièces marquées `mirror_x`.
- Respecter les couleurs hex de la palette à l'identique ; un matériau par couleur, partagé entre tous les objets.
- Les éléments `emissive` (gemmes cyan, filet de robe, anneau intérieur du halo, anneaux du bras) utilisent Emission (strength 2.0), pas de lumière de scène.
- Le halo est un anneau de rayon ≈ 0.6 m ; la pointe centrale est la pièce la plus haute (≈ 3.5 m), le bas de la pointe de robe est à z≈0.6.
- Les deux cadrans ont exactement la même taille (0.76 m de bordure) et sont symétriques en X=±0.42 ; leurs aiguilles sont identiques.
- Les bras sont identiques et tournés de 120 ° autour de Y ; la lame part toujours de l'anneau du poignet vers l'extérieur.
- Budget : ≤ 1500 triangles au total ; une icosphère = subdiv 1 maximum.
- Chaque objet porte le nom de son `id` de pièce ; hiérarchie conforme à la colonne `parent`.

## 8. Pose, rig et animation
- **Pose de référence (celle de la capture)** : Pose statique de face : bras écartés en V à 30 ° sous l'horizontale, lames pointées vers le bas et l'extérieur, halo au-dessus de la tête, robe à l'aplomb sans jambes.
- **Idle** : Lévitation : tout le corps (`robe_core` et enfants) monte-descend de ±0.05 m sur 2.0 s ; le halo (`halo_outer`, `halo_inner`) tourne lentement de 360 ° en 8 s autour de Z ; les aiguilles des cadrans (`clock_hand_long`, `clock_hand_short`) avancent de 1 cran toutes les 2 s ; les lames oscillent de ±5 ° en Z.
- **Attaque / action** : Les bras (`arm_upper`) se lèvent de 40 ° vers l'avant en 0.2 s, les lames (`blade`) se tendent à l'horizontale ; les gemmes (`chest_gem_core`, `hand_gem`, `robe_line`) passent de emission 2 à 6 puis reviennent ; les deux cadrans tournent de 90 ° autour de Y.

## 9. Éléments flottants et effets visuels
- Aucun objet flottant séparé. Option VFX (moteur de jeu, pas Blender) : traînée cyan fine derrière les lames pendant l'attaque, et petites étincelles cyan autour du halo.

## 10. Pièges fréquents
- Les dimensions `size` sont données AVANT rotation : pour une lame ou un bras incliné, ne pas échanger X et Z après la rotation (rot [0,120,0] pour descendre vers l'extérieur).
- Copies miroir : ne pas simplement mettre l'échelle X à -1 sans recalculer les normales ; utiliser la formule rot = [rx,-ry,-rz] (déjà appliquée au bras et aux lames).
- Les tores (`halo_outer`, `arm_band`, `collar_gold`, `wrist_glow`) s'orientent sur leur axe Z : le halo doit être en rot X 90 pour rester face caméra, sinon il devient un disque vu de profil.
- Le trou de la lame (visible sur la capture) n'est pas modélisé faute de primitive trouée : ne pas tenter de le percer, un léger aplat de la lame suffit ; signaler le défaut.
- Les cadrans sont des cylindres posés sur la poitrine : leur face crème doit dépasser de la bordure dorée vers -Y, sinon l'horloge n'apparaît pas.

## 11. Checklist de validation (comparer au rendu Front / Profil / Dessus de la fiche)
- [ ] Vue Front : deux cadrans crème à bordure dorée symétriques, losange central doré avec cœur cyan, halo doré au-dessus de la tête avec pointe centrale plus haute.
- [ ] Vue Front : deux lames dorées-crème pointent vers le bas et l'extérieur, sous les bras, symétriques.
- [ ] Vue Profil : la pointe de robe dépasse vers le bas, le halo est en arrière, les cadrans dépassent légèrement vers l'avant (-Y).
- [ ] Vue Dessus : robe ovale, bras écartés en V, anneau du halo visible à l'arrière.
- [ ] Le bas de la robe est à z=0.8 ; aucune pièce ne touche le sol et aucun pied n'est modélisé.
- [ ] Palette identique à la fiche (7 matériaux, 3 émissifs : gemmes cyan, filet, anneau du halo).
- [ ] Vue Front : les liserés dorés et les plis latéraux de robe sont symétriques de part et d'autre de X=0.
- [ ] Shading Flat, 0 modificateur, ≤ 1500 triangles, noms d'objets = ids.
