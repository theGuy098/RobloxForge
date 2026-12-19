# Fiche 15 — Orque-dino magma

![fiche](fiche.png)

> Source : capture `reference.jpg` (modèle low-poly style Roblox). Données machine : `spec.json` (mêmes valeurs que ce document).

## 1. Identité
- **Slug** : `orque_dino_magma`   **Catégorie** : quadrupede
- **Résumé** : Petit quadrupède trapu violet foncé en forme d'orque : aileron dorsal triangulaire, queue relevée à nageoire rouge et jaune, gueule ouverte pleine de crocs crème, ventre et mâchoire inférieure blanc-gris, bande rouge et jaune sur les pattes avant et arrière, griffes crème.
- **Budget polygones** : ~1600 triangles cible ; ~864 triangles avec les primitives de la liste (31 pièces)

## 2. Repère, échelle et conventions
- Unités Blender = mètres. Origine = centre du monstre **au sol** (plan z=0). Le monstre **regarde vers -Y** (vue Front Num1 = on voit son visage).
- X = droite (vue de face), Y = profondeur (avant = -Y), Z = haut. `pos` = centre de la pièce en coordonnées **monde** ; `size` = dimensions de la boîte englobante (X,Y,Z locaux) **avant** rotation ; `rot` = Euler XYZ en degrés (ordre Blender XYZ) autour du centre de la pièce.
- `mirror_x: true` ⇒ créer aussi la copie miroir (x → -x ; rot = [rx, -ry, -rz]) : ne PAS la modéliser à la main.
- Dimensions déclarées : L(X) 1.50 × P(Y) 4.26 × H(Z) 1.70 m — mesurées sur les pièces : 1.50 × 4.26 × 1.70 m (z min 0.00).
- Primitives (définies dans `primitives.py` du zip) : box, ico (icosphère facettée, `subdiv` 0 ou 1), cone/cylinder/crystal (`sides`), pyramid, wedge (rampe), triprism (triangle extrudé : épines/plumes/ailerons), octa, torus (`ring_ratio`). `taper` = échelle XY du haut relatif au bas (z local +). Ombrage plat, pas de lissage, pas de subsurf.

## 3. Silhouette par vue
- **Face (Num1)** : Tête large et plate qui occupe presque toute la largeur du corps, gueule ouverte en V avec mâchoire inférieure blanche ; deux pattes avant trapues et écartées, chacune avec trois griffes crème ; aileron dorsal visible en pointe au-dessus du dos.
- **Profil gauche (Ctrl+Num3, tête à droite)** : Corps allongé et bas, tête avancée vers -Y avec la gueule ouverte, poitrail qui descend vers le sol, aileron dorsal triangulaire au milieu du dos, queue qui se redresse fortement à l'arrière et se termine par une nageoire plate.
- **Dos (Ctrl+Num1)** : Dos sombre et arrondi, aileron dorsal triangulaire centré, queue relevée qui dépasse nettement au-dessus de la croupe, nageoire rouge et jaune au bout de la queue, pattes arrière trapues de chaque côté.
- **Dessus (Num7)** : Silhouette en forme de goutte allongée vers l'arrière : tête large et arrondie à l'avant, corps étroit au centre, queue qui part du centre vers l'arrière et se termine par une nageoire horizontale élargie.

## 4. Palette & matériaux
| id | nom | hex | finition | usage |
|---|---|---|---|---|
| `fur_dark` | Violet nuit | `#2A2350` | matte | Corps, tête, pattes, queue |
| `fur_mid` | Violet ardoise | `#3E3670` | matte | Croupe, aileron dorsal |
| `belly` | Blanc gris | `#D9D9E2` | matte | Ventre, mâchoire inférieure, joue blanche |
| `red` | Rouge magma | `#C42232` | glossy | Bandes des pattes, nageoire de queue |
| `yellow` | Jaune vif | `#F4CF1E` | glossy | Liserés jaunes sur les bandes et la nageoire |
| `eye_orange` | Orange œil | `#F5A623` | emissive | Yeux |
| `mouth_red` | Rouge gueule | `#B8304A` | matte | Intérieur de la gueule |
| `cream` | Crème croc | `#F3EBD0` | matte | Crocs et griffes |
| `black_mask` | Noir masque | `#141220` | matte | Bandeau noir au-dessus des yeux |

Règles matériaux : un matériau Principled par id de palette (nom `mat_<id>`), Base Color = hex (en sRGB), Roughness 0.85 (matte) / 0.35 (glossy) / 0.25 + Metallic 0.8 (metal), `emissive` = Emission même couleur, strength 2.0. Aucune texture image, aucun vertex color.

## 5. Pièces (ordre = ordre de construction ; parent avant enfant)
| # | id | nom | groupe | parent | primitive | opts | pos (x,y,z) | size (x,y,z) | rot (deg) | miroir | couleur | détail |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | `body_core` | Corps central | corps | — | ico | subdiv=1 | [0, 0.1, 0.6] | [1, 2, 0.9] | [0, 0, 0] | non | `fur_dark` | Masse allongée et aplatie, icosphère facettée : racine de toute la hiérarchie. |
| 2 | `belly` | Ventre | corps | `body_core` | ico | subdiv=1 | [0, -0.15, 0.42] | [0.82, 1.6, 0.5] | [0, 0, 0] | non | `belly` | Plaque blanc-gris sous le corps, qui affleure entre les pattes et remonte jusqu'à la gorge. |
| 3 | `chest` | Poitrail | corps | `body_core` | ico | subdiv=1 | [0, -0.7, 0.6] | [1.1, 0.8, 0.95] | [0, 0, 0] | non | `fur_dark` | Poitrail large qui avance vers -Y et porte la tête ; plus haut que le ventre. |
| 4 | `rump` | Croupe | corps | `body_core` | ico | subdiv=1 | [0, 0.6, 0.62] | [0.95, 0.8, 0.85] | [0, 0, 0] | non | `fur_mid` | Arrière-train arrondi, violet plus clair pour séparer le dos de la queue. |
| 5 | `dorsal_fin` | Aileron dorsal | nageoires | `body_core` | triprism | — | [0, 0.3, 1.4] | [0.9, 0.12, 0.6] | [0, 0, 90] | non | `fur_mid` | Aileron triangulaire d'orque, base le long de Y, pointe vers le haut au milieu du dos (rot Z 90 pour que la base suive Y). |
| 6 | `tail_1` | Queue, segment bas | queue | `rump` | cylinder | sides=6, taper=0.6 | [0, 1.2, 1] | [0.5, 0.5, 0.7] | [-55, 0, 0] | non | `fur_dark` | Queue épaisse qui part de la croupe et monte vers l'arrière à 60°, à 6 côtés, s'affine vers le haut. |
| 7 | `tail_2` | Queue, segment haut | queue | `tail_1` | cylinder | sides=6, taper=0.8 | [0, 1.8, 1.3] | [0.4, 0.4, 0.5] | [-75, 0, 0] | non | `fur_dark` | Segment final plus fin, presque vertical (-80°), qui porte la nageoire. |
| 8 | `tail_fin` | Nageoire de queue | queue | `tail_2` | box | — | [0, 1.95, 1.4] | [0.9, 0.12, 0.5] | [-75, 0, 0] | non | `red` | Nageoire plate et large en rouge, qui s'élargit en éventail au bout de la queue. |
| 9 | `fin_stripe` | Liseré de nageoire | queue | `tail_fin` | box | — | [0, 1.95, 1.48] | [0.92, 0.05, 0.08] | [-75, 0, 0] | non | `yellow` | Liseré jaune posé sur le bord supérieur de la nageoire, qui suit la même inclinaison. |
| 10 | `head` | Tête | tete | `chest` | ico | subdiv=1 | [0, -1.25, 0.7] | [1.1, 1, 0.85] | [0, 0, 0] | non | `fur_dark` | Tête large et aplatie, plus haute que large en vue de côté ; icosphère facettée. |
| 11 | `upper_jaw` | Mâchoire supérieure | tete | `head` | box | taper=0.85 | [0, -1.6, 0.85] | [0.85, 0.9, 0.36] | [0, 0, 0] | non | `fur_dark` | Museau large en tronc de pyramide, rétréci vers l'avant, porte la rangée de crocs du haut. |
| 12 | `mouth_in` | Intérieur de gueule | tete | `head` | box | — | [0, -1.45, 0.66] | [0.7, 0.7, 0.1] | [0, 0, 0] | non | `mouth_red` | Plaque rouge-rose entre les deux mâchoires, visible gueule ouverte. |
| 13 | `lower_jaw` | Mâchoire inférieure | tete | `head` | box | — | [0, -1.55, 0.5] | [0.78, 0.8, 0.16] | [15, 0, 0] | non | `belly` | Mâchoire blanc-gris basculée de 15° vers le bas à l'avant : bouche ouverte. |
| 14 | `tooth_up` | Crocs du haut | tete | `upper_jaw` | cone | sides=4 | [0.28, -1.9, 0.6] | [0.08, 0.08, 0.16] | [180, 0, 0] | oui | `cream` | Petit croc crème pointant vers le bas, rangée du haut ; copie miroir (pyramide 4 côtés). |
| 15 | `tooth_low` | Crocs du bas | tete | `lower_jaw` | cone | sides=4 | [0.25, -1.85, 0.6] | [0.07, 0.07, 0.14] | [0, 0, 0] | oui | `cream` | Croc crème pointant vers le haut, sorti de la mâchoire blanche ; miroir à gauche. |
| 16 | `face_white` | Joue blanche | tete | `head` | box | — | [0.52, -1.7, 0.98] | [0.3, 0.4, 0.1] | [0, 0, 15] | oui | `belly` | Plaque blanc-gris en biseau sur la joue, juste devant l'œil ; copie miroir. |
| 17 | `brow_mask` | Bandeau noir | tete | `head` | box | taper=0.9 | [0, -1.35, 1.08] | [0.95, 0.5, 0.14] | [0, 0, 0] | non | `black_mask` | Bandeau noir qui barre le haut de la tête au-dessus des yeux, centré en X=0. |
| 18 | `eye` | Œil | tete | `head` | box | — | [0.38, -1.3, 0.96] | [0.2, 0.06, 0.1] | [0, 10, 0] | oui | `eye_orange` | Œil orange en fente étroite, légèrement incliné vers l'intérieur ; émissif ; miroir à gauche. |
| 19 | `fl_leg` | Patte avant | pattes | `body_core` | box | taper=0.85 | [0.5, -0.6, 0.35] | [0.42, 0.5, 0.7] | [0, 0, 0] | oui | `fur_dark` | Patte avant trapue, légèrement conique, descend du poitrail au sol ; miroir à gauche. |
| 20 | `fl_paw` | Pied avant | pattes | `fl_leg` | box | — | [0.5, -0.85, 0.12] | [0.5, 0.7, 0.24] | [0, 0, 0] | oui | `fur_dark` | Pied large et plat qui dépasse vers l'avant (-Y) ; miroir à gauche. |
| 21 | `claw_in` | Griffe avant interne | pattes | `fl_paw` | cone | sides=5 | [0.36, -1.27, 0.1] | [0.1, 0.1, 0.24] | [90, 0, 0] | oui | `cream` | Griffe crème côté interne, pointe vers l'avant (-Y) ; pyramide 5 côtés. |
| 22 | `claw_mid` | Griffe avant centrale | pattes | `fl_paw` | cone | sides=5 | [0.5, -1.28, 0.1] | [0.11, 0.11, 0.28] | [90, 0, 0] | oui | `cream` | Griffe centrale, la plus longue des trois ; miroir à gauche. |
| 23 | `claw_out` | Griffe avant externe | pattes | `fl_paw` | cone | sides=5 | [0.64, -1.27, 0.1] | [0.1, 0.1, 0.24] | [90, 0, 0] | oui | `cream` | Griffe crème côté externe, identique à la griffe interne ; miroir à gauche. |
| 24 | `band_fl` | Bande rouge avant | pattes | `fl_leg` | box | — | [0.5, -0.6, 0.6] | [0.46, 0.54, 0.16] | [0, 0, 0] | oui | `red` | Bande rouge qui entoure la patte avant à mi-hauteur ; miroir à gauche. |
| 25 | `stripe_fl` | Liseré jaune avant | pattes | `band_fl` | box | — | [0.5, -0.6, 0.69] | [0.47, 0.56, 0.03] | [0, 0, 0] | oui | `yellow` | Fine lame jaune posée sur le dessus de la bande rouge, légèrement plus large ; miroir. |
| 26 | `rl_leg` | Patte arrière | pattes | `rump` | box | taper=0.85 | [0.45, 0.55, 0.35] | [0.46, 0.6, 0.7] | [0, 0, 0] | oui | `fur_dark` | Patte arrière trapue, un peu plus courte et plus large en haut ; miroir à gauche. |
| 27 | `rl_paw` | Pied arrière | pattes | `rl_leg` | box | — | [0.46, 0.6, 0.12] | [0.5, 0.7, 0.24] | [0, 0, 0] | oui | `fur_dark` | Pied arrière plat, dépasse vers l'avant de la patte ; miroir à gauche. |
| 28 | `rl_claw_a` | Griffe arrière interne | pattes | `rl_paw` | cone | sides=5 | [0.32, 0.2, 0.1] | [0.1, 0.1, 0.2] | [90, 0, 0] | oui | `cream` | Griffe crème pointant vers l'avant (-Y), côté interne ; miroir à gauche. |
| 29 | `rl_claw_b` | Griffe arrière externe | pattes | `rl_paw` | cone | sides=5 | [0.6, 0.2, 0.1] | [0.1, 0.1, 0.2] | [90, 0, 0] | oui | `cream` | Griffe crème côté externe, même taille que la précédente ; miroir à gauche. |
| 30 | `band_rl` | Bande rouge arrière | pattes | `rl_leg` | box | — | [0.45, 0.55, 0.55] | [0.5, 0.64, 0.16] | [0, 0, 0] | oui | `red` | Bande rouge sur la cuisse arrière, à mi-hauteur de la patte ; miroir à gauche. |
| 31 | `stripe_rl` | Liseré jaune arrière | pattes | `band_rl` | box | — | [0.45, 0.55, 0.65] | [0.5, 0.64, 0.03] | [0, 0, 0] | oui | `yellow` | Lame jaune au-dessus de la bande rouge de la cuisse ; miroir à gauche. |

## 6. Étapes de construction (dans l'ordre)
1. Préparer la scène : unités métriques, grille 0.5 m, caméra orthographique Front (Num1). Créer une collection `monster_15_orque_dino_magma`. Importer `reference.jpg` comme image de fond (Front) uniquement pour contrôle visuel. Créer les 9 matériaux de la palette (`mat_fur_dark`, `mat_fur_mid`, `mat_belly`, `mat_red`, `mat_yellow`, `mat_eye_orange`, `mat_mouth_red`, `mat_cream`, `mat_black_mask`) avant tout objet.
2. Créer `body_core` (icosphère subdiv 1, mise à l'échelle 1.0×2.0×0.9, centre (0,0.1,0.6)). Appliquer l'échelle (Ctrl+A) ; shading Flat. C'est la racine : tous les autres objets seront parentés (Ctrl+P, Keep Transform) à leur `parent` du tableau.
3. Créer `belly` (icosphère 0.82×1.6×0.5 en (0,-0.15,0.42), matériau blanc-gris) puis `chest` (icosphère 1.1×0.8×0.95 en (0,-0.7,0.6)) et `rump` (icosphère 0.95×0.8×0.85 en (0,0.6,0.62), violet ardoise) : le poitrail avance vers -Y et la croupe reste plus claire que le dos.
4. Poser l'aileron `dorsal_fin` : prisme triangulaire 0.9×0.12×0.6 en (0,0.3,1.4), rot [0,0,90] pour que la base suive Y, couleur `fur_mid`. Sa base repose sur le dos (z≈1.1) ; la pointe monte à z≈1.7.
5. Construire la queue : `tail_1` (cylindre 6 côtés, taper 0.6, rot [-60,0,0], centre (0,1.43,1.05)) part de la croupe et monte vers l'arrière ; `tail_2` (cylindre 6 côtés, taper 0.8, rot [-80,0,0], centre (0,2.19,1.35)) prolonge le segment presque à la verticale.
6. Ajouter la nageoire `tail_fin` (boîte rouge 0.9×0.12×0.5 en (0,2.4,1.42), rot [-80,0,0]) au bout de `tail_2`, puis le liseré `fin_stripe` (boîte jaune fine 0.92×0.05×0.08, rot [-80,0,0]) sur son bord supérieur.
7. Construire la tête : `head` (icosphère 1.1×1.0×0.85 en (0,-1.25,0.7), parentée à `chest`), puis `upper_jaw` (boîte taper 0.85, 0.85×0.9×0.36 en (0,-1.6,0.85)) pour le museau large.
8. Ouvrir la gueule : `mouth_in` (plaque rouge 0.7×0.7×0.1 en (0,-1.45,0.66)) entre les deux mâchoires, puis `lower_jaw` (boîte blanc-gris 0.78×0.8×0.16 en (0,-1.55,0.5), rot [15,0,0]) basculée vers le bas à l'avant.
9. Poser les crocs : `tooth_up` (cône 4 côtés, rot [180,0,0], pointe vers le bas, en (0.28,-1.9,0.6), miroir) sur la mâchoire du haut, et `tooth_low` (cône 4 côtés pointant vers le haut en (0.25,-1.85,0.6), miroir) sur la mâchoire du bas.
10. Poser le bandeau `brow_mask` (boîte noire 0.95×0.5×0.14 en (0,-1.35,1.08), taper 0.9) qui barre le haut de la tête, puis les yeux `eye` (boîte orange émissive 0.2×0.06×0.1, rot [0,10,0], miroir) juste en dessous.
11. Ajouter la joue blanche `face_white` (boîte 0.3×0.4×0.1 en (0.52,-1.7,0.98), rot [0,0,15], miroir) entre l'œil et le museau, pour casser le noir de la tête.
12. Construire la patte avant `fl_leg` (boîte taper 0.85, 0.42×0.5×0.7 en (0.5,-0.6,0.35), miroir) puis le pied `fl_paw` (boîte plate 0.5×0.7×0.24 en (0.5,-0.85,0.12)) qui dépasse vers -Y. Toujours créer le côté +X d'abord.
13. Ajouter les trois griffes crème de chaque patte avant : `claw_in` (x=0.36), `claw_mid` (x=0.5, la plus longue, 0.28) et `claw_out` (x=0.64), cônes 5 côtés en rot [90,0,0] pour pointer vers -Y, parentés à `fl_paw`.
14. Poser les bandes des pattes avant : `band_fl` (boîte rouge 0.46×0.54×0.16 en (0.5,-0.6,0.6), miroir) puis la lame jaune `stripe_fl` (0.47×0.56×0.03 en z=0.69) sur le dessus de la bande.
15. Construire la patte arrière `rl_leg` (boîte taper 0.85, 0.46×0.6×0.7 en (0.45,0.55,0.35), parentée à `rump`, miroir), puis le pied `rl_paw` (boîte plate 0.5×0.7×0.24 en (0.46,0.6,0.12)).
16. Ajouter les deux griffes crème arrière `rl_claw_a` (x=0.32) et `rl_claw_b` (x=0.6), cônes 5 côtés de 0.2 en rot [90,0,0], puis la bande `band_rl` (boîte rouge 0.5×0.64×0.16 en (0.45,0.55,0.55)) et son liseré jaune `stripe_rl` (z=0.65).
17. Contrôle d'ensemble : comparer Front, Profil gauche et Dessus à la fiche (superposer les vues), vérifier que tout est en shading Flat, appliquer échelles/rotations (Ctrl+A), vérifier les normales (Shift+N), nommer chaque objet exactement par son id (suffixe `.L`/`.R` pour les miroirs) et hiérarchiser selon la colonne parent.

## 7. Contraintes et règles à respecter
- Style low-poly facetté : ombrage Flat partout, aucun modificateur Subdivision, aucun Smooth shading, aucune texture image.
- Toutes les formes sont composées des 10 primitives de `primitives.py` (ico, box, cone, cylinder, pyramid, crystal, wedge, triprism, torus, octa) : ne pas sculpter, ne pas ajouter de détails au-delà de la liste.
- Le monstre regarde vers -Y, centré en X=0, pieds posés exactement sur z=0 ; symétrie parfaite en X pour toutes les pièces marquées `mirror_x`.
- Respecter les couleurs hex de la palette à l'identique ; un matériau par couleur, partagé entre tous les objets.
- Les éléments `emissive` (yeux orange) utilisent Emission (strength 2.0), pas de lumière de scène.
- Les deux côtés de chaque patte doivent avoir exactement les mêmes proportions : patte avant 0.42×0.5×0.7, patte arrière 0.46×0.6×0.7, pied avant 0.5×0.7×0.24.
- Le bandeau noir `brow_mask` et l'aileron `dorsal_fin` sont centrés en X=0 : pas de copie miroir pour ces deux pièces.
- La mâchoire inférieure et la gueule restent visibles de face : la gueule doit rester ouverte (rot +15° sur X) ; aucune pièce de la tête ne dépasse la largeur de 1.1 m.
- Les pièces se chevauchent volontairement (pas d'espace visible entre poitrail, tête et ventre) ; aucune géométrie n'est détachée du parent sans raison.
- Budget : ≤ 1600 triangles au total ; une icosphère = subdiv 1 maximum.
- Chaque objet porte le nom de son `id` de pièce ; hiérarchie conforme à la colonne `parent`.
- Griffes et crocs = cônes nets : crocs 4 côtés, griffes 5 côtés ; aucune pointe arrondie.

## 8. Pose, rig et animation
- **Pose de référence (celle de la capture)** : Pose neutre statique, face caméra légèrement en plongée ; gueule ouverte, pattes avant écartées, queue relevée. Pas de pose de combat dans la capture.
- **Idle** : Respiration : poitrail (`chest`) ±2 % en Z sur 1.6 s ; queue (`tail_1`) oscille ±5° en X sur 2.4 s ; aileron dorsal fixe.
- **Attaque / action** : La mâchoire `lower_jaw` s'ouvre à +25° en 0.15 s, la tête `head` avance de 0.2 m vers -Y, la queue (`tail_1`) se redresse de 10° en X.

## 9. Éléments flottants et effets visuels
- Aucun objet flottant. Option VFX (moteur de jeu, pas Blender) : petites braises orange autour de la gueule et des bandes rouges.

## 10. Pièges fréquents
- Oublier que `size` est donné AVANT rotation : ne pas échanger X/Z après avoir tourné un cylindre ou un prisme (rot [-60,0,0] pour la queue, rot [0,0,90] pour l'aileron).
- Copies miroir : ne pas simplement mettre l'échelle X à -1 sans recalculer les normales ; utiliser la formule rot = [rx,-ry,-rz].
- Ne pas lisser les icosphères : le côté facetté est l'identité visuelle du modèle.
- La queue et l'aileron ne sont pas symétriques par rapport à X : la queue part du centre, l'aileron est centré ; ne pas les dupliquer en miroir.
- Les bandes rouges des pattes doivent dépasser la patte de quelques millimètres sinon elles disparaissent dans le volume.

## 11. Checklist de validation (comparer au rendu Front / Profil / Dessus de la fiche)
- [ ] Vue Front : gueule ouverte visible, mâchoire inférieure blanche, deux yeux orange symétriques sous le bandeau noir.
- [ ] Vue Front : aileron dorsal triangulaire centré en X=0 au milieu du dos.
- [ ] Vue Profil : tête la plus avancée (-Y), queue relevée qui dépasse la croupe avec sa nageoire rouge au bout.
- [ ] Vue Dessus : nageoire de queue large et horizontale, corps étroit au centre.
- [ ] Les 4 pieds touchent z=0 ; aucune pièce n'est sous le sol.
- [ ] Toutes les griffes sont crème et pointent vers l'avant (-Y) ; crocs crème visibles dans la gueule.
- [ ] Palette identique à la fiche (9 couleurs, 1 émissif orange sur les yeux).
- [ ] Shading Flat, 0 modificateur, ≤ 1600 triangles, noms d'objets = ids.
