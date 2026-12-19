# Fiche 01 — Cerbère à trois têtes couronnées

![fiche](fiche.png)

> Source : capture `reference.jpg` (modèle low-poly style Roblox). Données machine : `spec.json` (mêmes valeurs que ce document).

## 1. Identité
- **Slug** : `cerbere_couronne`   **Catégorie** : quadrupede
- **Résumé** : Gros chien noir-violet trapu à trois têtes ; chaque tête porte une couronne dorée à gemme verte. Ceinture dorée en V avec médaillon rond à gemme au poitrail, bracelets et chaînes dorées aux pattes avant, veines vertes lumineuses.
- **Budget polygones** : ~1800 triangles cible ; ~1630 triangles avec les primitives de la liste (43 pièces)

## 2. Repère, échelle et conventions
- Unités Blender = mètres. Origine = centre du monstre **au sol** (plan z=0). Le monstre **regarde vers -Y** (vue Front Num1 = on voit son visage).
- X = droite (vue de face), Y = profondeur (avant = -Y), Z = haut. `pos` = centre de la pièce en coordonnées **monde** ; `size` = dimensions de la boîte englobante (X,Y,Z locaux) **avant** rotation ; `rot` = Euler XYZ en degrés (ordre Blender XYZ) autour du centre de la pièce.
- `mirror_x: true` ⇒ créer aussi la copie miroir (x → -x ; rot = [rx, -ry, -rz]) : ne PAS la modéliser à la main.
- Dimensions déclarées : L(X) 2.40 × P(Y) 2.50 × H(Z) 1.90 m — mesurées sur les pièces : 2.44 × 2.65 × 1.92 m (z min -0.01).
- Primitives (définies dans `primitives.py` du zip) : box, ico (icosphère facettée, `subdiv` 0 ou 1), cone/cylinder/crystal (`sides`), pyramid, wedge (rampe), triprism (triangle extrudé : épines/plumes/ailerons), octa, torus (`ring_ratio`). `taper` = échelle XY du haut relatif au bas (z local +). Ombrage plat, pas de lissage, pas de subsurf.

## 3. Silhouette par vue
- **Face (Num1)** : Trois têtes en éventail : la centrale plus haute (couronne au sommet), les deux latérales plus basses et tournées vers l'extérieur ; poitrail large avec médaillon rond doré au milieu ; deux pattes avant épaisses bien écartées.
- **Profil gauche (Ctrl+Num3, tête à droite)** : Corps bas et massif, poitrail qui avance, tête centrale avancée avec gueule ouverte vers -Y, éclats dorsaux en dents de scie, petite queue relevée à l'arrière.
- **Dos (Ctrl+Num1)** : Large masse noire arrondie, trois éclats dorsaux alignés, deux épines d'épaules symétriques, les trois nuques couronnées dépassent de chaque côté.
- **Dessus (Num7)** : Ovale large (≈ 1.35 × 1.35 + poitrail) avec trois museaux qui rayonnent vers l'avant (-Y) en éventail à ±20° ; ceinture en V visible sur le dos des épaules.

## 4. Palette & matériaux
| id | nom | hex | finition | usage |
|---|---|---|---|---|
| `fur_dark` | Noir violacé | `#1F1B30` | matte | Corps, têtes, pattes |
| `fur_mid` | Violet gris | `#4A4066` | matte | Croupe, éclats de fourrure |
| `gold` | Or | `#E3B13A` | metal | Couronnes, ceinture, bracelets, chaînes, griffes |
| `gem_green` | Émeraude | `#2FD08A` | emissive | Gemmes (couronnes, médaillon) |
| `eye_green` | Vert œil | `#52F5A8` | emissive | Yeux |
| `glow_green` | Vert néon | `#29E6A0` | emissive | Veines lumineuses des pattes |
| `mouth_red` | Rouge gueule | `#B02A3A` | matte | Intérieur des gueules |
| `fang_cream` | Crème croc | `#F2E3C0` | matte | Crocs |

Règles matériaux : un matériau Principled par id de palette (nom `mat_<id>`), Base Color = hex (en sRGB), Roughness 0.85 (matte) / 0.35 (glossy) / 0.25 + Metallic 0.8 (metal), `emissive` = Emission même couleur, strength 2.0. Aucune texture image, aucun vertex color.

## 5. Pièces (ordre = ordre de construction ; parent avant enfant)
| # | id | nom | groupe | parent | primitive | opts | pos (x,y,z) | size (x,y,z) | rot (deg) | miroir | couleur | détail |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | `body_core` | Corps central | corps | — | ico | subdiv=1 | [0, 0.15, 0.85] | [1.35, 1.35, 1] | [0, 0, 0] | non | `fur_dark` | Masse centrale trapue, icosphère facettée aplatie : c'est la racine de toute la hiérarchie. |
| 2 | `chest` | Poitrail | corps | `body_core` | ico | subdiv=1 | [0, -0.25, 0.85] | [1.2, 0.75, 0.95] | [0, 0, 0] | non | `fur_dark` | Poitrail large qui avance vers -Y et porte les 3 cous/têtes et la ceinture. |
| 3 | `rump` | Arrière-train | corps | `body_core` | ico | subdiv=1 | [0, 0.6, 0.8] | [1, 0.7, 0.8] | [0, 0, 0] | non | `fur_mid` | Croupe un peu plus claire (violet gris) pour casser le noir. |
| 4 | `tail_stub` | Moignon de queue | corps | `rump` | cone | sides=5 | [0, 1.05, 0.95] | [0.22, 0.22, 0.5] | [-70, 0, 0] | non | `fur_mid` | Petite pointe relevée vers l'arrière (non visible sur la capture, déduite). |
| 5 | `spine_shard_1` | Éclat dorsal 1 | pelage | `body_core` | cone | sides=4 | [0, 0, 1.45] | [0.32, 0.3, 0.5] | [-15, 0, 0] | non | `fur_mid` | Épine de fourrure en pyramide, pointe vers le haut et légèrement vers l'arrière. |
| 6 | `spine_shard_2` | Éclat dorsal 2 | pelage | `body_core` | cone | sides=4 | [0, 0.5, 1.42] | [0.3, 0.3, 0.46] | [-20, 0, 0] | non | `fur_mid` | Idem, un peu plus petit, alignés sur l'axe X=0. |
| 7 | `spine_shard_3` | Éclat dorsal 3 | pelage | `rump` | cone | sides=4 | [0, 0.9, 1.25] | [0.26, 0.26, 0.4] | [-30, 0, 0] | non | `fur_mid` | Dernier éclat avant la queue. |
| 8 | `shoulder_shard` | Éclat d'épaule | pelage | `chest` | cone | sides=4 | [0.62, -0.1, 1.38] | [0.3, 0.3, 0.46] | [-15, 14, 0] | oui | `fur_mid` | Épine d'épaule inclinée vers l'extérieur et l'arrière (copie miroir à gauche). |
| 9 | `belt_band` | Sangle de ceinture | ceinture | `chest` | box | — | [0.42, -0.6, 0.98] | [0.55, 0.14, 0.24] | [0, -25, 0] | oui | `gold` | Bande dorée large qui monte en V vers les épaules depuis le médaillon (copie miroir). |
| 10 | `belt_wheel` | Médaillon rond | ceinture | `chest` | cylinder | sides=12 | [0, -0.68, 0.9] | [0.5, 0.5, 0.12] | [90, 0, 0] | non | `gold` | Disque doré à 12 côtés, axe dirigé vers -Y, au centre exact du poitrail. |
| 11 | `belt_ring` | Anneau du médaillon | ceinture | `belt_wheel` | torus | sides=12, ring_ratio=0.2 | [0, -0.72, 0.9] | [0.62, 0.62, 0.08] | [90, 0, 0] | non | `gold` | Anneau doré en relief autour du disque (ouvre la silhouette ronde). |
| 12 | `belt_gem` | Gemme du médaillon | ceinture | `belt_wheel` | octa | — | [0, -0.78, 0.9] | [0.24, 0.14, 0.24] | [0, 0, 0] | non | `gem_green` | Octaèdre vert émissif au centre du médaillon. |
| 13 | `fl_leg` | Patte avant | pattes | `chest` | box | taper=0.85 | [0.5, -0.45, 0.4] | [0.46, 0.5, 0.8] | [0, 0, 0] | oui | `fur_dark` | Patte épaisse légèrement conique, descend de la poitrine au sol (miroir à gauche). |
| 14 | `fl_paw` | Pied avant | pattes | `fl_leg` | box | — | [0.5, -0.58, 0.1] | [0.52, 0.66, 0.22] | [0, 0, 0] | oui | `fur_dark` | Pied large et plat, dépasse vers l'avant (-Y). |
| 15 | `fl_cuff` | Bracelet de cheville | pattes | `fl_leg` | cylinder | sides=8 | [0.5, -0.45, 0.28] | [0.54, 0.54, 0.14] | [0, 0, 0] | oui | `gold` | Anneau doré à 8 côtés autour de la cheville. |
| 16 | `fl_glow` | Veine lumineuse | pattes | `fl_leg` | box | — | [0.7, -0.62, 0.5] | [0.04, 0.05, 0.5] | [0, 0, 0] | oui | `glow_green` | Filet vert émissif collé sur le côté extérieur de la patte, légèrement incliné. |
| 17 | `chain_a` | Maillon de chaîne A | pattes | `fl_cuff` | torus | sides=8, ring_ratio=0.3 | [0.74, -0.4, 0.24] | [0.24, 0.24, 0.07] | [0, 60, 0] | oui | `gold` | Maillon doré ovale pendant du bracelet vers l'extérieur. |
| 18 | `chain_b` | Maillon de chaîne B | pattes | `chain_a` | torus | sides=8, ring_ratio=0.3 | [0.86, -0.4, 0.1] | [0.24, 0.24, 0.07] | [0, -30, 0] | oui | `gold` | Second maillon, pivoté de 90° par rapport au premier, touche presque le sol. |
| 19 | `claw_in` | Griffe avant interne | pattes | `fl_paw` | cone | sides=5 | [0.34, -0.98, 0.1] | [0.12, 0.12, 0.26] | [90, 0, 0] | oui | `gold` | Griffe dorée pointant vers l'avant (-Y), côté interne. |
| 20 | `claw_mid` | Griffe avant centrale | pattes | `fl_paw` | cone | sides=5 | [0.5, -1, 0.1] | [0.13, 0.13, 0.3] | [90, 0, 0] | oui | `gold` | Griffe centrale, la plus longue. |
| 21 | `claw_out` | Griffe avant externe | pattes | `fl_paw` | cone | sides=5 | [0.66, -0.98, 0.1] | [0.12, 0.12, 0.26] | [90, 0, 0] | oui | `gold` | Griffe externe. |
| 22 | `rl_leg` | Patte arrière | pattes | `rump` | box | taper=0.85 | [0.45, 0.75, 0.42] | [0.46, 0.5, 0.84] | [0, 0, 0] | oui | `fur_dark` | Patte arrière trapue, un peu plus courte visuellement (miroir à gauche). |
| 23 | `rl_paw` | Pied arrière | pattes | `rl_leg` | box | — | [0.45, 0.65, 0.1] | [0.5, 0.6, 0.2] | [0, 0, 0] | oui | `fur_dark` | Pied arrière plat. |
| 24 | `rl_claw` | Griffe arrière | pattes | `rl_paw` | cone | sides=5 | [0.45, 0.28, 0.09] | [0.14, 0.14, 0.28] | [90, 0, 0] | oui | `gold` | Griffe dorée centrale, orientée -Y. |
| 25 | `head_c` | Tête centrale | tete centrale | `chest` | ico | subdiv=1 | [0, -0.78, 1.28] | [0.64, 0.64, 0.58] | [0, 0, 0] | non | `fur_dark` | Tête principale, la plus haute et la plus grosse ; icosphère facettée. |
| 26 | `snout_c` | Museau central | tete centrale | `head_c` | box | taper=0.8 | [0, -1.12, 1.2] | [0.38, 0.5, 0.28] | [0, 0, 0] | non | `fur_dark` | Museau en tronc de pyramide, rétréci vers l'avant, bouche ouverte. |
| 27 | `jaw_c` | Mâchoire centrale | tete centrale | `head_c` | box | — | [0, -1.1, 1] | [0.36, 0.46, 0.1] | [20, 0, 0] | non | `fur_dark` | Mâchoire inférieure basculée vers le bas de 20° (bouche ouverte). |
| 28 | `mouth_c` | Intérieur de gueule | tete centrale | `snout_c` | box | — | [0, -1.1, 1.1] | [0.3, 0.42, 0.1] | [0, 0, 0] | non | `mouth_red` | Plaque rouge entre museau et mâchoire (visible bouche ouverte). |
| 29 | `fang_c` | Croc supérieur | tete centrale | `snout_c` | cone | sides=4 | [0.12, -1.32, 1.07] | [0.07, 0.07, 0.18] | [180, 0, 0] | oui | `fang_cream` | Croc crème pointant vers le bas (rot x=180), copie miroir. |
| 30 | `fang_low_c` | Croc inférieur | tete centrale | `jaw_c` | cone | sides=4 | [0.1, -1.3, 1.02] | [0.06, 0.06, 0.14] | [0, 0, 0] | oui | `fang_cream` | Croc crème pointant vers le haut. |
| 31 | `eye_c` | Œil central | tete centrale | `head_c` | box | — | [0.17, -1.05, 1.4] | [0.13, 0.05, 0.07] | [0, 12, 0] | oui | `eye_green` | Œil vert lumineux en fente, légèrement incliné vers le bas à l'intérieur. |
| 32 | `ear_c` | Oreille centrale | tete centrale | `head_c` | cone | sides=4 | [0.22, -0.7, 1.68] | [0.22, 0.2, 0.42] | [0, 12, 0] | oui | `fur_dark` | Oreille pyramidale dressée et inclinée vers l'extérieur. |
| 33 | `crown_c` | Couronne centrale | tete centrale | `head_c` | box | taper=0.85 | [0, -0.9, 1.63] | [0.5, 0.34, 0.18] | [-10, 0, 0] | non | `gold` | Bandeau doré en trapèze posé sur le front. |
| 34 | `crown_horn_c` | Pointe de couronne | tete centrale | `crown_c` | triprism | — | [0.25, -0.88, 1.76] | [0.16, 0.1, 0.3] | [0, 0, 0] | oui | `gold` | Pointe dorée triangulaire sur chaque bord de la couronne. |
| 35 | `crown_gem_c` | Gemme de couronne | tete centrale | `crown_c` | octa | — | [0, -0.97, 1.74] | [0.22, 0.14, 0.32] | [0, 0, 0] | non | `gem_green` | Grosse gemme verte émissive au centre de la couronne. |
| 36 | `head_s` | Tête latérale | tetes laterales | `chest` | ico | subdiv=1 | [0.88, -0.62, 1.12] | [0.5, 0.5, 0.46] | [0, 0, 20] | oui | `fur_dark` | Tête plus petite, plus basse, tournée vers l'extérieur (copie miroir). |
| 37 | `snout_s` | Museau latéral | tetes laterales | `head_s` | box | taper=0.8 | [1, -0.93, 1.05] | [0.3, 0.45, 0.24] | [0, 0, 20] | oui | `fur_dark` | Museau en tronc de pyramide orienté vers l'avant-extérieur. |
| 38 | `jaw_s` | Mâchoire latérale | tetes laterales | `head_s` | box | — | [0.99, -0.9, 0.9] | [0.28, 0.4, 0.08] | [20, 0, 20] | oui | `fur_dark` | Mâchoire basculée de 20°, bouche ouverte. |
| 39 | `eye_s` | Œil latéral | tetes laterales | `head_s` | box | — | [0.96, -0.86, 1.26] | [0.1, 0.05, 0.06] | [0, 12, 20] | oui | `eye_green` | Œil vert lumineux. |
| 40 | `ear_s` | Oreille latérale | tetes laterales | `head_s` | cone | sides=4 | [1.06, -0.56, 1.45] | [0.18, 0.16, 0.34] | [0, 20, 0] | oui | `fur_dark` | Oreille pyramidale inclinée vers l'extérieur. |
| 41 | `crown_s` | Couronne latérale | tetes laterales | `head_s` | box | taper=0.85 | [0.93, -0.72, 1.4] | [0.34, 0.26, 0.14] | [-10, 0, 20] | oui | `gold` | Petit bandeau doré incliné comme la tête. |
| 42 | `crown_gem_s` | Gemme latérale | tetes laterales | `crown_s` | octa | — | [0.97, -0.8, 1.5] | [0.16, 0.1, 0.24] | [0, 0, 0] | oui | `gem_green` | Gemme verte émissive. |
| 43 | `fang_s` | Croc latéral | tetes laterales | `snout_s` | cone | sides=4 | [1.1, -1.14, 0.96] | [0.06, 0.06, 0.15] | [180, 0, 0] | oui | `fang_cream` | Croc crème pointant vers le bas. |

## 6. Étapes de construction (dans l'ordre)
1. Préparer la scène : unités métriques, grille 0.5 m, caméra orthographique Front (Num1). Créer une collection `monster_01_cerbere_couronne`. Importer `reference.jpg` comme image de fond (Front) uniquement pour contrôle visuel. Créer les 8 matériaux de la palette (`mat_fur_dark`, …) avant tout objet.
2. Créer `body_core` (icosphère subdiv 1, mise à l'échelle 1.35×1.35×1.0, centre (0,0.15,0.85)). Appliquer l'échelle (Ctrl+A) ; shading **Flat**. C'est la racine : tous les autres objets seront parentés (Ctrl+P, Keep Transform) à leur `parent` du tableau.
3. Créer `chest` puis `rump` (icosphères, mêmes réglages). `chest` avance vers -Y et se chevauche volontairement avec `body_core` ; `rump` est de couleur `fur_mid`. Ajouter `tail_stub` (cône 5 côtés) incliné de -70° sur X, pointe vers +Y.
4. Poser les éclats de pelage : `spine_shard_1`, `spine_shard_2`, `spine_shard_3` (cônes 4 côtés, pointe vers le haut/arrière, de plus en plus petits) puis `shoulder_shard` (cône 4 côtés à x=+0.62) ; créer sa copie miroir X en x=-0.62 avec le modificateur Mirror ou la formule de `fiche.md` (rot = [rx,-ry,-rz]).
5. Construire les pattes avant : `fl_leg` (boîte avec taper 0.85 : le haut est plus étroit) à x=±0.5, puis `fl_paw` (boîte plate qui dépasse vers l'avant), `fl_cuff` (cylindre 8 côtés doré à z=0.28). Toujours créer le côté +X d'abord puis la copie miroir.
6. Ajouter `fl_glow` (boîte très fine 0.04×0.05×0.5, matériau émissif `mat_glow_green`) collée sur le flanc extérieur de chaque patte avant (x=±0.7). Elle doit dépasser de la patte de 1 cm, pas plus.
7. Fabriquer la chaîne : `chain_a` (tore 8 segments, ring_ratio 0.3, rot [0,60,0]) accrochée au bracelet côté extérieur (x=±0.74), puis `chain_b` (même tore, rot [0,-30,0], x=±0.86, z=0.10). Les deux maillons ne doivent pas se traverser : un léger chevauchement suffit.
8. Ajouter les griffes avant `claw_in`, `claw_mid`, `claw_out` (cônes 5 côtés, rot [90,0,0] pour pointer vers -Y), dorées, trois par patte, `claw_mid` plus longue (0.30) que les deux autres (0.26).
9. Construire les pattes arrière : `rl_leg` (boîte taper 0.85 à x=±0.45, y=0.75), `rl_paw` (boîte plate) et `rl_claw` (un cône doré pointant -Y). Vérifier que les 4 pieds touchent exactement z=0.
10. Poser la ceinture : `belt_wheel` (cylindre 12 côtés, rot [90,0,0], au centre du poitrail), `belt_ring` (tore ring_ratio 0.2 autour du disque), `belt_gem` (octaèdre émissif au centre) puis `belt_band` (boîte dorée à rot [0,-25,0], x=+0.42, avec sa copie miroir) pour former un V qui monte vers les épaules.
11. Construire la tête centrale : `head_c` (icosphère subdiv 1, 0.64×0.64×0.58 à (0,-0.78,1.28)), `snout_c` (boîte, taper 0.8, vers -Y), `jaw_c` (boîte fine tournée de +20° sur X = bouche ouverte), `mouth_c` (plaque rouge entre les deux).
12. Dents et yeux de la tête centrale : `fang_c` (cône 4 côtés, rot [180,0,0] = pointe en bas) et `fang_low_c` (même cône pointe en haut) avec copies miroir ; `eye_c` (boîte émissive 0.13×0.05×0.07, rot [0,12,0], miroir) ; `ear_c` (cône 4 côtés dressé, rot [0,12,0], miroir).
13. Couronne centrale : `crown_c` (boîte taper 0.85, rot [-10,0,0], dorée), `crown_horn_c` (prisme triangulaire doré sur chaque bord, miroir) et `crown_gem_c` (octaèdre vert émissif 0.22×0.14×0.32 au centre).
14. Têtes latérales (côté +X puis miroir) : `head_s` (icosphère, rot Z=+20°), `snout_s` (taper 0.8, rot Z=+20°), `jaw_s` (rot [20,0,20]), `eye_s`, `ear_s`, `fang_s`. Tout est tourné de 20° vers l'extérieur pour que les trois gueules s'ouvrent en éventail.
15. Couronnes latérales : `crown_s` (boîte dorée taper 0.85, rot [-10,0,20]) et `crown_gem_s` (octaèdre vert émissif) avec miroir. Elles sont 40 % plus petites que la couronne centrale.
16. Contrôle d'ensemble : comparer Front, Profil gauche et Dessus à la fiche (superposer les vues), vérifier que tout est en shading Flat, appliquer échelles/rotations (Ctrl+A), vérifier les normales (Shift+N), nommer chaque objet exactement par son id (suffixe `.L`/`.R` pour les miroirs) et hiérarchiser selon la colonne parent.

## 7. Contraintes et règles à respecter
- Style low-poly facetté : ombrage Flat partout, aucun modificateur Subdivision, aucun Smooth shading, aucune texture image.
- Toutes les formes sont composées des 10 primitives de `primitives.py` (ico, box, cone, cylinder, pyramid, crystal, wedge, triprism, torus, octa) : ne pas sculpter, ne pas ajouter de détails au-delà de la liste.
- Le monstre regarde vers -Y, centré en X=0, pieds posés exactement sur z=0 ; symétrie parfaite en X pour toutes les pièces marquées `mirror_x`.
- Respecter les couleurs hex de la palette à l'identique ; un matériau par couleur, partagé entre tous les objets.
- Les éléments `emissive` (gemmes, yeux, veines) utilisent Emission (strength 2.0), pas de lumière de scène.
- Les trois têtes doivent avoir exactement les mêmes proportions relatives : latérales = 78 % de la centrale ; couronnes latérales = 60 % de la couronne centrale.
- La tête centrale est la plus haute ; son sommet de couronne ≈ 1.9 m, les têtes latérales culminent ≈ 1.6 m.
- Les pièces se chevauchent volontairement (pas d'espace visible entre cou/tête/museau) ; aucune géométrie n'est détachée du parent sans raison.
- Budget : ≤ 1800 triangles au total ; une icosphère = subdiv 1 maximum.
- Chaque objet porte le nom de son `id` de pièce ; hiérarchie conforme à la colonne `parent`.
- Dents/griffes/couronnes = faces planes nettes ; les dents sont des cônes 4 côtés (pyramides), les griffes des cônes 5 côtés.
- Livrer le modèle avec origine au sol (0,0,0) et rotation/échelle appliquées (Ctrl+A) sur tous les objets.

## 8. Pose, rig et animation
- **Pose de référence (celle de la capture)** : Pose neutre statique face caméra, 3 gueules ouvertes, pattes avant légèrement écartées, chaînes pendantes.
- **Idle** : Respiration : poitrail (`chest`) ±2 % en Z sur 1.6 s ; les 3 têtes oscillent ±4° en Z en décalé de 0.2 s ; chaînes en pendule ±8°.
- **Attaque / action** : Les 3 mâchoires (`jaw_c`, `jaw_s`) s'ouvrent à +35° en 0.15 s, tête centrale en avant de 0.3 m, gemmes qui pulsent (emission 2→6).

## 9. Éléments flottants et effets visuels
- Aucun objet flottant. Option VFX (moteur de jeu, pas Blender) : petites étincelles blanches autour des couronnes.

## 10. Pièges fréquents
- Oublier que `size` est donné AVANT rotation : ne pas échanger X/Z après avoir tourné un cône (rot [90,0,0] pour pointer vers -Y).
- Copies miroir : ne pas simplement mettre l'échelle X à -1 sans recalculer les normales ; utiliser la formule rot = [rx,-ry,-rz].
- Ne pas lisser les icosphères : le côté facetté est l'identité visuelle du modèle.
- Les trois têtes ne sont PAS identiques : la centrale est plus grande, plus haute et droite ; les latérales sont tournées de 20° vers l'extérieur.

## 11. Checklist de validation (comparer au rendu Front / Profil / Dessus de la fiche)
- [ ] Vue Front : les 3 couronnes sont visibles, la centrale la plus haute, symétrie parfaite.
- [ ] Vue Front : médaillon rond doré centré en X=0 avec gemme verte visible.
- [ ] Vue Profil : la gueule centrale est la partie la plus avancée (-Y) ; la queue est la plus reculée.
- [ ] Vue Dessus : trois museaux en éventail, angle ≈ 20° pour les latéraux.
- [ ] Les 4 pieds touchent z=0 ; aucune pièce n'est sous le sol.
- [ ] Toutes les griffes sont dorées et pointent vers l'avant (-Y) ; crocs crème pointent haut/bas.
- [ ] Palette identique à la fiche (8 matériaux, 3 émissifs).
- [ ] Shading Flat, 0 modificateur, ≤ 1800 triangles, noms d'objets = ids.
