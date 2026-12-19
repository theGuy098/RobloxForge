# Fiche 31 — Corbeau turquoise

![fiche](fiche.png)

> Source : capture `reference.jpg` (modèle low-poly style Roblox). Données machine : `spec.json` (mêmes valeurs que ce document).

## 1. Identité
- **Slug** : `corbeau_turquoise`   **Catégorie** : bipede
- **Résumé** : Oiseau trapu turquoise posé sur deux pattes jaune-vert, poitrail dégradé menthe puis jaune-vert, grosse aile repliée vert-olive sur le flanc droit (la plus visible), bec jaune pointu, yeux fermés en fente, petite touffe blanche-cyan sur le front et scintillements autour de la tête.
- **Budget polygones** : ~1500 triangles cible ; ~702 triangles avec les primitives de la liste (31 pièces)

## 2. Repère, échelle et conventions
- Unités Blender = mètres. Origine = centre du monstre **au sol** (plan z=0). Le monstre **regarde vers -Y** (vue Front Num1 = on voit son visage).
- X = droite (vue de face), Y = profondeur (avant = -Y), Z = haut. `pos` = centre de la pièce en coordonnées **monde** ; `size` = dimensions de la boîte englobante (X,Y,Z locaux) **avant** rotation ; `rot` = Euler XYZ en degrés (ordre Blender XYZ) autour du centre de la pièce.
- `mirror_x: true` ⇒ créer aussi la copie miroir (x → -x ; rot = [rx, -ry, -rz]) : ne PAS la modéliser à la main.
- Dimensions déclarées : L(X) 0.95 × P(Y) 2.20 × H(Z) 1.40 m — mesurées sur les pièces : 0.80 × 2.17 × 1.48 m (z min 0.00).
- Primitives (définies dans `primitives.py` du zip) : box, ico (icosphère facettée, `subdiv` 0 ou 1), cone/cylinder/crystal (`sides`), pyramid, wedge (rampe), triprism (triangle extrudé : épines/plumes/ailerons), octa, torus (`ring_ratio`). `taper` = échelle XY du haut relatif au bas (z local +). Ombrage plat, pas de lissage, pas de subsurf.

## 3. Silhouette par vue
- **Face (Num1)** : Tête turquoise ronde et haute, bec jaune pointu qui sort vers le spectateur à gauche, petite touffe blanc-cyan sur le sommet du crâne ; poitrail large en forme de goutte, deux pattes courtes et écartées. Côté droit de l'image : la grande aile verte-olive forme une masse plus haute que la tête, qui descend jusqu'au niveau des pattes (déduit pour la symétrie : l'aile gauche est plus petite et plus basse).
- **Profil gauche (Ctrl+Num3, tête à droite)** : Profil : bec jaune qui pointe vers -Y, tête arrondie au-dessus d'un corps en ovale incliné, poitrail qui avance légèrement, aile repliée très haute qui recouvre le flanc puis descend en pointes vers l'arrière, queue courte qui se relève en pointes vers +Y.
- **Dos (Ctrl+Num1)** : Dos (déduit, non visible) : grosse masse verte-olive en ovale, dégradé vert foncé en haut vers olive en bas, pointes de plumes en triangles étagés qui dépassent du dos, queue en éventail de deux pointes vert-turquoise, deux pattes jaune-vert.
- **Dessus (Num7)** : Vue de dessus (déduite) : ovale allongé d'environ 0.95 m de large pour 2.2 m de long, tête en avant (-Y) et petite touffe au centre-avant, grande aile verte qui couvre presque toute la moitié droite, moitié gauche plus claire, queue en pointe à l'arrière.

## 4. Palette & matériaux
| id | nom | hex | finition | usage |
|---|---|---|---|---|
| `body_teal` | Turquoise corps | `#3CC9C6` | matte | Tête, cou, corps central |
| `body_deep` | Turquoise profond | `#1E9EA0` | matte | Dos, plumes de dessous de la tête, ombre |
| `mint` | Menthe claire | `#B6F0D0` | matte | Poitrail haut, écailles de poitrail |
| `belly_lime` | Vert-jaune pâle | `#D4F09A` | matte | Bas de poitrail, ventre, écailles basses |
| `wing_green` | Vert aile | `#3F8F5E` | matte | Haut de l'aile principale et aile gauche |
| `wing_olive` | Olive | `#9AA53C` | matte | Bas de l'aile principale, pointes de plumes |
| `wing_dark` | Vert sombre | `#2F6E4F` | matte | Ombre sous l'aile, petites plumes du flanc |
| `tail_green` | Vert queue | `#2F7F5B` | matte | Plumes de queue |
| `beak_yellow` | Jaune bec | `#F5DC4E` | glossy | Bec supérieur |
| `beak_deep` | Jaune ocre | `#D9A93A` | glossy | Bec inférieur |
| `leg_yellow` | Jaune-vert pattes | `#C8EB5C` | matte | Pattes et pieds |
| `ink` | Encre | `#1C2B2E` | matte | Yeux fermés en fente |
| `cap_white` | Blanc-cyan | `#E9FFF8` | glossy | Touffe du front |

Règles matériaux : un matériau Principled par id de palette (nom `mat_<id>`), Base Color = hex (en sRGB), Roughness 0.85 (matte) / 0.35 (glossy) / 0.25 + Metallic 0.8 (metal), `emissive` = Emission même couleur, strength 2.0. Aucune texture image, aucun vertex color.

## 5. Pièces (ordre = ordre de construction ; parent avant enfant)
| # | id | nom | groupe | parent | primitive | opts | pos (x,y,z) | size (x,y,z) | rot (deg) | miroir | couleur | détail |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | `body_core` | Corps central | corps | — | ico | subdiv=1 | [0, 0.1, 0.6] | [0.6, 1, 0.7] | [0, 0, 0] | non | `body_teal` | Ovale turquoise trapu, grand axe en Y ; racine de toute la hiérarchie. |
| 2 | `neck` | Cou | corps | `body_core` | ico | subdiv=1 | [0, -0.2, 0.98] | [0.4, 0.4, 0.36] | [0, 0, 0] | non | `body_teal` | Court cou épais qui relie la tête au corps, sans espace visible. |
| 3 | `chest` | Poitrail | corps | `body_core` | ico | subdiv=1 | [0, -0.22, 0.6] | [0.5, 0.55, 0.55] | [0, 0, 0] | non | `mint` | Poitrail menthe pâle qui avance vers -Y, bombé, prolonge le cou vers le bas. |
| 4 | `belly` | Ventre | corps | `body_core` | ico | subdiv=1 | [0, -0.05, 0.3] | [0.5, 0.7, 0.4] | [0, 0, 0] | non | `belly_lime` | Bas du corps vert-jaune pâle, qui sort sous le poitrail menthe. |
| 5 | `chest_scale_1` | Écaille de poitrail haute | pelage | `chest` | triprism | — | [0, -0.42, 0.78] | [0.26, 0.14, 0.22] | [180, 0, 0] | non | `mint` | Plume triangulaire pointe en bas, centrée sur le poitrail haut. |
| 6 | `chest_scale_2` | Écaille de poitrail médiane | pelage | `chest` | triprism | — | [0, -0.4, 0.56] | [0.3, 0.14, 0.22] | [180, 0, 0] | non | `belly_lime` | Plume pointe en bas, en dessous de la première, couleur qui vire au jaune. |
| 7 | `chest_scale_3` | Écaille de ventre | pelage | `belly` | triprism | — | [0, -0.3, 0.36] | [0.3, 0.14, 0.22] | [180, 0, 0] | non | `belly_lime` | Dernière rangée d'écailles au bas du ventre, pointe vers le bas, centrée. |
| 8 | `head` | Tête | tete | `neck` | ico | subdiv=1 | [0, -0.32, 1.12] | [0.44, 0.46, 0.42] | [0, 0, 0] | non | `body_teal` | Tête ronde turquoise, légèrement plus haute que large ; c'est le point le plus haut du corps après la touffe. |
| 9 | `cap_top` | Touffe du front | tete | `head` | box | taper=0.85 | [0, -0.28, 1.36] | [0.14, 0.2, 0.07] | [-10, 0, 0] | non | `cap_white` | Petit bloc blanc-cyan posé sur le sommet du crâne, incliné vers l'avant. |
| 10 | `beak_upper` | Bec supérieur | tete | `head` | cone | sides=4 | [0, -0.66, 1.12] | [0.18, 0.18, 0.4] | [90, 0, 0] | non | `beak_yellow` | Bec en pyramide à 4 côtés, pointe vers -Y ; la base est enfoncée dans la tête. |
| 11 | `beak_lower` | Bec inférieur | tete | `head` | box | — | [0, -0.58, 1.02] | [0.12, 0.3, 0.07] | [0, 0, 0] | non | `beak_deep` | Mandibule inférieure plus fine, jaune ocre, sous le bec supérieur. |
| 12 | `eye` | Œil fermé | tete | `head` | box | — | [0.19, -0.36, 1.14] | [0.07, 0.05, 0.03] | [0, 0, 0] | oui | `ink` | Fente horizontale sombre, paupière fermée, placée sur le côté de la tête (copie miroir). |
| 13 | `wing_big` | Grande aile | ailes | `body_core` | box | — | [0.33, 0.25, 0.9] | [0.12, 0.85, 0.95] | [0, 0, 0] | non | `wing_green` | Aile repliée principale côté droit de la capture : plaque verte qui va du haut du cou jusque vers le milieu du flanc, très visible. |
| 14 | `wing_big_lower` | Aile olive basse | ailes | `body_core` | box | — | [0.35, 0.4, 0.55] | [0.12, 0.6, 0.45] | [0, 0, 0] | non | `wing_olive` | Partie basse de la grande aile, plus jaune-olive, qui casse le vert du haut. |
| 15 | `wing_tip` | Pointe d'aile | ailes | `wing_big_lower` | triprism | — | [0.36, 0.55, 0.3] | [0.14, 0.5, 0.4] | [180, 0, 0] | non | `wing_olive` | Pointe triangulaire tournée vers le bas et l'arrière, bord de fuite de l'aile. |
| 16 | `wing_feather_1` | Plume d'aile 1 | ailes | `wing_big` | triprism | — | [0.37, -0.05, 1.3] | [0.14, 0.3, 0.36] | [180, 0, 0] | non | `wing_green` | Première plume en haut de l'aile, près du cou, pointe vers le bas. |
| 17 | `wing_feather_2` | Plume d'aile 2 | ailes | `wing_big` | triprism | — | [0.37, 0.2, 1.05] | [0.14, 0.36, 0.4] | [180, 0, 0] | non | `wing_green` | Deuxième plume, chevauche la première d'environ un tiers. |
| 18 | `wing_feather_3` | Plume d'aile 3 | ailes | `wing_big` | triprism | — | [0.37, 0.5, 0.8] | [0.14, 0.4, 0.4] | [180, 0, 0] | non | `wing_olive` | Troisième plume, passe au olive, pointe vers le bas et l'arrière. |
| 19 | `wing_feather_4` | Plume d'aile 4 | ailes | `wing_big` | triprism | — | [0.37, 0.8, 0.55] | [0.14, 0.36, 0.36] | [180, 0, 0] | non | `wing_olive` | Dernière plume de l'aile, plus courte, dépasse à l'arrière du corps. |
| 20 | `wing_small` | Petite aile gauche | ailes | `body_core` | box | — | [-0.3, 0.2, 0.6] | [0.1, 0.7, 0.6] | [0, 0, 0] | non | `wing_green` | Aile du côté opposé, plus courte et plus basse, sans copie miroir (côté peu visible sur la capture). |
| 21 | `wing_small_tip` | Pointe d'aile gauche | ailes | `wing_small` | triprism | — | [-0.3, 0.25, 0.35] | [0.1, 0.4, 0.3] | [180, 0, 0] | non | `wing_dark` | Pointe sombre qui termine l'aile gauche vers le bas. |
| 22 | `wing_small_feather` | Plume d'aile gauche | ailes | `wing_small` | triprism | — | [-0.31, -0.05, 0.8] | [0.1, 0.3, 0.3] | [180, 0, 0] | non | `wing_dark` | Plume haute de l'aile gauche, pointe vers le bas (déduit). |
| 23 | `tail_main` | Queue | queue | `body_core` | box | — | [0, 0.9, 0.6] | [0.34, 0.5, 0.14] | [-25, 0, 0] | non | `tail_green` | Base de la queue, plate, qui se relève vers l'arrière (déduite, peu visible). |
| 24 | `tail_feather_1` | Plume de queue 1 | queue | `tail_main` | triprism | — | [0.1, 1.05, 0.5] | [0.14, 0.4, 0.36] | [-25, 0, 0] | non | `tail_green` | Plume de queue à droite, pointe vers l'arrière. |
| 25 | `tail_feather_2` | Plume de queue 2 | queue | `tail_main` | triprism | — | [-0.1, 1.05, 0.5] | [0.14, 0.4, 0.36] | [-25, 0, 0] | non | `wing_dark` | Plume de queue à gauche, un peu plus sombre pour casser l'ensemble. |
| 26 | `leg` | Patte | pattes | `body_core` | box | — | [0.13, 0.05, 0.25] | [0.07, 0.08, 0.5] | [0, 0, 0] | oui | `leg_yellow` | Patte fine jaune-vert, descend du ventre au sol (copie miroir à gauche). |
| 27 | `foot` | Pied | pattes | `leg` | box | — | [0.13, -0.08, 0.04] | [0.12, 0.26, 0.08] | [0, 0, 0] | oui | `leg_yellow` | Pied plat dont la base touche z=0, il dépasse vers l'avant (-Y). |
| 28 | `toe_mid` | Doigt central | pattes | `foot` | cone | sides=5 | [0.13, -0.25, 0.04] | [0.07, 0.07, 0.16] | [90, 0, 0] | oui | `leg_yellow` | Doigt central pointe vers -Y, le plus long. |
| 29 | `toe_side` | Doigt externe | pattes | `foot` | cone | sides=5 | [0.22, -0.2, 0.04] | [0.07, 0.07, 0.12] | [90, 0, 20] | oui | `leg_yellow` | Doigt tourné vers l'extérieur de 20° autour de Z. |
| 30 | `toe_in` | Doigt interne | pattes | `foot` | cone | sides=5 | [0.05, -0.2, 0.04] | [0.07, 0.07, 0.12] | [90, 0, -15] | oui | `leg_yellow` | Doigt rentré de 15° vers le centre, copie miroir. |
| 31 | `back_scale` | Écaille du dos | pelage | `body_core` | triprism | — | [0, 0.35, 1.1] | [0.26, 0.26, 0.26] | [0, 0, 0] | non | `body_deep` | Petite plume triangulaire sur la nuque arrière, sous le bord de l'aile (déduite du dos). |

## 6. Étapes de construction (dans l'ordre)
1. Préparer la scène : unités métriques, grille 0.1 m, caméra orthographique Front (Num1). Créer une collection `monster_31_corbeau_turquoise`. Importer `reference.jpg` comme image de fond (vue 3/4 ou profil) uniquement pour contrôle visuel. Créer les 13 matériaux de la palette (`mat_body_teal`, `mat_mint`, …) avant tout objet.
2. Créer la racine `body_core` (icosphère subdiv 1, scale 0.6×1.0×0.7 à (0,0.1,0.6)). Appliquer l'échelle (Ctrl+A), shading Flat. Parenter ensuite `neck` (cou, racine du haut), `chest` (poitrail menthe), `belly` (ventre jaune-vert) avec Keep Transform.
3. Poser les écailles de poitrail : `chest_scale_1` (triprism pointe en bas, x=+0 puis copie miroir), `chest_scale_2` (idem, plus bas, couleur belly_lime), et `chest_scale_3` parentée au ventre `belly`. Vérifier qu'elles dépassent du poitrail de 1 à 2 cm seulement.
4. Construire la tête : `head` (icosphère subdiv 1, 0.44×0.46×0.42 à (0,-0.32,1.12)), parentée à `neck`. Ajouter la touffe blanche `cap_top` (boîte taper 0.85, rot [-10,0,0]) sur le sommet du crâne.
5. Créer le bec : `beak_upper` (cône 4 côtés, rot [90,0,0], pointe vers -Y, jaune) puis `beak_lower` (boîte fine ocre, sous le bec). Le bec doit dépasser de la tête de 0.25 m vers l'avant.
6. Poser l'œil fermé `eye` : boîte sombre 0.07×0.05×0.03 à (0.19,-0.36,1.14), miroir en X. C'est une fente horizontale, pas un œil ouvert, et elle reste au niveau du bec.
7. Construire la grande aile droite `wing_big` (boîte verte 0.14×1.0×1.0 à (0.34,0.3,0.9), parent `body_core`) puis `wing_big_lower` (boîte olive plus basse à x=0.36) qui la complète vers le bas.
8. Ajouter la pointe `wing_tip` (triprism rot [180,0,0], olive) au bout de `wing_big_lower` pour que le bord de fuite de l'aile descende vers l'arrière.
9. Poser les quatre plumes d'aile en escalier, parentées à `wing_big` : `wing_feather_1` (près du cou, vert), `wing_feather_2` (vert), `wing_feather_3` (olive), `wing_feather_4` (olive, plus courte, à l'arrière). Toutes en triprism rot [180,0,0].
10. Construire l'aile gauche plus petite : `wing_small` (boîte verte 0.1×0.7×0.6 à x=-0.3, sans miroir), puis sa pointe sombre `wing_small_tip` et sa plume `wing_small_feather` (triprisms vers le bas, couleur wing_dark).
11. Construire la queue : `tail_main` (boîte plate tournée de -25° sur X, parent `body_core`), puis `tail_feather_1` (vert) et `tail_feather_2` (vert sombre) parentées à `tail_main`, pointe vers l'arrière.
12. Poser les pattes : `leg` (boîte jaune-vert 0.07×0.08×0.5 à x=0.13, miroir) puis `foot` (boîte plate 0.12×0.26×0.08 parentée à `leg`). Vérifier que la base des deux pieds est exactement à z=0.
13. Ajouter les doigts : `toe_mid` (cône 5 côtés central, le plus long, rot [90,0,0]), `toe_side` (doigt externe, rot [90,0,20]) et `toe_in` (doigt interne, rot [90,0,-15]), tous parentés à `foot` avec copie miroir.
14. Ajouter la plume dorsale `back_scale` (triprism 0.26 cube, couleur body_deep) parentée à `body_core`, juste derrière le bord de l'aile, pour fermer la silhouette du dos.
15. Contrôle d'ensemble : comparer Front, Profil et Dessus à la capture ; vérifier que la touffe `cap_top` est la pointe la plus haute de la tête ; vérifier que la grande aile `wing_big` est bien plus haute que la tête et plus visible que `wing_small`.
16. Finitions : appliquer toutes les rotations et échelles (Ctrl+A), shading Flat partout, vérifier les normales (Shift+N), nommer chaque objet exactement par son id (suffixe .R/.L pour les miroirs) et hiérarchiser selon la colonne parent.

## 7. Contraintes et règles à respecter
- Style low-poly facetté : ombrage Flat partout, aucun modificateur Subdivision, aucun Smooth shading, aucune texture image.
- Toutes les formes sont composées des 10 primitives de `primitives.py` (ico, box, cone, cylinder, pyramid, crystal, wedge, triprism, torus, octa) : ne pas sculpter, ne pas ajouter de détails au-delà de la liste.
- L'oiseau regarde vers -Y, pieds posés exactement sur z=0 ; le bec pointe vers -Y, la queue vers +Y.
- La grande aile est côté +X (droite de la capture) et n'est pas symétrique : l'aile gauche `wing_small` est plus courte et sans copie miroir.
- Respecter les couleurs hex de la palette à l'identique ; un matériau par couleur, partagé entre tous les objets.
- Les éléments émissifs ne sont pas utilisés : les scintillements autour de la tête sont des effets visuels, pas des pièces.
- Le poitrail est dégradé du menthe (haut) au vert-jaune pâle (bas) : les écailles `chest_scale_*` et le ventre `belly` servent à ce dégradé.
- La tête est la pièce la plus haute après la touffe `cap_top` ; le sommet de la touffe est à environ 1.4 m.
- Les pièces se chevauchent volontairement (cou/tête/poitrail/ventre sans espace visible) ; aucune géométrie n'est détachée de son parent.
- Budget : environ 800 triangles au total ; une icosphère = subdiv 1 maximum.
- Chaque objet porte le nom de son `id` de pièce ; hiérarchie conforme à la colonne `parent`.
- Les plumes et pointes sont des triprisms (faces planes nettes), les doigts et le bec des cônes (4 ou 5 côtés), jamais de cône lisse.
- Les écailles de poitrail `chest_scale_1` et `chest_scale_2` sont centrées sur X=0 : pas de copie miroir (sinon doublon superposé).
- Le bec et la touffe ne doivent pas dépasser de plus de 0.3 m de la silhouette de la tête ; vérifier en vue de dessus.
- Les fentes d'yeux restent sombres (`ink`) et mates : ne pas les émissifier.

## 8. Pose, rig et animation
- **Pose de référence (celle de la capture)** : Pose statique debout, profil légèrement tourné vers la caméra, bec vers -Y, grande aile repliée sur le flanc droit, pattes à plat sur le sol.
- **Idle** : Respiration : poitrail (`chest`) ±2 % en Z sur 1.5 s ; tête (`head`) qui oscille de ±4° en Z ; touffe `cap_top` suit la tête avec 0.1 s de retard ; plumes d'aile `wing_feather_1` à `wing_feather_4` qui frémissent de ±2°.
- **Attaque / action** : Bec (`beak_upper`, `beak_lower`) qui s'ouvre de 25° en 0.15 s, tête (`head`) qui avance de 0.2 m vers -Y, aile `wing_big` qui se soulève de 15° sur X, puis retour en 0.4 s.

## 9. Éléments flottants et effets visuels
- Aucun objet flottant. Option VFX (moteur de jeu, pas Blender) : petites étoiles blanches scintillantes autour de la touffe `cap_top` et du bord de l'aile `wing_big`.

## 10. Pièges fréquents
- Oublier que `size` est donné AVANT rotation : pour pointer un cône vers -Y utiliser rot [90,0,0] et ne pas échanger X et Z.
- Copies miroir : ne pas mettre l'échelle X à -1 sans recalculer les normales ; utiliser la formule rot = [rx,-ry,-rz] ou le modificateur Mirror avec Recalculate Normals.
- L'aile est asymétrique : ne pas mettre `wing_big` en miroir, sinon les deux côtés ressemblent à la grande aile et la silhouette de la capture est perdue.
- Les triprisms de plume doivent avoir la pointe vers le bas (rot [180,0,0]) ; sans rotation, les plumes se retrouvent dressées comme des crêtes.

## 11. Checklist de validation (comparer au rendu Front / Profil / Dessus de la fiche)
- [ ] Vue Profil : le bec `beak_upper` est la partie la plus avancée (-Y) ; la queue `tail_main` est la plus reculée (+Y).
- [ ] Vue Front : la grande aile `wing_big` est visible à droite, au-dessus de la tête ; la petite aile `wing_small` est à gauche et plus basse.
- [ ] Vue Front : la touffe `cap_top` est centrée sur X=0 et dépasse le sommet de la tête.
- [ ] Les 2 pieds `foot` touchent z=0 ; aucune pièce n'est sous le sol.
- [ ] Les doigts `toe_mid`, `toe_side`, `toe_in` pointent vers l'avant (-Y) ; le central est le plus long.
- [ ] Palette identique à la capture : turquoise corps, menthe poitrail, olive aile, jaune bec et pattes (13 matériaux).
- [ ] Shading Flat, 0 modificateur, environ 800 triangles, noms d'objets = ids.
- [ ] Vue Dessus : le corps est un ovale allongé, la grande aile couvre la moitié droite, la queue ferme la silhouette à l'arrière.
- [ ] Vue Front : les écailles `chest_scale_1` et `chest_scale_2` sont centrées sous le cou, pointes vers le bas.
- [ ] Les doigts `toe_side` et `toe_in` sont symétriques de part et d'autre de `toe_mid` (20° et -15°).
