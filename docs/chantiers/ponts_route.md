# ponts_route (demande 26)

Script `art/blender/carte/ponts_route.py` (options `--only`, `--marche`, `--planche`). Exports `art/export/carte/ponts_route/` :
20 modèles + LOD1, `manifeste.json`. Planche `art/preview/carte/ponts_route.png`.

## Pièces et portées (axe X, pont centré sur l'origine, z = 0 = route sur les berges)
| Type | Pièces | Portées prêtes dans `assemblages` |
|---|---|---|
| arc de pierre (16) | `pont_arc_travee` (40) + 2 `pont_arc_culee` (10 sur la berge) | 40, 80, 120, 160 |
| bois couvert (16) | `pont_couvert_travee` (20) + 2 `pont_couvert_culee` (8) | 40 à 160 par pas de 20 |
| suspendu (16) | `pont_suspendu_travee` (20), 2 `_pylone` (22 avec ancrage), 1 `_cables_<portée>` | 40, 80, 120, 160 |
| gué (16) | `gue_travee` (20) + 2 `gue_rampe` (10) ; lit à z = -1,2, eau à z = -0,4 | 40 à 160 par pas de 20 |
| lianes (8) | `pont_lianes_40/80/120/160` d'une pièce, amarres comprises | 40, 80, 120, 160 |
| radeau-bac | `radeau_bac` (20), 2 embarcadères (22), `bac_cable` (20) ; eau à z = 0, pont à z = 1 | 20 à 160 |

## Branchement (session principale)
Pour une portée S : lire `manifeste.assemblages[type][S]`, poser chaque `piece` à `position` avec `rot_z` (degrés), relativement au
milieu du pont, puis créer les `collisions` de chaque pièce (boîtes : `rot_z` puis `pente` autour de X local). `raccords` = bords de tablier.
Le bac est à faire bouger par le code : radeau posé à quai au départ dans `assemblages`.

## Contrôles
`controle_studio.py` : 0 erreur. `verifier_faces.py --sans-dessous --seuil 3` : 0 objet. `--marche` (rayons sur les boîtes, tous les
assemblages, plusieurs files) : 0 défaut ; pour le bac seulement la traversée de 20 (bords des embarcadères exclus : caisses, tonneaux).

## Non vérifié et limites
- Rien n'a été essayé dans Roblox Studio ; la marche est simulée sur les boîtes.
- Fondations à z = -24 : un lit plus profond demande de prolonger les piles. Longueur des routes et hauteur des berges non ajustées pont par pont.
- Radeau : bouts ouverts (embarquement). Gué : garde-corps = corde et bornes, avec murs de collision continus.
- Pas d'UV : textures `RF_` à appliquer par matière dans Studio (convention des autres domaines).
