# Fiche 33 — Phénix éventails

![fiche](fiche.png)

> Source : capture `reference.jpg` (modèle low-poly style Roblox). Données machine : `spec.json` (mêmes valeurs que ce document).

## 1. Identité
- **Slug** : `phenix_eventails`   **Catégorie** : volant
- **Résumé** : Oiseau rouge magenta en vol, bec et serres jaunes, crête rose dressée sur la tête. Deux énormes ailes en éventail jaunes à motifs rouges, déployées vers le haut et l'extérieur, qui dépassent largement le corps. Poitrail crème à plastron jaune.
- **Budget polygones** : ~1200 triangles cible ; ~1008 triangles avec les primitives de la liste (32 pièces)

## 2. Repère, échelle et conventions
- Unités Blender = mètres. Origine = centre du monstre **au sol** (plan z=0). Le monstre **regarde vers -Y** (vue Front Num1 = on voit son visage).
- X = droite (vue de face), Y = profondeur (avant = -Y), Z = haut. `pos` = centre de la pièce en coordonnées **monde** ; `size` = dimensions de la boîte englobante (X,Y,Z locaux) **avant** rotation ; `rot` = Euler XYZ en degrés (ordre Blender XYZ) autour du centre de la pièce.
- `mirror_x: true` ⇒ créer aussi la copie miroir (x → -x ; rot = [rx, -ry, -rz]) : ne PAS la modéliser à la main.
- Dimensions déclarées : L(X) 3.30 × P(Y) 2.00 × H(Z) 1.60 m — mesurées sur les pièces : 3.33 × 2.03 × 1.62 m (z min 0.94).
- Primitives (définies dans `primitives.py` du zip) : box, ico (icosphère facettée, `subdiv` 0 ou 1), cone/cylinder/crystal (`sides`), pyramid, wedge (rampe), triprism (triangle extrudé : épines/plumes/ailerons), octa, torus (`ring_ratio`). `taper` = échelle XY du haut relatif au bas (z local +). Ombrage plat, pas de lissage, pas de subsurf.

## 3. Silhouette par vue
- **Face (Num1)** : Corps rouge étroit au centre, tête surmontée d'une crête en trois pointes ; ailes qui partent des épaules à hauteur de poitrine et s'ouvrent en éventail dont la lame du haut dépasse la hauteur de la tête ; deux pattes jaunes fines sous le corps, serres bien écartées.
- **Profil gauche (Ctrl+Num3, tête à droite)** : Corps incliné vers l'avant (-Y), cou penché, bec pointé vers l'avant ; aile en éventail vue de biais, ses lames s'étagent du bas (presque horizontales) jusqu'au dessus (presque verticales) ; queue en deux plumes qui descendent vers l'arrière-bas.
- **Dos (Ctrl+Num1)** : Dos rouge arrondi, large éventail d'ailes qui s'élargit vers les côtés, plumes de queue jaunes visibles sous le bassin, crête qui se couche vers l'arrière (déduit).
- **Dessus (Num7)** : Corps en losange étroit ; deux éventails qui rayonnent vers l'extérieur à partir des épaules, comme deux demi-disques ouverts ; bec et crête alignés sur l'axe central (-Y vers l'avant).

## 4. Palette & matériaux
| id | nom | hex | finition | usage |
|---|---|---|---|---|
| `body_red` | Rouge magenta | `#D8284F` | matte | Corps, cou, tête, bras |
| `crest_pink` | Rose crête | `#EE4F7A` | matte | Crête dressée sur la tête |
| `gold_yellow` | Jaune doré | `#F5B82E` | glossy | Bec, serres, pattes, plumes de queue, plastron |
| `wing_yellow` | Jaune éventail | `#F9D04A` | glossy | Lames des ailes en éventail |
| `pattern_red` | Rouge motif | `#E2453A` | glossy | Motifs en volutes sur les lames d'éventail |
| `cream` | Crème | `#FBF1D2` | matte | Poitrail |
| `eye_dark` | Noir oeil | `#2A0F1E` | glossy | Yeux |

Règles matériaux : un matériau Principled par id de palette (nom `mat_<id>`), Base Color = hex (en sRGB), Roughness 0.85 (matte) / 0.35 (glossy) / 0.25 + Metallic 0.8 (metal), `emissive` = Emission même couleur, strength 2.0. Aucune texture image, aucun vertex color.

## 5. Pièces (ordre = ordre de construction ; parent avant enfant)
| # | id | nom | groupe | parent | primitive | opts | pos (x,y,z) | size (x,y,z) | rot (deg) | miroir | couleur | détail |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | `body` | Corps | corps | — | ico | subdiv=1 | [0, 0.05, 1.55] | [0.55, 0.75, 0.6] | [0, 0, 0] | non | `body_red` | Masse centrale ovale, icosphère facettée allongée sur Y ; racine de toute la hiérarchie. |
| 2 | `chest` | Poitrail | corps | `body` | ico | subdiv=1 | [0, -0.28, 1.5] | [0.38, 0.36, 0.42] | [0, 0, 0] | non | `cream` | Poitrail crème bombé vers l'avant, dépasse de 15 cm devant le corps. |
| 3 | `chest_bib` | Plastron jaune | corps | `chest` | box | — | [0, -0.5, 1.45] | [0.22, 0.1, 0.32] | [0, 0, 0] | non | `gold_yellow` | Plaque jaune en V au centre du poitrail, légèrement en avant du crème. |
| 4 | `rump` | Arrière-train | corps | `body` | ico | subdiv=1 | [0, 0.4, 1.4] | [0.45, 0.5, 0.45] | [0, 0, 0] | non | `body_red` | Bassin rouge arrondi à l'arrière, racine des plumes de queue. |
| 5 | `neck` | Cou | tete | `body` | box | — | [0, -0.45, 1.85] | [0.28, 0.26, 0.4] | [25, 0, 0] | non | `body_red` | Cou court incliné vers l'avant de 25° sur X. |
| 6 | `head` | Tête | tete | `neck` | ico | subdiv=1 | [0, -0.55, 2.05] | [0.36, 0.36, 0.34] | [0, 0, 0] | non | `body_red` | Tête ronde facettée, légèrement plus haute que large. |
| 7 | `crest_a` | Crête centrale | tete | `head` | cone | sides=4 | [0, -0.35, 2.3] | [0.14, 0.14, 0.32] | [-20, 0, 0] | non | `crest_pink` | Pointe de crête centrale, inclinée de 20° vers l'arrière. |
| 8 | `crest_b` | Crête latérale | tete | `head` | cone | sides=4 | [0.1, -0.45, 2.27] | [0.12, 0.12, 0.26] | [-20, 0, 15] | oui | `crest_pink` | Pointe de crête plus courte, écartée de 10 cm, tournée de 15° vers l'extérieur (miroir à gauche). |
| 9 | `crest_c` | Crête frontale | tete | `head` | cone | sides=4 | [0.06, -0.6, 2.2] | [0.1, 0.1, 0.22] | [-10, 0, 8] | oui | `crest_pink` | Petite pointe devant la crête, presque collée au front (miroir à gauche). |
| 10 | `beak` | Bec | tete | `head` | cone | sides=4 | [0, -0.82, 2.02] | [0.16, 0.16, 0.3] | [90, 0, 0] | non | `gold_yellow` | Bec conique jaune, pointe vers -Y (rot X = 90). |
| 11 | `eye` | Oeil | tete | `head` | box | — | [0.15, -0.7, 2.1] | [0.07, 0.05, 0.07] | [0, 0, 0] | oui | `eye_dark` | Petit oeil noir carré sur le côté de la tête (miroir à gauche). |
| 12 | `arm` | Bras | ailes | `body` | box | — | [0.45, -0.02, 1.72] | [0.38, 0.26, 0.22] | [0, 0, 0] | oui | `body_red` | Bras rouge horizontal qui relie le flanc à l'épaule (miroir à gauche). |
| 13 | `shoulder` | Articulation d'épaule | ailes | `arm` | ico | subdiv=1 | [0.66, 0, 1.78] | [0.18, 0.18, 0.18] | [0, 0, 0] | oui | `gold_yellow` | Boule jaune qui sert de pivot aux six lames de l'éventail (miroir à gauche). |
| 14 | `slat_1` | Lame d'éventail 1 | ailes | `shoulder` | box | — | [1.045, 0, 1.6] | [0.85, 0.05, 0.3] | [0, 25, 0] | oui | `wing_yellow` | Lame la plus basse, pointe presque horizontale vers l'extérieur et légèrement vers le bas (-25°). |
| 15 | `slat_2` | Lame d'éventail 2 | ailes | `shoulder` | box | — | [1.133, 0, 1.739] | [0.95, 0.05, 0.3] | [0, 5, 0] | oui | `wing_yellow` | Lame longue, quasi horizontale (-5°), la plus large vers l'extérieur. |
| 16 | `slat_3` | Lame d'éventail 3 | ailes | `shoulder` | box | — | [1.143, 0, 1.909] | [1, 0.05, 0.3] | [0, -15, 0] | oui | `wing_yellow` | Lame la plus longue de l'éventail, montée à +15°. |
| 17 | `slat_4` | Lame d'éventail 4 | ailes | `shoulder` | box | — | [1.049, 0, 2.052] | [0.95, 0.05, 0.3] | [0, -35, 0] | oui | `wing_yellow` | Lame montée à +35°. |
| 18 | `slat_5` | Lame d'éventail 5 | ailes | `shoulder` | box | — | [0.904, 0, 2.128] | [0.85, 0.05, 0.3] | [0, -55, 0] | oui | `wing_yellow` | Lame montée à +55°, presque en diagonale. |
| 19 | `slat_6` | Lame d'éventail 6 | ailes | `shoulder` | box | — | [0.751, 0, 2.118] | [0.7, 0.05, 0.3] | [0, -75, 0] | oui | `wing_yellow` | Lame du haut, presque verticale (+75°) ; c'est elle qui dépasse la tête. |
| 20 | `inlay_1` | Motif lame 1 | ailes | `slat_1` | box | — | [1.122, 0, 1.565] | [0.34, 0.07, 0.16] | [0, 25, 0] | oui | `pattern_red` | Plaque rouge en volute collée sur le milieu de la lame 1 (miroir à gauche). |
| 21 | `inlay_2` | Motif lame 2 | ailes | `slat_2` | box | — | [1.228, 0, 1.73] | [0.38, 0.07, 0.16] | [0, 5, 0] | oui | `pattern_red` | Motif rouge sur la lame 2, à 60 % de sa longueur. |
| 22 | `inlay_3` | Motif lame 3 | ailes | `slat_3` | box | — | [1.24, 0, 1.935] | [0.4, 0.07, 0.16] | [0, -15, 0] | oui | `pattern_red` | Motif rouge le plus large, sur la lame la plus longue. |
| 23 | `inlay_4` | Motif lame 4 | ailes | `slat_4` | box | — | [1.127, 0, 2.107] | [0.38, 0.07, 0.16] | [0, -35, 0] | oui | `pattern_red` | Motif rouge sur la lame 4. |
| 24 | `inlay_5` | Motif lame 5 | ailes | `slat_5` | box | — | [0.953, 0, 2.198] | [0.34, 0.07, 0.16] | [0, -55, 0] | oui | `pattern_red` | Motif rouge sur la lame 5. |
| 25 | `inlay_6` | Motif lame 6 | ailes | `slat_6` | box | — | [0.769, 0, 2.185] | [0.28, 0.07, 0.16] | [0, -75, 0] | oui | `pattern_red` | Petit motif rouge sur la lame du haut. |
| 26 | `leg` | Patte | pattes | `body` | box | — | [0.18, 0, 1.22] | [0.1, 0.1, 0.42] | [0, 0, 0] | oui | `gold_yellow` | Patte jaune fine, verticale, dépasse du corps (miroir à gauche). |
| 27 | `foot` | Pied | pattes | `leg` | box | — | [0.18, -0.1, 1] | [0.12, 0.28, 0.06] | [0, 0, 0] | oui | `gold_yellow` | Pied plat jaune, légèrement tourné vers l'avant (miroir à gauche). |
| 28 | `toe_mid` | Serre centrale | pattes | `foot` | cone | sides=5 | [0.18, -0.28, 0.99] | [0.07, 0.07, 0.22] | [90, 0, 0] | oui | `gold_yellow` | Serre centrale la plus longue, pointe vers -Y (rot X = 90). |
| 29 | `toe_out` | Serre externe | pattes | `foot` | cone | sides=5 | [0.26, -0.24, 0.99] | [0.06, 0.06, 0.18] | [90, 0, 25] | oui | `gold_yellow` | Serre externe écartée de 25° vers l'extérieur. |
| 30 | `toe_in` | Serre interne | pattes | `foot` | cone | sides=5 | [0.1, -0.24, 0.99] | [0.06, 0.06, 0.18] | [90, 0, -25] | oui | `gold_yellow` | Serre interne écartée de 25° vers l'intérieur. |
| 31 | `tail_mid` | Plume de queue centrale | queue | `rump` | box | — | [0, 0.85, 1.15] | [0.16, 0.04, 0.55] | [-135, 0, 0] | non | `gold_yellow` | Plume jaune plate, descend vers l'arrière-bas à 45° (rot X = -135). |
| 32 | `tail_side` | Plume de queue latérale | queue | `rump` | box | — | [0.13, 0.8, 1.2] | [0.14, 0.04, 0.5] | [-135, 0, -15] | oui | `gold_yellow` | Plume latérale qui s'écarte de 15° de la plume centrale (miroir à gauche). |

## 6. Étapes de construction (dans l'ordre)
1. Préparer la scène : unités métriques, grille 0.1 m, caméra orthographique Front (Num1) puis Profil (Num3). Créer une collection `monster_33_phenix_eventails`. Importer `refs/33.jpg` comme image de fond (Front) uniquement pour contrôle visuel. Créer les 7 matériaux de la palette (`mat_body_red`, `mat_crest_pink`, `mat_gold_yellow`, `mat_wing_yellow`, `mat_pattern_red`, `mat_cream`, `mat_eye_dark`) avant tout objet.
2. Créer `body` (icosphère subdiv 1, mise à l'échelle 0.55×0.75×0.6, centre (0,0.05,1.55)). Appliquer l'échelle (Ctrl+A) ; shading Flat. C'est la racine : tous les autres objets seront parentés (Ctrl+P, Keep Transform) à leur `parent` du tableau.
3. Créer `chest` (icosphère crème, 0.38×0.36×0.42 à (0,-0.28,1.5)) puis `chest_bib` (boîte jaune 0.22×0.1×0.32 à (0,-0.5,1.45)) parentée au poitrail. Ajouter `rump` (icosphère rouge 0.45×0.5×0.45 à (0,0.4,1.4)) à l'arrière du corps.
4. Construire le cou `neck` (boîte rot [25,0,0] penchée vers l'avant), puis la tête `head` (icosphère 0.36×0.36×0.34 à (0,-0.55,2.05)) parentée au cou.
5. Crête : `crest_a` (cône 4 côtés central, rot [-20,0,0]), `crest_b` (cône 4 côtés latéral, rot [-20,0,15], miroir X) et `crest_c` (petit cône frontal rot [-10,0,8], miroir X) ; toutes rose crête, parentées à `head`.
6. Bec et yeux : `beak` (cône 4 côtés jaune, rot [90,0,0], pointe vers -Y, centre (0,-0.82,2.02)) puis `eye` (boîte noire 0.07×0.05×0.07 à x=±0.15, y=-0.7, z=2.1).
7. Construire le bras `arm` (boîte rouge horizontale 0.38×0.26×0.22 à x=+0.45, z=1.72, miroir X) puis la boule d'épaule `shoulder` (icosphère jaune 0.18 à x=+0.66, z=1.78, miroir X) qui sert de pivot aux six lames.
8. Lames d'éventail côté +X : `slat_1` (rot [0,25,0], pointe la plus basse), `slat_2` (rot [0,5,0]), `slat_3` (rot [0,-15,0], la plus longue à 1.0 m), `slat_4` (rot [0,-35,0]), `slat_5` (rot [0,-55,0]) puis `slat_6` (rot [0,-75,0], la plus haute). Toutes parentées à `shoulder`, copie miroir en x<0.
9. Motifs rouges sur les lames : `inlay_1`, `inlay_2`, `inlay_3`, `inlay_4`, `inlay_5`, `inlay_6` (boîtes fines 0.07 d'épaisseur, orientées comme leur lame, placées à environ 60 % de sa longueur). Chacune est parentée à sa lame `slat_1` à `slat_6` ; copie miroir.
10. Pattes : `leg` (boîte jaune 0.1×0.1×0.42 à x=+0.18, z=1.22, miroir X), puis `foot` (boîte plate 0.12×0.28×0.06 à z=1.0) parentée à la patte.
11. Serres : `toe_mid` (cône 5 côtés, rot [90,0,0], pointe vers l'avant), `toe_out` (rot [90,0,25]) et `toe_in` (rot [90,0,-25]) ; les trois parentées à `foot`, copie miroir pour chaque patte. Vérifier que le bas des serres est à z≈0.92.
12. Queue : `tail_mid` (boîte jaune plate 0.16×0.04×0.55 à (0,0.85,1.15), rot [-135,0,0]) puis `tail_side` (même boîte, rot [-135,0,-15], miroir X), parentées à `rump`.
13. Contrôle de forme : comparer Front, Profil et Dessus à la capture : éventails bien ouverts, pointe de la lame 6 au-dessus de la crête, pattes et serres en dessous. Corriger les angles des lames si l'éventail est trop plat ou trop vertical.
14. Vérifier le Flat shading, appliquer toutes les échelles et rotations (Ctrl+A), contrôler les normales (Shift+N) sur les miroirs, puis nommer chaque objet exactement par son `id` (suffixe `.L` pour les copies miroir) et hiérarchiser selon la colonne `parent`.

## 7. Contraintes et règles à respecter
- Style low-poly facetté : ombrage Flat partout, aucun modificateur Subdivision, aucun Smooth shading, aucune texture image.
- Toutes les formes sont composées des primitives de `primitives.py` (box, ico, cone) : aucune sculpture, pas de détails au-delà de la liste.
- Le phénix regarde vers -Y, centré en X=0, vol stationnaire : base des serres à z≈0.92 m, pas de contact avec le sol.
- Symétrie parfaite en X pour toutes les pièces marquées `mirror_x` (ailes, crêtes, yeux, pattes, serres, plumes de queue).
- Respecter les couleurs hex de la palette à l'identique ; un matériau par couleur, partagé entre tous les objets.
- Les lames d'éventail ont la même épaisseur (0.05) et la même largeur (0.30) ; seule la longueur varie (0.70 à 1.00).
- Les six lames partent toutes du même pivot `shoulder` ; l'écart angulaire entre deux lames voisines est de 20° à 30°.
- Les motifs `inlay_*` sont à 0.07 d'épaisseur, plus épais que la lame, pour rester visibles des deux côtés.
- La lame la plus haute (`slat_6`) dépasse la crête `crest_a` ; la hauteur totale est d'environ 1.55 m.
- Budget : ≤ 1200 triangles au total ; une icosphère = subdiv 1 maximum.
- Chaque objet porte le nom de son `id` de pièce ; hiérarchie conforme à la colonne `parent`.

## 8. Pose, rig et animation
- **Pose de référence (celle de la capture)** : Pose de vol stationnaire face caméra, ailes entièrement déployées en éventail, bec ouvert vers -Y, serres repliées sous le corps.
- **Idle** : Battement lent : les deux `shoulder` tournent de ±8° en Y sur 1.2 s avec les lames qui suivent ; `body` monte et descend de ±0.03 m en Z ; `tail_mid` et `tail_side` oscillent de ±5° en X.
- **Attaque / action** : Ailes repliées en 0.2 s (`slat_1` à `slat_6` tournent de -40° en Y vers le corps), `body` avance de 0.25 m en -Y, `beak` et `head` plongent de 15° en X ; serres `toe_mid`, `toe_out`, `toe_in` s'écartent de 20°.

## 9. Éléments flottants et effets visuels
- Vol stationnaire : pas d'objet flottant dans le modèle. Option VFX (moteur de jeu, pas Blender) : petites plumes rouges et dorées qui tombent sous les ailes, lueur chaude derrière les lames.

## 10. Pièges fréquents
- Oublier que `size` est donné AVANT rotation : pour une lame, la longueur est l'axe X local, il faut la tourner en Y pour l'éventail (et non en Z).
- Copies miroir des lames : ne pas simplement mettre l'échelle X à -1 ; utiliser la formule rot = [rx,-ry,-rz] pour que les lames gauches s'écartent vers l'extérieur.
- Ne pas lisser les icosphères : le côté facetté est l'identité visuelle du modèle.
- Ne pas placer les motifs rouges au même angle que la lame sans décalage : ils doivent être à 60 % de la longueur pour rester visibles.

## 11. Checklist de validation (comparer au rendu Front / Profil / Dessus de la fiche)
- [ ] Vue Front : deux éventails symétriques, la lame `slat_6` dépasse la crête.
- [ ] Vue Front : plastron jaune centré en X=0, poitrail crème visible sous le bec.
- [ ] Vue Profil : le bec est la partie la plus avancée (-Y), les plumes de queue sont les plus reculées.
- [ ] Vue Dessus : éventails qui rayonnent depuis les épaules ; angle entre `slat_1` et `slat_6` ≈ 100°.
- [ ] Serres au-dessous du corps, base à z≈0.92 m ; aucune pièce sous z=0.9.
- [ ] Toutes les lames ont le même matériau `wing_yellow` et chaque motif `pattern_red` est sur sa lame.
- [ ] Palette identique à la fiche (7 matériaux, 0 émissif).
- [ ] Shading Flat, 0 modificateur, ≤ 1200 triangles, noms d'objets = ids.
