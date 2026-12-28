# Repères de villes : Mât des Rubans, Halle des Échos

Script : `art/blender/carte/reperes_villes.py`. Exports : `art/export/carte/reperes_villes/` (GLB, LOD1, LOD2, `manifeste.json`).
Planche : `art/preview/carte/reperes_villes.png`. Lignes 7 et 34 de `DEMANDES_3D.md`.

```
sh tools/blender/file4.sh art/blender/carte/reperes_villes.py -- [--only a,b] | --planche [--cases 0,3]
sh tools/blender/file4.sh tools/blender/controle_studio.py -- reperes_villes
python3 art/blender/carte/reperes_villes.py --controle      # passages 6x9 et essai de marche
```

## Pose (chaque ensemble : tous les fichiers au même point, façade vers -Y, z = 0 au sol)
| Fichier | Contenu | Triangles (complet / LOD1 / LOD2) |
|---|---|---|
| `mat_des_rubans` | fûts cerclés, quatre couronnes, six pieux, haubans (190 de haut) | 21 380 / 4 452 / 1 162 |
| `mat_des_rubans_pied` | deux marches, tambour sculpté, offrandes, lisses à rubans | 13 496 / 8 120 / 1 652 |
| `mat_des_rubans_rubans_bas`, `_haut` | environ 550 rubans, une pièce par couleur | 18 560 / 4 880 / 742 |
| `halle_des_echos` | dallage, arcades, galerie à 15 studs, deux escaliers | 32 544 / 11 228 / 4 500 |
| `halle_des_echos_toit` | ardoise bleue, pignons, horloge, lanterneau, tourelles, charpente | 16 954 / 5 800 / 2 324 |
| `halle_des_echos_etals` | étals et auvents, comptoirs et bancs de la galerie | 43 176 / 10 992 / 432 |
| `halle_des_echos_decor` | fontaine-horloge, lustres, lanternes | 16 188 / 4 860 / 2 420 |

Halle : 90 x 60 entre axes des murs, environ 99 x 69 avec tourelles et débords, 73 de haut. Aucun vantail : `ouvertures` au manifeste.
Vent : faire osciller chaque pièce de couleur autour de l'axe du mât, avec sa phase (`points.pivot_couronne_*`). Pas d'os.

## Contrôles (27/12)
`controle_studio` 0 erreur ; `verifier_faces --sans-dessous --seuil 3` 0 objet ; `--controle` : 4 passages libres,
34 points atteints sur 34 dans la halle et la galerie, 6 sur 6 au pied du mât. Rien n'est vu dans Roblox Studio.

## Réserves
- Emplacement : aucune dimension écrite pour la halle (seulement le quartier `grand_marche`, rayon 800) : 90 x 60 choisi.
- `halle_des_echos.glb` (1,9 Mo) et `_etals.glb` (2,2 Mo) dépassent le repère de 1,5 Mo ; domaine 13 Mo.
- Lanternes et lustres en hauteur sans collision. Les rubans et les toits n'en ont pas.
- LOD2 de la halle : baies remplacées par des panneaux sombres. LOD1 du pied peu allégé (60 %).
- Intérieur sombre aux rendus sous la charpente : prévoir les lumières du manifeste, peut-être plus fortes.
