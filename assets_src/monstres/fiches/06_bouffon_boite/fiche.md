# Fiche 06 — Bouffon dans sa boîte à surprise

![fiche](fiche.png)

> Source : capture `reference.jpg` (modèle low-poly style Roblox). Données machine : `spec.json` (mêmes valeurs que ce document).

## 1. Identité
- **Slug** : `bouffon_boite`   **Catégorie** : objet
- **Résumé** : Tête de bouffon blanche et rouge à bonnet rouge et noir violacé recourbé, collerette crème à pointes rouges, grelot doré au bout de la corne ; il sort d'une boîte rouge bordeaux à losanges crème, sur un ressort doré, avec manivelle dorée sur le flanc droit.
- **Budget polygones** : ~1400 triangles cible ; ~1328 triangles avec les primitives de la liste (32 pièces)

## 2. Repère, échelle et conventions
- Unités Blender = mètres. Origine = centre du monstre **au sol** (plan z=0). Le monstre **regarde vers -Y** (vue Front Num1 = on voit son visage).
- X = droite (vue de face), Y = profondeur (avant = -Y), Z = haut. `pos` = centre de la pièce en coordonnées **monde** ; `size` = dimensions de la boîte englobante (X,Y,Z locaux) **avant** rotation ; `rot` = Euler XYZ en degrés (ordre Blender XYZ) autour du centre de la pièce.
- `mirror_x: true` ⇒ créer aussi la copie miroir (x → -x ; rot = [rx, -ry, -rz]) : ne PAS la modéliser à la main.
- Dimensions déclarées : L(X) 1.50 × P(Y) 1.15 × H(Z) 2.20 m — mesurées sur les pièces : 1.54 × 1.07 × 2.10 m (z min 0.00).
- Primitives (définies dans `primitives.py` du zip) : box, ico (icosphère facettée, `subdiv` 0 ou 1), cone/cylinder/crystal (`sides`), pyramid, wedge (rampe), triprism (triangle extrudé : épines/plumes/ailerons), octa, torus (`ring_ratio`). `taper` = échelle XY du haut relatif au bas (z local +). Ombrage plat, pas de lissage, pas de subsurf.

## 3. Silhouette par vue
- **Face (Num1)** : Boîte carrée large et basse au sol ; ressort doré qui monte au centre ; tête blanche plus haute avec bonnet rouge penché vers la gauche de l'image (côté -X) ; collerette crème en disque sous la tête, bordée de pointes rouges ; corne noire qui part vers la droite (+X) puis se recourbe, grelot doré pendant au bout.
- **Profil gauche (Ctrl+Num3, tête à droite)** : Boîte rectangulaire à couvercle ouvert basculé vers l'arrière, ressort vertical bien visible, tête avancée vers -Y avec gueule en dents de scie, corne sombre tendue vers +X puis enroulée, manivelle dorée qui dépasse du flanc droit.
- **Dos (Ctrl+Num1)** : Dos de la caisse bordeaux avec filets dorés en haut et en bas, ressort en hélice couvrant le centre, arrière du bonnet rouge, corne noire qui enjambe la droite du modèle ; déduit, non visible sur la capture.
- **Dessus (Num7)** : Ouverture carrée de la caisse vue d'en haut avec son intérieur bordeaux foncé ; tête ronde et ressort au centre ; bonnet rouge décalé à gauche et corne qui file vers la droite avec le grelot au bout ; déduit en partie.

## 4. Palette & matériaux
| id | nom | hex | finition | usage |
|---|---|---|---|---|
| `box_red` | Rouge bordeaux | `#A61E3E` | matte | Caisse, couvercle, flancs |
| `hat_red` | Rouge vif | `#D42A4E` | matte | Bonnet, liseré de collerette, losanges des joues |
| `hat_dark` | Noir violacé | `#2A1F33` | glossy | Corne du bonnet, boucle de la corne |
| `face_cream` | Crème blanc | `#F4EBDD` | matte | Visage, collerette, dents, losanges de la caisse |
| `ink_dark` | Encre noire | `#1E1A24` | matte | Sourcils et contours sombres |
| `eye_pink` | Rose magenta | `#E0307A` | emissive | Yeux en fente |
| `mouth_red` | Rouge sombre | `#6E0F24` | matte | Bouche, intérieur de la caisse |
| `gold` | Or | `#E7B33C` | metal | Ressort, grelot, manivelle, clous, étoile du front, filets |

Règles matériaux : un matériau Principled par id de palette (nom `mat_<id>`), Base Color = hex (en sRGB), Roughness 0.85 (matte) / 0.35 (glossy) / 0.25 + Metallic 0.8 (metal), `emissive` = Emission même couleur, strength 2.0. Aucune texture image, aucun vertex color.

## 5. Pièces (ordre = ordre de construction ; parent avant enfant)
| # | id | nom | groupe | parent | primitive | opts | pos (x,y,z) | size (x,y,z) | rot (deg) | miroir | couleur | détail |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | `box_base` | Caisse | boite | — | box | — | [0, 0, 0.25] | [0.9, 0.8, 0.5] | [0, 0, 0] | non | `box_red` | Caisse carrée basse, racine de toute la hiérarchie, pleine largeur 0.9 m, posée sur z=0. |
| 2 | `box_lid` | Couvercle ouvert | boite | `box_base` | box | — | [0, 0.5, 0.62] | [0.9, 0.05, 0.3] | [-60, 0, 0] | non | `box_red` | Couvercle plat basculé d'environ 60° vers l'arrière, charnière sur l'arête haute du dos. |
| 3 | `box_inner` | Intérieur de caisse | boite | `box_base` | box | — | [0, 0, 0.49] | [0.8, 0.7, 0.02] | [0, 0, 0] | non | `mouth_red` | Plaque bordeaux foncé qui simule l'intérieur visible par l'ouverture du dessus. |
| 4 | `diamond_c` | Losange central | boite | `box_base` | octa | — | [0, -0.41, 0.25] | [0.14, 0.02, 0.24] | [0, 0, 0] | non | `face_cream` | Losange crème centré sur la face avant (-Y), allongé en hauteur. |
| 5 | `diamond_s` | Losange latéral | boite | `box_base` | octa | — | [0.26, -0.41, 0.25] | [0.14, 0.02, 0.24] | [0, 0, 0] | oui | `face_cream` | Losange crème identique au central, décalé à x=+0.26 ; copie miroir à gauche. |
| 6 | `gold_rail_front` | Filet doré avant | ferrures | `box_base` | box | — | [0, -0.41, 0.5] | [0.92, 0.04, 0.06] | [0, 0, 0] | non | `gold` | Filet doré horizontal qui borde l'arête haute de la face avant. |
| 7 | `gold_rail_back` | Filet doré arrière | ferrures | `box_base` | box | — | [0, 0.41, 0.5] | [0.92, 0.04, 0.06] | [0, 0, 0] | non | `gold` | Même filet doré sur l'arête haute arrière, symétrique du précédent. |
| 8 | `stud_front` | Clou d'angle avant | ferrures | `box_base` | box | — | [0.45, -0.41, 0.25] | [0.08, 0.04, 0.5] | [0, 0, 0] | oui | `gold` | Bande dorée verticale sur l'arête avant, aux coins ; copie miroir à gauche. |
| 9 | `stud_back` | Clou d'angle arrière | ferrures | `box_base` | box | — | [0.45, 0.41, 0.25] | [0.08, 0.04, 0.5] | [0, 0, 0] | oui | `gold` | Bande dorée verticale sur l'arête arrière, miroir à gauche. |
| 10 | `crank_rod` | Axe de manivelle | mecanisme | `box_base` | cylinder | sides=8 | [0.6, 0.1, 0.25] | [0.06, 0.06, 0.3] | [0, 90, 0] | non | `gold` | Tige dorée horizontale sortant du flanc droit (+X), axe selon X. |
| 11 | `crank_knob` | Poignée de manivelle | mecanisme | `crank_rod` | ico | subdiv=0 | [0.78, 0.1, 0.25] | [0.12, 0.12, 0.12] | [0, 0, 0] | non | `gold` | Petite boule dorée au bout de l'axe, icosphère basse résolution. |
| 12 | `spring_1` | Spire du ressort 1 | ressort | `box_base` | torus | sides=10, ring_ratio=0.12 | [0, 0, 0.6] | [0.42, 0.42, 0.08] | [0, 0, 0] | non | `gold` | Première spire dorée horizontale, sortie du fond de la caisse ; axe selon Z. |
| 13 | `spring_2` | Spire du ressort 2 | ressort | `spring_1` | torus | sides=10, ring_ratio=0.12 | [0.04, 0.02, 0.73] | [0.42, 0.42, 0.08] | [0, 0, 0] | non | `gold` | Spire décalée de 4 cm vers +X pour suggérer l'hélice inclinée. |
| 14 | `spring_3` | Spire du ressort 3 | ressort | `spring_2` | torus | sides=10, ring_ratio=0.12 | [-0.03, -0.02, 0.86] | [0.42, 0.42, 0.08] | [0, 0, 0] | non | `gold` | Spire qui repart vers -X, contrepoids de la précédente. |
| 15 | `spring_4` | Spire du ressort 4 | ressort | `spring_3` | torus | sides=10, ring_ratio=0.12 | [0.03, 0.01, 0.99] | [0.42, 0.42, 0.08] | [0, 0, 0] | non | `gold` | Quatrième spire, légèrement plus près de l'axe central. |
| 16 | `spring_5` | Spire du ressort 5 | ressort | `spring_4` | torus | sides=10, ring_ratio=0.12 | [-0.02, 0, 1.12] | [0.42, 0.42, 0.08] | [0, 0, 0] | non | `gold` | Dernière spire sous la tête, c'est elle qui porte le bouffon. |
| 17 | `head_core` | Tête | tete | `spring_5` | ico | subdiv=1 | [0, 0, 1.5] | [0.52, 0.46, 0.5] | [0, 0, 0] | non | `face_cream` | Crâne blanc facetté, légèrement plus large que haut, icosphère subdiv 1. |
| 18 | `face_plate` | Masque du visage | tete | `head_core` | box | taper=0.8 | [0, -0.2, 1.5] | [0.44, 0.12, 0.44] | [0, 0, 0] | non | `face_cream` | Plaque blanche en trapèze qui avance vers -Y, rétrécie vers le menton. |
| 19 | `hat_cap` | Bonnet rouge | bonnet | `head_core` | cone | sides=6 | [-0.12, 0.02, 1.9] | [0.42, 0.4, 0.42] | [0, -20, 0] | non | `hat_red` | Pointe rouge du bonnet, penchée vers -X et l'arrière (rot Y=-20). |
| 20 | `horn_1` | Corne du bonnet | bonnet | `head_core` | cone | sides=6 | [0.3, 0, 1.86] | [0.22, 0.22, 0.5] | [0, 90, 0] | non | `hat_dark` | Corne noire violacée qui part vers +X, pointe effilée, axe selon X. |
| 21 | `horn_curl` | Boucle de la corne | bonnet | `horn_1` | torus | sides=8, ring_ratio=0.25 | [0.78, 0, 1.72] | [0.42, 0.42, 0.12] | [90, 0, 0] | non | `hat_dark` | Enroulement final de la corne, anneau dans le plan XZ, redescend vers le bas. |
| 22 | `bell` | Grelot | bonnet | `horn_curl` | ico | subdiv=0 | [0.98, 0, 1.4] | [0.14, 0.14, 0.14] | [0, 0, 0] | non | `gold` | Petit grelot doré pendant sous la boucle de la corne. |
| 23 | `collar_ruff` | Collerette | collerette | `head_core` | cylinder | sides=12 | [0, 0, 1.22] | [0.8, 0.75, 0.2] | [0, 0, 0] | non | `face_cream` | Disque crème horizontal sous la tête, plus large que la tête, à 12 côtés. |
| 24 | `collar_edge` | Liseré de collerette | collerette | `collar_ruff` | torus | sides=12, ring_ratio=0.12 | [0, 0, 1.13] | [0.82, 0.77, 0.08] | [0, 0, 0] | non | `hat_red` | Anneau rouge autour du bord bas de la collerette, souligne sa forme ronde. |
| 25 | `ruff_spike` | Pointe de collerette | collerette | `collar_ruff` | triprism | — | [0.38, -0.26, 1.08] | [0.16, 0.08, 0.22] | [180, 0, 0] | oui | `hat_red` | Dent triangulaire rouge pendant vers le bas au bord de la collerette ; copie miroir. |
| 26 | `eye_pink` | Œil | visage | `face_plate` | box | — | [0.13, -0.3, 1.56] | [0.14, 0.03, 0.07] | [0, 0, -15] | oui | `eye_pink` | Fente rose en amande, légèrement inclinée ; copie miroir à gauche. |
| 27 | `brow` | Sourcil | visage | `face_plate` | box | — | [0.14, -0.31, 1.66] | [0.17, 0.03, 0.04] | [0, 0, -20] | oui | `ink_dark` | Sourcil noir oblique, bas côté intérieur, donne l'air méchant ; miroir à gauche. |
| 28 | `mouth_grin` | Bouche | visage | `face_plate` | box | — | [0, -0.27, 1.36] | [0.36, 0.03, 0.14] | [0, 0, 0] | non | `mouth_red` | Large sourire rouge sombre qui occupe toute la largeur du masque. |
| 29 | `tooth_u` | Dent du haut | visage | `mouth_grin` | cone | sides=4 | [0.1, -0.3, 1.39] | [0.07, 0.04, 0.12] | [180, 0, 0] | oui | `face_cream` | Dent pointue crème qui pend du bord supérieur de la bouche ; miroir à gauche. |
| 30 | `tooth_l` | Dent du bas | visage | `mouth_grin` | cone | sides=4 | [0.1, -0.3, 1.33] | [0.06, 0.04, 0.1] | [0, 0, 0] | oui | `face_cream` | Dent crème pointant vers le haut depuis le bord inférieur ; miroir à gauche. |
| 31 | `star_gold` | Étoile du front | visage | `face_plate` | octa | — | [0.1, -0.27, 1.72] | [0.08, 0.03, 0.08] | [0, 0, 0] | oui | `gold` | Petit losange doré sur le front, au-dessus du sourcil ; copie miroir. |
| 32 | `cheek_diamond` | Losange de joue | visage | `face_plate` | octa | — | [0.22, -0.24, 1.4] | [0.1, 0.03, 0.12] | [0, 0, 0] | oui | `hat_red` | Losange rouge sur la pommette, à l'extérieur de la bouche ; copie miroir. |

## 6. Étapes de construction (dans l'ordre)
1. Préparer la scène : unités métriques, grille 0.1 m, caméra orthographique Front (Num1). Créer une collection `monster_06_bouffon_boite`. Importer `reference.jpg` comme image de fond (Front) uniquement pour contrôle visuel. Créer les 8 matériaux de la palette (`mat_box_red`, `mat_hat_red`, `mat_hat_dark`, `mat_face_cream`, `mat_ink_dark`, `mat_eye_pink`, `mat_mouth_red`, `mat_gold`) avant tout objet.
2. Créer `box_base` (cube 0.9 × 0.8 × 0.5, centre (0,0,0.25)). Appliquer l'échelle (Ctrl+A), shading Flat. C'est la racine : tous les autres objets seront parentés (Ctrl+P, Keep Transform) à leur `parent` du tableau.
3. Ajouter `box_inner` (plaque 0.8 × 0.7 × 0.02 à z=0.49, matériau mouth_red) pour l'intérieur sombre, puis `box_lid` (plaque 0.9 × 0.05 × 0.3 basculée de -60° sur X) à l'arrière de la caisse, charnière sur l'arête haute du dos.
4. Poser les losanges de la face avant : `diamond_c` (octaèdre crème au centre, y=-0.41) puis `diamond_s` (même octaèdre à x=+0.26, miroir à gauche). Ces losanges sont posés à plat contre la face, pas en relief.
5. Ajouter les ferrures dorées : `gold_rail_front` et `gold_rail_back` (filets 0.92 × 0.04 × 0.06 sur les arêtes hautes avant et arrière), puis `stud_front` et `stud_back` (bandes verticales 0.08 × 0.04 × 0.5 aux coins x=±0.45, Ctrl+A après miroir).
6. Monter la manivelle : `crank_rod` (cylindre 8 côtés, axe X, centre (0.6,0.1,0.25)) qui sort du flanc droit, puis `crank_knob` (petite icosphère dorée subdiv 0 au bout, x=0.78) parentée à `crank_rod`.
7. Construire le ressort : `spring_1` (tore horizontal 0.42 m, ring_ratio 0.2, axe Z) posé dans le fond de la caisse à z=0.6, puis `spring_2`, `spring_3`, `spring_4` et `spring_5` empilés tous les 0.13 m, en décalant chaque spire de quelques centimètres en X et Y pour suggérer l'hélice.
8. Créer le crâne `head_core` (icosphère subdiv 1, 0.52 × 0.46 × 0.5 à (0,0,1.5)), parenté à `spring_5`. Vérifier que la base de la tête repose sur la dernière spire sans la traverser.
9. Ajouter le masque `face_plate` (boîte taper 0.8, 0.44 × 0.12 × 0.44, centre (0,-0.2,1.5)) collée sur la face avant de `head_core`, en crème.
10. Poser la bouche : `mouth_grin` (boîte rouge sombre 0.36 × 0.03 × 0.14 à (0,-0.27,1.36)), puis les dents `tooth_u` (cône 4 côtés pointe vers le bas, copie miroir) et `tooth_l` (cône 4 côtés pointe vers le haut, copie miroir) fixées au bord de la bouche.
11. Placer les yeux et sourcils : `eye_pink` (fente émissive 0.14 × 0.03 × 0.07, rot Z=-15°, miroir) et `brow` (sourcil noir 0.17 × 0.03 × 0.04, rot Z=-20°, miroir), tous deux parentés à `face_plate`.
12. Ajouter les décors du visage : `star_gold` (petit losange doré sur le front, miroir) et `cheek_diamond` (losange rouge sur la pommette, miroir), parentés à `face_plate`.
13. Construire le bonnet : `hat_cap` (cône 6 côtés, 0.45 × 0.42 × 0.5, rot Y=-20°, penché vers -X) posé sur `head_core`, puis `horn_1` (cône 6 côtés couché sur X, rot Y=90°, pointe vers +X).
14. Courber la corne : `horn_curl` (tore de 0.42 m, rot X=90°, ring_ratio 0.25, plan XZ) parenté à `horn_1`, puis `bell` (petite icosphère dorée 0.14 m, subdiv 0) pendue sous la boucle, parentée à `horn_curl`.
15. Monter la collerette : `collar_ruff` (cylindre 12 côtés 1.1 × 1.0 × 0.25 à z=1.25, sous la tête) puis `collar_edge` (tore rouge ring_ratio 0.12 à z=1.12, parenté à `collar_ruff`) pour souligner le bord.
16. Ajouter les pointes de la collerette : `ruff_spike` (prisme triangulaire rouge 0.16 × 0.08 × 0.22, rot X=180° pour pointer vers le bas, à x=0.5, y=-0.32, copie miroir) répartis le long du bord, parentés à `collar_ruff`.
17. Contrôle d'ensemble : comparer Front, Profil droit et Dessus à la capture (superposer les vues), vérifier que tout est en shading Flat, appliquer échelles et rotations (Ctrl+A), vérifier les normales (Shift+N), nommer chaque objet exactement par son id et hiérarchiser selon la colonne parent.

## 7. Contraintes et règles à respecter
- Style low-poly facetté : ombrage Flat partout, aucun modificateur Subdivision, aucun Smooth shading, aucune texture image.
- Toutes les formes sont composées des 10 primitives de `primitives.py` (ico, box, cone, cylinder, pyramid, crystal, wedge, triprism, torus, octa) : ne pas sculpter, ne pas ajouter de détails au-delà de la liste.
- La boîte est la racine : sa face avant regarde vers -Y, centrée en X=0, base posée exactement sur z=0 ; symétrie parfaite en X pour toutes les pièces marquées `mirror_x`.
- Respecter les couleurs hex de la palette à l'identique ; un matériau par couleur, partagé entre tous les objets.
- Les éléments `emissive` (yeux roses) utilisent Emission (strength 2.0), pas de lumière de scène.
- La tête reste plus haute que la caisse : crâne centré à z=1.5, bonnet culminant près de z=2.2 ; la caisse fait 0.5 m de haut, le ressort relie les deux sans trou.
- La corne s'étend vers +X seulement : pas de copie miroir pour `horn_1`, `horn_curl` ni `bell`, ce sont des pièces uniques.
- Les pièces se chevauchent volontairement (base de la tête dans la dernière spire, collerette sous le crâne) ; aucune géométrie n'est détachée du parent sans raison.
- Budget : ≤ 1400 triangles au total ; une icosphère = subdiv 1 maximum, seule `head_core` est subdivisée.
- Chaque objet porte le nom de son `id` de pièce ; hiérarchie conforme à la colonne `parent`.
- Les losanges et étoiles sont des octaèdres aplatis sur l'axe Y ; les dents sont des cônes 4 côtés, le bonnet un cône 6 côtés.

## 8. Pose, rig et animation
- **Pose de référence (celle de la capture)** : Pose neutre statique face caméra, bouffon sorti de la boîte, bouche ouverte en sourire, corne recourbée vers la droite, grelot pendant.
- **Idle** : Ressort qui oscille : `spring_1` à `spring_5` en pendule ±3° sur X en décalé de 0.1 s ; tête `head_core` qui se balance ±4° en Z ; grelot `bell` qui tinte ±6° sur Z.
- **Attaque / action** : Le bouffon saute hors de la boîte : `head_core` monte de 0.4 m en 0.2 s et avance vers -Y de 0.2 m, le ressort se comprime puis se détend (`spring_5` monte de 0.2 m) ; yeux `eye_pink` qui pulsent (emission 2→6).

## 9. Éléments flottants et effets visuels
- Aucun objet flottant. Option VFX (moteur de jeu, pas Blender) : petites étoiles dorées autour de la tête au moment du surgissement.

## 10. Pièges fréquents
- Oublier que `size` est donné AVANT rotation : pour la corne, bien tourner le cône de 90° sur Y pour qu'il pointe vers +X, sans échanger X et Z.
- Copies miroir : ne pas simplement mettre l'échelle X à -1 sans recalculer les normales ; utiliser la formule rot = [rx,-ry,-rz].
- Ne pas lisser les icosphères : le côté facetté est l'identité visuelle du modèle, y compris la tête.
- La corne et le bonnet ne sont pas symétriques : ne jamais appliquer `mirror_x` à `hat_cap`, `horn_1`, `horn_curl` ou `bell`, sinon on obtient deux cornes.

## 11. Checklist de validation (comparer au rendu Front / Profil / Dessus de la fiche)
- [ ] Vue Front : tête blanche centrée, bonnet rouge penché à gauche, corne noire qui part à droite avec le grelot doré pendant.
- [ ] Vue Front : caisse bordeaux large avec trois losanges crème centrés et deux filets dorés en haut.
- [ ] Vue Profil : la face de la tête avance vers -Y, la caisse est basse et le ressort vertical au centre.
- [ ] Vue Dessus : ouverture carrée de la caisse visible, ressort au centre, corne qui file vers +X.
- [ ] La base de la caisse touche z=0 ; aucune pièce n'est sous le sol.
- [ ] Collerette crème bordée de pointes rouges, symétrique en X.
- [ ] Palette identique à la fiche (8 matériaux, 1 émissif).
- [ ] Shading Flat, 0 modificateur, ≤ 1400 triangles, noms d'objets = ids.
