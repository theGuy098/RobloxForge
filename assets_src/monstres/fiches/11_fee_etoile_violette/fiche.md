# Fiche 11 — Fée étoile violette

![fiche](fiche.png)

> Source : capture `reference.jpg` (modèle low-poly style Roblox). Données machine : `spec.json` (mêmes valeurs que ce document).

## 1. Identité
- **Slug** : `fee_etoile_violette`   **Catégorie** : flottant
- **Résumé** : Humanoïde flottant violet foncé, sans sol, bras écartés, six ailes en losanges violets (3 par côté, du plus haut au plus bas) ornées d'étoiles dorées à quatre branches ; casque à visage losange doré incandescent, deux cornes lilas dressées vers l'arrière, jambes repliées avec bracelets dorés et crème, pointes de traîne en triprisme sous les chevilles.
- **Budget polygones** : ~1200 triangles cible ; ~908 triangles avec les primitives de la liste (32 pièces)

## 2. Repère, échelle et conventions
- Unités Blender = mètres. Origine = centre du monstre **au sol** (plan z=0). Le monstre **regarde vers -Y** (vue Front Num1 = on voit son visage).
- X = droite (vue de face), Y = profondeur (avant = -Y), Z = haut. `pos` = centre de la pièce en coordonnées **monde** ; `size` = dimensions de la boîte englobante (X,Y,Z locaux) **avant** rotation ; `rot` = Euler XYZ en degrés (ordre Blender XYZ) autour du centre de la pièce.
- `mirror_x: true` ⇒ créer aussi la copie miroir (x → -x ; rot = [rx, -ry, -rz]) : ne PAS la modéliser à la main.
- Dimensions déclarées : L(X) 2.50 × P(Y) 0.52 × H(Z) 2.50 m — mesurées sur les pièces : 2.51 × 0.52 × 2.30 m (z min 0.42).
- Primitives (définies dans `primitives.py` du zip) : box, ico (icosphère facettée, `subdiv` 0 ou 1), cone/cylinder/crystal (`sides`), pyramid, wedge (rampe), triprism (triangle extrudé : épines/plumes/ailerons), octa, torus (`ring_ratio`). `taper` = échelle XY du haut relatif au bas (z local +). Ombrage plat, pas de lissage, pas de subsurf.

## 3. Silhouette par vue
- **Face (Num1)** : Silhouette en X : les trois ailes de chaque côté s'ouvrent en éventail, la plus haute remonte au-dessus des épaules, la basse retombe sous la taille ; corps étroit et haut, casque losange au centre, bras tendus à environ 35 % de la largeur totale et coudes légèrement pliés ; pointes des jambes sous les hanches.
- **Profil gauche (Ctrl+Num3, tête à droite)** : Corps droit et fin, tête légèrement avancée vers -Y, ailes en plan vertical derrière le dos (+Y) avec un léger recul ; jambes repliées vers l'avant, pointes de traîne qui descendent presque à la verticale sous les genoux.
- **Dos (Ctrl+Num1)** : Plaque des ailes en losanges empilés, dont les trois de chaque côté se chevauchent ; deux cornes lilas qui dépassent de la tête ; bassin avec deux ailerons triangulaires pointant vers l'arrière (déduit).
- **Dessus (Num7)** : Le corps se réduit à un petit losange (≈ 0.4 × 0.3 m) ; les six ailes forment deux bandes fines qui s'étendent de chaque côté (en X) sur ≈ 1.25 m. Les cornes se lisent comme deux petits triangles vers l'arrière (déduit).

## 4. Palette & matériaux
| id | nom | hex | finition | usage |
|---|---|---|---|---|
| `body_dark` | Violet nuit | `#2E2450` | matte | Torse, bassin, cou, bras, jambes |
| `armor_purple` | Violet armure | `#5A36A0` | matte | Plastron, épaulettes |
| `helmet_purple` | Violet casque | `#4A2A8A` | glossy | Tête et crête du casque |
| `wing_purple` | Violet aile | `#7A3FCB` | glossy | Ailes hautes et médianes, pointes de traîne |
| `wing_dark` | Violet aile sombre | `#4B2A8C` | glossy | Aile basse, ailerons de hanche, pointes de jambes |
| `gold` | Or | `#E8B93C` | metal | Étoiles, liserés d'ailes, ceinture, bracelets, collier |
| `visor_glow` | Ambre visage | `#FFB347` | emissive | Visage losange du casque |
| `gem_blue` | Bleu cristal | `#8FE3FF` | emissive | Petites gemmes sur les ailes et le plastron |
| `horn_pale` | Lilas pâle | `#D9BDF0` | matte | Cornes latérales |
| `cream_cuff` | Crème rosé | `#F0D9E8` | matte | Anneaux de genoux |

Règles matériaux : un matériau Principled par id de palette (nom `mat_<id>`), Base Color = hex (en sRGB), Roughness 0.85 (matte) / 0.35 (glossy) / 0.25 + Metallic 0.8 (metal), `emissive` = Emission même couleur, strength 2.0. Aucune texture image, aucun vertex color.

## 5. Pièces (ordre = ordre de construction ; parent avant enfant)
| # | id | nom | groupe | parent | primitive | opts | pos (x,y,z) | size (x,y,z) | rot (deg) | miroir | couleur | détail |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | `torso_core` | Torse | corps | — | box | taper=0.8 | [0, 0, 1.8] | [0.4, 0.28, 0.62] | [0, 0, 0] | non | `body_dark` | Torse fin, racine de toute la hiérarchie ; légèrement plus étroit en haut (taper 0.8). Centre à 1.80 m (le monstre flotte). |
| 2 | `chest_plate` | Plastron | corps | `torso_core` | box | taper=0.85 | [0, -0.15, 1.88] | [0.34, 0.07, 0.36] | [0, 0, 0] | non | `armor_purple` | Plaque violette plus claire posée sur le devant du torse, qui s'évase vers le bas. |
| 3 | `star_chest` | Étoile du plastron | corps | `chest_plate` | octa | — | [0, -0.2, 1.9] | [0.16, 0.03, 0.2] | [0, 0, 0] | non | `gold` | Étoile dorée à quatre branches : octaèdre aplati, face tournée vers -Y, au centre du plastron. |
| 4 | `chest_gem` | Gemme du plastron | corps | `chest_plate` | octa | — | [0, -0.21, 1.76] | [0.07, 0.03, 0.09] | [0, 0, 0] | non | `gem_blue` | Petite gemme bleue émissive sous l'étoile, au bas du plastron. |
| 5 | `waist_gold` | Ceinture dorée | corps | `torso_core` | box | — | [0, -0.1, 1.42] | [0.4, 0.2, 0.08] | [0, 0, 0] | non | `gold` | Large ceinture dorée à la taille, pleine largeur du torse. |
| 6 | `hip_core` | Bassin | corps | `torso_core` | ico | subdiv=1 | [0, 0, 1.4] | [0.34, 0.26, 0.24] | [0, 0, 0] | non | `body_dark` | Bassin facetté, icosphère aplatie sous la ceinture. |
| 7 | `hip_fin` | Aileron de hanche | corps | `hip_core` | triprism | — | [0.2, 0.14, 1.4] | [0.1, 0.28, 0.3] | [-90, 0, 0] | oui | `wing_dark` | Aileron triangulaire couché, pointe vers +Y (arrière), copie miroir ; rot [-90,0,0] fait pivoter la pointe vers l'arrière. |
| 8 | `neck` | Cou | tete | `torso_core` | box | — | [0, 0, 2.02] | [0.14, 0.14, 0.14] | [0, 0, 0] | non | `body_dark` | Court cou carré qui relie le torse au casque. |
| 9 | `collar` | Collier doré | tete | `neck` | box | — | [0, -0.02, 2.05] | [0.22, 0.2, 0.06] | [0, 0, 0] | non | `gold` | Col doré plat posé sur les épaules, au-dessus du cou. |
| 10 | `head_core` | Casque | tete | `torso_core` | ico | subdiv=1 | [0, -0.02, 2.27] | [0.26, 0.26, 0.3] | [0, 0, 0] | non | `helmet_purple` | Casque facetté, icosphère plus haute que large (0.30 en Z) ; racine du visage et des cornes. |
| 11 | `visor_face` | Visage losange | tete | `head_core` | octa | — | [0, -0.14, 2.27] | [0.16, 0.05, 0.22] | [0, 0, 0] | non | `visor_glow` | Visage en losange ambre émissif, incrusté sur la face avant du casque, pointe vers le haut. |
| 12 | `crest` | Crête du casque | tete | `head_core` | triprism | — | [0, 0.02, 2.5] | [0.08, 0.2, 0.22] | [0, 0, 0] | non | `helmet_purple` | Petite crête triangulaire dressée au sommet du casque (apex vers +Z). |
| 13 | `horn_side` | Corne latérale | tete | `head_core` | triprism | — | [0.16, 0.04, 2.36] | [0.1, 0.14, 0.3] | [0, 25, 0] | oui | `horn_pale` | Corne lilas pâle, apex incliné vers l'extérieur (+X) de 25° ; copie miroir. |
| 14 | `wing_up` | Aile haute | ailes | `torso_core` | octa | — | [0.5, 0.24, 2.3] | [0.75, 0.06, 0.9] | [0, 22, 0] | oui | `wing_purple` | Losange plat dans le plan XZ, pointe haute inclinée vers l'extérieur de 22° (rot Y +22) ; derrière le dos (y=+0.24). Copie miroir. |
| 15 | `wing_trim_up` | Liseré aile haute | ailes | `wing_up` | box | — | [0.5, 0.2, 2.3] | [0.02, 0.02, 0.6] | [0, 22, 0] | oui | `gold` | Fin liseré doré qui suit la diagonale de l'aile, légèrement en avant de la face. |
| 16 | `wing_star_up` | Étoile aile haute | ailes | `wing_up` | octa | — | [0.45, 0.19, 2.45] | [0.16, 0.02, 0.2] | [0, 0, 0] | oui | `gold` | Étoile dorée à quatre branches sur la moitié haute de l'aile, copie miroir. |
| 17 | `wing_mid` | Aile médiane | ailes | `torso_core` | octa | — | [0.66, 0.26, 1.85] | [1.2, 0.06, 0.42] | [0, -6, 0] | oui | `wing_purple` | Aile la plus longue, quasi horizontale (rot Y -6) : elle s'étend jusqu'à X ≈ 1.25 m. Copie miroir. |
| 18 | `wing_trim_mid` | Liseré aile médiane | ailes | `wing_mid` | box | — | [0.66, 0.22, 1.9] | [1, 0.02, 0.02] | [0, -6, 0] | oui | `gold` | Liseré doré horizontal qui traverse l'aile médiane, de l'étoile au bout. |
| 19 | `wing_star_mid` | Étoile aile médiane | ailes | `wing_mid` | octa | — | [0.85, 0.2, 1.88] | [0.22, 0.02, 0.22] | [0, 0, 0] | oui | `gold` | Grande étoile dorée au centre de l'aile médiane, copie miroir. |
| 20 | `wing_gem` | Gemme d'aile | ailes | `wing_mid` | octa | — | [1.12, 0.2, 1.9] | [0.05, 0.03, 0.05] | [0, 0, 0] | oui | `gem_blue` | Petit point bleu émissif au bout de l'aile médiane, copie miroir. |
| 21 | `wing_low` | Aile basse | ailes | `torso_core` | octa | — | [0.45, 0.22, 1.4] | [0.7, 0.06, 0.5] | [0, 18, 0] | oui | `wing_dark` | Losange plus petit et plus sombre, qui retombe vers le bas-extérieur (rot Y +18). Copie miroir. |
| 22 | `wing_star_low` | Étoile aile basse | ailes | `wing_low` | octa | — | [0.4, 0.19, 1.4] | [0.14, 0.02, 0.16] | [0, 0, 0] | oui | `gold` | Petite étoile dorée au centre de l'aile basse, copie miroir. |
| 23 | `shoulder_pad` | Épaulette | bras | `torso_core` | box | taper=0.85 | [0.25, -0.02, 2] | [0.18, 0.26, 0.16] | [0, 0, -15] | oui | `armor_purple` | Épaulette violette, légèrement inclinée vers l'extérieur (rot Z -15) ; copie miroir. |
| 24 | `arm_upper` | Bras haut | bras | `shoulder_pad` | box | taper=0.8 | [0.38, -0.02, 1.72] | [0.12, 0.14, 0.44] | [0, -22, 0] | oui | `body_dark` | Bras fin, tendu vers l'extérieur et le bas : rot Y -22 fait descendre l'extrémité vers +X. Copie miroir. |
| 25 | `elbow_gold` | Anneau de coude | bras | `arm_upper` | cylinder | sides=8 | [0.46, -0.03, 1.5] | [0.16, 0.16, 0.05] | [0, -22, 0] | oui | `gold` | Anneau doré à 8 côtés au coude, axe aligné sur le bras (rot Y -22) ; copie miroir. |
| 26 | `forearm` | Avant-bras | bras | `arm_upper` | box | — | [0.6, -0.04, 1.38] | [0.11, 0.11, 0.36] | [0, -55, 0] | oui | `body_dark` | Avant-bras presque horizontal, dirigé vers l'extérieur (rot Y -55) ; copie miroir. |
| 27 | `hand` | Main | bras | `forearm` | ico | subdiv=1 | [0.74, -0.04, 1.16] | [0.16, 0.16, 0.16] | [0, 0, 0] | oui | `armor_purple` | Main gantée, petite icosphère facettée ; copie miroir. |
| 28 | `thigh` | Cuisse | jambes | `hip_core` | box | taper=0.85 | [0.14, 0, 1.2] | [0.16, 0.16, 0.44] | [0, 0, 0] | oui | `body_dark` | Cuisse verticale, qui part de la hanche ; copie miroir. |
| 29 | `thigh_band` | Bracelet de cuisse | jambes | `thigh` | cylinder | sides=8 | [0.14, 0, 1.28] | [0.18, 0.18, 0.05] | [0, 0, 0] | oui | `gold` | Anneau doré à 8 côtés au milieu de la cuisse ; copie miroir. |
| 30 | `knee_cuff` | Anneau de genou | jambes | `thigh` | cylinder | sides=8 | [0.14, 0, 0.98] | [0.19, 0.19, 0.07] | [0, 0, 0] | oui | `cream_cuff` | Anneau crème rosé au genou, à 8 côtés ; copie miroir. |
| 31 | `shin` | Tibia | jambes | `thigh` | box | — | [0.15, -0.04, 0.72] | [0.13, 0.13, 0.44] | [-14, 0, 0] | oui | `body_dark` | Tibia replié vers l'avant (rot X -14) ; copie miroir. |
| 32 | `shin_spike` | Pointe de traîne | jambes | `shin` | triprism | — | [0.15, 0.02, 0.56] | [0.1, 0.2, 0.28] | [180, 0, 0] | oui | `wing_dark` | Pointe triangulaire qui descend sous la cheville (rot X 180, apex vers le bas) ; copie miroir. |

## 6. Étapes de construction (dans l'ordre)
1. Préparer la scène : unités métriques, grille 0.5 m, caméra orthographique Front (Num1). Créer une collection `monster_11_fee_etoile_violette`. Importer `reference.jpg` comme image de fond (Front) uniquement pour contrôle visuel. Créer les 10 matériaux de la palette (`mat_body_dark`, …) avant tout objet. Le monstre flotte : aucun objet ne touche z=0.
2. Créer `torso_core` (boîte 0.40×0.28×0.62 centrée à (0,0,1.80), taper 0.8 : haut plus étroit). Appliquer l'échelle (Ctrl+A) ; shading **Flat**. C'est la racine : tous les autres objets seront parentés (Ctrl+P, Keep Transform) à leur `parent` du tableau.
3. Créer `chest_plate` (plastron, boîte taper 0.85 à (0,-0.15,1.88)), puis `star_chest` (octaèdre doré aplati, face vers -Y) et `chest_gem` (petit octaèdre bleu émissif sous l'étoile).
4. Poser `waist_gold` (ceinture dorée 0.40×0.20×0.08 à z=1.42) puis `hip_core` (icosphère 0.34×0.26×0.24 à (0,0,1.40), subdiv 1) et `hip_fin` (triprism rot [-90,0,0], pointe vers +Y, miroir X).
5. Construire `neck` (petit cube 0.14 à z=2.02) puis `collar` (col doré plat 0.22×0.20×0.06 à z=2.05, enfant du cou).
6. Créer `head_core` (icosphère 0.26×0.26×0.30 à (0,-0.02,2.27), subdiv 1, plus haute que large) puis `visor_face` (octaèdre ambre émissif 0.16×0.05×0.22 incrusté sur la face avant, à y=-0.14).
7. Ajouter `crest` (triprism 0.08×0.20×0.22, apex vers +Z, au sommet du casque) puis `horn_side` (triprism lilas, rot [0,25,0], miroir X) : les cornes doivent s'ouvrir vers l'extérieur.
8. Construire l'aile haute : `wing_up` (losange octa 0.75×0.06×0.90 à (0.5,0.24,2.30), rot [0,22,0]), puis `wing_trim_up` (liseré doré fin suivant la diagonale) et `wing_star_up` (étoile dorée plate, miroir X). Toutes ces pièces sont derrière le dos (y>0.2).
9. Construire l'aile médiane : `wing_mid` (losange 1.20×0.06×0.42 à (0.66,0.26,1.85), rot [0,-6,0], miroir X), `wing_trim_mid` (liseré horizontal doré), `wing_star_mid` (grande étoile dorée au centre de l'aile) puis `wing_gem` (petit point bleu émissif au bout de l'aile).
10. Construire l'aile basse : `wing_low` (losange 0.70×0.06×0.50 à (0.45,0.22,1.40), rot [0,18,0] : elle retombe), puis `wing_star_low` (petite étoile dorée, miroir X). Vérifier que les trois ailes d'un côté se chevauchent sans se traverser.
11. Poser `shoulder_pad` (épaulette 0.18×0.26×0.16 à (0.25,-0.02,2.00), rot [0,0,-15], miroir X), puis `arm_upper` (bras 0.12×0.14×0.44, enfant de l'épaulette, rot [0,-22,0] : l'extrémité descend vers l'extérieur) et `elbow_gold` (anneau doré à 8 côtés au coude, même rotation).
12. Construire `forearm` (avant-bras 0.11×0.11×0.36 à (0.60,-0.04,1.38), rot [0,-55,0], enfant du bras haut) puis `hand` (icosphère gantée 0.16 au bout de l'avant-bras, miroir X).
13. Construire la cuisse `thigh` (boîte 0.16×0.16×0.44 à (0.14,0,1.20), enfant de `hip_core`, miroir X), puis `thigh_band` (anneau doré à 8 côtés à z=1.28) et `knee_cuff` (anneau crème rosé à 8 côtés au genou, z=0.98).
14. Construire le tibia `shin` (boîte 0.13×0.13×0.44 à (0.15,-0.04,0.72), rot [-14,0,0] : replié vers l'avant, enfant de `thigh`) puis `shin_spike` (triprism rot [180,0,0], apex vers le bas, sous la cheville, miroir X).
15. Contrôle d'ensemble : comparer Front, Profil gauche et Dessus à la fiche (superposer les vues), vérifier que tout est en shading Flat, appliquer échelles/rotations (Ctrl+A), vérifier les normales (Shift+N), nommer chaque objet exactement par son id (suffixe `.L`/`.R` pour les miroirs) et hiérarchiser selon la colonne parent. Vérifier que le point le plus bas (pointe de traîne) reste au-dessus de z=0.

## 7. Contraintes et règles à respecter
- Style low-poly facetté : ombrage Flat partout, aucun modificateur Subdivision, aucun Smooth shading, aucune texture image.
- Toutes les formes sont composées des 10 primitives de `primitives.py` (ico, box, cone, cylinder, pyramid, crystal, wedge, triprism, torus, octa) : ne pas sculpter, ne pas ajouter de détails au-delà de la liste.
- Le monstre regarde vers -Y, centré en X=0, flottant : point le plus bas (pointes de traîne) à z ≈ 0.32 m ; symétrie parfaite en X pour toutes les pièces marquées `mirror_x`.
- Respecter les couleurs hex de la palette à l'identique ; un matériau par couleur, partagé entre tous les objets.
- Les éléments `emissive` (visage, gemmes bleues) utilisent Emission (strength 2.0), pas de lumière de scène.
- Les six ailes sont des losanges plats dans le plan XZ, derrière le dos (y ≥ 0.20) ; aucune aile ne doit être tournée sur l'axe Z (sinon elle sort du plan).
- Le casque est la pièce la plus haute hors crête : son sommet de crête ≈ 2.5 m ; les épaules sont à z ≈ 2.0 et le bassin à z ≈ 1.4.
- Les pièces se chevauchent volontairement (cou/casque, épaulette/bras, cuisse/tibia) ; aucune géométrie n'est détachée du parent sans raison.
- Budget : ≤ 1200 triangles au total ; une icosphère = subdiv 1 maximum.
- Chaque objet porte le nom de son `id` de pièce ; hiérarchie conforme à la colonne `parent`.
- Ailes et étoiles = faces planes nettes (octaèdres aplatis) ; cornes, crête et pointes de traîne = prismes triangulaires, sans lissage.
- Livrer le modèle avec rotation/échelle appliquées (Ctrl+A) sur tous les objets ; origine au centre du torse, à z=0 pour le sol de référence de la fiche.

## 8. Pose, rig et animation
- **Pose de référence (celle de la capture)** : Pose neutre statique face caméra, bras écartés en léger arc, coudes pliés, jambes repliées vers l'avant, six ailes déployées en éventail.
- **Idle** : Flottement : le torse monte et descend de ±3 % en Z sur 2.0 s ; les six ailes battent en ouverture de ±6° (rot Y) en décalé de 0.15 s entre le haut et le bas ; étoiles qui pulsent doucement (emission 1.5→2.5).
- **Attaque / action** : Les bras s'ouvrent de +20° (rot Y) en 0.2 s, les ailes se redressent à leur angle maximal, le visage émissif passe de 2 à 6 de puissance et la pointe de traîne bascule de 15° vers l'arrière.

## 9. Éléments flottants et effets visuels
- Vol sans sol : aucune ombre au sol nécessaire dans la fiche. Option VFX (moteur de jeu, pas Blender) : traînée de petites étoiles dorées sous les pointes de traîne, léger halo violet autour des ailes.

## 10. Pièges fréquents
- Oublier que `size` est donné AVANT rotation : une aile en octaèdre aplati doit avoir sa faible épaisseur sur Y (0.06), sinon elle sort du plan XZ.
- Rotation des ailes : tourner autour de Y (rot [0,θ,0]) pour les garder dans le plan XZ ; une rotation Z les ferait basculer.
- Copies miroir : ne pas simplement mettre l'échelle X à -1 sans recalculer les normales ; utiliser la formule rot = [rx,-ry,-rz].
- Ne pas lisser les icosphères : le côté facetté est l'identité visuelle du modèle.
- Les ailes ne doivent pas passer devant le corps : elles restent à y ≥ 0.20, derrière le torse.

## 11. Checklist de validation (comparer au rendu Front / Profil / Dessus de la fiche)
- [ ] Vue Front : six ailes visibles (trois par côté), la haute dépasse les épaules, la basse retombe sous la taille ; symétrie parfaite.
- [ ] Vue Front : visage losange ambre centré en X=0, au milieu du casque, pointe vers le haut.
- [ ] Vue Profil : le corps est droit ; les ailes sont en plan derrière le dos (+Y) ; les pointes de traîne descendent sous les genoux.
- [ ] Vue Dessus : le corps est un petit losange, les ailes forment deux bandes qui s'étendent de chaque côté.
- [ ] Le point le plus bas (pointe de traîne) est à z ≈ 0.32 m ; rien n'est sous le sol.
- [ ] Les étoiles dorées sont visibles sur chaque aile et sur le plastron ; les anneaux de genou sont crème rosé.
- [ ] Palette identique à la fiche (10 matériaux, 2 émissifs principaux).
- [ ] Shading Flat, 0 modificateur, ≤ 1200 triangles, noms d'objets = ids.
