# Fiche 03 — Oni rouge aux tambours

![fiche](fiche.png)

> Source : capture `reference.jpg` (modèle low-poly style Roblox). Données machine : `spec.json` (mêmes valeurs que ce document).

## 1. Identité
- **Slug** : `oni_tambours`   **Catégorie** : flottant
- **Résumé** : Ogre rouge trapu qui flotte, cornes blanches et crinière blanche en éclats, gueule à crocs crème. Ceinture et bracelets noirs cerclés d'or, pagne vert sarcelle à liseré doré, bas violet en lambeau. Halo doré à trois disques (tomoe) derrière la tête, poings massifs aux griffes blanches.
- **Budget polygones** : ~2000 triangles cible ; ~1752 triangles avec les primitives de la liste (38 pièces)

## 2. Repère, échelle et conventions
- Unités Blender = mètres. Origine = centre du monstre **au sol** (plan z=0). Le monstre **regarde vers -Y** (vue Front Num1 = on voit son visage).
- X = droite (vue de face), Y = profondeur (avant = -Y), Z = haut. `pos` = centre de la pièce en coordonnées **monde** ; `size` = dimensions de la boîte englobante (X,Y,Z locaux) **avant** rotation ; `rot` = Euler XYZ en degrés (ordre Blender XYZ) autour du centre de la pièce.
- `mirror_x: true` ⇒ créer aussi la copie miroir (x → -x ; rot = [rx, -ry, -rz]) : ne PAS la modéliser à la main.
- Dimensions déclarées : L(X) 2.60 × P(Y) 1.90 × H(Z) 3.90 m — mesurées sur les pièces : 2.46 × 1.85 × 3.68 m (z min 0.20).
- Primitives (définies dans `primitives.py` du zip) : box, ico (icosphère facettée, `subdiv` 0 ou 1), cone/cylinder/crystal (`sides`), pyramid, wedge (rampe), triprism (triangle extrudé : épines/plumes/ailerons), octa, torus (`ring_ratio`). `taper` = échelle XY du haut relatif au bas (z local +). Ombrage plat, pas de lissage, pas de subsurf.

## 3. Silhouette par vue
- **Face (Num1)** : Tête rouge centrale surmontée de deux cornes blanches qui s'écartent vers l'avant ; crinière blanche en éclats de chaque côté du cou ; épaules larges, bras coudés écartés, poings bas à griffes blanches ; trois disques dorés en arc au-dessus et de chaque côté de la tête (halo).
- **Profil gauche (Ctrl+Num3, tête à droite)** : Masse de torse qui avance légèrement vers -Y, tête un peu avancée avec gueule ouverte, cornes qui pointent vers l'avant-haut, bras coudés qui pendent devant le ventre, bas de corps en lambeau violet qui se termine en pointe vers le bas (aucun pied visible).
- **Dos (Ctrl+Num1)** : Dos rouge foncé arrondi, crinière blanche en éclats qui dépasse derrière la tête, anneau doré du halo qui se voit à l'arrière, une seule grande queue flottante violette en pointe basse (déduit).
- **Dessus (Num7)** : Silhouette ovale : épaules larges (≈ 2.4 m de large avec les poings), tête centrale au milieu, deux cornes et crinière dessinant un éventail blanc vers l'avant, halo en anneau au-dessus et derrière la tête (déduit pour la vue dessus).

## 4. Palette & matériaux
| id | nom | hex | finition | usage |
|---|---|---|---|---|
| `red_body` | Rouge ogre | `#C92630` | matte | Corps, tête, bras, poings |
| `red_dark` | Rouge sombre | `#8F1B24` | matte | Dos, bandeau du front, ombres |
| `white_horn` | Blanc os | `#F1EFEA` | matte | Cornes, crinière, masque de la mâchoire, griffes |
| `gold` | Or | `#E9B73C` | metal | Ceinture, liseré du pagne, cerclages, halo, disques |
| `black_band` | Noir brun | `#2A1F24` | matte | Bracelets d'avant-bras, médaillon de ceinture |
| `teal` | Sarcelle | `#2E6F6A` | matte | Pagne |
| `violet` | Violet nuit | `#3D3670` | matte | Bas de pagne, queue flottante |
| `eye_dark` | Œil sombre | `#1E0A0E` | glossy | Yeux en fente |
| `mouth_red` | Rouge gueule | `#6E0E1A` | matte | Intérieur de la gueule |
| `halo_dark` | Brun halo | `#3A0C12` | matte | Centre sombre des disques du halo |

Règles matériaux : un matériau Principled par id de palette (nom `mat_<id>`), Base Color = hex (en sRGB), Roughness 0.85 (matte) / 0.35 (glossy) / 0.25 + Metallic 0.8 (metal), `emissive` = Emission même couleur, strength 2.0. Aucune texture image, aucun vertex color.

## 5. Pièces (ordre = ordre de construction ; parent avant enfant)
| # | id | nom | groupe | parent | primitive | opts | pos (x,y,z) | size (x,y,z) | rot (deg) | miroir | couleur | détail |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | `torso_core` | Torse central | corps | — | ico | subdiv=1 | [0, -0.05, 1.65] | [1, 0.8, 1] | [0, 0, 0] | non | `red_body` | Masse centrale trapue, icosphère facettée : racine de toute la hiérarchie. Centre à z=1.65 (le corps flotte). |
| 2 | `chest` | Poitrail | corps | `torso_core` | ico | subdiv=1 | [0, -0.2, 1.85] | [1, 0.7, 0.75] | [0, 0, 0] | non | `red_body` | Poitrail large et bombé qui avance vers -Y ; porte la tête, les épaules et la ceinture dorée. |
| 3 | `back_mass` | Dos | corps | `torso_core` | ico | subdiv=1 | [0, 0.35, 1.7] | [1, 0.6, 0.9] | [0, 0, 0] | non | `red_body` | Masse dorsale arrondie, invisible de face, déduite de la vue 3/4 arrière. |
| 4 | `belly` | Ventre | corps | `torso_core` | ico | subdiv=1 | [0, -0.22, 1.42] | [0.9, 0.55, 0.5] | [0, 0, 0] | non | `red_body` | Ventre rond sous le poitrail, légèrement plus avancé que le dos. |
| 5 | `loin_skirt` | Pagne | ceinture | `torso_core` | box | taper=0.85 | [0, -0.1, 1.13] | [1, 0.82, 0.34] | [0, 0, 0] | non | `teal` | Pagne sarcelle, plus large en bas qu'en haut (taper 0.85). |
| 6 | `skirt_flap` | Bas de pagne violet | ceinture | `loin_skirt` | box | taper=0.85 | [0, -0.1, 0.8] | [0.85, 0.7, 0.3] | [0, 0, 0] | non | `violet` | Lambeau violet sous le pagne, s'évase vers le bas, pleats implicites. |
| 7 | `skirt_trim` | Liseré doré du pagne | ceinture | `loin_skirt` | box | — | [0, -0.52, 0.98] | [0.92, 0.04, 0.05] | [0, 0, 0] | non | `gold` | Fine bande dorée qui souligne le bord bas du pagne sur le devant. |
| 8 | `belt_medal` | Médaillon de ceinture | ceinture | `loin_skirt` | cylinder | sides=8 | [0, -0.52, 1.12] | [0.3, 0.3, 0.06] | [90, 0, 0] | non | `gold` | Disque doré à 8 côtés, axe vers -Y, au centre du pagne. |
| 9 | `belt_gem` | Emblème du médaillon | ceinture | `belt_medal` | octa | — | [0, -0.58, 1.12] | [0.14, 0.08, 0.14] | [0, 0, 0] | non | `black_band` | Petit octaèdre noir au centre du médaillon (emblème sombre visible sur la capture). |
| 10 | `sash` | Cordon doré en bandoulière | ceinture | `chest` | box | — | [-0.05, -0.5, 1.52] | [0.14, 0.08, 1.3] | [0, -40, 0] | non | `gold` | Cordon doré diagonal, de l'épaule gauche (vue de face) jusqu'à la hanche droite ; rot Y -40 pour l'incliner. |
| 11 | `tail_float` | Queue flottante | bas | `torso_core` | triprism | — | [0, 0.3, 0.45] | [0.7, 0.5, 0.5] | [180, 0, 0] | non | `violet` | Lambeau triangulaire violet qui pend sous le corps, pointe vers le bas : c'est ce qui remplace les pieds. |
| 12 | `head` | Tête | tete | `chest` | ico | subdiv=1 | [0, -0.1, 2.35] | [0.72, 0.68, 0.66] | [0, 0, 0] | non | `red_body` | Tête rouge centrale, icosphère facettée, légèrement plus haute que large. |
| 13 | `face_white` | Masque blanc de mâchoire | tete | `head` | box | taper=0.8 | [0, -0.52, 2.2] | [0.46, 0.16, 0.3] | [0, 0, 0] | non | `white_horn` | Plaque blanche qui encadre la gueule, rétrécie vers le haut (taper 0.8). |
| 14 | `mouth` | Gueule | tete | `face_white` | box | — | [0, -0.6, 2.27] | [0.3, 0.06, 0.14] | [0, 0, 0] | non | `mouth_red` | Fente rouge sombre de la gueule, entre la plaque blanche et le menton. |
| 15 | `fang_up` | Croc supérieur | tete | `face_white` | cone | sides=4 | [0.12, -0.62, 2.22] | [0.06, 0.06, 0.12] | [180, 0, 0] | oui | `white_horn` | Croc blanc qui pend du haut de la gueule, pointe vers le bas (rot x=180), copie miroir. |
| 16 | `fang_low` | Croc inférieur | tete | `face_white` | cone | sides=4 | [0.1, -0.62, 2.14] | [0.05, 0.05, 0.1] | [0, 0, 0] | oui | `white_horn` | Petit croc blanc qui monte du bas de la gueule, copie miroir. |
| 17 | `eye` | Œil | tete | `head` | box | — | [0.18, -0.5, 2.46] | [0.16, 0.05, 0.07] | [0, 10, -10] | oui | `eye_dark` | Œil en fente sombre, légèrement incliné vers l'intérieur, copie miroir. |
| 18 | `brow` | Bandeau du front | tete | `head` | box | — | [0, -0.46, 2.56] | [0.48, 0.06, 0.09] | [0, 0, 0] | non | `red_dark` | Bande rouge sombre au-dessus des yeux, qui sépare le front de la base des cornes. |
| 19 | `horn` | Corne | tete | `head` | cone | sides=5 | [0.26, -0.2, 2.85] | [0.2, 0.2, 0.75] | [30, 0, -30] | oui | `white_horn` | Corne blanche conique à 5 côtés, qui sort du sommet du crâne vers l'avant-haut et s'écarte ; copie miroir. |
| 20 | `mane_top` | Éclat de crinière du sommet | crinière | `head` | cone | sides=5 | [0, 0.25, 2.7] | [0.22, 0.22, 0.5] | [-30, 0, 0] | non | `white_horn` | Pointe blanche au sommet du crâne, inclinée vers l'arrière. |
| 21 | `mane_back` | Crinière arrière | crinière | `head` | triprism | — | [0, 0.45, 2.3] | [0.9, 0.3, 0.8] | [-25, 0, 0] | non | `white_horn` | Grand éclat blanc derrière la tête, pointe vers le haut-arrière. |
| 22 | `mane_side` | Crinière latérale | crinière | `chest` | triprism | — | [0.6, 0.1, 2.05] | [0.45, 0.3, 0.7] | [0, 35, 0] | oui | `white_horn` | Éclat blanc qui s'écarte à l'extérieur derrière l'épaule ; copie miroir. |
| 23 | `shoulder_mane` | Crinière d'épaule | crinière | `chest` | triprism | — | [0.75, -0.1, 2.2] | [0.4, 0.3, 0.45] | [0, 60, -20] | oui | `white_horn` | Petit éclat blanc posé sur le haut de l'épaule, copie miroir. |
| 24 | `shoulder_r` | Épaule | bras | `chest` | ico | subdiv=1 | [0.62, -0.1, 1.95] | [0.5, 0.5, 0.5] | [0, 0, 0] | oui | `red_body` | Épaule ronde, côté +X ; copie miroir à gauche. |
| 25 | `upper_arm_r` | Bras supérieur | bras | `shoulder_r` | box | taper=0.85 | [0.85, -0.05, 1.6] | [0.42, 0.42, 0.75] | [0, -20, 0] | oui | `red_body` | Bras qui descend en s'écartant vers l'extérieur (rot Y -20) ; copie miroir. |
| 26 | `elbow_r` | Coude | bras | `upper_arm_r` | ico | subdiv=1 | [0.95, -0.15, 1.25] | [0.4, 0.4, 0.4] | [0, 0, 0] | oui | `red_body` | Coude arrondi facetté ; copie miroir. |
| 27 | `forearm_r` | Avant-bras | bras | `elbow_r` | box | taper=0.85 | [0.98, -0.38, 1] | [0.38, 0.4, 0.62] | [-45, 0, 0] | oui | `red_body` | Avant-bras incliné vers l'avant et le bas (rot X -45), légèrement plus fin en haut ; copie miroir. |
| 28 | `armband_r` | Bracelet noir | bras | `forearm_r` | box | — | [0.98, -0.27, 1.11] | [0.46, 0.46, 0.2] | [-45, 0, 0] | oui | `black_band` | Bracelet noir brun en haut de l'avant-bras, même inclinaison que l'avant-bras ; copie miroir. |
| 29 | `armband_gold` | Cerclage doré du bracelet | bras | `armband_r` | cylinder | sides=8 | [0.98, -0.2, 1.18] | [0.5, 0.5, 0.07] | [-45, 0, 0] | oui | `gold` | Anneau doré à 8 côtés qui cercle le bracelet noir sur le bord haut ; copie miroir. |
| 30 | `fist_r` | Poing | bras | `forearm_r` | ico | subdiv=1 | [0.98, -0.7, 0.68] | [0.46, 0.46, 0.42] | [0, 0, 0] | oui | `red_body` | Poing massif facetté, légèrement aplati ; copie miroir. |
| 31 | `claw_in_r` | Griffe blanche interne | bras | `fist_r` | cone | sides=5 | [0.86, -0.97, 0.62] | [0.12, 0.12, 0.24] | [120, 0, 0] | oui | `white_horn` | Griffe blanche qui pointe vers l'avant et le bas (rot x=120) ; copie miroir. |
| 32 | `claw_mid_r` | Griffe blanche centrale | bras | `fist_r` | cone | sides=5 | [0.98, -0.99, 0.62] | [0.12, 0.12, 0.24] | [120, 0, 0] | oui | `white_horn` | Griffe centrale, la plus visible sur la capture ; copie miroir. |
| 33 | `claw_out_r` | Griffe blanche externe | bras | `fist_r` | cone | sides=5 | [1.1, -0.96, 0.64] | [0.12, 0.12, 0.24] | [120, 0, 0] | oui | `white_horn` | Griffe externe, plus écartée ; copie miroir. |
| 34 | `halo_ring` | Anneau du halo | halo | `torso_core` | torus | sides=16, ring_ratio=0.1 | [0, 0.45, 2.8] | [1.6, 1.6, 0.16] | [90, 0, 0] | non | `gold` | Anneau doré vertical dans le plan XZ, derrière la tête (rayon ≈ 0.8 m), tube fin ring_ratio 0.1. |
| 35 | `halo_disc_top` | Disque du halo du sommet | halo | `halo_ring` | cylinder | sides=12 | [0, 0.4, 3.6] | [0.56, 0.56, 0.14] | [90, 0, 0] | non | `gold` | Disque doré au sommet de l'anneau, axe vers Y (face à la caméra de face). |
| 36 | `halo_disc_r` | Disque du halo latéral | halo | `halo_ring` | cylinder | sides=12 | [0.8, 0.4, 2.8] | [0.56, 0.56, 0.14] | [90, 0, 0] | oui | `gold` | Disque doré à droite de l'anneau, à mi-hauteur de la tête ; copie miroir à gauche. |
| 37 | `halo_inner_top` | Centre sombre du disque du sommet | halo | `halo_disc_top` | cylinder | sides=12 | [0, 0.33, 3.6] | [0.36, 0.36, 0.04] | [90, 0, 0] | non | `halo_dark` | Centre brun sombre du disque (tomoe simplifié : le motif en spirale n'est pas reproduit). |
| 38 | `halo_inner_r` | Centre sombre du disque latéral | halo | `halo_disc_r` | cylinder | sides=12 | [0.8, 0.33, 2.8] | [0.36, 0.36, 0.04] | [90, 0, 0] | oui | `halo_dark` | Centre brun sombre du disque latéral ; copie miroir. |

## 6. Étapes de construction (dans l'ordre)
1. Préparer la scène : unités métriques, grille 0.5 m, caméra orthographique Front (Num1). Créer une collection `monster_03_oni_tambours`. Importer `reference.jpg` comme image de fond (Front) uniquement pour contrôle visuel. Créer les 10 matériaux de la palette (`mat_red_body`, …) avant tout objet.
2. Créer `torso_core` (icosphère subdiv 1, mise à l'échelle 1.0×0.8×1.0, centre (0,-0.05,1.65)). Appliquer l'échelle (Ctrl+A) ; shading **Flat**. C'est la racine : tous les autres objets seront parentés (Ctrl+P, Keep Transform) à leur `parent` du tableau.
3. Créer `chest`, `back_mass`, `belly` (icosphères, mêmes réglages). `chest` avance vers -Y, `back_mass` est côté dos (+Y), `belly` est sous le poitrail. Ajouter ensuite `loin_skirt` (boîte sarcelle taper 0.85) puis `skirt_flap` (boîte violette, parent `loin_skirt`).
4. Ajouter les détails du pagne : `skirt_trim` (fine boîte dorée sur le bord bas du devant), `belt_medal` (cylindre 8 côtés doré, rot [90,0,0], parent `loin_skirt`) et `belt_gem` (petit octaèdre noir au centre du médaillon, parent `belt_medal`).
5. Poser le cordon doré `sash` (boîte dorée 0.2×0.12×1.3, rot [0,-40,0], parent `chest`) en diagonale de l'épaule gauche à la hanche droite, vue de face.
6. Créer la queue flottante `tail_float` (prisme triangulaire violet, rot [180,0,0] : pointe vers le bas) sous `torso_core`. Vérifier qu'elle est la partie la plus basse du corps (z ≈ 0.2).
7. Construire la tête : `head` (icosphère subdiv 1, 0.72×0.68×0.66 à (0,-0.1,2.35), parent `chest`), puis `face_white` (boîte blanche taper 0.8, devant la tête), `mouth` (fente rouge sombre dans la plaque) et `fang_up` / `fang_low` (crocs blancs de part et d'autre, miroir).
8. Yeux et bandeau : `eye` (boîte sombre 0.16×0.05×0.07, rot [0,10,-10], copie miroir, parent `head`) et `brow` (bandeau rouge sombre au-dessus des yeux, parent `head`).
9. Cornes : `horn` (cône blanc 5 côtés, rot [30,0,-30], copie miroir, parent `head`), qui sortent du sommet du crâne vers l'avant-haut.
10. Crinière : `mane_top` (cône blanc, rot [-30,0,0], parent `head`), `mane_back` (prisme blanc derrière la tête, rot [-25,0,0], parent `head`), puis `mane_side` (prisme blanc qui s'écarte, rot [0,35,0], miroir) et `shoulder_mane` (petit prisme blanc sur l'épaule, rot [0,60,-20], miroir), tous deux parentés à `chest`.
11. Bras droit (côté +X) : `shoulder_r` (icosphère, parent `chest`), `upper_arm_r` (boîte taper 0.85, rot [0,-20,0], parent `shoulder_r`), `elbow_r` (icosphère, parent `upper_arm_r`), `forearm_r` (boîte taper 0.85, rot [-45,0,0], parent `elbow_r`). Créer ensuite la copie miroir X pour le bras gauche.
12. Bracelets : `armband_r` (boîte noire 0.46×0.46×0.2, rot [-45,0,0], parent `forearm_r`) puis `armband_gold` (anneau doré 8 côtés sur son bord haut, parent `armband_r`). Mêmes réglages en miroir.
13. Poings : `fist_r` (icosphère 0.46×0.46×0.42, parent `forearm_r`) puis ses trois griffes blanches `claw_in_r`, `claw_mid_r`, `claw_out_r` (cônes 5 côtés, rot [120,0,0], pointe vers l'avant et le bas, parent `fist_r`). Copie miroir de tout le bras gauche.
14. Halo : `halo_ring` (tore doré ring_ratio 0.1, rot [90,0,0], parent `torso_core`, centre (0,0.45,2.8), taille 1.6×1.6×0.16), puis les disques `halo_disc_top` (en haut, z=3.6) et `halo_disc_r` (à droite, z=2.8, miroir à gauche), tous parentés à `halo_ring`.
15. Centres des disques : `halo_inner_top` (cylindre brun sombre 0.36, parent `halo_disc_top`) et `halo_inner_r` (même réglage, miroir, parent `halo_disc_r`). Ils se placent 0.07 m devant le disque doré (y 0.33 contre 0.40).
16. Contrôle d'ensemble : comparer Front, Profil gauche et Dessus à la fiche, vérifier que les cornes, la crinière et les trois disques du halo sont au bon endroit, puis appliquer échelles et rotations (Ctrl+A), vérifier les normales (Shift+N) et nommer chaque objet par son id (suffixe `.L`/`.R` pour les miroirs).

## 7. Contraintes et règles à respecter
- Style low-poly facetté : ombrage Flat partout, aucun modificateur Subdivision, aucun Smooth shading, aucune texture image.
- Toutes les formes sont composées des 10 primitives de `primitives.py` (ico, box, cone, cylinder, pyramid, crystal, wedge, triprism, torus, octa) : ne pas sculpter, ne pas ajouter de détails au-delà de la liste.
- Le monstre regarde vers -Y, centré en X=0 ; il flotte : le point le plus bas (queue, z ≈ 0.2) est au-dessus du sol, aucun pied n'est posé.
- Symétrie parfaite en X pour toutes les pièces marquées `mirror_x` ; les deux bras sont identiques (pas de pose asymétrique dans le modèle).
- Respecter les couleurs hex de la palette à l'identique ; un matériau par couleur, partagé entre tous les objets.
- Les disques du halo sont dans le plan XZ de face : axe Y, comme les tomoe de la capture. Le motif en spirale n'est pas reproduit (centre brun uni).
- La crinière et les cornes sont blanches et restent des prismes/cônes nets, pas de plumes courbes.
- Les pièces se chevauchent volontairement (cou, épaules, poings sur les avant-bras) ; aucune géométrie n'est détachée du parent sans raison.
- Budget : ≤ 2000 triangles au total ; une icosphère = subdiv 1 maximum.
- Chaque objet porte le nom de son `id` de pièce ; hiérarchie conforme à la colonne `parent`.
- Pas de matériau émissif : le halo et les cornes sont des matériaux mats ou métalliques, sans glow.

## 8. Pose, rig et animation
- **Pose de référence (celle de la capture)** : Pose statique face caméra : bras coudés écartés devant le ventre, poings bas griffes en avant, gueule ouverte, cornes vers l'avant-haut, halo derrière la tête.
- **Idle** : Lévitation : tout le corps (`torso_core`) monte et descend de 0.05 m sur 2 s ; le halo (`halo_ring`) tourne lentement de ±8° autour de Y ; la queue (`tail_float`) ondule ±6° en décalé de 0.3 s.
- **Attaque / action** : Les deux poings (`fist_r` et miroir) se lancent vers l'avant de 0.3 m en 0.2 s, griffes en avant ; le halo tourne de 45° autour de Y et les disques s'allument.

## 9. Éléments flottants et effets visuels
- Aucun objet flottant au sens modèle. Option VFX (moteur de jeu, pas Blender) : petites particules blanches autour du halo et des poings, comme sur la capture.

## 10. Pièges fréquents
- Oublier que `size` est donné AVANT rotation : ne pas échanger X/Z après avoir tourné un cône (rot [120,0,0] pour les griffes, rot [30,0,-30] pour les cornes).
- Copies miroir : ne pas simplement mettre l'échelle X à -1 sans recalculer les normales ; utiliser la formule rot = [rx,-ry,-rz].
- Ne pas lisser les icosphères : le côté facetté est l'identité visuelle du modèle.
- Le halo n'est pas une pièce physique : il doit rester derrière la tête (y ≈ 0.45), sinon il masque les cornes.
- Les disques du halo doivent faire face à Y (rot [90,0,0]) ; avec rot [0,0,0] ils se retrouvent à plat et disparaissent de face.

## 11. Checklist de validation (comparer au rendu Front / Profil / Dessus de la fiche)
- [ ] Vue Front : les deux cornes blanches sont symétriques et sortent du sommet de la tête.
- [ ] Vue Front : les trois disques dorés forment un arc derrière la tête (un en haut, deux à mi-hauteur).
- [ ] Vue Front : le pagne sarcelle est centré avec son médaillon doré au milieu.
- [ ] Vue Profil : la gueule et les cornes sont la partie la plus avancée (-Y) ; la crinière est la plus reculée.
- [ ] Vue Dessus : les deux bras coudés s'écartent vers l'extérieur ; les poings dépassent vers l'avant.
- [ ] Le point le plus bas est la queue violette (z ≈ 0.2) ; aucune pièce n'est sous le sol.
- [ ] Palette identique à la fiche (10 matériaux, aucun émissif).
- [ ] Shading Flat, 0 modificateur, ≤ 2000 triangles, noms d'objets = ids.
