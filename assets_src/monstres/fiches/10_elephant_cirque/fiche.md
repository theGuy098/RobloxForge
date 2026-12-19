# Fiche 10 — Éléphant de cirque

![fiche](fiche.png)

> Source : capture `reference.jpg` (modèle low-poly style Roblox). Données machine : `spec.json` (mêmes valeurs que ce document).

## 1. Identité
- **Slug** : `elephant_cirque`   **Catégorie** : quadrupede
- **Résumé** : Éléphant blanc trapu aux oreilles violettes bordées d'or, couvert d'une couverture violette à rayures dorées, avec une bande de tête et des bracelets de patte bleu marine ornés d'étoiles roses. Un chapiteau de cirque rayé rouge et blanc surmonte le dos, avec une étoile dorée et deux pompons roses.
- **Budget polygones** : ~2000 triangles cible ; ~1152 triangles avec les primitives de la liste (34 pièces)

## 2. Repère, échelle et conventions
- Unités Blender = mètres. Origine = centre du monstre **au sol** (plan z=0). Le monstre **regarde vers -Y** (vue Front Num1 = on voit son visage).
- X = droite (vue de face), Y = profondeur (avant = -Y), Z = haut. `pos` = centre de la pièce en coordonnées **monde** ; `size` = dimensions de la boîte englobante (X,Y,Z locaux) **avant** rotation ; `rot` = Euler XYZ en degrés (ordre Blender XYZ) autour du centre de la pièce.
- `mirror_x: true` ⇒ créer aussi la copie miroir (x → -x ; rot = [rx, -ry, -rz]) : ne PAS la modéliser à la main.
- Dimensions déclarées : L(X) 1.90 × P(Y) 4.40 × H(Z) 2.80 m — mesurées sur les pièces : 2.18 × 4.99 × 2.75 m (z min 0.00).
- Primitives (définies dans `primitives.py` du zip) : box, ico (icosphère facettée, `subdiv` 0 ou 1), cone/cylinder/crystal (`sides`), pyramid, wedge (rampe), triprism (triangle extrudé : épines/plumes/ailerons), octa, torus (`ring_ratio`). `taper` = échelle XY du haut relatif au bas (z local +). Ombrage plat, pas de lissage, pas de subsurf.

## 3. Silhouette par vue
- **Face (Num1)** : Tête large et haute, trompe pendante au centre, deux oreilles violettes très écartées en éventail de part et d'autre de la tête ; chapiteau rayé au-dessus du dos, avec un mât doré terminé par une étoile et deux pompons roses symétriques à mi-hauteur du mât.
- **Profil gauche (Ctrl+Num3, tête à droite)** : Corps long et bas, poitrail qui avance, tête basse vers l'avant, trompe qui dépasse nettement vers -Y et s'enroule vers le bas puis vers l'avant ; chapiteau en dôme au-dessus de la croupe, petite queue pendante à l'arrière.
- **Dos (Ctrl+Num1)** : Large dos blanc couvert par la couverture violette qui déborde sur les flancs, chapiteau rouge et blanc posé au centre, pompons roses de chaque côté du mât, pattes arrière bleu marine à bandes et étoiles roses.
- **Dessus (Num7)** : Ovale blanc allongé (≈ 1.45 m de large, 2.0 m de long hors trompe) ; chapiteau circulaire de 1.5 m de diamètre au centre du dos, oreilles violettes qui dépassent de chaque côté de la tête, trompe visible à l'avant.

## 4. Palette & matériaux
| id | nom | hex | finition | usage |
|---|---|---|---|---|
| `ivory` | Blanc ivoire | `#F3EEE4` | matte | Corps, têtes, pattes, pieds, rayures blanches du chapiteau |
| `tusk` | Crème défense | `#F6E7C1` | glossy | Défenses |
| `trunk_tip` | Mauve bout de trompe | `#9C4A86` | matte | Extrémité de la trompe (narine) |
| `navy` | Bleu marine | `#1E1F3E` | matte | Bande de tête, bracelets de patte, sourcils |
| `purple` | Violet | `#5E2D9C` | matte | Oreilles, couverture des flancs |
| `gold` | Or | `#E9B73C` | metal | Liserés d'oreilles, rayures de la couverture, mât, étoile, bracelets |
| `pink` | Rose vif | `#E0307A` | glossy | Étoiles de la tête et des pattes, pompons |
| `red` | Rouge chapiteau | `#D4283A` | matte | Bandes rouges du chapiteau |
| `amber` | Ambre œil | `#E8891A` | glossy | Yeux |

Règles matériaux : un matériau Principled par id de palette (nom `mat_<id>`), Base Color = hex (en sRGB), Roughness 0.85 (matte) / 0.35 (glossy) / 0.25 + Metallic 0.8 (metal), `emissive` = Emission même couleur, strength 2.0. Aucune texture image, aucun vertex color.

## 5. Pièces (ordre = ordre de construction ; parent avant enfant)
| # | id | nom | groupe | parent | primitive | opts | pos (x,y,z) | size (x,y,z) | rot (deg) | miroir | couleur | détail |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | `body_core` | Corps central | corps | — | ico | subdiv=1 | [0, 0.15, 1.15] | [1.45, 2, 0.95] | [0, 0, 0] | non | `ivory` | Masse centrale blanche allongée, icosphère facettée aplatie ; racine de toute la hiérarchie. |
| 2 | `chest` | Poitrail | corps | `body_core` | ico | subdiv=1 | [0, -0.55, 1.1] | [1.3, 0.9, 1] | [0, 0, 0] | non | `ivory` | Poitrail qui avance vers -Y et porte la tête et les pattes avant. |
| 3 | `rump` | Croupe | corps | `body_core` | ico | subdiv=1 | [0, 0.75, 1.1] | [1.3, 0.9, 1] | [0, 0, 0] | non | `ivory` | Croupe arrondie, même volume que le poitrail, porte les pattes arrière. |
| 4 | `head` | Tête | tete | `chest` | ico | subdiv=1 | [0, -1.25, 1.45] | [1, 0.9, 0.95] | [0, 0, 0] | non | `ivory` | Tête large et un peu basse ; icosphère facettée, plus étroite que le corps. |
| 5 | `cap` | Bandeau de tête bleu marine | tete | `head` | box | taper=0.9 | [0, -1.3, 1.75] | [0.8, 0.75, 0.26] | [-10, 0, 0] | non | `navy` | Calotte bleu marine posée sur le front, légèrement inclinée vers l'avant. |
| 6 | `forehead_star` | Étoile du front | tete | `cap` | octa | — | [0, -1.62, 1.7] | [0.22, 0.1, 0.22] | [0, 0, 0] | non | `pink` | Petit losange rose au centre du bandeau, collé sur la face avant. |
| 7 | `eye` | Œil | tete | `head` | box | — | [0.36, -1.62, 1.4] | [0.14, 0.06, 0.12] | [0, 0, 0] | oui | `amber` | Petit œil ambré, légèrement enfoncé sous le bandeau (miroir à gauche). |
| 8 | `brow` | Sourcil | tete | `head` | box | — | [0.36, -1.62, 1.56] | [0.22, 0.08, 0.06] | [0, 0, -10] | oui | `navy` | Sourcil bleu marine incliné, qui donne l'air fâché (miroir à gauche). |
| 9 | `tusk` | Défense | tete | `head` | cone | sides=6 | [0.3, -1.8, 1] | [0.12, 0.12, 0.6] | [115, 0, 0] | oui | `tusk` | Défense crème qui sort sous la tête et pointe vers l'avant-bas (miroir à gauche). |
| 10 | `ear` | Oreille violette | oreilles | `head` | box | — | [0.75, -1.05, 1.4] | [0.12, 1.1, 1.2] | [0, 0, -15] | oui | `purple` | Grande oreille plate, inclinée vers l'extérieur, qui déborde de la tête (miroir à gauche). |
| 11 | `ear_stripe_a` | Liseré d'oreille haut | oreilles | `ear` | box | — | [0.82, -1, 1.35] | [0.05, 0.9, 0.08] | [0, 0, -15] | oui | `gold` | Strie dorée longue sur la face externe de l'oreille (miroir à gauche). |
| 12 | `ear_stripe_b` | Liseré d'oreille bas | oreilles | `ear` | box | — | [0.84, -0.85, 1.1] | [0.05, 0.6, 0.07] | [0, 0, -15] | oui | `gold` | Deuxième strie dorée, plus courte, plus bas sur l'oreille (miroir à gauche). |
| 13 | `trunk_1` | Trompe, base | trompe | `head` | cylinder | sides=8, taper=0.75 | [0, -2.05, 0.8] | [0.5, 0.5, 1] | [115, 0, 0] | non | `ivory` | Base épaisse de la trompe, sort du bas de la tête et pointe vers l'avant-bas (rot X=115°). |
| 14 | `trunk_2` | Trompe, partie courbée | trompe | `trunk_1` | cylinder | sides=8, taper=0.8 | [-0.12, -2.85, 0.5] | [0.36, 0.36, 0.8] | [75, 0, 20] | non | `ivory` | Partie médiane qui se relève et s'enroule légèrement vers la gauche de l'image (-X). |
| 15 | `trunk_tip` | Bout de trompe | trompe | `trunk_2` | cylinder | sides=8 | [-0.17, -3.3, 0.62] | [0.3, 0.3, 0.14] | [75, 0, 20] | non | `trunk_tip` | Embout mauve à l'ouverture de la trompe, dans le prolongement de trunk_2. |
| 16 | `cloth_flank` | Couverture violette du flanc | couverture | `body_core` | box | — | [0.8, 0.1, 1.42] | [0.16, 1.3, 0.45] | [0, 0, 0] | oui | `purple` | Couverture violette qui déborde du flanc et couvre le haut du corps, du poitrail à la croupe (miroir à gauche). |
| 17 | `cloth_stripe` | Rayure dorée de couverture | couverture | `cloth_flank` | box | — | [0.93, 0, 1.3] | [0.04, 1.1, 0.08] | [0, 0, -15] | oui | `gold` | Liseré doré longitudinal sur la face externe de la couverture, légèrement incliné (miroir à gauche). |
| 18 | `tail` | Queue | corps | `rump` | cone | sides=5 | [0, 1.35, 0.95] | [0.12, 0.12, 0.5] | [-120, 0, 0] | non | `ivory` | Petite queue pendante vers l'arrière-bas (non visible sur la capture, déduite). |
| 19 | `leg_fl` | Patte avant | pattes | `chest` | box | taper=0.9 | [0.55, -0.6, 0.35] | [0.42, 0.45, 0.7] | [0, 0, 0] | oui | `ivory` | Patte épaisse, légèrement plus fine en bas (miroir à gauche). |
| 20 | `leg_fl_band` | Bracelet de patte avant | pattes | `leg_fl` | cylinder | sides=8 | [0.55, -0.6, 0.5] | [0.5, 0.5, 0.18] | [0, 0, 0] | oui | `navy` | Bande bleu marine autour de la patte, à mi-hauteur (miroir à gauche). |
| 21 | `leg_fl_star` | Étoile de patte avant | pattes | `leg_fl_band` | octa | — | [0.55, -0.88, 0.5] | [0.2, 0.12, 0.2] | [0, 0, 0] | oui | `pink` | Étoile rose sur la face avant du bracelet (miroir à gauche). |
| 22 | `foot_fl` | Pied avant | pattes | `leg_fl` | box | — | [0.55, -0.78, 0.07] | [0.5, 0.6, 0.14] | [0, 0, 0] | oui | `ivory` | Pied large et plat qui dépasse vers l'avant (miroir à gauche). |
| 23 | `leg_rl` | Patte arrière | pattes | `rump` | box | taper=0.9 | [0.55, 0.75, 0.35] | [0.42, 0.45, 0.7] | [0, 0, 0] | oui | `ivory` | Patte arrière identique à la patte avant (miroir à gauche). |
| 24 | `leg_rl_band` | Bracelet de patte arrière | pattes | `leg_rl` | cylinder | sides=8 | [0.55, 0.75, 0.5] | [0.5, 0.5, 0.18] | [0, 0, 0] | oui | `navy` | Bande bleu marine à mi-hauteur de la patte arrière (miroir à gauche). |
| 25 | `leg_rl_star` | Étoile de patte arrière | pattes | `leg_rl_band` | octa | — | [0.55, 0.5, 0.5] | [0.2, 0.12, 0.2] | [0, 0, 0] | oui | `pink` | Étoile rose sur la face avant du bracelet arrière (miroir à gauche). |
| 26 | `foot_rl` | Pied arrière | pattes | `leg_rl` | box | — | [0.55, 0.72, 0.07] | [0.5, 0.6, 0.14] | [0, 0, 0] | oui | `ivory` | Pied arrière plat (miroir à gauche). |
| 27 | `pole` | Mât du chapiteau | chapiteau | `body_core` | cylinder | sides=6 | [0, 0.35, 2] | [0.07, 0.07, 0.9] | [0, 0, 0] | non | `gold` | Tige dorée fine qui traverse le chapiteau et dépasse de son sommet. |
| 28 | `tent_roof` | Chapiteau | chapiteau | `pole` | cone | sides=8 | [0, 0.35, 1.9] | [1.5, 1.5, 0.6] | [0, 0, 0] | non | `red` | Toit conique rouge à 8 pans, pointe vers le haut, base posée sur le dos. |
| 29 | `tent_stripe_a` | Rayure blanche du chapiteau, axe X | chapiteau | `tent_roof` | triprism | — | [0, 0.35, 1.9] | [1.5, 0.08, 0.6] | [0, 0, 0] | non | `ivory` | Lame blanche en triangle, dans le plan XZ, qui découpe le toit en secteurs blancs et rouges. |
| 30 | `tent_stripe_b` | Rayure blanche du chapiteau, axe Y | chapiteau | `tent_roof` | triprism | — | [0, 0.35, 1.9] | [1.5, 0.08, 0.6] | [0, 0, 90] | non | `ivory` | Deuxième lame blanche, tournée de 90° autour de Z, croise la première au centre du toit. |
| 31 | `tent_rim` | Liseré blanc du chapiteau | chapiteau | `tent_roof` | torus | sides=12, ring_ratio=0.2 | [0, 0.35, 1.6] | [1.52, 1.52, 0.1] | [0, 0, 0] | non | `ivory` | Anneau blanc à la base du toit, qui arrondit le bord du chapiteau. |
| 32 | `pole_star` | Étoile dorée du sommet | chapiteau | `pole` | crystal | sides=5 | [0, 0.35, 2.5] | [0.35, 0.35, 0.5] | [0, 0, 0] | non | `gold` | Étoile dorée au sommet du mât, prisme à 5 pans terminé en pointe. |
| 33 | `pompom` | Pompon rose | chapiteau | `pole` | ico | subdiv=0 | [0.7, 0.35, 2] | [0.4, 0.4, 0.4] | [0, 0, 0] | oui | `pink` | Gros pompon rose facetté au bout du bras doré (miroir à gauche). |
| 34 | `pompom_arm` | Bras du pompon | chapiteau | `pole` | cylinder | sides=6 | [0.35, 0.35, 2.1] | [0.07, 0.07, 0.75] | [0, 90, 0] | oui | `gold` | Tige dorée horizontale qui relie le mât au pompon (miroir à gauche). |

## 6. Étapes de construction (dans l'ordre)
1. Préparer la scène : unités métriques, grille 0.5 m, caméra orthographique Front (Num1). Créer une collection `monster_10_elephant_cirque`. Importer `reference.jpg` comme image de fond (Front) pour contrôle visuel. Créer les 9 matériaux de la palette (`mat_ivory`, `mat_tusk`, `mat_trunk_tip`, `mat_navy`, `mat_purple`, `mat_gold`, `mat_pink`, `mat_red`, `mat_amber`) avant tout objet.
2. Créer la racine `body_core` (icosphère subdiv 1, échelle 1.45×2.0×0.95, centre (0,0.15,1.15)). Appliquer l'échelle (Ctrl+A), shading Flat. Puis `chest` (centre (0,-0.55,1.1)) et `rump` (centre (0,0.75,1.1)), icosphères parentées à `body_core` (Ctrl+P, Keep Transform).
3. Ajouter la `head` (icosphère 1.0×0.9×0.95 à (0,-1.25,1.45), parent `chest`) puis les deux yeux `eye` (boîte ambre 0.14×0.06×0.12, miroir) et les sourcils `brow` (boîte bleu marine inclinée de -10° sur Z, miroir).
4. Poser la calotte `cap` (boîte bleu marine 0.8×0.75×0.26, rot X -10°, parent `head`) puis `forehead_star` (octaèdre rose 0.22×0.1×0.22 collé sur la face avant de la calotte, parent `cap`).
5. Construire les défenses `tusk` (cône 6 côtés crème, rot [115,0,0], base cachée dans la tête, miroir à gauche) et les oreilles `ear` (boîte violette 0.12×1.1×1.2, rot Z -15°, miroir, parent `head`).
6. Ajouter les deux stries dorées sur chaque oreille : `ear_stripe_a` (longue, 0.05×0.9×0.08) et `ear_stripe_b` (courte, 0.05×0.6×0.07), parentées à `ear`, avec leur miroir, collées sur la face externe.
7. Construire la trompe : `trunk_1` (cylindre 8 côtés, rayon de base 0.25 m, taper 0.75, rot [115,0,0], parent `head`), puis `trunk_2` (cylindre 8 côtés plus fin, rot [75,0,20], parent `trunk_1`) et `trunk_tip` (court disque mauve à l'extrémité, parent `trunk_2`).
8. Poser la couverture violette `cloth_flank` (boîte 0.2×1.4×0.75 à x=±0.82, parent `body_core`) et sa rayure dorée `cloth_stripe` (fine boîte inclinée de -15° sur Z, parentée à `cloth_flank`, miroir).
9. Ajouter la queue `tail` (cône 5 côtés crème, rot [-120,0,0], parent `rump`), pointe vers l'arrière-bas.
10. Construire les pattes avant : `leg_fl` (boîte crème 0.42×0.45×0.7 à x=±0.55, taper 0.9, parent `chest`) puis son pied `foot_fl` (boîte plate 0.5×0.6×0.14, parent `leg_fl`) qui dépasse vers l'avant.
11. Poser le bracelet `leg_fl_band` (cylindre bleu marine 8 côtés 0.5×0.5×0.18 à z=0.5, parent `leg_fl`) puis l'étoile `leg_fl_star` (octaèdre rose 0.2×0.12×0.2 sur la face avant, parent `leg_fl_band`), avec miroir.
12. Construire les pattes arrière : `leg_rl` (même gabarit que la patte avant, parent `rump`, x=±0.55, y=0.75), `foot_rl` (pied plat, parent `leg_rl`), `leg_rl_band` (bracelet bleu marine, parent `leg_rl`) et `leg_rl_star` (étoile rose, parent `leg_rl_band`).
13. Monter le mât `pole` (cylindre doré 6 côtés 0.07×0.07×0.9 à (0,0.35,2.0), parent `body_core`), puis le chapiteau `tent_roof` (cône rouge 8 côtés 1.5×1.5×0.6 à (0,0.35,1.9), parent `pole`).
14. Décorer le chapiteau : `tent_stripe_a` (lame blanche triangulaire 1.5×0.08×0.6 au centre), `tent_stripe_b` (même lame tournée de 90° sur Z, croisée) et `tent_rim` (tore blanc 1.52 de diamètre à z=1.6, parent `tent_roof`).
15. Ajouter l'étoile `pole_star` (prisme doré 5 côtés 0.35×0.35×0.5 au sommet, parent `pole`), puis les bras dorés `pompom_arm` (cylindres horizontaux, rot [0,90,0], miroir) et les pompons roses `pompom` (icosaèdre subdiv 0 de 0.4 m, miroir), tous parentés à `pole`.
16. Contrôle d'ensemble : comparer Front, Profil gauche et Dessus à la capture ; vérifier que les quatre pieds touchent z=0, que la trompe pend vers l'avant, que les défenses sortent sous la tête, appliquer échelles et rotations (Ctrl+A), shading Flat, et nommer chaque objet par son id (suffixe `.L`/`.R` pour les miroirs).

## 7. Contraintes et règles à respecter
- Style low-poly facetté : ombrage Flat partout, aucun modificateur Subdivision, aucun Smooth shading, aucune texture image.
- Toutes les formes sont composées des 10 primitives de `primitives.py` (ico, box, cone, cylinder, pyramid, crystal, wedge, triprism, torus, octa) : ne pas sculpter, ne rien ajouter hors de cette liste.
- L'éléphant regarde vers -Y, centré en X=0, pieds posés exactement sur z=0 ; symétrie parfaite en X pour toutes les pièces marquées `mirror_x`.
- Respecter les couleurs hex de la palette à l'identique ; un matériau par couleur, partagé entre tous les objets.
- Le bandeau de tête, les bracelets et les sourcils utilisent exactement le bleu marine `#1E1F3E` ; les oreilles et la couverture le violet `#5E2D9C`.
- Les étoiles roses et les pompons sont en `glossy`, pas émissifs : aucune lumière de scène ni émission.
- Les quatre pattes ont la même largeur et la même hauteur (0.45 m de large, 0.7 m de long) ; les bracelets sont placés à la même hauteur (z=0.5) sur les quatre.
- La trompe part du bas de la tête et dépasse le museau d'environ 1.3 m ; sa base est plus épaisse (rayon 0.25 m) que son extrémité (rayon 0.15 m).
- Le chapiteau a un diamètre de 1.5 m, pointe à z≈2.2 ; l'étoile dorée du mât monte à z≈2.75, plus haut que le chapiteau.
- Les pièces se chevauchent volontairement (tête/poitrail, pattes/corps, trompe/tête) ; aucune géométrie n'est détachée du parent sans raison.
- Budget : ≤ 2000 triangles au total ; une icosphère = subdiv 1 maximum.
- Chaque objet porte le nom de son `id` de pièce ; hiérarchie conforme à la colonne `parent`.

## 8. Pose, rig et animation
- **Pose de référence (celle de la capture)** : Pose neutre statique, face à la caméra, trompe pendante vers l'avant, oreilles déployées, chapiteau au centre du dos.
- **Idle** : Respiration : poitrail (`chest`) ±2 % en Z sur 1.8 s ; oreilles (`ear`) qui battent ±6° en Z à contre-temps ; mât et chapiteau fixes ; pompons qui oscillent ±3°.
- **Attaque / action** : La trompe (`trunk_1`, `trunk_2`, `trunk_tip`) se relève de 40° en 0.2 s pour frapper vers l'avant ; la tête (`head`) s'avance de 0.2 m ; les défenses (`tusk`) pointent vers l'avant ; les étoiles (`forehead_star`, `leg_fl_star`, `leg_rl_star`) clignotent.

## 9. Éléments flottants et effets visuels
- Aucun objet flottant. Option VFX (moteur de jeu, pas Blender) : petites étincelles dorées autour du chapiteau et du mât.

## 10. Pièges fréquents
- Oublier que `size` est donné AVANT rotation : pour la trompe et les défenses, la rotation X de 115° fait pointer le cylindre vers l'avant-bas.
- Copies miroir : ne pas simplement mettre l'échelle X à -1 sans recalculer les normales ; utiliser la formule rot = [rx,-ry,-rz].
- Ne pas lisser les icosphères : le côté facetté est l'identité visuelle du modèle.
- Le chapiteau n'est pas une simple pyramide : ses lames blanches doivent être croisées au centre, sinon il paraît uni rouge.

## 11. Checklist de validation (comparer au rendu Front / Profil / Dessus de la fiche)
- [ ] Vue Front : la trompe est centrée et pend vers le bas, les deux oreilles violettes sont symétriques et écartées.
- [ ] Vue Front : le chapiteau rouge et blanc est centré sur le dos, l'étoile dorée est au sommet du mât, les deux pompons roses sont à même hauteur.
- [ ] Vue Profil : la trompe dépasse le museau vers -Y ; la queue est la partie la plus reculée, pointant vers l'arrière-bas.
- [ ] Vue Dessus : la couverture violette couvre le dos des deux côtés, le chapiteau est au centre.
- [ ] Les 4 pieds touchent z=0 ; aucune pièce n'est sous le sol.
- [ ] Les 4 bracelets bleu marine ont la même hauteur et portent une étoile rose sur la face avant.
- [ ] Palette identique à la capture (9 matériaux, 1 métal principal, aucun émissif).
- [ ] Shading Flat, 0 modificateur, ≤ 2000 triangles, noms d'objets = ids.
