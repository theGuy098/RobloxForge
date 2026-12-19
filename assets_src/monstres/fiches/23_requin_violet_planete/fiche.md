# Fiche 23 — Requin violet à planète

![fiche](fiche.png)

> Source : capture `reference.jpg` (modèle low-poly style Roblox). Données machine : `spec.json` (mêmes valeurs que ce document).

## 1. Identité
- **Slug** : `requin_violet_planete`   **Catégorie** : volant
- **Résumé** : Requin volant violet et rose : corps trapu violet foncé, gueule géante ouverte avec lèvres gris lilas et rangées de dents crème, planète violette cerclée d'orange entre les mâchoires, grosse aileron dorsal rose vif, nageoires pectorales en aile, branchies roses émissives sur les flancs, œil jaune.
- **Budget polygones** : ~1500 triangles cible ; ~822 triangles avec les primitives de la liste (29 pièces)

## 2. Repère, échelle et conventions
- Unités Blender = mètres. Origine = centre du monstre **au sol** (plan z=0). Le monstre **regarde vers -Y** (vue Front Num1 = on voit son visage).
- X = droite (vue de face), Y = profondeur (avant = -Y), Z = haut. `pos` = centre de la pièce en coordonnées **monde** ; `size` = dimensions de la boîte englobante (X,Y,Z locaux) **avant** rotation ; `rot` = Euler XYZ en degrés (ordre Blender XYZ) autour du centre de la pièce.
- `mirror_x: true` ⇒ créer aussi la copie miroir (x → -x ; rot = [rx, -ry, -rz]) : ne PAS la modéliser à la main.
- Dimensions déclarées : L(X) 2.20 × P(Y) 3.20 × H(Z) 1.30 m — mesurées sur les pièces : 2.29 × 3.26 × 1.31 m (z min 0.69).
- Primitives (définies dans `primitives.py` du zip) : box, ico (icosphère facettée, `subdiv` 0 ou 1), cone/cylinder/crystal (`sides`), pyramid, wedge (rampe), triprism (triangle extrudé : épines/plumes/ailerons), octa, torus (`ring_ratio`). `taper` = échelle XY du haut relatif au bas (z local +). Ombrage plat, pas de lissage, pas de subsurf.

## 3. Silhouette par vue
- **Face (Num1)** : Tête large et plate avec une gueule énorme occupant presque toute la largeur ; lèvre supérieure gris lilas, planète violette au centre de la bouche, deux rangées de crocs crème ; yeux jaunes en amande sous des sourcils inclinés ; aileron dorsal rose dressé au-dessus, pectorales en aile écartées sur les flancs.
- **Profil gauche (Ctrl+Num3, tête à droite)** : Corps fuselé en forme de requin : tête massive et haute à l'avant, gueule ouverte vers -Y, flancs bombés avec trois fentes de branchies roses lumineuses, ventre plus clair, queue qui s'effile vers +Y avec aileron caudal rose relevé ; la pectorale descend en oblique.
- **Dos (Ctrl+Num1)** : Dos violet très foncé, aileron dorsal rose au tiers avant plus haut que le dos, petit second aileron rose près de la queue ; l'arrière s'amincit en pédoncule caudal et les deux nageoires pectorales dépassent de chaque côté comme des ailes.
- **Dessus (Num7)** : Silhouette en fuseau : tête élargie en arc, museau court et large qui s'ouvre en V vers -Y, pectorales en aile dépliées de part et d'autre du corps, queue étroite pointant vers +Y avec deux lobes roses, aileron dorsal au milieu.

## 4. Palette & matériaux
| id | nom | hex | finition | usage |
|---|---|---|---|---|
| `shark_dark` | Violet nuit | `#3A2A5A` | matte | Tête, corps, pédoncule caudal, nageoires |
| `shark_mid` | Violet gris | `#5E4A82` | matte | Ventre, pectorales, nageoires pelviennes |
| `lip_grey` | Gris lilas | `#B9B2D0` | matte | Lèvre supérieure, mâchoire inférieure |
| `mouth_dark` | Rouge gueule | `#8E1F4F` | matte | Intérieur de la gueule |
| `fang_cream` | Crème croc | `#F4EEDF` | matte | Dents |
| `planet_purple` | Violet planète | `#6B2FB8` | glossy | Planète entre les dents |
| `ring_orange` | Orange anneau | `#F59E2B` | metal | Anneau de la planète |
| `fin_pink` | Rose vif | `#E8268F` | glossy | Aileron dorsal, aileron caudal, bout des pectorales |
| `gill_glow` | Rose néon | `#FF4FC3` | emissive | Branchies lumineuses |
| `eye_yellow` | Jaune œil | `#F2C200` | glossy | Yeux |
| `pupil_dark` | Noir pupille | `#1A1024` | matte | Pupilles |

Règles matériaux : un matériau Principled par id de palette (nom `mat_<id>`), Base Color = hex (en sRGB), Roughness 0.85 (matte) / 0.35 (glossy) / 0.25 + Metallic 0.8 (metal), `emissive` = Emission même couleur, strength 2.0. Aucune texture image, aucun vertex color.

## 5. Pièces (ordre = ordre de construction ; parent avant enfant)
| # | id | nom | groupe | parent | primitive | opts | pos (x,y,z) | size (x,y,z) | rot (deg) | miroir | couleur | détail |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | `body_core` | Corps central | corps | — | ico | subdiv=1 | [0, 0.05, 1.2] | [1, 1.9, 0.9] | [0, 0, 0] | non | `shark_dark` | Fuselage allongé en icosphère facettée aplatie : racine de toute la hiérarchie. Plus large au tiers avant, effilé vers la queue. |
| 2 | `belly` | Ventre | corps | `body_core` | ico | subdiv=1 | [0, 0, 0.98] | [0.82, 1.7, 0.5] | [0, 0, 0] | non | `shark_mid` | Dessous plus clair, icosphère aplatie qui dépasse sous le corps pour casser le violet foncé. |
| 3 | `head` | Tête | tete | `body_core` | ico | subdiv=1 | [0, -0.85, 1.2] | [1.05, 0.85, 0.82] | [0, 0, 0] | non | `shark_dark` | Tête massive et haute, icosphère facettée ; c'est elle qui porte la gueule, les yeux et la planète. |
| 4 | `snout` | Museau | tete | `head` | box | taper=[0.8, 1.0] | [0, -1.28, 1.3] | [0.9, 0.5, 0.36] | [0, 0, 0] | non | `shark_dark` | Museau court et large en tronc de pyramide, rétréci vers l'avant (-Y), dépasse de la lèvre. |
| 5 | `brow` | Sourcil | tete | `head` | box | — | [0.36, -0.95, 1.56] | [0.42, 0.2, 0.12] | [0, 0, 15] | oui | `shark_dark` | Sourcil en bloc incliné, bord intérieur plus bas : regard méchant. Copie miroir à gauche. |
| 6 | `upper_lip` | Lèvre supérieure | gueule | `head` | box | — | [0, -1.12, 1.2] | [0.98, 0.62, 0.16] | [-8, 0, 0] | non | `lip_grey` | Bande gris lilas qui forme le haut de la gueule ; légèrement basculée vers le haut à l'avant. |
| 7 | `lower_jaw` | Mâchoire inférieure | gueule | `head` | box | — | [0, -1.1, 0.92] | [0.92, 0.66, 0.18] | [16, 0, 0] | non | `lip_grey` | Mâchoire ouverte basculée de 16° vers le bas, même couleur gris lilas que la lèvre. |
| 8 | `mouth_inside` | Intérieur de gueule | gueule | `head` | box | — | [0, -0.98, 1.07] | [0.8, 0.55, 0.4] | [0, 0, 0] | non | `mouth_dark` | Bloc rouge-magenta sombre qui remplit la gueule entre lèvre et mâchoire ; porte la planète. |
| 9 | `planet` | Planète | planete | `mouth_inside` | ico | subdiv=1 | [0, -1, 1.06] | [0.42, 0.42, 0.42] | [0, 0, 0] | non | `planet_purple` | Sphère violette centrée dans la gueule, entre les deux rangées de dents. Icosphère facettée. |
| 10 | `planet_ring` | Anneau de la planète | planete | `planet` | torus | sides=12, ring_ratio=0.14 | [0, -1, 1.06] | [0.78, 0.78, 0.07] | [60, 0, -30] | non | `ring_orange` | Anneau orange incliné en diagonale autour de la planète, comme sur la capture ; 12 côtés. |
| 11 | `fang_up_c` | Croc supérieur central | dents | `upper_lip` | cone | sides=4 | [0, -1.22, 1.08] | [0.1, 0.1, 0.26] | [180, 0, 0] | non | `fang_cream` | Croc crème pointe vers le bas (rot x=180), 4 côtés, au centre de la lèvre. |
| 12 | `fang_up_s` | Croc supérieur latéral | dents | `upper_lip` | cone | sides=4 | [0.3, -1.1, 1.08] | [0.1, 0.1, 0.24] | [180, 0, 0] | oui | `fang_cream` | Deuxième croc de la rangée haute, un peu plus court ; copie miroir. |
| 13 | `fang_up_b` | Croc supérieur arrière | dents | `upper_lip` | cone | sides=4 | [0.56, -0.92, 1.06] | [0.09, 0.09, 0.2] | [180, 0, 0] | oui | `fang_cream` | Plus petit croc du fond de la rangée haute, près des commissures ; copie miroir. |
| 14 | `fang_low_c` | Croc inférieur central | dents | `lower_jaw` | cone | sides=4 | [0, -1.22, 0.98] | [0.1, 0.1, 0.24] | [0, 0, 0] | non | `fang_cream` | Croc crème qui pointe vers le haut, au centre de la mâchoire. |
| 15 | `fang_low_s` | Croc inférieur latéral | dents | `lower_jaw` | cone | sides=4 | [0.3, -1.06, 1] | [0.1, 0.1, 0.22] | [0, 0, 0] | oui | `fang_cream` | Croc pointant vers le haut, décalé vers l'arrière de la rangée basse ; copie miroir. |
| 16 | `fang_low_b` | Croc inférieur arrière | dents | `lower_jaw` | cone | sides=4 | [0.56, -0.9, 1] | [0.09, 0.09, 0.2] | [0, 0, 0] | oui | `fang_cream` | Petit croc du fond de la mâchoire, pointe vers le haut ; copie miroir. |
| 17 | `eye` | Œil | tete | `head` | ico | subdiv=0 | [0.4, -0.82, 1.42] | [0.3, 0.22, 0.28] | [0, 0, 0] | oui | `eye_yellow` | Gros œil jaune sphérique légèrement aplati, placé sous le sourcil ; copie miroir. |
| 18 | `pupil` | Pupille | tete | `eye` | box | — | [0.44, -0.97, 1.43] | [0.1, 0.06, 0.14] | [0, 0, 0] | oui | `pupil_dark` | Pupille noire en fente verticale, collée sur l'avant de l'œil ; copie miroir. |
| 19 | `dorsal_fin` | Aileron dorsal | nageoires | `body_core` | triprism | — | [0, -0.2, 1.65] | [0.9, 0.14, 0.7] | [0, 0, 90] | non | `fin_pink` | Grand aileron triangulaire rose, base posée sur le dos au tiers avant, pointe vers le haut ; orienté dans le plan vertical (rot z=90). |
| 20 | `dorsal_back` | Petit aileron dorsal | nageoires | `body_core` | triprism | — | [0, 0.6, 1.5] | [0.5, 0.12, 0.36] | [0, 0, 90] | non | `fin_pink` | Second aileron, plus petit, sur le dos vers le milieu du corps. |
| 21 | `tail_stub` | Pédoncule caudal | corps | `body_core` | cone | sides=6 | [0, 1, 1.15] | [0.7, 0.7, 1] | [-90, 0, 0] | non | `shark_dark` | Queue effilée en cône à 6 côtés, pointe vers +Y (rot x=-90) ; sort de l'arrière du corps. |
| 22 | `tail_fin_up` | Aileron caudal supérieur | nageoires | `tail_stub` | triprism | — | [0, 1.42, 1.38] | [0.62, 0.1, 0.5] | [0, 0, 90] | non | `fin_pink` | Lobe rose relevé en haut de la queue, pointe vers le haut. |
| 23 | `tail_fin_low` | Aileron caudal inférieur | nageoires | `tail_stub` | triprism | — | [0, 1.3, 0.98] | [0.5, 0.1, 0.36] | [180, 0, 90] | non | `fin_pink` | Petit lobe rose sous la queue, pointe vers le bas (rot x=180). |
| 24 | `pec_fin` | Nageoire pectorale | nageoires | `body_core` | box | — | [0.7, -0.22, 0.95] | [0.6, 0.42, 0.07] | [0, 0, -15] | oui | `shark_mid` | Aile latérale plate, qui part du flanc et descend légèrement vers l'extérieur (rot z=-15) ; copie miroir à gauche. |
| 25 | `pec_fin_tip` | Bout de pectorale | nageoires | `pec_fin` | box | — | [0.98, -0.3, 0.85] | [0.22, 0.44, 0.07] | [0, 0, -15] | oui | `fin_pink` | Extrémité rose de l'aile, dans le prolongement de la pectorale ; copie miroir. |
| 26 | `pelvic_fin` | Nageoire pelvienne | nageoires | `body_core` | box | — | [0.55, 0.45, 0.72] | [0.4, 0.3, 0.06] | [0, 0, -25] | oui | `shark_mid` | Petite nageoire ventrale plate vers le milieu du corps ; copie miroir. |
| 27 | `gill_1` | Branchie 1 | branchies | `body_core` | triprism | — | [0.5, 0.1, 1.2] | [0.28, 0.05, 0.45] | [0, 0, 90] | oui | `gill_glow` | Fente de branchie émissive rose en chevron, collée sur le flanc avant ; pointe vers le haut ; copie miroir. |
| 28 | `gill_2` | Branchie 2 | branchies | `body_core` | triprism | — | [0.5, 0.36, 1.14] | [0.28, 0.05, 0.42] | [0, 0, 90] | oui | `gill_glow` | Deuxième fente, décalée vers l'arrière de 0.26 m ; copie miroir. |
| 29 | `gill_3` | Branchie 3 | branchies | `body_core` | triprism | — | [0.5, 0.6, 1.08] | [0.22, 0.05, 0.36] | [0, 0, 90] | oui | `gill_glow` | Troisième fente, la plus petite, juste avant le pédoncule ; copie miroir. |

## 6. Étapes de construction (dans l'ordre)
1. Préparer la scène : unités métriques, grille 0.5 m, caméra orthographique Front (Num1), Side (Num3) et Top (Num7). Créer la collection `monster_23_requin_violet_planete`. Importer `reference.jpg` comme image de fond uniquement pour contrôle visuel. Créer les 11 matériaux de la palette (`mat_shark_dark`, `mat_shark_mid`, `mat_lip_grey`, `mat_mouth_dark`, `mat_fang_cream`, `mat_planet_purple`, `mat_ring_orange`, `mat_fin_pink`, `mat_gill_glow`, `mat_eye_yellow`, `mat_pupil_dark`) avant tout objet ; `mat_gill_glow` en Emission.
2. Créer `body_core` (icosphère subdiv 1, mise à l'échelle 1.0×1.9×0.9, centre (0,0.05,1.2)). Appliquer l'échelle (Ctrl+A), shading **Flat**. C'est la racine : tous les autres objets seront parentés (Ctrl+P, Keep Transform) à leur `parent` du tableau.
3. Créer `belly` (icosphère 0.82×1.7×0.5 à (0,0,0.98), mat `shark_mid`) pour former le ventre plus clair sous `body_core`.
4. Créer `head` (icosphère subdiv 1, 1.05×0.85×0.82 à (0,-0.85,1.2)) puis `snout` (boîte, taper [0.8,1.0], centre (0,-1.28,1.3)) qui prolonge le museau vers -Y.
5. Construire la gueule : `upper_lip` (boîte gris lilas basculée de -8° sur X) et `lower_jaw` (boîte basculée de +16° sur X, ouverte), puis `mouth_inside` (boîte rouge-magenta entre les deux) pour remplir l'espace.
6. Créer la planète : `planet` (icosphère subdiv 1, 0.42 de côté, centre (0,-1.0,1.06), parentée à `mouth_inside`), puis `planet_ring` (tore 12 côtés, ring_ratio 0.14, rot [60,0,-30]) autour de la planète, couleur orange métal.
7. Dents hautes : `fang_up_c` (cône 4 côtés, rot [180,0,0], centre), `fang_up_s` (x=+0.30) et `fang_up_b` (x=+0.56) avec leurs copies miroir X ; toutes parentées à `upper_lip`.
8. Dents basses : `fang_low_c` (cône 4 côtés pointe vers le haut, centre), `fang_low_s` (x=+0.30) et `fang_low_b` (x=+0.56) avec copies miroir, parentées à `lower_jaw`. Vérifier que les pointes des deux rangées se croisent sans se traverser.
9. Yeux et sourcils : `eye` (icosphère subdiv 0, 0.30×0.22×0.28 à (0.4,-0.82,1.42), jaune brillant, copie miroir) puis `pupil` (boîte noire 0.10×0.06×0.14 collée sur l'avant de l'œil, miroir) et `brow` (boîte 0.42×0.20×0.12, rot z=+15°, miroir) : tous parentés à `head`.
10. Aileron dorsal : `dorsal_fin` (triprism 0.9×0.14×0.7 à (0,-0.2,1.65), rot [0,0,90], rose glossy) puis `dorsal_back` (triprism plus petit à (0,0.6,1.5)) ; les deux sont parentés à `body_core`.
11. Pédoncule caudal : `tail_stub` (cône 6 côtés 0.7×0.7×1.0 à (0,1.0,1.15), rot [-90,0,0], pointe vers +Y) puis son aileron supérieur `tail_fin_up` (triprism rose à (0,1.42,1.38), rot [0,0,90]) et inférieur `tail_fin_low` (triprism rot [180,0,90] à (0,1.3,0.98)).
12. Nageoires pectorales : `pec_fin` (boîte plate 0.95×0.42×0.07 à (0.85,-0.22,0.92), rot z=-15°, copie miroir), puis `pec_fin_tip` (boîte rose 0.3×0.44×0.07 dans son prolongement, parentée à `pec_fin`, miroir).
13. Nageoire pelvienne : `pelvic_fin` (boîte 0.4×0.3×0.06 à (0.55,0.45,0.72), rot z=-25°, miroir), parentée à `body_core`, couleur `shark_mid`.
14. Branchies lumineuses : `gill_1` (triprism 0.28×0.05×0.45 à (0.5,0.1,1.2)), `gill_2` (à (0.5,0.36,1.14)) et `gill_3` (à (0.5,0.6,1.08)), toutes rot [0,0,90], matériau `gill_glow` émissif (Emission strength 2.0), copies miroir ; collées au flanc, dépassent de 1 cm maximum.
15. Contrôle d'ensemble : comparer Front, Profil et Dessus à la fiche (superposer les vues). Vérifier que la planète est bien entre les deux rangées de dents, que l'aileron dorsal dépasse du dos, et que la queue sort vers +Y. Shading Flat partout, appliquer échelles/rotations (Ctrl+A), nommer chaque objet par son `id` (suffixe `.L`/`.R` pour les miroirs) et hiérarchiser selon la colonne `parent`.

## 7. Contraintes et règles à respecter
- Style low-poly facetté : ombrage Flat partout, aucun modificateur Subdivision, aucun Smooth shading, aucune texture image.
- Toutes les formes sont composées des 10 primitives de `primitives.py` (ico, box, cone, cylinder, pyramid, crystal, wedge, triprism, torus, octa) : ne pas sculpter, pas de détail au-delà de cette liste.
- Le monstre regarde vers -Y : la gueule est la partie la plus avancée, la queue sort vers +Y, symétrie parfaite en X pour toutes les pièces marquées `mirror_x`.
- Le monstre est en vol : le point le plus bas du corps est à z≈0.75 m, l'aileron dorsal culmine à z≈2.0 m. Ne pas poser le modèle sur le sol.
- Respecter les couleurs hex de la palette à l'identique ; un matériau par couleur, partagé entre tous les objets.
- Les éléments `emissive` (branchies) utilisent Emission (strength 2.0), pas de lumière de scène. L'œil et les nageoires roses sont brillants (glossy), pas émissifs.
- La planète est un objet à part entière, sphère facettée violette cerclée d'un anneau orange en diagonale ; elle se trouve dans la gueule, jamais en dehors.
- Les dents sont des cônes 4 côtés (pyramides) : crème, sans reflet. Pointes hautes vers le bas, pointes basses vers le haut.
- Les nageoires plates (pectorales, pelviennes) sont des boîtes fines de 0.06 à 0.07 m d'épaisseur, jamais plus épaisses.
- Budget : ≤ 1500 triangles au total ; une icosphère = subdiv 1 maximum, et l'œil est en subdiv 0.
- Chaque objet porte le nom de son `id` de pièce ; hiérarchie conforme à la colonne `parent`.
- Livrer le modèle avec rotation et échelle appliquées (Ctrl+A) sur tous les objets.

## 8. Pose, rig et animation
- **Pose de référence (celle de la capture)** : Pose neutre statique en vol, face caméra légèrement de biais : gueule ouverte, planète visible entre les dents, pectorales dépliées en aile, queue légèrement relevée.
- **Idle** : Battement de nageoires : les pectorales (`pec_fin`) oscillent de ±8° sur Z en 1.2 s ; l'aileron dorsal `dorsal_fin` oscille de ±3° ; la planète `planet` tourne lentement autour de Z avec son anneau `planet_ring` (un tour toutes les 6 s).
- **Attaque / action** : La mâchoire inférieure `lower_jaw` s'ouvre de +20° en 0.15 s, le corps avance de 0.3 m vers -Y, la planète `planet` sort de la gueule de 0.2 m vers -Y et les branchies `gill_1`, `gill_2`, `gill_3` pulsent (emission 2→6).

## 9. Éléments flottants et effets visuels
- Aucun objet flottant. Option VFX (moteur de jeu, pas Blender) : sillage de particules roses derrière la queue, halo violet autour de la planète.

## 10. Pièges fréquents
- Oublier que `size` est donné AVANT rotation : un triprism tourné de 90° sur Z a sa base selon Y et sa pointe selon Z ; ne pas inverser X et Z.
- Copies miroir : ne pas simplement mettre l'échelle X à -1 sans recalculer les normales ; utiliser la formule rot = [rx,-ry,-rz].
- La planète ne doit pas être posée sur la face avant des dents : elle est au centre de la gueule, entre les deux rangées.
- Les pectorales sont plates : une épaisseur de plus de 0.07 m les fait ressembler à des planches et casse la silhouette en aile.
- Les branchies sont émissives mais ne doivent pas être trop épaisses : 0.05 m maximum, sinon elles masquent les flancs.

## 11. Checklist de validation (comparer au rendu Front / Profil / Dessus de la fiche)
- [ ] Vue Front : gueule large centrée en X=0, planète violette visible au milieu avec son anneau orange, aileron dorsal rose au-dessus.
- [ ] Vue Front : pectorales dépliées de part et d'autre, symétrie parfaite en X pour toutes les pièces `mirror_x`.
- [ ] Vue Profil : gueule la partie la plus avancée (-Y), queue la plus reculée (+Y), aileron dorsal au tiers avant.
- [ ] Vue Profil : trois branchies roses lumineuses alignées sur le flanc, en chevron pointant vers le haut.
- [ ] Vue Dessus : tête élargie, museau court en V, pectorales en aile, lobes roses au bout de la queue.
- [ ] Les dents hautes pointent vers le bas, les basses vers le haut ; rangées qui se croisent sans se traverser.
- [ ] Palette identique à la fiche (11 couleurs, 1 émissif : `gill_glow`).
- [ ] Shading Flat, 0 modificateur, ≤ 1500 triangles, noms d'objets = ids.
