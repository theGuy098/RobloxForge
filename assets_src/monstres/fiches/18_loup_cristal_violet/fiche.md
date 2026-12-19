# Fiche 18 — Loup cristal violet

![fiche](fiche.png)

> Source : capture `reference.jpg` (modèle low-poly style Roblox). Données machine : `spec.json` (mêmes valeurs que ce document).

## 1. Identité
- **Slug** : `loup_cristal_violet`   **Catégorie** : quadrupede
- **Résumé** : Loup noir et blanc semi-dressé à crinière et queue de cristaux violets et cyan, museau crème à gueule rouge ouverte, œil rose lumineux, griffes blanches sur quatre pattes gris violet.
- **Budget polygones** : ~1600 triangles cible ; ~1022 triangles avec les primitives de la liste (31 pièces)

## 2. Repère, échelle et conventions
- Unités Blender = mètres. Origine = centre du monstre **au sol** (plan z=0). Le monstre **regarde vers -Y** (vue Front Num1 = on voit son visage).
- X = droite (vue de face), Y = profondeur (avant = -Y), Z = haut. `pos` = centre de la pièce en coordonnées **monde** ; `size` = dimensions de la boîte englobante (X,Y,Z locaux) **avant** rotation ; `rot` = Euler XYZ en degrés (ordre Blender XYZ) autour du centre de la pièce.
- `mirror_x: true` ⇒ créer aussi la copie miroir (x → -x ; rot = [rx, -ry, -rz]) : ne PAS la modéliser à la main.
- Dimensions déclarées : L(X) 1.30 × P(Y) 3.20 × H(Z) 2.10 m — mesurées sur les pièces : 1.40 × 3.71 × 2.07 m (z min 0.00).
- Primitives (définies dans `primitives.py` du zip) : box, ico (icosphère facettée, `subdiv` 0 ou 1), cone/cylinder/crystal (`sides`), pyramid, wedge (rampe), triprism (triangle extrudé : épines/plumes/ailerons), octa, torus (`ring_ratio`). `taper` = échelle XY du haut relatif au bas (z local +). Ombrage plat, pas de lissage, pas de subsurf.

## 3. Silhouette par vue
- **Face (Num1)** : Tête large et basse, museau central effilé, crinière de cristaux violets en éventail au-dessus et derrière la tête ; poitrail blanc crème en V ; pattes avant fines, légèrement écartées, griffes blanches en éventail.
- **Profil gauche (Ctrl+Num3, tête à droite)** : Corps allongé presque horizontal, dos qui monte en bosses de cristaux violets, tête tenue haute et avancée vers -Y avec gueule ouverte, queue en éventail de cristaux cyan et blanc qui se relève à l'arrière (pointe vers +Y et haut).
- **Dos (Ctrl+Num1)** : Masse sombre allongée, trois éclats violets alignés sur l'échine, crinière de cristaux qui déborde de chaque côté du cou, éventail de queue cyan à blanc. (déduit : dos non visible sur la capture)
- **Dessus (Num7)** : Corps en ovale allongé, tête étroite à l'avant, crinière en deux rangées de cristaux qui rayonnent à ±30°, queue en éventail à ±40° au-delà de la croupe. (déduit : dessus non visible sur la capture)

## 4. Palette & matériaux
| id | nom | hex | finition | usage |
|---|---|---|---|---|
| `fur_dark` | Noir violacé | `#17131F` | matte | Corps, tête, oreilles, base de queue |
| `fur_leg` | Gris violet | `#3A3450` | matte | Pattes, croupe |
| `bone` | Blanc crème froid | `#E9E6F2` | matte | Museau inférieur, poitrail en bib |
| `crystal_violet` | Violet cristal | `#8B3FE0` | glossy | Crinière, éclats dorsaux, cristaux de flanc |
| `crystal_cyan` | Cyan cristal | `#3CD9E6` | glossy | Éventail de queue |
| `crystal_white` | Blanc cyan | `#D8F7FF` | glossy | Pointes de queue |
| `eye_pink` | Rose œil | `#FF2E7E` | emissive | Œil lumineux |
| `mouth_red` | Rouge gueule | `#B3123F` | matte | Intérieur de la gueule |
| `fang_cream` | Crème croc | `#F4EBD0` | matte | Crocs supérieurs et inférieurs |
| `claw_white` | Griffe blanche | `#EEF0F8` | matte | Griffes des quatre pattes |

Règles matériaux : un matériau Principled par id de palette (nom `mat_<id>`), Base Color = hex (en sRGB), Roughness 0.85 (matte) / 0.35 (glossy) / 0.25 + Metallic 0.8 (metal), `emissive` = Emission même couleur, strength 2.0. Aucune texture image, aucun vertex color.

## 5. Pièces (ordre = ordre de construction ; parent avant enfant)
| # | id | nom | groupe | parent | primitive | opts | pos (x,y,z) | size (x,y,z) | rot (deg) | miroir | couleur | détail |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | `body_core` | Corps central | corps | — | ico | subdiv=1 | [0, 0.1, 0.95] | [0.95, 1.6, 0.85] | [0, 0, 0] | non | `fur_dark` | Masse principale allongée et facettée ; racine de toute la hiérarchie, légèrement plus basse au garrot. |
| 2 | `chest` | Poitrail | corps | `body_core` | ico | subdiv=1 | [0, -0.6, 1.05] | [0.8, 0.7, 0.8] | [0, 0, 0] | non | `fur_dark` | Poitrail avant qui avance vers -Y et porte la tête et les pattes avant. |
| 3 | `bib` | Bavette blanche | corps | `chest` | ico | subdiv=1 | [0, -0.72, 0.8] | [0.5, 0.55, 0.55] | [0, 0, 0] | non | `bone` | Plaque blanche crème sous le poitrail, visible en V sur la capture. |
| 4 | `rump` | Croupe | corps | `body_core` | ico | subdiv=1 | [0, 0.6, 0.95] | [0.8, 0.7, 0.75] | [0, 0, 0] | non | `fur_leg` | Arrière-train gris violet plus clair que le noir du poitrail, pour casser la masse. |
| 5 | `tail_base` | Base de queue | queue | `rump` | cone | sides=5 | [0, 1.05, 1.1] | [0.24, 0.24, 0.6] | [-60, 0, 0] | non | `fur_dark` | Cône à 5 côtés incliné de -60° sur X : il part de la croupe vers l'arrière et le haut. |
| 6 | `tail_c` | Cristal de queue central | queue | `tail_base` | crystal | sides=6 | [0, 1.45, 1.45] | [0.16, 0.16, 0.9] | [-60, 0, 0] | non | `crystal_cyan` | Plus grand cristal cyan de l'éventail, dans l'axe de la queue. |
| 7 | `tail_side` | Cristal de queue latéral | queue | `tail_base` | crystal | sides=6 | [0.12, 1.35, 1.3] | [0.12, 0.12, 0.8] | [-50, 30, 0] | oui | `crystal_cyan` | Cristal cyan qui s'écarte de l'axe de 30° vers l'extérieur (copie miroir). |
| 8 | `tail_tip` | Pointe de queue blanche | queue | `tail_base` | crystal | sides=6 | [0.2, 1.2, 1.2] | [0.1, 0.1, 0.65] | [-40, 45, 0] | oui | `crystal_white` | Petit cristal blanc cyan en bordure extérieure de l'éventail (copie miroir). |
| 9 | `hind_crystal` | Cristal de croupe | pelage | `rump` | crystal | sides=6 | [0.4, 0.5, 1.25] | [0.18, 0.18, 0.5] | [-20, 30, 0] | oui | `crystal_violet` | Cristal violet qui sort de la croupe vers l'extérieur et l'arrière (copie miroir). |
| 10 | `head` | Tête | tete | `chest` | ico | subdiv=1 | [0, -1.2, 1.45] | [0.74, 0.8, 0.7] | [0, 0, 0] | non | `fur_dark` | Tête basse et large, facettée ; porte museau, oreilles, œil et crinière. |
| 11 | `snout` | Museau | tete | `head` | box | taper=0.8 | [0, -1.6, 1.4] | [0.4, 0.55, 0.34] | [0, 0, 0] | non | `fur_dark` | Museau en tronc de pyramide, rétréci vers l'avant ; partie supérieure noire. |
| 12 | `jaw_low` | Mâchoire inférieure | tete | `head` | box | — | [0, -1.55, 1.2] | [0.4, 0.5, 0.1] | [15, 0, 0] | non | `bone` | Mâchoire blanche crème basculée de 15° pour ouvrir la gueule. |
| 13 | `mouth_red` | Intérieur de gueule | tete | `head` | box | — | [0, -1.45, 1.18] | [0.3, 0.36, 0.06] | [0, 0, 0] | non | `mouth_red` | Plaque rouge framboise entre le museau et la mâchoire, visible bouche ouverte. |
| 14 | `fang_up` | Croc supérieur | tete | `snout` | cone | sides=4 | [0.1, -1.7, 1.15] | [0.06, 0.06, 0.14] | [180, 0, 0] | oui | `fang_cream` | Croc crème pointant vers le bas (rot x=180), copie miroir. |
| 15 | `fang_low` | Croc inférieur | tete | `jaw_low` | cone | sides=4 | [0.1, -1.68, 1.1] | [0.05, 0.05, 0.12] | [0, 0, 0] | oui | `fang_cream` | Croc crème pointant vers le haut, sur la mâchoire, copie miroir. |
| 16 | `eye` | Œil rose | tete | `head` | box | — | [0.2, -1.2, 1.5] | [0.14, 0.05, 0.08] | [0, 15, 0] | oui | `eye_pink` | Œil rose émissif en fente, légèrement incliné ; c'est le seul point vif de la tête. |
| 17 | `ear` | Oreille | tete | `head` | cone | sides=4 | [0.2, -1, 1.72] | [0.2, 0.18, 0.42] | [0, 12, 0] | oui | `fur_dark` | Oreille pyramidale dressée, inclinée vers l'extérieur (copie miroir). |
| 18 | `head_crest` | Crête de cristal | crinière | `head` | crystal | sides=6 | [0, -0.85, 1.75] | [0.3, 0.3, 0.7] | [-25, 0, 0] | non | `crystal_violet` | Plus grand cristal de la crinière, planté au sommet du crâne et incliné vers l'arrière. |
| 19 | `head_crest_side` | Crête latérale | crinière | `head` | crystal | sides=6 | [0.3, -0.85, 1.55] | [0.25, 0.25, 0.6] | [-20, 30, 0] | oui | `crystal_violet` | Cristal de crinière qui s'écarte de 30° vers l'extérieur (copie miroir). |
| 20 | `neck_crystal` | Cristal de nuque | crinière | `chest` | crystal | sides=6 | [0.35, -0.3, 1.4] | [0.22, 0.22, 0.6] | [-35, 30, 0] | oui | `crystal_violet` | Cristal violet à la base du cou, incliné vers l'arrière et l'extérieur (copie miroir). |
| 21 | `spine_a` | Éclat dorsal 1 | pelage | `body_core` | crystal | sides=6 | [0, -0.45, 1.6] | [0.22, 0.22, 0.55] | [-25, 0, 0] | non | `crystal_violet` | Premier cristal de l'échine, juste derrière le cou. |
| 22 | `spine_b` | Éclat dorsal 2 | pelage | `body_core` | crystal | sides=6 | [0, 0.1, 1.6] | [0.26, 0.26, 0.7] | [-25, 0, 0] | non | `crystal_violet` | Cristal le plus haut de l'échine, au milieu du dos. |
| 23 | `spine_c` | Éclat dorsal 3 | pelage | `rump` | crystal | sides=6 | [0, 0.65, 1.55] | [0.22, 0.22, 0.6] | [-35, 0, 0] | non | `crystal_violet` | Dernier éclat avant la queue, plus incliné vers l'arrière. |
| 24 | `flank_crystal` | Cristal de flanc | pelage | `body_core` | crystal | sides=6 | [0.5, 0.2, 1.05] | [0.2, 0.5, 0.7] | [0, 35, 0] | oui | `crystal_violet` | Cristal de flanc incliné de 35° vers l'extérieur (copie miroir) ; repère de la masse violette sur le côté. |
| 25 | `fl_leg` | Patte avant | pattes | `chest` | box | taper=0.85 | [0.38, -0.7, 0.45] | [0.28, 0.3, 0.9] | [0, 0, 0] | oui | `fur_leg` | Patte fine légèrement conique, descend du poitrail au sol (copie miroir). |
| 26 | `fl_paw` | Pied avant | pattes | `fl_leg` | box | — | [0.38, -0.8, 0.1] | [0.32, 0.5, 0.2] | [0, 0, 0] | oui | `fur_leg` | Pied plat qui dépasse vers l'avant (-Y), copie miroir. |
| 27 | `fl_claw_a` | Griffe avant interne | pattes | `fl_paw` | cone | sides=5 | [0.28, -1.12, 0.08] | [0.07, 0.07, 0.18] | [90, 0, 0] | oui | `claw_white` | Griffe blanche pointant vers l'avant (-Y), côté interne. |
| 28 | `fl_claw_b` | Griffe avant externe | pattes | `fl_paw` | cone | sides=5 | [0.42, -1.12, 0.08] | [0.07, 0.07, 0.18] | [90, 0, 0] | oui | `claw_white` | Griffe blanche externe, un peu plus courte que l'interne, copie miroir. |
| 29 | `rl_leg` | Patte arrière | pattes | `rump` | box | taper=0.85 | [0.4, 0.75, 0.45] | [0.3, 0.4, 0.9] | [0, 0, 0] | oui | `fur_leg` | Patte arrière fine et tendue, légèrement conique (copie miroir). |
| 30 | `rl_paw` | Pied arrière | pattes | `rl_leg` | box | — | [0.4, 0.62, 0.1] | [0.32, 0.5, 0.2] | [0, 0, 0] | oui | `fur_leg` | Pied arrière plat, copie miroir. |
| 31 | `rl_claw` | Griffe arrière | pattes | `rl_paw` | cone | sides=5 | [0.4, 0.4, 0.08] | [0.07, 0.07, 0.16] | [90, 0, 0] | oui | `claw_white` | Griffe blanche centrale du pied arrière, orientée vers -Y, copie miroir. |

## 6. Étapes de construction (dans l'ordre)
1. Préparer la scène : unités métriques, grille 0.5 m, caméra orthographique Front (Num1). Créer une collection `monster_18_loup_cristal_violet`. Importer `reference.jpg` en fond (Front) uniquement pour contrôle visuel. Créer les 10 matériaux de la palette (`mat_fur_dark`, `mat_fur_leg`, `mat_bone`, `mat_crystal_violet`, `mat_crystal_cyan`, `mat_crystal_white`, `mat_eye_pink`, `mat_mouth_red`, `mat_fang_cream`, `mat_claw_white`) avant tout objet.
2. Créer `body_core` : icosphère subdiv 1, mise à l'échelle 0.95×1.6×0.85, centre (0,0.1,0.95). Appliquer l'échelle (Ctrl+A), shading Flat. C'est la racine : tous les autres objets seront parentés (Ctrl+P, Keep Transform) à leur `parent` du tableau.
3. Créer `chest` (icosphère 0.8×0.7×0.8, avance vers -Y) puis `bib` (icosphère blanche 0.5×0.55×0.55 sous le poitrail).
4. Créer `rump` (icosphère 0.8×0.7×0.75, matériau `fur_leg`, à l'arrière de `body_core`).
5. Ajouter `tail_base` : cône 5 côtés, incliné de -60° sur X, pointe vers l'arrière et le haut, parenté à `rump`.
6. Poser l'éventail de queue : `tail_c` (cristal cyan central dans l'axe de `tail_base`), puis `tail_side` (cristal cyan, rot [-50,30,0] + miroir) et `tail_tip` (cristal blanc cyan, rot [-40,45,0] + miroir).
7. Ajouter `hind_crystal` (cristal violet 0.18×0.18×0.5 sur la croupe, rot [-20,30,0] + miroir).
8. Monter l'échine : `spine_a` (cristal violet, rot [-25,0,0]), `spine_b` (le plus haut, rot [-25,0,0]), puis `spine_c` (cristal parenté à `rump`, rot [-35,0,0]). Ils s'alignent sur X=0 et diminuent vers la queue.
9. Poser `flank_crystal` (cristal 0.2×0.5×0.7, rot [0,35,0] + miroir) sur le flanc de `body_core`, à x=±0.5.
10. Construire les pattes avant : `fl_leg` (boîte taper 0.85, côté +X puis miroir), puis `fl_paw` (boîte plate qui dépasse vers -Y).
11. Ajouter les griffes avant `fl_claw_a` et `fl_claw_b` (cônes 5 côtés, rot [90,0,0] pour pointer vers -Y), blanches, avec copie miroir.
12. Construire les pattes arrière : `rl_leg` (boîte taper 0.85 à x=±0.4, y=0.75), `rl_paw` (boîte plate) puis `rl_claw` (un cône blanc pointant vers -Y). Vérifier que les 4 pieds touchent z=0.
13. Créer `head` : icosphère subdiv 1, 0.62×0.7×0.6, centre (0,-1.15,1.35), parentée à `chest`. Elle est basse et large, la tête est tenue avancée.
14. Ajouter `neck_crystal` (cristal violet à la base du cou, rot [-35,30,0] + miroir), parenté à `chest`, pour lier la tête au dos.
15. Former la gueule : `snout` (boîte taper 0.8, vers -Y, partie supérieure noire), `jaw_low` (boîte blanche, rot [15,0,0]) et `mouth_red` (plaque rouge entre les deux).
16. Poser les crocs : `fang_up` (cône 4 côtés pointant vers le bas, rot [180,0,0] + miroir) sur `snout`, et `fang_low` (cône pointant vers le haut) sur `jaw_low`, miroir.
17. Ajouter les yeux et oreilles : `eye` (boîte émissive rose 0.14×0.05×0.08, rot [0,15,0] + miroir) et `ear` (cône 4 côtés dressé, rot [0,12,0] + miroir).
18. Monter la crinière : `head_crest` (grand cristal violet au sommet du crâne, rot [-25,0,0]) puis `head_crest_side` (rot [-20,30,0] + miroir).
19. Contrôle d'ensemble : comparer Front, Profil gauche et Dessus à la capture (superposer les vues), vérifier shading Flat, appliquer échelles et rotations (Ctrl+A), vérifier les normales (Shift+N), nommer chaque objet exactement par son id (suffixe `.L`/`.R` pour les miroirs) et hiérarchiser selon la colonne parent.

## 7. Contraintes et règles à respecter
- Style low-poly facetté : ombrage Flat partout, aucun modificateur Subdivision, aucun Smooth shading, aucune texture image.
- Toutes les formes sont composées des 10 primitives de `primitives.py` (ico, box, cone, cylinder, pyramid, crystal, wedge, triprism, torus, octa) : ne pas sculpter ni ajouter de détail hors de cette liste.
- Le monstre regarde vers -Y, centré en X=0, pieds posés exactement sur z=0 ; symétrie parfaite en X pour toutes les pièces marquées `mirror_x`.
- Respecter les couleurs hex de la palette à l'identique ; un matériau par couleur, partagé entre tous les objets.
- Les éléments émissifs (œil rose uniquement) utilisent Emission (strength 2.0), pas de lumière de scène ; les cristaux restent glossy sans émission.
- Les cristaux de crinière et de dos ont la même longueur de base (0.22 à 0.3 m de large) : ne pas les agrandir, la silhouette repose sur leur nombre et leur inclinaison.
- La queue est un éventail symétrique : `tail_c` est dans l'axe, `tail_side` et `tail_tip` s'écartent de part et d'autre sans se croiser.
- Les pattes avant et arrière sont rigoureusement symétriques en X ; le corps reste plus long que haut (rapport ≈ 2 : 1 hors queue).
- Les pièces se chevauchent volontairement (cou, tête, museau, pattes dans le corps) ; aucune géométrie ne doit être détachée du parent sans raison.
- Budget : ≤ 1600 triangles au total ; une icosphère = subdiv 1 maximum.
- Chaque objet porte le nom de son `id` de pièce ; hiérarchie conforme à la colonne `parent`.

## 8. Pose, rig et animation
- **Pose de référence (celle de la capture)** : Pose statique semi-dressée, face à la caméra en 3/4 : tête haute et avancée, gueule ouverte, queue relevée en éventail, pattes avant légèrement écartées.
- **Idle** : Respiration : `chest` ±2 % en Z sur 1.6 s ; `head` oscille ±4° en Z ; `head_crest` et `neck_crystal` oscillent ±3° en décalé de 0.2 s ; `tail_base` pivote de ±6° sur Z.
- **Attaque / action** : `jaw_low` s'ouvre à +35° en 0.15 s, `head` avance de 0.3 m vers -Y, `eye` pulse (emission 2→6) ; les cristaux de crinière se redressent de 10°.

## 9. Éléments flottants et effets visuels
- Aucun objet flottant. Option VFX (moteur de jeu, pas Blender) : petites étincelles violettes qui se détachent de la crinière.

## 10. Pièges fréquents
- Un cristal tourne autour de son axe Z local : pour l'incliner vers l'arrière utiliser rot X négatif, pour l'écarter vers +X utiliser rot Y positif. Ne pas se fier à rot Z qui ne change pas l'axe.
- Copies miroir : ne pas simplement mettre l'échelle X à -1 sans recalculer les normales ; utiliser la formule rot = [rx,-ry,-rz].
- Ne pas lisser les icosphères : le côté facetté est l'identité visuelle du modèle.
- La crinière et l'éventail de queue sont cyan/violet : ne pas remplacer par des teintes proches du noir, sinon la silhouette disparaît.
- La capture ne montre pas le dessus ni le dos complet : les vues dos et dessus sont déduites.

## 11. Checklist de validation (comparer au rendu Front / Profil / Dessus de la fiche)
- [ ] Vue Front : la tête est basse et large, la crinière de cristaux violets dépasse au-dessus et de chaque côté, symétrie parfaite.
- [ ] Vue Front : bavette blanche visible en V sous le poitrail, yeux roses symétriques.
- [ ] Vue Profil : la gueule ouverte est la partie la plus avancée (-Y) ; la queue est la plus reculée et relevée.
- [ ] Vue Profil : les cristaux de l'échine sont alignés sur X=0 et diminuent vers la queue.
- [ ] Vue Dessus : la queue forme un éventail symétrique cyan et blanc.
- [ ] Les 4 pieds touchent z=0 ; aucune pièce n'est sous le sol.
- [ ] Toutes les griffes sont blanches et pointent vers l'avant (-Y) ; crocs crème pointent haut et bas.
- [ ] Palette identique à la fiche (10 matériaux, 1 émissif), shading Flat, 0 modificateur, ≤ 1600 triangles, noms d'objets = ids.
