# Fiche 17 — Bête géode améthyste

![fiche](fiche.png)

> Source : capture `reference.jpg` (modèle low-poly style Roblox). Données machine : `spec.json` (mêmes valeurs que ce document).

## 1. Identité
- **Slug** : `chauve_souris_geode`   **Catégorie** : volant
- **Résumé** : Créature basse violette posée sur le sol, tête large avec yeux vert-jaune et gueule rose à dents blanches ; deux grandes coques de géode ouvertes, remplies de cristaux d'améthyste, lui servent d'ailes et se dressent de part et d'autre de la tête. Pattes avant en lavande avec trois griffes blanc crème chacune.
- **Budget polygones** : ~1500 triangles cible ; ~1532 triangles avec les primitives de la liste (30 pièces)

## 2. Repère, échelle et conventions
- Unités Blender = mètres. Origine = centre du monstre **au sol** (plan z=0). Le monstre **regarde vers -Y** (vue Front Num1 = on voit son visage).
- X = droite (vue de face), Y = profondeur (avant = -Y), Z = haut. `pos` = centre de la pièce en coordonnées **monde** ; `size` = dimensions de la boîte englobante (X,Y,Z locaux) **avant** rotation ; `rot` = Euler XYZ en degrés (ordre Blender XYZ) autour du centre de la pièce.
- `mirror_x: true` ⇒ créer aussi la copie miroir (x → -x ; rot = [rx, -ry, -rz]) : ne PAS la modéliser à la main.
- Dimensions déclarées : L(X) 2.30 × P(Y) 2.50 × H(Z) 1.60 m — mesurées sur les pièces : 2.33 × 2.67 × 1.54 m (z min 0.00).
- Primitives (définies dans `primitives.py` du zip) : box, ico (icosphère facettée, `subdiv` 0 ou 1), cone/cylinder/crystal (`sides`), pyramid, wedge (rampe), triprism (triangle extrudé : épines/plumes/ailerons), octa, torus (`ring_ratio`). `taper` = échelle XY du haut relatif au bas (z local +). Ombrage plat, pas de lissage, pas de subsurf.

## 3. Silhouette par vue
- **Face (Num1)** : Masse trapue et basse, tête large au centre ; deux coques de géode en forme de bol qui montent en V vers l'extérieur jusqu'à environ 1.6 m, leur intérieur améthyste face au spectateur ; deux pattes avant lavande bien écartées, avec trois griffes blanches chacune pointant vers le bas.
- **Profil gauche (Ctrl+Num3, tête à droite)** : Corps horizontal et bas, tête avancée vers -Y avec la gueule ouverte, coque d'aile dressée presque verticale à l'arrière de la tête, inclinée vers +Y ; queue en pointe très courte à l'arrière (déduite).
- **Dos (Ctrl+Num1)** : Dos violet sombre, deux coques de géode arrondies dépassant de chaque côté, la pointe centrale en cristal qui sort entre elles ; pattes arrière cachées (déduites).
- **Dessus (Num7)** : Ovale large et bas, la tête au tiers avant ; les deux coques forment deux arcs symétriques écartés d'environ 1.2 m, leurs intérieurs violets tournés vers l'avant (-Y) à environ 20° vers le centre.

## 4. Palette & matériaux
| id | nom | hex | finition | usage |
|---|---|---|---|---|
| `body_dark` | Violet ardoise | `#4B3F66` | matte | Corps, tête, cou, museau, pattes arrière |
| `body_mid` | Lavande | `#8E6CC4` | matte | Coussinets des pattes avant, oreilles, épines latérales, queue |
| `shell_rim` | Bord de géode | `#6A5A8C` | matte | Coque extérieure et anneau du bord de la géode |
| `amethyst_mid` | Améthyste | `#9B4FE0` | glossy | Fond de la géode, épine centrale |
| `amethyst_bright` | Améthyste claire | `#C77DFF` | glossy | Cristaux du bord de la géode |
| `eye_yellow` | Vert-jaune œil | `#C8F03A` | emissive | Yeux en fente |
| `claw_cream` | Blanc crème | `#EEE8F5` | matte | Griffes |
| `tooth_white` | Dent blanche | `#F7F4FA` | matte | Dents de la gueule |
| `mouth_pink` | Rose langue | `#E0559B` | matte | Intérieur de la gueule et langue |

Règles matériaux : un matériau Principled par id de palette (nom `mat_<id>`), Base Color = hex (en sRGB), Roughness 0.85 (matte) / 0.35 (glossy) / 0.25 + Metallic 0.8 (metal), `emissive` = Emission même couleur, strength 2.0. Aucune texture image, aucun vertex color.

## 5. Pièces (ordre = ordre de construction ; parent avant enfant)
| # | id | nom | groupe | parent | primitive | opts | pos (x,y,z) | size (x,y,z) | rot (deg) | miroir | couleur | détail |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | `body_core` | Corps central | corps | — | ico | subdiv=1 | [0, 0.1, 0.55] | [1.3, 1.5, 0.8] | [0, 0, 0] | non | `body_dark` | Masse basse et large, icosphère facettée aplatie ; racine de toute la hiérarchie. Le dessus n'est pas visible sous les coques (déduit). |
| 2 | `rump` | Arrière-train | corps | `body_core` | ico | subdiv=1 | [0, 0.55, 0.5] | [1.25, 0.8, 0.7] | [0, 0, 0] | non | `body_dark` | Croupe arrondie à l'arrière (déduite, cachée par les coques). |
| 3 | `chest` | Poitrail | corps | `body_core` | ico | subdiv=1 | [0, -0.4, 0.5] | [1.15, 0.7, 0.75] | [0, 0, 0] | non | `body_dark` | Poitrail large qui avance vers -Y et porte la tête et les pattes avant. |
| 4 | `neck` | Cou | corps | `chest` | ico | subdiv=1 | [0, -0.62, 0.78] | [0.8, 0.5, 0.55] | [0, 0, 0] | non | `body_dark` | Court cou épais qui relie le poitrail à la tête, sans espace visible. |
| 5 | `head_c` | Tête | tete | `neck` | ico | subdiv=1 | [0, -0.85, 0.82] | [0.72, 0.64, 0.6] | [0, 0, 0] | non | `body_dark` | Tête large et trapue, légèrement plus haute que large ; facettes visibles. |
| 6 | `snout_c` | Museau | tete | `head_c` | box | taper=0.8 | [0, -1.2, 0.72] | [0.44, 0.36, 0.3] | [0, 0, 0] | non | `body_dark` | Museau en tronc de pyramide, rétréci vers l'avant, gueule ouverte en dessous. |
| 7 | `jaw_c` | Mâchoire inférieure | tete | `head_c` | box | — | [0, -1.14, 0.5] | [0.4, 0.34, 0.12] | [15, 0, 0] | non | `body_dark` | Mâchoire basse, légèrement basculée de 15° vers l'avant (bouche ouverte). |
| 8 | `mouth_c` | Intérieur de gueule | tete | `snout_c` | box | — | [0, -1.3, 0.56] | [0.34, 0.3, 0.1] | [0, 0, 0] | non | `mouth_pink` | Plaque rose entre le museau et la mâchoire, avec la langue visible. |
| 9 | `tooth_up` | Dent supérieure | tete | `snout_c` | cone | sides=4 | [0.12, -1.36, 0.6] | [0.07, 0.07, 0.14] | [180, 0, 0] | oui | `tooth_white` | Dent pointant vers le bas (rot x=180), à la lisière du museau ; copie miroir. |
| 10 | `tooth_low` | Dent inférieure | tete | `jaw_c` | cone | sides=4 | [0.1, -1.3, 0.5] | [0.06, 0.06, 0.12] | [0, 0, 0] | oui | `tooth_white` | Petite dent pointant vers le haut sur la mâchoire ; copie miroir. |
| 11 | `eye_c` | Œil | tete | `head_c` | box | — | [0.24, -1.06, 0.9] | [0.14, 0.05, 0.09] | [0, 20, -15] | oui | `eye_yellow` | Œil en fente vert-jaune émissif, incliné vers le centre ; copie miroir. |
| 12 | `ear_c` | Oreille dressée | tete | `head_c` | cone | sides=4 | [0.2, -0.7, 1.3] | [0.2, 0.18, 0.5] | [0, 15, 0] | oui | `body_mid` | Pointe lavande dressée, inclinée vers l'extérieur de 15° ; copie miroir. |
| 13 | `cheek_spike` | Épine de joue | tete | `head_c` | cone | sides=4 | [0.38, -0.9, 0.66] | [0.1, 0.1, 0.26] | [0, 90, 0] | oui | `body_mid` | Petite pointe lavande qui sort latéralement de la joue, pointe vers l'extérieur (rot y=90) ; copie miroir. |
| 14 | `tail_spine` | Pointe de queue | corps | `rump` | cone | sides=4 | [0, 1, 0.7] | [0.2, 0.2, 0.45] | [-90, 0, 0] | non | `body_mid` | Courte queue en pointe vers +Y (rot x=-90) ; non visible sur la capture, déduite. |
| 15 | `crest_crystal` | Épine centrale | corps | `body_core` | crystal | sides=6 | [0, 0.2, 1.2] | [0.22, 0.22, 0.5] | [0, 0, 0] | non | `amethyst_mid` | Cristal d'améthyste dressé entre les deux coques, dans l'axe du dos (déduit de la capture). |
| 16 | `wing_shell` | Coque de géode | ailes | `body_core` | ico | subdiv=1 | [0.72, 0.2, 0.9] | [0.9, 0.5, 1] | [0, 18, 0] | oui | `shell_rim` | Coque de géode en bol aplati (profondeur Y 0.5) ; tilt de 18° vers l'extérieur par la rotation y ; copie miroir. |
| 17 | `wing_core` | Intérieur de géode | ailes | `wing_shell` | ico | subdiv=1 | [0.66, -0.14, 1] | [0.72, 0.3, 1] | [0, 18, 0] | oui | `amethyst_mid` | Bombement violet qui remplit le bol côté avant : c'est la face améthyste visible de face ; copie miroir. |
| 18 | `wing_rim` | Anneau de bord | ailes | `wing_shell` | torus | sides=12, ring_ratio=0.14 | [0.72, -0.1, 1] | [0.85, 0.85, 0.1] | [90, 18, 0] | oui | `shell_rim` | Bord arrondi de la coque, dans un plan perpendiculaire à Y ; ouvre la silhouette en bol ; copie miroir. |
| 19 | `gem_1` | Cristal intérieur 1 | ailes | `wing_core` | crystal | sides=6 | [0.5, -0.3, 0.82] | [0.2, 0.2, 0.55] | [60, 0, 15] | oui | `amethyst_bright` | Cristal bas du bol, pointe vers l'avant (-Y) et légèrement vers le haut ; copie miroir. |
| 20 | `gem_2` | Cristal intérieur 2 | ailes | `wing_core` | crystal | sides=6 | [0.82, -0.3, 1.12] | [0.18, 0.18, 0.5] | [60, 0, -30] | oui | `amethyst_bright` | Cristal de l'arrière du bol, incliné vers l'extérieur ; copie miroir. |
| 21 | `gem_3` | Cristal intérieur 3 | ailes | `wing_core` | crystal | sides=6 | [0.5, -0.3, 1.3] | [0.16, 0.16, 0.44] | [50, 0, 10] | oui | `amethyst_bright` | Cristal haut du bol, presque vertical ; copie miroir. |
| 22 | `gem_4` | Cristal intérieur 4 | ailes | `wing_core` | crystal | sides=6 | [0.92, -0.3, 0.88] | [0.16, 0.16, 0.42] | [70, 0, -45] | oui | `amethyst_bright` | Petit cristal sur le bord extérieur du bol ; copie miroir. |
| 23 | `gem_5` | Cristal intérieur 5 | ailes | `wing_core` | crystal | sides=6 | [0.7, -0.34, 0.98] | [0.24, 0.24, 0.6] | [80, 0, 0] | oui | `amethyst_bright` | Plus gros cristal, au centre du bol, qui domine la face améthyste ; copie miroir. |
| 24 | `paw_fl` | Patte avant | pattes | `chest` | box | — | [0.75, -0.5, 0.15] | [0.56, 0.62, 0.3] | [0, 0, 0] | oui | `body_dark` | Patte avant trapue, pose plate au sol (z=0) ; copie miroir. |
| 25 | `pad_fl` | Coussinet de patte | pattes | `paw_fl` | cylinder | sides=8 | [0.75, -0.5, 0.3] | [0.62, 0.66, 0.12] | [0, 0, 0] | oui | `body_mid` | Disque lavande à 8 côtés posé sur le dessus de la patte, qui la fait ressembler à une épaulière ; copie miroir. |
| 26 | `claw_fl_1` | Griffe avant interne | pattes | `paw_fl` | cone | sides=5 | [0.55, -0.9, 0.12] | [0.12, 0.12, 0.3] | [120, 0, 0] | oui | `claw_cream` | Griffe blanche pointant vers l'avant et le bas (rot x=120) ; copie miroir. |
| 27 | `claw_fl_2` | Griffe avant centrale | pattes | `paw_fl` | cone | sides=5 | [0.75, -0.95, 0.1] | [0.13, 0.13, 0.34] | [120, 0, 0] | oui | `claw_cream` | Griffe centrale, la plus longue de la patte ; copie miroir. |
| 28 | `claw_fl_3` | Griffe avant externe | pattes | `paw_fl` | cone | sides=5 | [0.95, -0.9, 0.12] | [0.12, 0.12, 0.3] | [120, 0, 0] | oui | `claw_cream` | Griffe externe, un peu plus courte ; copie miroir. |
| 29 | `paw_rl` | Patte arrière | pattes | `rump` | box | — | [0.55, 0.45, 0.2] | [0.46, 0.5, 0.4] | [0, 0, 0] | oui | `body_dark` | Patte arrière plate, cachée en grande partie (déduite) ; copie miroir. |
| 30 | `claw_rl` | Griffe arrière | pattes | `paw_rl` | cone | sides=5 | [0.55, 0.75, 0.08] | [0.1, 0.1, 0.22] | [-120, 0, 0] | oui | `claw_cream` | Griffe blanche pointant vers l'arrière et le bas (rot x=-120), déduite ; copie miroir. |

## 6. Étapes de construction (dans l'ordre)
1. Préparer la scène : unités métriques, grille 0.1 m, caméra orthographique Front (Num1). Créer une collection `monster_17_chauve_souris_geode`. Importer `reference.jpg` (refs/17.jpg) comme image de fond (Front) uniquement pour contrôle visuel. Créer les 9 matériaux de la palette (`mat_body_dark`, `mat_body_mid`, `mat_shell_rim`, `mat_amethyst_mid`, `mat_amethyst_bright`, `mat_eye_yellow`, `mat_claw_cream`, `tooth_white`, `mouth_pink`) avant tout objet.
2. Créer `body_core` (icosphère subdiv 1, mise à l'échelle 1.3×1.5×0.8, centre (0,0.1,0.55)). Appliquer l'échelle (Ctrl+A) ; shading **Flat**. C'est la racine : tous les autres objets seront parentés (Ctrl+P, Keep Transform) à leur `parent` du tableau.
3. Créer `rump` (arrière-train, icosphère) et `chest` (poitrail, icosphère qui avance vers -Y), tous deux parentés à `body_core`. Les deux se chevauchent volontairement.
4. Créer `neck` (cou, icosphère, parent `chest`) puis `head_c` (tête, icosphère 0.72×0.64×0.6 à (0,-0.85,0.82), parent `neck`) : aucun espace visible entre le cou et la tête.
5. Construire le museau `snout_c` (boîte taper 0.8, parent `head_c`) puis la mâchoire `jaw_c` (boîte basculée de +15° sur X, parent `head_c`).
6. Poser la plaque rose `mouth_c` (boîte rose, parent `snout_c`) entre le museau et la mâchoire : elle doit être visible quand la gueule est ouverte.
7. Ajouter les dents : `tooth_up` (cône 4 côtés, rot [180,0,0], parent `snout_c`, miroir X) pointe vers le bas, `tooth_low` (cône 4 côtés, parent `jaw_c`, miroir X) pointe vers le haut.
8. Placer les yeux `eye_c` (boîte vert-jaune émissive 0.14×0.05×0.09, rot [0,20,-15], parent `head_c`, miroir X). Ils doivent être en fente, à la même hauteur que la partie haute du museau.
9. Ajouter `ear_c` (cône 4 côtés lavande dressé, rot [0,15,0], parent `head_c`, miroir X) et `cheek_spike` (cône 4 côtés lavande, rot [0,90,0], parent `head_c`, miroir X) sur les côtés de la tête.
10. Ajouter `tail_spine` (cône 4 côtés, rot [-90,0,0], pointe vers +Y, parent `rump`) à l'arrière et `crest_crystal` (cristal 6 côtés améthyste, parent `body_core`) dressé dans l'axe du dos entre les deux coques.
11. Créer `wing_shell` (icosphère 0.9×0.5×1.2 à (0.72,0.2,1.0), rot [0,18,0], couleur bord de géode, parent `body_core`) puis sa copie miroir X : c'est la coque extérieure, en bol aplati.
12. Créer `wing_core` (icosphère 0.72×0.3×1.0 à (0.66,-0.14,1.0), rot [0,18,0], améthyste, parent `wing_shell`, miroir X) qui bombe la face violette côté avant, et `wing_rim` (tore ring_ratio 0.14, 12 côtés, rot [90,18,0], parent `wing_shell`, miroir X) pour le bord arrondi.
13. Fixer `gem_1` (cristal 6 côtés, rot [60,0,15], parent `wing_core`, miroir X) au bas du bol et `gem_2` (cristal, rot [60,0,-30]) à l'arrière du bol.
14. Ajouter `gem_3` (cristal presque vertical, rot [50,0,10], parent `wing_core`, miroir X) en haut du bol et `gem_4` (rot [70,0,-45]) sur le bord extérieur.
15. Placer le gros cristal `gem_5` (rot [80,0,0], 0.24×0.24×0.6, parent `wing_core`, miroir X) au centre du bol, qui domine la face améthyste.
16. Construire les pattes avant : `paw_fl` (boîte 0.56×0.62×0.5 à (0.75,-0.5,0.25), parent `chest`, miroir X) puis `pad_fl` (cylindre 8 côtés lavande 0.62×0.66×0.12 à z=0.5, parent `paw_fl`, miroir X).
17. Fixer les griffes blanches `claw_fl_1`, `claw_fl_2`, `claw_fl_3` (cônes 5 côtés, rot [120,0,0], parent `paw_fl`, miroir X) : `claw_fl_2` est la plus longue (0.34) ; les deux autres font 0.30.
18. Construire les pattes arrière `paw_rl` (boîte 0.46×0.5×0.4 à (0.55,0.45,0.2), parent `rump`, miroir X) et sa griffe `claw_rl` (cône 5 côtés, rot [-120,0,0], parent `paw_rl`, miroir X), déduites et cachées.
19. Contrôle d'ensemble : comparer Front, Profil gauche et Dessus à la fiche (superposer les vues), vérifier que tout est en shading Flat, appliquer échelles/rotations (Ctrl+A), vérifier les normales (Shift+N), nommer chaque objet exactement par son id (suffixe `.L`/`.R` pour les miroirs) et hiérarchiser selon la colonne parent.

## 7. Contraintes et règles à respecter
- Style low-poly facetté : ombrage Flat partout, aucun modificateur Subdivision, aucun Smooth shading, aucune texture image.
- Toutes les formes sont composées des 10 primitives de `primitives.py` (ico, box, cone, cylinder, pyramid, crystal, wedge, triprism, torus, octa) : ne pas sculpter les coques, ne pas ajouter de détails au-delà de la liste.
- Le monstre regarde vers -Y, centré en X=0, pieds posés exactement sur z=0 ; symétrie parfaite en X pour toutes les pièces marquées `mirror_x`.
- Respecter les couleurs hex de la palette à l'identique ; un matériau par couleur, partagé entre tous les objets.
- Les éléments `emissive` (yeux vert-jaune) utilisent Emission (strength 2.0), pas de lumière de scène.
- Les deux coques de géode sont strictement symétriques : même taille, même tilt de 18° ; les cristaux intérieurs (`gem_1` à `gem_5`) gardent leurs positions relatives.
- Les cristaux de la géode pointent vers l'avant (-Y) : leur rotation X doit rester entre 50° et 80° (valeur 60° par défaut).
- La hauteur de la coque (sommet) ≈ 1.6 m ; le sommet de la tête ≈ 1.1 m ; la tête est la partie la plus avancée côté -Y hormis les griffes.
- Les pièces se chevauchent volontairement (pas d'espace visible entre cou, tête et poitrail) ; aucune géométrie n'est détachée de son parent sans raison.
- Budget : ≤ 1500 triangles au total ; une icosphère = subdiv 1 maximum.
- Chaque objet porte le nom de son `id` de pièce ; hiérarchie conforme à la colonne `parent`.
- Livrer le modèle avec origine au sol (0,0,0) et rotation/échelle appliquées (Ctrl+A) sur tous les objets.

## 8. Pose, rig et animation
- **Pose de référence (celle de la capture)** : Pose neutre statique face caméra, gueule ouverte, pattes avant écartées et posées au sol, coques ouvertes vers l'avant.
- **Idle** : Respiration : poitrail (`chest`) ±2 % en Z sur 1.6 s ; les yeux (`eye_c`) clignotent (scale Z 1 → 0.2 → 1) toutes les 4 s ; les cristaux (`gem_1` à `gem_5`) oscillent de ±3° en X en décalé.
- **Attaque / action** : La mâchoire (`jaw_c`) s'ouvre à +35° en 0.15 s, la tête (`head_c`) avance de 0.3 m vers -Y, les dents (`tooth_up`, `tooth_low`) s'écartent ; les cristaux de la géode se redressent de 15° et la gemme `gem_5` pulse (emission 2→6).

## 9. Éléments flottants et effets visuels
- Aucun objet flottant. Option VFX (moteur de jeu, pas Blender) : petites particules violettes qui tombent des bords des coques (`wing_rim`).

## 10. Pièges fréquents
- Oublier que `size` est donné AVANT rotation : pour pointer un cône vers -Y, utiliser rot [90,0,0] (ou [120,0,0] pour une griffe qui descend) et non échanger X et Z.
- Copies miroir : ne pas mettre l'échelle X à -1 sans recalculer les normales ; utiliser la formule rot = [rx,-ry,-rz] pour les pièces tournées sur Y.
- Ne pas lisser les icosphères : le côté facetté est l'identité visuelle du modèle, y compris pour les coques.
- Les coques ne sont PAS des sphères pleines : le côté avant doit laisser voir la face améthyste (`wing_core`), sinon la géode ressemble à une simple bosse violette.
- Les griffes blanches ne doivent pas être dorées ni lavande : garder le blanc crème de la palette, sinon le contraste avec les pattes disparaît.

## 11. Checklist de validation (comparer au rendu Front / Profil / Dessus de la fiche)
- [ ] Vue Front : les deux coques sont symétriques, sommet ≈ 1.6 m, face améthyste visible à l'intérieur de chacune.
- [ ] Vue Front : deux yeux vert-jaune en fente à la même hauteur, de part et d'autre du museau.
- [ ] Vue Front : six dents blanches visibles dans la gueule rose (deux au museau, quatre sur la mâchoire).
- [ ] Vue Front : pattes avant lavande avec coussinet clair sur le dessus et trois griffes blanches par patte.
- [ ] Vue Profil : la tête est la partie la plus avancée (-Y) ; la queue est la plus reculée (déduite).
- [ ] Vue Dessus : deux coques en arc écartées d'environ 1.2 m, intérieur tourné vers l'avant (-Y).
- [ ] Les 4 pieds touchent z=0 ; aucune pièce n'est sous le sol.
- [ ] Palette identique à la fiche (9 matériaux, 1 émissif), shading Flat, 0 modificateur, ≤ 1500 triangles, noms d'objets = ids.
