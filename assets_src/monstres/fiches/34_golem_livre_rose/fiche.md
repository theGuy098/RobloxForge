# Fiche 34 — Golem livre rose

![fiche](fiche.png)

> Source : capture `reference.jpg` (modèle low-poly style Roblox). Données machine : `spec.json` (mêmes valeurs que ce document).

## 1. Identité
- **Slug** : `golem_livre_rose`   **Catégorie** : bipede
- **Résumé** : Petit golem blanc-crème trapu, bras et pieds en gros blocs facettés, ceinture et sangles brun cuir ; il porte dans le dos un énorme livre rose à couverture ornée d'or et tranche de pages blanches qui dépasse largement au-dessus de la tête. Yeux jaunes émissifs, langue violette en forme de marque-page qui pend du visage.
- **Budget polygones** : ~1200 triangles cible ; ~1256 triangles avec les primitives de la liste (30 pièces)

## 2. Repère, échelle et conventions
- Unités Blender = mètres. Origine = centre du monstre **au sol** (plan z=0). Le monstre **regarde vers -Y** (vue Front Num1 = on voit son visage).
- X = droite (vue de face), Y = profondeur (avant = -Y), Z = haut. `pos` = centre de la pièce en coordonnées **monde** ; `size` = dimensions de la boîte englobante (X,Y,Z locaux) **avant** rotation ; `rot` = Euler XYZ en degrés (ordre Blender XYZ) autour du centre de la pièce.
- `mirror_x: true` ⇒ créer aussi la copie miroir (x → -x ; rot = [rx, -ry, -rz]) : ne PAS la modéliser à la main.
- Dimensions déclarées : L(X) 1.40 × P(Y) 0.80 × H(Z) 2.20 m — mesurées sur les pièces : 1.42 × 0.89 × 2.22 m (z min 0.00).
- Primitives (définies dans `primitives.py` du zip) : box, ico (icosphère facettée, `subdiv` 0 ou 1), cone/cylinder/crystal (`sides`), pyramid, wedge (rampe), triprism (triangle extrudé : épines/plumes/ailerons), octa, torus (`ring_ratio`). `taper` = échelle XY du haut relatif au bas (z local +). Ombrage plat, pas de lissage, pas de subsurf.

## 3. Silhouette par vue
- **Face (Num1)** : Tête large et basse à bandeau blanc horizontal au-dessus des deux yeux jaunes ; langue violette qui pend au centre du visage ; deux gros poings blancs posés de chaque côté du torse ; le livre rose dépasse de 0.9 m au-dessus de la tête, sa couverture et sa tranche de pages blanches visibles en haut.
- **Profil gauche (Ctrl+Num3, tête à droite)** : Corps court et massif, tête légèrement avancée (-Y) ; livre planté dans le dos, à l'arrière de la tête, avec son épaisseur de 0.3 m ; pieds blancs en bloc qui dépassent vers l'avant.
- **Dos (Ctrl+Num1)** : Masse blanche arrondie du dos (déduit : non visible sur la capture) surmontée du grand livre rose qui occupe presque toute la largeur des épaules ; sangle brune qui barre le dos vers le côté droit ; talons gris clair au bas des jambes.
- **Dessus (Num7)** : Silhouette en ovale : tête et épaules au centre, livre rose large (0.95 m) qui s'étend vers l'arrière (+Y) au-dessus de la nuque, bras écartés de chaque côté et poings en saillie.

## 4. Palette & matériaux
| id | nom | hex | finition | usage |
|---|---|---|---|---|
| `stone_white` | Blanc pierre | `#EFEDE6` | matte | Tête, bras, poings, pieds, jambes |
| `stone_shade` | Gris pierre | `#CFCBC0` | matte | Bassin, joue, plaque ventrale, talons |
| `leather` | Cuir brun | `#8A5A3B` | matte | Ceinture, sangles, épaulières, bracelets de bras |
| `book_pink` | Rose livre | `#E4417F` | glossy | Couverture avant du livre |
| `book_pink_dark` | Rose foncé | `#B8306A` | glossy | Dos du livre |
| `page_white` | Blanc page | `#F7F4EC` | matte | Bloc de pages et tranche |
| `gold` | Or | `#E3B341` | metal | Cadre et losange de la couverture, fermoir |
| `eye_yellow` | Jaune œil | `#FFE23A` | emissive | Yeux en fente |
| `tongue_violet` | Violet langue | `#6E4BA8` | matte | Langue-marque-page qui pend |

Règles matériaux : un matériau Principled par id de palette (nom `mat_<id>`), Base Color = hex (en sRGB), Roughness 0.85 (matte) / 0.35 (glossy) / 0.25 + Metallic 0.8 (metal), `emissive` = Emission même couleur, strength 2.0. Aucune texture image, aucun vertex color.

## 5. Pièces (ordre = ordre de construction ; parent avant enfant)
| # | id | nom | groupe | parent | primitive | opts | pos (x,y,z) | size (x,y,z) | rot (deg) | miroir | couleur | détail |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | `body_core` | Corps central | corps | — | ico | subdiv=1 | [0, 0, 0.5] | [0.76, 0.62, 0.76] | [0, 0, 0] | non | `stone_white` | Masse centrale trapue, icosphère facettée : racine de toute la hiérarchie. Base posée sur z≈0.12 (pieds dessous). |
| 2 | `pelvis` | Bassin | corps | `body_core` | box | — | [0, 0.02, 0.2] | [0.6, 0.5, 0.22] | [0, 0, 0] | non | `stone_shade` | Bloc gris clair sous le corps, légèrement plus étroit que le torse (≈ 80 % de sa largeur). |
| 3 | `head_core` | Tête | tete | `body_core` | ico | subdiv=1 | [0, -0.02, 1] | [0.64, 0.56, 0.6] | [0, 0, 0] | non | `stone_white` | Tête large et basse, un peu plus étroite que le livre ; icosphère facettée, sommet à z≈1.3. |
| 4 | `brow` | Bandeau du front | tete | `head_core` | box | — | [0, -0.3, 1.12] | [0.66, 0.14, 0.16] | [0, 0, 0] | non | `stone_white` | Grosse barre blanche horizontale qui surplombe les yeux ; elle déborde de la tête de 3 cm de chaque côté. |
| 5 | `cheek` | Joue | tete | `head_core` | box | — | [0, -0.27, 0.86] | [0.5, 0.12, 0.16] | [0, 0, 0] | non | `stone_shade` | Bande grise sous les yeux qui sépare le front de la bouche. |
| 6 | `eye_l` | Œil | tete | `head_core` | box | — | [0.16, -0.3, 1] | [0.2, 0.05, 0.09] | [0, 0, -6] | oui | `eye_yellow` | Fente jaune émissive, légèrement inclinée vers l'intérieur (-6° sur Z) ; copie miroir à gauche. |
| 7 | `tongue` | Langue violette | tete | `head_core` | box | — | [0, -0.36, 0.72] | [0.2, 0.12, 0.26] | [8, 0, 0] | non | `tongue_violet` | Bloc violet qui sort de la bouche et se courbe légèrement vers le bas (rot X=8°). |
| 8 | `tongue_tip` | Bout de langue | tete | `tongue` | box | — | [0, -0.37, 0.56] | [0.14, 0.1, 0.22] | [0, 0, 0] | non | `tongue_violet` | Prolongement vertical de la langue : elle pend plus bas que le menton et ressemble à un marque-page. |
| 9 | `arm_u` | Bras | bras | `body_core` | box | taper=0.9 | [0.48, 0, 0.6] | [0.28, 0.28, 0.5] | [0, 0, 0] | oui | `stone_white` | Bras court en bloc, légèrement conique (taper 0.9) ; copie miroir à gauche. |
| 10 | `hand_u` | Poing | bras | `arm_u` | ico | subdiv=1 | [0.54, -0.14, 0.42] | [0.34, 0.32, 0.3] | [0, 0, 0] | oui | `stone_white` | Gros poing facetté, un peu plus gros que l'avant-bras, posé devant le torse (miroir à gauche). |
| 11 | `arm_strap` | Bracelet de bras | bras | `arm_u` | torus | sides=10, ring_ratio=0.25 | [0.48, 0, 0.62] | [0.36, 0.36, 0.1] | [0, 0, 0] | oui | `leather` | Anneau de cuir qui serre le bras à mi-hauteur (axe Z, donc rot nulle) ; copie miroir. |
| 12 | `shoulder_pad` | Épaulière | cuir | `body_core` | ico | subdiv=1 | [0.38, -0.02, 0.95] | [0.34, 0.34, 0.26] | [0, 0, 0] | oui | `leather` | Plaque de cuir arrondie sur l'épaule, ouvre la silhouette du torse ; copie miroir. |
| 13 | `hip_pad` | Protège-hanche | cuir | `body_core` | box | — | [0.36, 0.02, 0.36] | [0.18, 0.28, 0.2] | [0, 0, 0] | oui | `leather` | Petit bloc de cuir sur le flanc, à la jonction bras-bassin (déduit : vue de côté non visible) ; copie miroir. |
| 14 | `leg_f` | Jambe | jambes | `body_core` | box | taper=0.9 | [0.3, -0.04, 0.3] | [0.28, 0.3, 0.36] | [0, 0, 0] | oui | `stone_white` | Jambe courte qui se rétrécit vers le pied (taper 0.9) ; copie miroir. |
| 15 | `foot_f` | Pied | jambes | `leg_f` | box | — | [0.3, -0.12, 0.08] | [0.3, 0.36, 0.16] | [0, 0, 0] | oui | `stone_white` | Gros pied blanc en bloc, il dépasse vers l'avant (-Y) ; posé à z=0 ; miroir à gauche. |
| 16 | `foot_h` | Talon | jambes | `leg_f` | box | — | [0.3, 0.14, 0.08] | [0.3, 0.22, 0.16] | [0, 0, 0] | oui | `stone_shade` | Talon gris clair à l'arrière du pied, à z=0 comme le pied avant ; miroir à gauche. |
| 17 | `strap_belt` | Ceinture | cuir | `body_core` | torus | sides=12, ring_ratio=0.2 | [0, 0, 0.5] | [0.82, 0.68, 0.1] | [0, 0, 0] | non | `leather` | Anneau de cuir horizontal (axe Z) qui fait le tour du torse à mi-hauteur. |
| 18 | `strap_main` | Bandoulière | cuir | `body_core` | box | — | [0.28, -0.33, 0.9] | [0.13, 0.05, 0.92] | [0, 24, 0] | non | `leather` | Bande de cuir qui barre le poitrail en diagonale, depuis le livre (en haut à droite) jusqu'à la hanche gauche ; rot Y=24° sur la pente. |
| 19 | `belly_plate` | Plaque ventrale | corps | `body_core` | box | — | [0, -0.3, 0.42] | [0.34, 0.08, 0.26] | [0, 0, 0] | non | `stone_shade` | Plaque grise sur le ventre, juste sous la ceinture, qui casse le blanc du torse. |
| 20 | `book_strap_r` | Sangle du livre | livre | `body_core` | box | — | [0.46, 0.1, 1.2] | [0.08, 0.1, 0.6] | [0, 0, 0] | non | `leather` | Sangle de cuir verticale qui maintient le livre sur le côté droit, jusqu'au fermoir. |
| 21 | `book_back` | Dos du livre | livre | `body_core` | box | — | [0, 0.42, 1.62] | [0.92, 0.06, 1.2] | [0, 0, 0] | non | `book_pink_dark` | Plaque arrière rose foncé, côté opposé à la couverture (+Y) ; mêmes dimensions que la couverture. |
| 22 | `pages_block` | Bloc de pages | livre | `body_core` | box | — | [0, 0.3, 1.62] | [0.84, 0.2, 1.1] | [0, 0, 0] | non | `page_white` | Épaisseur du livre entre couverture et dos : bloc de pages blanches, légèrement plus étroit que la couverture. |
| 23 | `book_cover` | Couverture avant | livre | `body_core` | box | — | [0, 0.18, 1.62] | [0.92, 0.08, 1.2] | [0, 0, 0] | non | `book_pink` | Grande couverture rose glossy, tournée vers -Y (face visible) ; elle sort de la tête vers le haut à z≈2.2. |
| 24 | `pages_top` | Tranche haute | livre | `book_cover` | box | — | [0, 0.3, 2.14] | [0.84, 0.2, 0.08] | [0, 0, 0] | non | `page_white` | Pages visibles sur le bord supérieur du livre, au-dessus de la couverture. |
| 25 | `pages_side` | Tranche droite | livre | `book_cover` | box | — | [0.44, 0.3, 1.62] | [0.04, 0.2, 1.1] | [0, 0, 0] | non | `page_white` | Tranche de pages visible côté droit (pas de copie gauche : elle est cachée par le corps). |
| 26 | `frame_top` | Cadre doré haut | ornements | `book_cover` | box | — | [0, 0.1, 2] | [0.7, 0.03, 0.05] | [0, 0, 0] | non | `gold` | Filet doré horizontal en haut de la couverture, ressort de 2 cm devant la couverture. |
| 27 | `frame_bottom` | Cadre doré bas | ornements | `book_cover` | box | — | [0, 0.1, 1.25] | [0.7, 0.03, 0.05] | [0, 0, 0] | non | `gold` | Filet doré horizontal en bas, sous la tête (partiellement caché par elle). |
| 28 | `frame_side` | Cadre doré côté | ornements | `book_cover` | box | — | [0.34, 0.1, 1.62] | [0.05, 0.03, 0.85] | [0, 0, 0] | oui | `gold` | Filet doré vertical sur le bord de la couverture ; copie miroir à gauche. |
| 29 | `diamond` | Losange doré | ornements | `book_cover` | octa | — | [0, 0.12, 1.62] | [0.24, 0.04, 0.32] | [0, 0, 0] | non | `gold` | Losange doré au centre de la couverture, plus haut que large ; octaèdre très plat (épaisseur 4 cm). |
| 30 | `clasp` | Fermoir | livre | `book_cover` | cylinder | sides=10 | [0.47, 0.2, 1.5] | [0.22, 0.22, 0.14] | [0, 90, 0] | non | `gold` | Gros bouton doré sur le côté droit du livre, axe X (rot Y=90°), 10 côtés. |

## 6. Étapes de construction (dans l'ordre)
1. Préparer la scène : unités métriques, grille 0.5 m, caméra orthographique Front (Num1). Créer une collection `monster_34_golem_livre_rose`. Importer `reference.jpg` comme image de fond (Front) pour contrôle visuel uniquement. Créer les 9 matériaux de la palette (`mat_stone_white`, `mat_stone_shade`, `mat_leather`, `mat_book_pink`, `mat_book_pink_dark`, `mat_page_white`, `mat_gold`, `mat_eye_yellow`, `mat_tongue_violet`) avant tout objet.
2. Créer `body_core` (icosphère subdiv 1, mise à l'échelle 0.76×0.62×0.76, centre (0,0,0.5)), appliquer l'échelle (Ctrl+A), shading Flat. C'est la racine : tous les autres objets seront parentés (Ctrl+P, Keep Transform) à leur `parent` du tableau. Puis créer `pelvis` (boîte grise sous le corps).
3. Créer `head_core` (icosphère subdiv 1, 0.64×0.56×0.6 au centre (0,-0.02,1.0)), parentée à `body_core`. Vérifier que le sommet est à z≈1.3.
4. Visage : `brow` (barre blanche horizontale au-dessus des yeux), `cheek` (bande grise sous les yeux), puis `eye_l` (fente émissive, rot Z=-6°) avec sa copie miroir en X. Les yeux doivent rester à l'intérieur de la tête, sans décalage.
5. Langue : `tongue` (boîte violette, rot X=8°) puis `tongue_tip` (prolongement vertical) enfant de `tongue`. Elle doit dépasser du menton d'environ 6 cm vers -Y.
6. Bras : `arm_u` (boîte taper 0.9 à x=+0.48, z=0.6) et sa copie miroir. Vérifier que le bras reste à l'extérieur du torse (x≥0.34).
7. Poings et bracelets : `hand_u` (icosphère 0.34×0.32×0.3 à (0.54,-0.14,0.42), enfant de `arm_u`, miroir), puis `arm_strap` (tore cuir d'axe Z, rot nulle, centré à z=0.62, miroir).
8. Épaulières et protège-hanches : `shoulder_pad` (icosphère cuir à x=0.38, z=0.95, miroir) puis `hip_pad` (boîte cuir à x=0.36, z=0.36, miroir).
9. Jambes : `leg_f` (boîte taper 0.9 à x=0.3, z=0.3, miroir). Puis `foot_f` (grand pied blanc, z=0.08) et `foot_h` (talon gris clair, z=0.08), enfants de `leg_f`, avec copie miroir. Les pieds doivent toucher exactement z=0.
10. Ceinture : `strap_belt` (tore cuir 0.82×0.68×0.1 à z=0.5, 12 côtés, ring_ratio 0.2). Puis `belly_plate` (plaque grise sous la ceinture à z=0.42).
11. Bandoulière et sangle : `strap_main` (boîte cuir 0.13×0.05×0.92 à (0.28,-0.33,0.9), rot Y=24°) qui barre le poitrail ; puis `book_strap_r` (sangle cuir verticale à x=0.46, z=1.2) côté droit du livre.
12. Livre, couches du fond vers l'avant : `book_back` (plaque rose foncé à y=0.33), puis `pages_block` (bloc de pages blanches à y=0.2), puis `book_cover` (couverture rose à y=0.06, enfant de `body_core`).
13. Tranche des pages : `pages_top` (bloc blanc au bord supérieur du livre, z=2.19) et `pages_side` (tranche blanche à droite, x=0.46). Toutes deux enfants de `book_cover`.
14. Ornements dorés sur la couverture : `frame_top` (filet haut z=2.0), `frame_bottom` (filet bas z=1.1), `frame_side` (filet latéral à x=0.36 avec copie miroir) et `diamond` (octaèdre aplati au centre, 0.26×0.04×0.34).
15. Fermoir : `clasp` (cylindre doré 10 côtés, axe X via rot Y=90°, à x=0.5, y=0.1, z=1.45) enfant de `book_cover`. Il doit toucher la sangle `book_strap_r`.
16. Contrôle d'ensemble : comparer Front, Profil gauche et Dessus à la fiche, vérifier shading Flat, appliquer échelles et rotations (Ctrl+A), vérifier les normales (Shift+N), nommer chaque objet exactement par son id (suffixe `.L` pour les miroirs) et hiérarchiser selon la colonne parent.

## 7. Contraintes et règles à respecter
- Style low-poly facetté : ombrage Flat partout, aucun modificateur Subdivision, aucun Smooth shading, aucune texture image.
- Toutes les formes sont composées des 10 primitives de `primitives.py` : ne pas sculpter ni ajouter de détail au-delà de la liste.
- Le monstre regarde vers -Y, centré en X=0, pieds posés exactement sur z=0 ; symétrie parfaite en X pour toutes les pièces marquées `mirror_x`.
- Respecter les couleurs hex de la palette à l'identique ; un matériau par couleur, partagé entre tous les objets.
- Les éléments émissifs (yeux) utilisent Emission strength 2.0, pas de lumière de scène.
- Le livre dépasse la tête de 0.9 m : la couverture monte à z≈2.2, soit environ 1.7 fois la hauteur de la tête (sommet à z≈1.3).
- Le livre est entièrement derrière la tête (y ≥ 0.06) : depuis la face, seule sa partie au-dessus de la tête reste visible, avec les pages en haut.
- Les pièces se chevauchent volontairement (poings sur le torse, tête sur le corps) ; aucune géométrie détachée du parent sans raison.
- Budget : ≤ 1200 triangles au total ; une icosphère = subdiv 1 maximum.
- Chaque objet porte le nom de son `id` de pièce ; hiérarchie conforme à la colonne `parent`.
- Le tore de la ceinture et les bracelets de bras gardent un ring_ratio ≤ 0.25 : ce sont des sangles fines, pas des bagues épaisses.

## 8. Pose, rig et animation
- **Pose de référence (celle de la capture)** : Pose neutre statique face caméra, bras pendants légèrement écartés, poings devant le torse, langue violette qui pend au centre du visage.
- **Idle** : Respiration : corps central (`body_core`) ±2 % en Z sur 1.8 s ; livre (`book_cover` et ses enfants) oscille de ±2° en Z en décalé de 0.2 s pour donner un effet de poids ; langue (`tongue`) ±3° en X.
- **Attaque / action** : Les poings (`hand_u`) avancent de 0.15 m vers -Y en 0.2 s, la langue (`tongue`) se tend vers le bas de 10° ; les yeux (`eye_l`) pulsent d'émission 2→4.

## 9. Éléments flottants et effets visuels
- Aucun objet flottant. Option VFX (moteur de jeu, pas Blender) : quelques particules dorées qui s'échappent du fermoir (`clasp`).

## 10. Pièges fréquents
- Oublier que `size` est donné AVANT rotation : pour la langue et la sangle, ne pas échanger X et Z après une rotation.
- Copies miroir : ne pas mettre l'échelle X à -1 ; utiliser rot = [rx,-ry,-rz] ou le modificateur Mirror avec normales recalculées.
- Le livre est derrière la tête, pas devant : son y doit être positif (+Y), sinon il masque le visage.
- Ne pas lisser les icosphères : le côté facetté est l'identité visuelle du golem.
- Le torus de la ceinture est horizontal (axe Z) : une rotation de 90° en X le transformerait en anneau vertical, ce qui est faux.

## 11. Checklist de validation (comparer au rendu Front / Profil / Dessus de la fiche)
- [ ] Vue Front : le livre rose dépasse nettement au-dessus de la tête, couverture et tranche de pages blanches visibles en haut.
- [ ] Vue Front : le bandeau blanc surplombe les deux yeux jaunes, symétrie parfaite en X.
- [ ] Vue Front : la langue violette pend au centre du visage sous la joue grise.
- [ ] Vue Profil : le livre est entièrement derrière la tête, la tranche de pages dépasse vers le haut.
- [ ] Vue Dessus : le livre est visible à l'arrière, large d'environ 0.95 m, les poings débordent des deux côtés.
- [ ] Les 4 pieds touchent z=0 ; aucune pièce n'est sous le sol.
- [ ] La sangle diagonale (`strap_main`) part du livre vers la hanche gauche, la ceinture fait le tour du torse.
- [ ] Palette identique à la fiche (9 matériaux, 1 émissif) ; ombrage Flat, 0 modificateur, noms d'objets = ids.
