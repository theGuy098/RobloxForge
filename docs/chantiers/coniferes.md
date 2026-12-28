# Conifères (demande 3D n° 2)

## Avancement : terminé

13 modèles (épicéas, sapins dont enneigés, pins sylvestres, mélèze doré, cèdres, arbre mort). Planche : `art/preview/carte/coniferes.png`.
`DEMANDES_3D.md` n'a pas été modifié : la ligne 2 reste à passer à PRÊT (dossier `art/export/carte/coniferes/`).

## Fichiers

- Modèles : `art/export/carte/coniferes/<nom>.glb` (proche, avec os), `_LOD1.glb` (moyen), `_LOD2.glb` (loin), `manifeste.json` (couleurs, textures, collisions du tronc), `controle_studio.json`
- Textures : `art/export/vegetation/rameaux_c.png`, `rameaux_c_clair.png` (mélèze), `ecorces_couleur.png`, `ecorces_relief.png`
- Sources : `art/blender/vegetation/conifere_gen.py` (`atlas`, puis `glb [nom...]` ; Python + numpy), `conifere_planche.py`
- `art/export/vegetation/coniferes/` : ancien essai, périmé, à ne pas importer

## Modèles (studs ; triangles proche / moyen / loin)

| Modèle | Haut × large | Triangles | Où | Densité conseillée |
|---|---|---|---|---|
| `epicea_grand` | 44 × 18 | 18720 / 2000 / 452 | Hautépine, Marches Sylvestres, Montée : cœur de forêt | 10 à 14 studs entre troncs ; 25 % |
| `epicea_moyen` | 31 × 15 | 14604 / 1814 / 488 | mêmes forêts, et lisières | 9 à 12 studs ; 30 % |
| `epicea_elance` | 36 × 11 | 16632 / 1936 / 500 | pentes raides, crêtes, Montée, Vigile | 8 à 10 studs, en bouquets ; 15 % |
| `sapin_grand` | 38 × 18 | 13012 / 1624 / 500 | Hautépine (vieille forêt), Marches Sylvestres | 12 à 16 studs ; 15 % |
| `sapin_neige_grand` | 34 × 17 | 12782 / 1520 / 492 | Vigile-sur-Neige, Couronne Blanche, haut de la Montée | 12 à 16 studs, groupes de 3 à 7 |
| `sapin_neige_petit` | 20 × 11 | 10264 / 1194 / 440 | mêmes zones neigeuses, lisières | 7 à 10 studs |
| `melese_dore` | 33 × 13 | 13226 / 1528 / 476 | Montée, Marches Sylvestres : taches de couleur | bouquets de 3 à 5 ; 5 à 10 % au plus |
| `sapin_jeune` | 12 × 8 | 7544 / 1036 / 424 | sous-bois, lisières, bords de chemin de toutes les forêts | semé entre les grands, 5 à 8 studs |
| `pin_sylvestre_droit` | 35 × 19 | 5286 / 860 / 282 | Marches Sylvestres, Montée, clairières de Hautépine | 14 à 18 studs ; 10 % |
| `pin_sylvestre_tordu` | 27 × 22 | 4476 / 722 / 222 | rochers, falaises, crêtes | isolé ou par 2 ou 3 |
| `cedre_grand` | 33 × 24 | 10176 / 928 / 162 | Montée, abords de sanctuaires : repère | isolé, 25 studs libres autour |
| `cedre_jeune` | 21 × 19 | 6106 / 800 / 146 | autour des cèdres, parcs | 12 à 16 studs, rare |
| `conifere_mort` | 29 × 12 | 3976 / 594 / 172 | Couronne Blanche, abords brûlés ou corrompus, clairières | 1 à 3 % ; isolé |

Les parts en % valent pour une forêt mêlée. Pose : rotation libre, échelle 0,85 à 1,15, pied enfoncé de 0,3 stud en pente.
Distances : proche jusqu'à 60 studs, moyen jusqu'à 180, loin au-delà. Budgets : moyen 2 000, loin 500, tenus ; 6 423 à 6 900 triangles au plus par pièce (limite 10 000).

## Contrôles et réserves

- `verifier_faces.py --sans-dessous --grille 320` : 38 fichiers sur 39 sous le seuil ; `cedre_grand` (proche) est à la limite, 0,4 % vu du dessus. Sans `--sans-dessous`, il signale le dessous du tronc, enterré.
- `controle_studio.py` sur les GLB complets : 17 fichiers sur 39 en erreur « envers visible » (1 à 4 %). Sur les mêmes fichiers réduits au tronc et aux branches : 0 erreur. La cause : le contrôle avance de 0,01 stud après chaque carte de feuille et saute la face du tronc quand une carte la touche. Ce sont de fausses alertes, non corrigées.
- Rendus Blender seulement : rien n'est encore envoyé ni vu dans Roblox (découpe alpha, double face, couleurs à vérifier dans Studio).
- La version proche pèse 4 000 à 19 000 triangles par arbre : en forêt dense, réserver aux 60 premiers studs, ou commencer par le moyen.
- Les os ne concernent que la version proche.
