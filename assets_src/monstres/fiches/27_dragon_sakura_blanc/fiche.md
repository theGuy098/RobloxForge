# Fiche 27 — Dragon sakura blanc

![fiche](fiche.png)

> Source : capture `reference.jpg` (modèle low-poly style Roblox). Données machine : `spec.json` (mêmes valeurs que ce document).

## 1. Identité
- **Slug** : `dragon_sakura_blanc`   **Catégorie** : bipede
- **Résumé** : Dragon blanc debout sur ses pattes arrière, long cou, tête à crête blanche, gueule rouge, yeux rouges. Dans le dos, un éventail de 6 pétales roses (3 paires) autour d'un moyeu rose vif. Ventre rose, griffes marron, petits pétales roses flottants autour des pieds.
- **Budget polygones** : ~1500 triangles cible ; ~876 triangles avec les primitives de la liste (29 pièces)

## 2. Repère, échelle et conventions
- Unités Blender = mètres. Origine = centre du monstre **au sol** (plan z=0). Le monstre **regarde vers -Y** (vue Front Num1 = on voit son visage).
- X = droite (vue de face), Y = profondeur (avant = -Y), Z = haut. `pos` = centre de la pièce en coordonnées **monde** ; `size` = dimensions de la boîte englobante (X,Y,Z locaux) **avant** rotation ; `rot` = Euler XYZ en degrés (ordre Blender XYZ) autour du centre de la pièce.
- `mirror_x: true` ⇒ créer aussi la copie miroir (x → -x ; rot = [rx, -ry, -rz]) : ne PAS la modéliser à la main.
- Dimensions déclarées : L(X) 1.90 × P(Y) 2.20 × H(Z) 2.40 m — mesurées sur les pièces : 2.08 × 2.45 × 2.59 m (z min -0.08).
- Primitives (définies dans `primitives.py` du zip) : box, ico (icosphère facettée, `subdiv` 0 ou 1), cone/cylinder/crystal (`sides`), pyramid, wedge (rampe), triprism (triangle extrudé : épines/plumes/ailerons), octa, torus (`ring_ratio`). `taper` = échelle XY du haut relatif au bas (z local +). Ombrage plat, pas de lissage, pas de subsurf.

## 3. Silhouette par vue
- **Face (Num1)** : Corps blanc en V avec les deux bras pliés devant le poitrail (griffes marron à hauteur de taille), long cou dressé au centre, tête surmontée d'une crête blanche ; l'éventail de pétales roses dépasse de chaque côté du corps jusqu'à ±0.9 m. Deux jambes arrière écartées, pieds larges.
- **Profil gauche (Ctrl+Num3, tête à droite)** : Silhouette oblique : poitrail avancé, cou incliné vers l'avant à environ 25°, tête la plus avancée (museau vers -Y), pétales de l'éventail qui se dressent derrière le dos, petite queue blanche vers l'arrière. Jambes arrière pliées légèrement.
- **Dos (Ctrl+Num1)** : Éventail rose en demi-cercle (déduit de la capture et de la vue 3/4) : moyeu rose vif à mi-hauteur du dos, six pétales qui s'ouvrent vers le haut et les côtés ; la queue blanche sort sous le moyeu. Dos blanc uni, crête visible au-dessus de la tête.
- **Dessus (Num7)** : Forme en étoile : corps ovale blanc d'environ 0.8 × 0.95 m, cou et tête vers l'avant (-Y), éventail rose en arc de cercle à l'arrière (+Y) sur 1.8 m de large, pieds écartés de ±0.3 m de chaque côté de l'axe.

## 4. Palette & matériaux
| id | nom | hex | finition | usage |
|---|---|---|---|---|
| `white_body` | Blanc corps | `#F4F2F7` | matte | Corps, cou, tête, crête, bras, pattes arrière (surfaces principales) |
| `white_shade` | Blanc ombré | `#DCD8E6` | matte | Avant-bras, tibias (zones un peu plus sombres pour casser le blanc) |
| `belly_pink` | Rose ventre | `#F29BC6` | matte | Ventre, bassin |
| `petal_pink` | Rose pétale | `#F7A7CF` | matte | Les 6 pétales de l'éventail et les pétales flottants |
| `petal_hot` | Rose vif | `#E8457F` | matte | Moyeu de l'éventail (disque rose foncé à la base des pétales) |
| `claw_brown` | Marron griffe | `#8A5A3C` | matte | Griffes des bras et des pieds |
| `eye_red` | Rouge œil | `#E8374F` | emissive | Yeux en amande |
| `mouth_red` | Rouge gueule | `#B02A3A` | matte | Intérieur de la gueule |

Règles matériaux : un matériau Principled par id de palette (nom `mat_<id>`), Base Color = hex (en sRGB), Roughness 0.85 (matte) / 0.35 (glossy) / 0.25 + Metallic 0.8 (metal), `emissive` = Emission même couleur, strength 2.0. Aucune texture image, aucun vertex color.

## 5. Pièces (ordre = ordre de construction ; parent avant enfant)
| # | id | nom | groupe | parent | primitive | opts | pos (x,y,z) | size (x,y,z) | rot (deg) | miroir | couleur | détail |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | `torso` | Torse | corps | — | ico | subdiv=1 | [0, 0.1, 1] | [0.8, 0.95, 0.85] | [0, 0, 0] | non | `white_body` | Masse du torse, icosphère facettée allongée en Y ; racine de toute la hiérarchie. Le haut du torse est un peu plus large que le bas. |
| 2 | `belly` | Ventre | corps | `torso` | ico | subdiv=1 | [0, -0.3, 0.85] | [0.5, 0.45, 0.55] | [0, 0, 0] | non | `belly_pink` | Plaque rose du ventre, dépasse vers -Y sous le poitrail. Elle est bien visible sur la capture entre les bras. |
| 3 | `pelvis` | Bassin | corps | `torso` | ico | subdiv=1 | [0, 0.35, 0.7] | [0.6, 0.45, 0.45] | [0, 0, 0] | non | `white_body` | Bassin blanc qui relie le torse aux jambes arrière. Partie basse du dos, sous le moyeu. |
| 4 | `hub_disc` | Moyeu de l'éventail | eventail | `torso` | cylinder | sides=10 | [0, 0.5, 1.25] | [0.4, 0.4, 0.1] | [90, 0, 0] | non | `petal_hot` | Disque rose vif à 10 côtés, axe dirigé selon Y (rot X 90). Il marque la base des 6 pétales, sur le dos, à mi-hauteur du torse. |
| 5 | `petal_1` | Pétale 1 | eventail | `hub_disc` | triprism | — | [0.123, 0.5, 1.709] | [0.5, 0.06, 0.95] | [0, 15, 0] | oui | `petal_pink` | Pétale le plus haut de la paire, incliné de 15° vers l'extérieur ; sa base part du moyeu. Pointe vers le haut. Copie miroir à gauche. |
| 6 | `petal_2` | Pétale 2 | eventail | `hub_disc` | triprism | — | [0.336, 0.5, 1.586] | [0.5, 0.06, 0.95] | [0, 45, 0] | oui | `petal_pink` | Pétale médian, incliné de 45° vers l'extérieur. Copie miroir à gauche. |
| 7 | `petal_3` | Pétale 3 | eventail | `hub_disc` | triprism | — | [0.459, 0.5, 1.373] | [0.5, 0.06, 0.95] | [0, 75, 0] | oui | `petal_pink` | Pétale le plus latéral, presque horizontal (75°), le plus visible de profil. Copie miroir à gauche. |
| 8 | `tail` | Queue | corps | `torso` | cone | sides=5 | [0, 0.98, 0.75] | [0.14, 0.14, 0.7] | [-75, 0, 0] | non | `white_body` | Petite queue blanche qui part vers l'arrière (+Y), légèrement relevée. Partie non visible en détail sur la capture (déduite). |
| 9 | `neck` | Cou | tete | `torso` | box | taper=0.8 | [0, -0.3, 1.5] | [0.3, 0.3, 0.7] | [25, 0, 0] | non | `white_body` | Long cou fin qui monte du poitrail et s'incline vers l'avant (rot X 25°). Il s'affine vers la tête. |
| 10 | `head` | Tête | tete | `neck` | ico | subdiv=1 | [0, -0.55, 1.95] | [0.42, 0.55, 0.38] | [0, 0, 0] | non | `white_body` | Tête allongée d'avant en arrière, icosphère facettée. Plus haute que large. |
| 11 | `snout` | Museau | tete | `head` | box | — | [0, -0.92, 1.9] | [0.22, 0.42, 0.22] | [0, 0, 0] | non | `white_body` | Museau en prisme droit qui prolonge la tête vers -Y. |
| 12 | `mouth` | Gueule | tete | `head` | box | — | [0, -0.85, 1.78] | [0.16, 0.22, 0.05] | [0, 0, 0] | non | `mouth_red` | Plaque rouge sous le museau, visible entre le museau et la mâchoire. |
| 13 | `jaw` | Mâchoire | tete | `head` | box | — | [0, -0.85, 1.7] | [0.2, 0.34, 0.08] | [15, 0, 0] | non | `white_body` | Mâchoire inférieure fine, basculée de 15° vers l'avant. |
| 14 | `eye` | Œil | tete | `head` | box | — | [0.14, -0.7, 2.03] | [0.12, 0.05, 0.07] | [0, 15, 0] | oui | `eye_red` | Œil rouge en amande, incliné de 15° vers l'intérieur. Copie miroir à gauche. |
| 15 | `crest_horn` | Crête latérale | tete | `head` | triprism | — | [0.13, -0.35, 2.25] | [0.1, 0.5, 0.3] | [-35, 0, 0] | oui | `white_body` | Crête blanche qui part du haut du front et se rabat vers l'arrière (apex vers +Y, incliné de 35°). Copie miroir. |
| 16 | `crest_mid` | Crête centrale | tete | `head` | triprism | — | [0, -0.3, 2.3] | [0.08, 0.38, 0.24] | [-35, 0, 0] | non | `white_body` | Petite crête centrale sur l'axe, dans la continuité des deux crêtes latérales. |
| 17 | `shoulder_ball` | Épaule | bras | `torso` | ico | subdiv=1 | [0.3, -0.35, 1.2] | [0.3, 0.3, 0.3] | [0, 0, 0] | oui | `white_body` | Articulation de l'épaule, sphère facettée qui raccorde le bras au torse. Copie miroir. |
| 18 | `fl_arm` | Bras | bras | `torso` | box | — | [0.32, -0.35, 1] | [0.2, 0.24, 0.55] | [-12, 0, -10] | oui | `white_body` | Bras supérieur blanc, légèrement incliné vers l'avant et l'intérieur. Copie miroir. |
| 19 | `fl_forearm` | Avant-bras | bras | `fl_arm` | box | — | [0.34, -0.6, 0.72] | [0.16, 0.2, 0.42] | [-40, 0, -5] | oui | `white_shade` | Avant-bras plié vers l'avant, ramène la patte devant le ventre. Copie miroir. |
| 20 | `fl_paw` | Patte avant | bras | `fl_forearm` | box | — | [0.35, -0.78, 0.55] | [0.2, 0.22, 0.2] | [0, 0, 0] | oui | `white_body` | Main blanche, plate, qui dépasse vers -Y. Copie miroir. |
| 21 | `fl_claw_a` | Griffe de bras interne | bras | `fl_paw` | cone | sides=4 | [0.29, -0.92, 0.5] | [0.05, 0.05, 0.14] | [90, 0, 0] | oui | `claw_brown` | Griffe marron pointant vers -Y (rot X 90). Copie miroir. |
| 22 | `fl_claw_b` | Griffe de bras externe | bras | `fl_paw` | cone | sides=4 | [0.41, -0.92, 0.5] | [0.05, 0.05, 0.14] | [90, 0, 0] | oui | `claw_brown` | Seconde griffe marron de la main, côté externe. Copie miroir. |
| 23 | `rl_thigh` | Cuisse arrière | jambes | `torso` | box | — | [0.3, 0.1, 0.6] | [0.3, 0.4, 0.5] | [0, 0, 0] | oui | `white_body` | Cuisse blanche épaisse qui descend du bassin. Copie miroir. |
| 24 | `rl_shin` | Tibia | jambes | `rl_thigh` | box | — | [0.3, 0, 0.2] | [0.2, 0.24, 0.4] | [0, 0, 0] | oui | `white_shade` | Tibia plus fin que la cuisse, légèrement plus sombre. Copie miroir. |
| 25 | `rl_foot` | Pied arrière | jambes | `rl_shin` | box | — | [0.3, -0.12, 0.07] | [0.3, 0.46, 0.14] | [0, 0, 0] | oui | `white_body` | Pied large et plat, posé à z=0, qui dépasse vers -Y. Copie miroir. |
| 26 | `rl_claw_a` | Griffe de pied interne | jambes | `rl_foot` | cone | sides=4 | [0.2, -0.4, 0.05] | [0.08, 0.08, 0.2] | [90, 0, 0] | oui | `claw_brown` | Griffe marron du pied, pointée vers -Y. Copie miroir. |
| 27 | `rl_claw_b` | Griffe de pied externe | jambes | `rl_foot` | cone | sides=4 | [0.4, -0.4, 0.05] | [0.08, 0.08, 0.2] | [90, 0, 0] | oui | `claw_brown` | Seconde griffe marron du pied, côté externe. Copie miroir. |
| 28 | `petal_float_a` | Pétale flottant A | pétales flottants | `torso` | triprism | — | [-1.05, -0.1, 0.45] | [0.25, 0.04, 0.6] | [0, -30, -50] | non | `petal_pink` | Pétale rose isolé qui flotte à gauche du monstre, incliné. Pas de miroir : il n'est pas symétrique. |
| 29 | `petal_float_b` | Pétale flottant B | pétales flottants | `torso` | triprism | — | [-1, -0.6, 0.15] | [0.2, 0.03, 0.45] | [0, 0, -80] | non | `petal_pink` | Petit pétale flottant près du sol, à gauche, quasi horizontal. |

## 6. Étapes de construction (dans l'ordre)
1. Préparer la scène : unités métriques, grille 0.5 m, caméra orthographique Front (Num1). Créer une collection `monster_27_dragon_sakura_blanc`. Importer `reference.jpg` comme image de fond (Front) uniquement pour contrôle visuel. Créer les 8 matériaux de la palette (`mat_white_body`, `mat_white_shade`, `mat_belly_pink`, `mat_petal_pink`, `mat_petal_hot`, `mat_claw_brown`, `mat_eye_red`, `mat_mouth_red`) avant tout objet.
2. Créer `torso` (icosphère subdiv 1, mise à l'échelle 0.8×0.95×0.85, centre (0,0.1,1.0)). Appliquer l'échelle (Ctrl+A) ; shading Flat. C'est la racine : tous les autres objets seront parentés (Ctrl+P, Keep Transform) à leur `parent` du tableau.
3. Ajouter `belly` (icosphère rose, avant du torse) et `pelvis` (icosphère blanche, bas du dos). Les deux se chevauchent volontairement avec `torso`.
4. Poser le moyeu de l'éventail `hub_disc` (cylindre 10 côtés, rot [90,0,0], sur le dos à y=0.5, z=1.25) puis `petal_1`, `petal_2`, `petal_3` (prismes triangulaires roses, base sur le moyeu, pointe vers le haut) : créer le côté +X puis la copie miroir X pour former les 6 pétales.
5. Ajouter `tail` (cône 5 côtés blanc, rot [-75,0,0], pointe vers +Y) à l'arrière du bassin. Si la queue n'est pas visible sur la capture, elle reste déduite.
6. Construire le cou `neck` (boîte taper 0.8, rot [25,0,0]) qui monte du poitrail et s'incline vers l'avant, puis la tête `head` (icosphère 0.42×0.55×0.38 à (0,-0.55,1.95)).
7. Ajouter le museau `snout` (boîte à l'avant de la tête, centre (0,-0.92,1.9)), la plaque rouge `mouth` (intérieur de gueule) et la mâchoire `jaw` (boîte fine, rot [15,0,0]).
8. Poser les yeux `eye` (boîtes émissives rouges, rot [0,15,0], miroir X) sur les côtés de la tête.
9. Construire la crête : `crest_horn` (prismes triangulaires blancs, rot [-35,0,0], miroir X) puis `crest_mid` (prisme central, même rotation) au sommet de la tête.
10. Poser les épaules `shoulder_ball` (icosphères, x=±0.3) puis les bras `fl_arm` (boîte blanche, rot [-12,0,-10], miroir X) et les avant-bras `fl_forearm` (boîte légèrement plus sombre, rot [-40,0,-5], miroir X).
11. Ajouter les mains `fl_paw` (boîtes blanches plates au bout des avant-bras) puis leurs griffes `fl_claw_a` et `fl_claw_b` (cônes 4 côtés marron, rot [90,0,0], miroir X).
12. Construire les jambes arrière : `rl_thigh` (cuisse blanche, x=±0.3), `rl_shin` (tibia plus sombre) puis `rl_foot` (pied plat, dont la face basse est posée à z=0).
13. Ajouter les griffes des pieds `rl_claw_a` et `rl_claw_b` (cônes 4 côtés marron, rot [90,0,0], miroir X). Vérifier que les deux pieds touchent exactement z=0.
14. Poser les pétales flottants `petal_float_a` (prisme rose incliné à gauche, sans miroir) et `petal_float_b` (petit prisme rose près du sol, sans miroir).
15. Contrôle d'ensemble : comparer Front, Profil gauche et Dessus à la capture (superposer les vues), vérifier que tout est en shading Flat, appliquer échelles/rotations (Ctrl+A), vérifier les normales (Shift+N), nommer chaque objet exactement par son id (suffixe `.L`/`.R` pour les miroirs) et hiérarchiser selon la colonne parent.

## 7. Contraintes et règles à respecter
- Style low-poly facetté : ombrage Flat partout, aucun modificateur Subdivision, aucun Smooth shading, aucune texture image.
- Toutes les formes sont composées des primitives de `primitives.py` (ico, box, cone, cylinder, pyramid, crystal, wedge, triprism, torus, octa) : ne pas sculpter, ne pas ajouter de détails au-delà de la liste.
- Le dragon regarde vers -Y, centré en X=0, pieds posés exactement sur z=0 ; symétrie parfaite en X pour toutes les pièces marquées `mirror_x`.
- Respecter les couleurs hex de la palette à l'identique ; un matériau par couleur, partagé entre tous les objets.
- Les 6 pétales forment un éventail de 3 paires (angles 15°, 45°, 75° par rapport à la verticale) autour du moyeu `hub_disc` ; ils ne se croisent pas avec le torse.
- Le moyeu `hub_disc` reste de couleur rose vif (`petal_hot`) et les pétales en rose clair (`petal_pink`) : ne pas les inverser.
- L'œil `eye` est le seul élément émissif (Emission strength 2.0), pas de lumière de scène.
- La crête est blanche (`white_body`), pas dorée ni rose.
- Les pétales flottants (`petal_float_a`, `petal_float_b`) sont à l'extérieur de l'éventail, à gauche ; ce ne sont pas des pièces symétriques.
- Budget : ≤ 1500 triangles au total ; une icosphère = subdiv 1 maximum.
- Chaque objet porte le nom de son `id` de pièce ; hiérarchie conforme à la colonne `parent`.
- Livrer le modèle avec origine au sol (0,0,0) et rotation/échelle appliquées (Ctrl+A) sur tous les objets.

## 8. Pose, rig et animation
- **Pose de référence (celle de la capture)** : Pose neutre statique face caméra, dragon debout sur ses pattes arrière, bras pliés devant le poitrail, éventail de pétales ouvert dans le dos.
- **Idle** : Respiration : torse (`torso`) ±2 % en Z sur 1.6 s ; cou et tête oscillent ±3° en Z ; pétales flottants (`petal_float_a`, `petal_float_b`) tournent lentement sur Z (±10°).
- **Attaque / action** : Gueule (`jaw`) s'ouvre de +30° en 0.15 s, tête en avant de 0.2 m, yeux (`eye`) pulsent (emission 2→5), éventail `hub_disc` se déploie de +10° en arrière.

## 9. Éléments flottants et effets visuels
- Aucun objet flottant obligatoire. Option VFX (moteur de jeu, pas Blender) : pétales roses qui tombent lentement autour du dragon.

## 10. Pièges fréquents
- Oublier que `size` est donné AVANT rotation : pour les pétales, la base du prisme est sur le moyeu et la rotation Y doit être appliquée après le centrage.
- Copies miroir : ne pas simplement mettre l'échelle X à -1 sans recalculer les normales ; utiliser la formule rot = [rx,-ry,-rz].
- Ne pas oublier `mirror_x` sur les enfants : les positions sont en coordonnées monde, donc chaque bras, pied et griffe a besoin de sa propre copie.
- Ne pas lisser les icosphères : le côté facetté est l'identité visuelle du modèle.
- Le blanc du corps et le blanc ombré des tibias et avant-bras sont proches : garder la différence de teinte, sinon la silhouette se confond.

## 11. Checklist de validation (comparer au rendu Front / Profil / Dessus de la fiche)
- [ ] Vue Front : le dragon est symétrique, la crête est centrée, l'éventail déborde de chaque côté du corps.
- [ ] Vue Front : les 6 pétales roses sont visibles en 3 paires, les pétales se détachent du moyeu rose vif.
- [ ] Vue Profil : le cou s'incline vers l'avant, la tête est la partie la plus avancée (-Y) ; la queue est la plus reculée.
- [ ] Vue Dessus : le corps est ovale, l'éventail forme un arc à l'arrière (+Y).
- [ ] Les 2 pieds arrière et les 2 pieds avant ont leurs griffes marron ; les pieds avant ne touchent pas le sol.
- [ ] Les 4 pieds touchent z=0 ; aucune pièce n'est sous le sol.
- [ ] Palette identique à la fiche (8 matériaux, 1 émissif : les yeux).
- [ ] Shading Flat, 0 modificateur, ≤ 1500 triangles, noms d'objets = ids.
