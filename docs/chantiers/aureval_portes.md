# Portes et enceinte d'Auréval

Faits : lot 1 (**porte sud**) lot 3 (**muraille**) et lot 4 (**portes nord et ouest, corps de garde, bureau d'inscription**, voir plus bas). Reste : la halle.

## État (27/12)
- Porte sud exportée avec ses versions lointaines ; muraille exportée. `aureval_portes_controle.py` : 4 ensembles sans erreur ; `controle_studio.py -- aureval_portes` : 0 ; `verifier_faces.py` sur tous les GLB : 0 objet au-dessus de 0,4 %.
- Planches : `art/preview/carte/aureval_portes_sud.png`, `aureval_portes_muraille.png`.

## Muraille (`aureval_portes_murailles.py`, `--lot 3`, `--planche muraille`)
| Modèle | Raccords (studs, au sol) | Triangles |
|---|---|---|
| `muraille_travee` | x = ±24 | 2 544 |
| `muraille_angle` (90°, dehors -Y puis +X) | (-32, 0) et (0, 32) | 3 494 |
| `muraille_tour` | x = ±24, chemin de ronde traversant | 4 452 |

Même `profil_mur` que la porte, chemin de ronde à 48 ; contre la porte, poser le centre d'une travée à x = ±88.

## Ce qui est livré (`art/export/carte/aureval_portes/`)
Un seul modèle posé en un seul point. « bas » et « haut » sont **deux étages superposés**, de même origine, pas les deux bouts d'une montée.

| Fichier | Contenu | Hauteur (z) | Emprise |
|---|---|---|---|
| `porte_sud_bas` | porche, passage, statues, pied des tours, amorces de muraille, chaussée | -20 à 56 | 128,0 × 62,4 |
| `porte_sud_haut` | salle des treuils, terrasse, rose fendue, tours | 47 à 140 | 105,2 × 37,2 |
| `porte_sud_interieur` | escaliers, treuils, salle des gardes (à montrer de près) | 0 à 67 | dans les murs |
| `porte_sud_vantail_gauche`, `_droit` | grands vantaux, origine sur les gonds | | |
| `porte_sud_herse_basse`, `_haute` | les deux volets de la herse | | |
| `porte_sud_LOD1`, `_LOD2` | version lointaine en un fichier, porte ouverte, herse levée | | |

Les nombres exacts (triangles, boîtes) sont dans `manifeste.json`, écrit par le script.

## Relancer
- Tout : `sh tools/blender/file4.sh art/blender/carte/aureval_portes.py -- --lot 1` (`--sans-lod`, `--lod-seul`, `--only a,b`).
- Planche : `... aureval_portes.py -- --planche sud` (`--cases 0,3` pour n'en refaire que certaines).
- Contrôle des boîtes et du parcours : `python3 art/blender/carte/aureval_portes_controle.py`.
- Où passent les triangles : ajouter `--compte`.

## Brancher
1. Poser `bas`, `haut` et `interieur` au même point, même rotation. Sol à z = 0, façade vers -Y Blender, donc +Z dans Roblox.
2. Vantaux : `ensembles[0].portes` ; poser au `pivot`, ouvrir de `sens` × `angle_ouvert` (90°). Livrés ouverts.
3. Herse : `ensembles[0].mobiles` ; `course` 31 studs (volet bas) et 12 (volet haut) vers le haut. Livrée levée. Baissée, elle ferme le passage.
4. Boîtes de collision : dans chaque modèle, `rot_z` et `pente` en degrés. Celles des vantaux et de la herse suivent leur pièce.
5. `points` : gardes, greffier (quête `c0_10`), escalier, terrasse, chemins de ronde.
6. `raccords` à x = ±64 : la muraille viendra s'y brancher (`profil_mur`, chemin de ronde à 48).

Passage : 26 studs de large jusqu'à 24 de haut ; l'arche se resserre ensuite (23,6 de large à 30 de haut), la grille levée est à 31,4.
Parcours : sol, porte de la tour droite côté ville, 48 marches, salle des treuils et chemins de ronde (48), second escalier, terrasse (64).

## Ce que le modèle suppose du terrain
- **Un palier plat** : la chaussée est horizontale, à +0,3 du sol, de y = -36 (campagne) à y = +26 (ville). Aucune montée dans le modèle.
- Les fondations descendent à -20 : un sol plus bas autour est caché, un sol plus haut que 0 enterrerait la chaussée.
- Passage droit : il faut une route droite sur 62 studs, et la même altitude aux deux bouts.
- `docs/carte/routes.json`, route `porte_sud` : elle va de (-1883, 2392) y 53,5 à (-695, 2200) y 221,9, mais **passe par la place réservée** : point (-853, 1899), y 223,7. Elle y va plein est et y monte d'environ 0,10 stud par stud, soit à peu près 6,5 studs sur la profondeur de la porte. Un palier ou une pose différente reste à décider ; rien n'a été tranché ici.
- Si la porte est posée sur ce point dans le sens de la route, la façade regarde l'ouest (d'où vient le joueur) et la muraille part au nord et au sud.

## Limites et non vérifié
- Rien n'a été essayé dans Studio (textures, lumière, chutes de cadence, animation des vantaux et de la herse).
- Les textures `RF_*` sont projetées en boîte dans l'aperçu ; il n'y a pas d'UV dans les GLB.
- Les deux volets de la herse coulissent dans une rainure ; le mécanisme des treuils n'est pas animé.
- La place des autres portes et la forme de l'enceinte ne sont écrites nulle part.

## Lot 4 (`aureval_portes_lot2.py` ; `aureval_portes_autres.py` le déclare à `aureval_portes.py`)
Emprises choisies ici (aucune n'était écrite). Raccords des portes à x = ±64, `profil_mur`, chemin de ronde à 48.
| Ensemble | Emprise (studs) | Passage libre | Triangles |
|---|---|---|---|
| `porte_nord` | 128 x 45, haut 152 | 20 x 22 (28 au milieu) | 16 505 |
| `porte_ouest` | 128 x 42, haut 77 | deux de 18 x 20, x = ±13 | 21 231 |
| `corps_de_garde_aureval` | 34 x 26 | porte 9 x 12, cellule 6 x 9 | 4 698 + 5 793 intérieur |
| `bureau_inscription` | 44 x 36 | porte 10 x 14 | 6 470 + 9 682 intérieur |

- Portes : `_bas` et `_haut` au même point ; vantaux et herses à part (`portes`, `mobiles`) ; `_LOD1`, `_LOD2` en un fichier.
- Bâtiments : extérieur (avec LOD) et `_interieur` au même point, socle de 3 studs, plancher à z = 0,5 ; battants à part, livrés ouverts.
- Manifeste : `points` (au sol), `points_hauts` (chemin de ronde, galerie), `assises`, `lumieres` par modèle, `passages` (porte ouest).
- Relancer : `sh tools/blender/file4.sh art/blender/carte/aureval_portes_lot2.py --` ; planche : ajouter `--planche lot2`.
- Contrôles : `aureval_portes_controle.py` (lit désormais `passages` et `points_hauts`), `controle_studio.py`, `verifier_faces.py` : 0 erreur.
- Limites : rien d'essayé dans Studio. Aucun escalier du sol au chemin de ronde dans les portes nord et ouest (le parcours
  haut part du chemin de ronde ; la montée reste celle de la porte sud). Tours nord et tourelles ouest pleines.

