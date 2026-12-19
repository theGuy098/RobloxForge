# Fiche 20 — Mante turquoise à pot de gemmes

![fiche](fiche.png)

> Source : capture `reference.jpg` (modèle low-poly style Roblox). Données machine : `spec.json` (mêmes valeurs que ce document).

## 1. Identité
- **Slug** : `mante_geode_bouche`   **Catégorie** : bipede
- **Résumé** : Mante turquoise debout, tête en triangle avec deux longues antennes rouges arquées, yeux jaunes en colère, mâchoire beige à dents crème. Bras gauche terminé par une pince rouge, bras droit tenant un pot-coquille bleu gris rempli de gemmes roses. Abdomen rouge corail qui pend sous le torse.
- **Budget polygones** : ~1500 triangles cible ; ~896 triangles avec les primitives de la liste (33 pièces)

## 2. Repère, échelle et conventions
- Unités Blender = mètres. Origine = centre du monstre **au sol** (plan z=0). Le monstre **regarde vers -Y** (vue Front Num1 = on voit son visage).
- X = droite (vue de face), Y = profondeur (avant = -Y), Z = haut. `pos` = centre de la pièce en coordonnées **monde** ; `size` = dimensions de la boîte englobante (X,Y,Z locaux) **avant** rotation ; `rot` = Euler XYZ en degrés (ordre Blender XYZ) autour du centre de la pièce.
- `mirror_x: true` ⇒ créer aussi la copie miroir (x → -x ; rot = [rx, -ry, -rz]) : ne PAS la modéliser à la main.
- Dimensions déclarées : L(X) 2.30 × P(Y) 1.30 × H(Z) 2.80 m — mesurées sur les pièces : 2.37 × 1.22 × 2.55 m (z min 0.00).
- Primitives (définies dans `primitives.py` du zip) : box, ico (icosphère facettée, `subdiv` 0 ou 1), cone/cylinder/crystal (`sides`), pyramid, wedge (rampe), triprism (triangle extrudé : épines/plumes/ailerons), octa, torus (`ring_ratio`). `taper` = échelle XY du haut relatif au bas (z local +). Ombrage plat, pas de lissage, pas de subsurf.

## 3. Silhouette par vue
- **Face (Num1)** : Tête triangulaire surmontée d'une crête de cristaux turquoise, deux antennes rouges qui s'élèvent puis s'écartent vers l'extérieur ; mâchoire beige large sous les yeux ; à gauche un bras fin qui finit par une pince rouge ; à droite le pot-coquille bleu gris, plus large que la tête, ouvert vers l'avant et rempli de gemmes roses ; abdomen rouge corail en pointe sous le torse.
- **Profil gauche (Ctrl+Num3, tête à droite)** : Tête légèrement avancée vers -Y, torse bombé en avant, bavette beige qui descend du menton vers la poitrine, pot incliné vers l'avant (son ouverture regarde -Y et le haut), jambes fines et courtes sous l'abdomen rouge en pointe ; antennes qui se courbent vers l'avant.
- **Dos (Ctrl+Num1)** : Déduit : dos turquoise foncé avec une épine cristalline médiane ; le pot montre son couvercle sombre en biseau au-dessus de l'épaule droite ; antennes rouges visibles de part et d'autre de la crête ; abdomen rouge qui dépasse sous le dos.
- **Dessus (Num7)** : Silhouette en losange : tête centrale étroite, pot à droite et pince à gauche en pointe ; les deux antennes forment un V ouvert vers l'avant (±25°) ; le pot ressort vers +X sur environ 0.9 m depuis l'axe du corps.

## 4. Palette & matériaux
| id | nom | hex | finition | usage |
|---|---|---|---|---|
| `teal_light` | Turquoise clair | `#5ED6C4` | matte | Tête, crête cristalline, plastron du torse |
| `teal_dark` | Turquoise foncé | `#2C8C86` | matte | Corps, bras, pattes, rebord du pot, couvercle |
| `navy_pot` | Bleu gris | `#3B5260` | matte | Corps du pot-coquille |
| `coral` | Rouge corail | `#E0524E` | matte | Antennes, pinces, abdomen |
| `beige` | Beige | `#D9C29C` | matte | Mâchoire, bavette sous le menton |
| `cream` | Crème | `#F3EAD3` | matte | Dents |
| `dark_gap` | Bouche sombre | `#1D2F38` | matte | Intérieur de la bouche, fond du pot |
| `yellow_eye` | Jaune œil | `#FFD23F` | emissive | Yeux |
| `pink_gem` | Rose gemme | `#F0488E` | glossy | Gemmes du pot |

Règles matériaux : un matériau Principled par id de palette (nom `mat_<id>`), Base Color = hex (en sRGB), Roughness 0.85 (matte) / 0.35 (glossy) / 0.25 + Metallic 0.8 (metal), `emissive` = Emission même couleur, strength 2.0. Aucune texture image, aucun vertex color.

## 5. Pièces (ordre = ordre de construction ; parent avant enfant)
| # | id | nom | groupe | parent | primitive | opts | pos (x,y,z) | size (x,y,z) | rot (deg) | miroir | couleur | détail |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | `body_core` | Torse | corps | — | ico | subdiv=1 | [0, 0, 1] | [0.62, 0.5, 0.85] | [0, 0, 0] | non | `teal_dark` | Masse centrale allongée verticalement, racine de toute la hiérarchie. Icosphère facettée. |
| 2 | `chest` | Plastron | corps | `body_core` | ico | subdiv=1 | [0, -0.12, 1.2] | [0.58, 0.45, 0.55] | [0, 0, 0] | non | `teal_light` | Plastron turquoise clair qui avance vers -Y, un peu plus haut que le torse. |
| 3 | `bib` | Bavette beige | corps | `chest` | pyramid | — | [0, -0.3, 1.3] | [0.4, 0.12, 0.5] | [180, 0, 0] | non | `beige` | Pyramide à pointe vers le bas, du menton vers la poitrine (rot X 180 pour inverser la pointe). |
| 4 | `back_spike` | Épine dorsale | corps | `body_core` | crystal | sides=6 | [0, 0.3, 1.45] | [0.2, 0.2, 0.4] | [-30, 0, 0] | non | `teal_light` | Cristal hexagonal turquoise dressé sur le dos, pointe inclinée vers l'arrière (+Y). |
| 5 | `flank_plate` | Plaque de flanc | corps | `body_core` | box | — | [0.31, 0.05, 1] | [0.1, 0.4, 0.6] | [0, 0, 0] | oui | `teal_dark` | Plaque plate sur le flanc du torse (copie miroir à gauche). |
| 6 | `abdomen_red` | Abdomen rouge | corps | `body_core` | cone | sides=6 | [0, 0.05, 0.4] | [0.3, 0.3, 0.7] | [180, 0, 0] | non | `coral` | Abdomen en cône à 6 côtés, base large en haut, pointe qui pend vers le sol (rot X 180). |
| 7 | `abdomen_ring` | Segment d'abdomen | corps | `abdomen_red` | torus | sides=8, ring_ratio=0.25 | [0, 0.05, 0.5] | [0.34, 0.34, 0.08] | [180, 0, 0] | non | `coral` | Anneau rouge qui marque la jonction entre torse et abdomen. |
| 8 | `leg_l` | Jambe | pattes | `body_core` | box | taper=0.8 | [0.2, -0.02, 0.5] | [0.14, 0.16, 0.7] | [0, 0, 0] | oui | `teal_dark` | Jambe fine turquoise foncé, légèrement plus étroite en bas (copie miroir à gauche). |
| 9 | `foot_l` | Pied | pattes | `leg_l` | box | — | [0.2, -0.1, 0.07] | [0.16, 0.3, 0.14] | [0, 0, 0] | oui | `teal_dark` | Pied plat qui dépasse vers l'avant (-Y), posé sur z=0 (copie miroir à gauche). |
| 10 | `chest_spike` | Épine de poitrine | corps | `chest` | triprism | — | [0.32, -0.25, 1.3] | [0.14, 0.12, 0.32] | [0, 25, 0] | oui | `teal_dark` | Épine triangulaire qui sort du plastron vers l'extérieur (rot Y 25, copie miroir à gauche). |
| 11 | `arm_a` | Bras gauche | bras | `body_core` | box | — | [-0.6, -0.25, 1.1] | [0.6, 0.12, 0.14] | [0, 0, 8] | non | `teal_dark` | Bras fin horizontal sorti du torse vers -X, sans copie : le bras droit tient le pot. |
| 12 | `claw_a1` | Pince haute | bras | `arm_a` | triprism | — | [-0.92, -0.32, 1.12] | [0.18, 0.08, 0.2] | [0, 0, -40] | non | `coral` | Crochet rouge au-dessus du poignet, pointe vers le haut-extérieur. |
| 13 | `claw_a2` | Pince basse | bras | `arm_a` | triprism | — | [-0.92, -0.32, 1] | [0.16, 0.08, 0.18] | [0, 0, 20] | non | `coral` | Crochet rouge plus court, pointe vers le bas-extérieur, forme la pince avec claw_a1. |
| 14 | `arm_b` | Bras droit | bras | `body_core` | box | — | [0.5, -0.25, 1] | [0.45, 0.12, 0.14] | [0, 0, -10] | non | `teal_dark` | Bras qui tient le pot, sorti du torse vers +X, pas de copie. |
| 15 | `pot_body` | Pot-coquille | pot | `arm_b` | cylinder | sides=8 | [0.85, -0.2, 1.05] | [0.75, 0.75, 0.45] | [60, 0, -15] | non | `navy_pot` | Cylindre à 8 côtés bleu gris, axe incliné de 60° vers -Y : l'ouverture regarde le spectateur et un peu vers le haut. |
| 16 | `pot_rim` | Rebord du pot | pot | `pot_body` | torus | sides=10, ring_ratio=0.18 | [0.85, -0.2, 1.05] | [0.75, 0.75, 0.1] | [60, 0, -15] | non | `teal_dark` | Anneau turquoise foncé qui cercle l'ouverture du pot. |
| 17 | `pot_lid` | Couvercle biseauté | pot | `pot_body` | wedge | — | [0.9, 0.2, 1.35] | [0.85, 0.5, 0.4] | [-20, 0, -15] | non | `teal_dark` | Coque sombre en biseau au-dessus de l'arrière du pot, pour casser la masse bleue. |
| 18 | `gem_p1` | Gemme rose 1 | gemmes | `pot_body` | octa | — | [0.8, -0.5, 1.22] | [0.24, 0.24, 0.3] | [0, 0, 0] | non | `pink_gem` | Gemme en bipyramide rose au centre de l'ouverture. |
| 19 | `gem_p2` | Gemme rose 2 | gemmes | `pot_body` | octa | — | [0.95, -0.5, 1.2] | [0.2, 0.2, 0.28] | [0, 0, 0] | non | `pink_gem` | Gemme rose à droite de la première, légèrement plus petite. |
| 20 | `gem_p3` | Gemme rose 3 | gemmes | `pot_body` | octa | — | [0.85, -0.38, 1.3] | [0.24, 0.24, 0.3] | [0, 0, 0] | non | `pink_gem` | Gemme rose dressée au fond, la plus haute du tas. |
| 21 | `gem_p4` | Gemme rose 4 | gemmes | `pot_body` | octa | — | [0.7, -0.4, 1.15] | [0.2, 0.2, 0.28] | [0, 0, 0] | non | `pink_gem` | Gemme rose côté gauche du pot, entre le rebord et le centre. |
| 22 | `gem_p5` | Gemme rose 5 | gemmes | `pot_body` | octa | — | [1, -0.35, 1.1] | [0.18, 0.18, 0.24] | [0, 0, 0] | non | `pink_gem` | Gemme qui dépasse du rebord côté droit, posée contre la paroi. |
| 23 | `head` | Tête | tete | `body_core` | ico | subdiv=1 | [0, -0.1, 1.68] | [0.52, 0.5, 0.45] | [0, 0, 0] | non | `teal_light` | Tête triangulaire turquoise clair, icosphère facettée, légèrement plus large que haute. |
| 24 | `crest_top` | Crête centrale | tete | `head` | crystal | sides=6 | [0, 0, 2] | [0.3, 0.25, 0.3] | [0, 0, 0] | non | `teal_light` | Cristal hexagonal qui forme la crête sur le dessus de la tête. |
| 25 | `crest_side` | Crête latérale | tete | `head` | crystal | sides=6 | [0.22, -0.02, 1.9] | [0.16, 0.14, 0.3] | [0, 25, 0] | oui | `teal_light` | Petit cristal incliné vers l'extérieur de chaque côté de la crête (copie miroir à gauche). |
| 26 | `brow` | Sourcil | tete | `head` | box | — | [0.13, -0.36, 1.8] | [0.24, 0.08, 0.08] | [0, -15, 0] | oui | `teal_dark` | Sourcil épais qui descend vers le centre : bout intérieur plus bas, air en colère (copie miroir). |
| 27 | `eye` | Œil | tete | `head` | box | — | [0.13, -0.36, 1.7] | [0.12, 0.05, 0.13] | [0, 0, 0] | oui | `yellow_eye` | Œil jaune émissif sous le sourcil, carré et légèrement incliné (copie miroir). |
| 28 | `mouth_jaw` | Mâchoire beige | tete | `head` | box | taper=0.8 | [0, -0.36, 1.5] | [0.4, 0.16, 0.2] | [0, 0, 0] | non | `beige` | Mâchoire beige large sous la tête, rétrécie vers l'avant. |
| 29 | `mouth_inner` | Intérieur de bouche | tete | `mouth_jaw` | box | — | [0, -0.4, 1.56] | [0.3, 0.06, 0.08] | [0, 0, 0] | non | `dark_gap` | Fente sombre entre le haut et le bas de la mâchoire. |
| 30 | `tooth` | Dent haute | tete | `mouth_jaw` | cone | sides=4 | [0.1, -0.46, 1.45] | [0.07, 0.07, 0.16] | [180, 0, 0] | oui | `cream` | Dent crème à 4 côtés pointée vers le bas (rot X 180, copie miroir à gauche). |
| 31 | `tooth_low` | Dent basse | tete | `mouth_jaw` | cone | sides=4 | [0.08, -0.44, 1.44] | [0.06, 0.06, 0.14] | [0, 0, 0] | oui | `cream` | Dent crème pointée vers le haut, entre les dents hautes (copie miroir à gauche). |
| 32 | `antenna_seg` | Antenne | antennes | `head` | box | — | [0.26, -0.15, 2.18] | [0.05, 0.05, 0.6] | [20, 35, 0] | oui | `coral` | Antenne rouge qui part du haut de la tête, inclinée vers l'extérieur et l'avant (copie miroir). |
| 33 | `antenna_tip` | Pointe d'antenne | antennes | `antenna_seg` | cone | sides=4 | [0.47, -0.28, 2.48] | [0.05, 0.05, 0.18] | [20, 35, 0] | oui | `coral` | Pointe fine dans le prolongement de l'antenne (copie miroir). |

## 6. Étapes de construction (dans l'ordre)
1. Préparer la scène : unités métriques, grille 0.5 m, caméra orthographique Front (Num1). Créer une collection `monster_20_mante_geode_bouche`. Importer `reference.jpg` comme image de fond (Front) uniquement pour contrôle visuel. Créer les 9 matériaux de la palette (`teal_light`, `teal_dark`, `navy_pot`, `coral`, `beige`, `cream`, `dark_gap`, `yellow_eye`, `pink_gem`) avant tout objet.
2. Créer `body_core` (icosphère subdiv 1, 0.62×0.5×0.85, centre (0,0,1.0)). Appliquer l'échelle (Ctrl+A) ; shading **Flat**. C'est la racine : tous les autres objets seront parentés (Ctrl+P, Keep Transform) à leur `parent` du tableau.
3. Créer `chest` (icosphère, plus haute que le torse, avance vers -Y) puis `bib` (pyramide à pointe vers le bas, rot [180,0,0], beige) parentée à `chest`. Ajouter `back_spike` (cristal 6 côtés incliné de -30° sur X, pointe vers +Y) et `flank_plate` (boîte fine à x=±0.31).
4. Créer `abdomen_red` (cône 6 côtés, rot [180,0,0], pointe qui pend) puis `abdomen_ring` (tore rouge à z=0.5 pour marquer la jonction). Construire `leg_l` (boîte fine taper 0.8 à x=±0.2) puis `foot_l` (boîte plate qui dépasse vers -Y, posée sur z=0).
5. Ajouter les deux épines de poitrine `chest_spike` (triprism rot [0,25,0], pointe vers l'extérieur) et leur copie miroir X. Vérifier qu'elles dépassent du plastron d'environ 5 cm.
6. Construire le bras gauche `arm_a` (boîte fine horizontale qui part de x=-0.3 vers x=-0.9), puis les deux pinces rouges `claw_a1` (haut) et `claw_a2` (bas) au bout du bras, en triprism, qui forment une pince ouverte.
7. Construire le bras droit `arm_b` (boîte fine, sans miroir) qui part du torse vers +X et atteint l'intérieur du pot. Il doit être visible sous le pot à partir de la vue Front.
8. Créer le pot `pot_body` (cylindre 8 côtés, 0.95×0.95×0.5 à (0.85,-0.2,1.05), rot [60,0,-15], parenté à `arm_b`). Ajouter `pot_rim` (tore turquoise foncé sur le même axe) et `pot_lid` (wedge sombre en biseau au-dessus de l'arrière du pot).
9. Remplir l'ouverture du pot avec les gemmes roses : `gem_p1` (centre de l'ouverture), `gem_p2` (à droite), `gem_p3` (dressée au fond), `gem_p4` (à gauche), `gem_p5` (qui dépasse du rebord). Toutes en octaèdre, matériau `pink_gem` en glossy, parentées à `pot_body`.
10. Construire la tête `head` (icosphère 0.52×0.5×0.45 à (0,-0.1,1.68), turquoise clair). Ajouter la crête `crest_top` (cristal 6 côtés sur le dessus) puis `crest_side` (cristal incliné de 25° sur Y, copie miroir).
11. Poser les sourcils `brow` (boîte épaisse, bout intérieur plus bas, rot [0,-15,0], miroir) puis les yeux `eye` (boîtes jaunes émissives sous les sourcils, miroir). Les yeux doivent rester au même niveau que le centre du sourcil.
12. Construire la mâchoire `mouth_jaw` (boîte beige taper 0.8 sous la tête) puis `mouth_inner` (fente sombre parentée à la mâchoire, au milieu de la bouche).
13. Ajouter les dents : `tooth` (cône crème 4 côtés pointé vers le bas, rot [180,0,0], miroir) sur le bord haut de la mâchoire, puis `tooth_low` (cône crème pointé vers le haut, miroir) sur le bord bas. Elles sont parentées à `mouth_jaw`.
14. Créer les antennes : `antenna_seg` (boîte fine 0.05×0.05×0.8 partant du haut de la tête, rot [20,25,0], miroir), puis `antenna_tip` (cône 4 côtés dans le prolongement, même rotation, miroir). Vérifier que le V des antennes s'ouvre d'environ ±25°.
15. Contrôle d'ensemble : comparer Front, Profil gauche et Dessus à la capture (superposer les vues), vérifier que tout est en shading Flat, appliquer échelles/rotations (Ctrl+A), vérifier les normales (Shift+N), nommer chaque objet exactement par son id (suffixe `.L`/`.R` pour les miroirs) et hiérarchiser selon la colonne parent.

## 7. Contraintes et règles à respecter
- Style low-poly facetté : ombrage Flat partout, aucun modificateur Subdivision, aucun Smooth shading, aucune texture image.
- Toutes les formes sont composées des 10 primitives de `primitives.py` (ico, box, cone, cylinder, pyramid, crystal, wedge, triprism, torus, octa) : ne pas sculpter, ne pas ajouter de détails au-delà de la liste.
- Le monstre regarde vers -Y, centré sur X=0 pour le torse et la tête ; pieds posés exactement sur z=0 ; symétrie parfaite en X pour toutes les pièces marquées `mirror_x`.
- Le bras gauche (`arm_a`) et le bras droit (`arm_b`) sont volontairement asymétriques : l'un porte les pinces rouges, l'autre tient le pot. Ne pas les mettre en miroir.
- Respecter les couleurs hex de la palette à l'identique ; un matériau par couleur, partagé entre tous les objets.
- Les éléments `emissive` (yeux jaunes) utilisent Emission (strength 2.0), pas de lumière de scène. Les gemmes roses sont en glossy, pas émissives.
- Le pot-coquille est plus large que la tête : son diamètre (0.95 m) dépasse la largeur de la tête (0.52 m) d'environ 80 %.
- La tête est au-dessus du plastron ; le sommet de la crête centrale est vers 2.15 m et les pointes d'antennes vers 2.7 m.
- Les pièces se chevauchent volontairement (pas d'espace visible entre tête/torse et entre mâchoire/tête) ; aucune géométrie n'est détachée du parent sans raison.
- Budget : ≤ 1500 triangles au total ; une icosphère = subdiv 1 maximum (trois icosphères : `body_core`, `chest`, `head`).
- Chaque objet porte le nom de son `id` de pièce ; hiérarchie conforme à la colonne `parent`.

## 8. Pose, rig et animation
- **Pose de référence (celle de la capture)** : Pose neutre statique face caméra, mâchoire fermée avec dents visibles, pinces rouges écartées, pot tenu à droite, antennes déployées.
- **Idle** : Respiration : plastron (`chest`) ±2 % en Z sur 1.6 s ; tête (`head`) oscille de ±3° sur Z ; antennes (`antenna_seg`, `antenna_tip`) en balancement ±6° décalé de 0.2 s ; pot (`pot_body`) ±2° sur Z.
- **Attaque / action** : Mâchoire (`mouth_jaw`) qui s'ouvre de +25° en 0.15 s, bras gauche (`arm_a`) qui pivote vers l'avant et ferme les pinces (`claw_a1`, `claw_a2`) ; gemmes (`gem_p1` à `gem_p5`) qui pulsent en intensité.

## 9. Éléments flottants et effets visuels
- Aucun objet flottant. Option VFX (moteur de jeu, pas Blender) : petites étincelles roses autour du pot.

## 10. Pièges fréquents
- Oublier que `size` est donné AVANT rotation : pour le pot, l'axe est dans le cylindre local Z, donc rot [60,0,-15] et pas l'inverse.
- Copies miroir : ne pas simplement mettre l'échelle X à -1 sans recalculer les normales ; utiliser la formule rot = [rx,-ry,-rz] fournie par `primitives.py`.
- Ne pas lisser les icosphères : le côté facetté est l'identité visuelle du modèle.
- Les pinces et le bras gauche ne sont PAS dupliqués : ne pas mettre `arm_a` ni `claw_a1`/`claw_a2` en `mirror_x`, sinon le monstre aurait deux pinces rouges au lieu d'une pince et d'un pot.

## 11. Checklist de validation (comparer au rendu Front / Profil / Dessus de la fiche)
- [ ] Vue Front : tête triangulaire surmontée de la crête, deux antennes rouges qui s'écartent vers le haut, symétrie parfaite des yeux.
- [ ] Vue Front : pot bleu gris à droite (+X), plus large que la tête, avec gemmes roses visibles dans l'ouverture.
- [ ] Vue Front : pince rouge à gauche au bout du bras fin.
- [ ] Vue Profil : tête et bavette beige avancées vers -Y ; abdomen rouge en pointe sous le torse.
- [ ] Vue Dessus : antennes en V ouvert vers l'avant (±25°), pot à droite, pince à gauche.
- [ ] Les pieds touchent z=0 ; aucune pièce n'est sous le sol.
- [ ] Palette identique à la fiche (9 matériaux, 1 émissif pour les yeux, 1 glossy pour les gemmes).
- [ ] Shading Flat, 0 modificateur, ≤ 1500 triangles, noms d'objets = ids.
