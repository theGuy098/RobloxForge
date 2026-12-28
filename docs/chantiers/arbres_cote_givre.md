# Arbres de la Côte et de givre (demandes 3D n° 10 et 11)

## Avancement : terminé côté Blender (9 modèles), pas encore vu dans Roblox

Planche : `art/preview/carte/arbres_cote_givre.png`. `DEMANDES_3D.md` non modifié (lignes 10 et 11 à passer à PRÊT).

## Fichiers

- Modèles : `art/export/carte/arbres_cote_givre/<nom>.glb` (proche, os de vent), `_LOD1.glb` (moyen), `_LOD2.glb` (loin), `manifeste.json`
- Textures : `art/export/vegetation/rameaux_d.png`, `ecorces_couleur.png`, `ecorces_relief.png`
- Sources : `art/blender/vegetation/cote_givre_gen.py` (`atlas`, puis `glb [nom...]`), `cote_givre_planche.py`

## Modèles (studs ; triangles proche / moyen / loin)

| Modèle | Haut | Triangles | Où |
|---|---|---|---|
| `pin_maritime_parasol` | 34 | 4840 / 876 / 252 | Côte : bosquets de 3 à 7, 14 à 20 studs |
| `pin_maritime_penche` | 25 | 3912 / 728 / 188 | falaises ; penche vers +X (à orienter sous le vent) |
| `tamaris_fleur` | 14 | 4424 / 486 / 110 | rivage, dunes |
| `tamaris_vert` | 12 | 5212 / 556 / 126 | rivage, dunes |
| `olivier_vieux` | 16 | 4946 / 982 / 240 | terrasses, places ; creux face à -Y |
| `olivier_jeune` | 10 | 2368 / 502 / 132 | vergers, 10 à 14 studs |
| `givre_grand` | 35 | 11384 / 1406 / 228 | Couronne Blanche : repère, isolé |
| `givre_tordu` | 22 | 8102 / 956 / 210 | crêtes, abords des ruines |
| `givre_buisson` | 9 | 7852 / 978 / 164 | semé entre les grands |

Pièce la plus lourde : 5 214 triangles (limite 10 000). Distances : proche jusqu'à 60 studs, moyen jusqu'à 180, loin au-delà.
Matières proposées : `Glace` en Ice, `Cristaux` en Glass (voir le manifeste).

## Contrôles et réserves

- `verifier_faces.py --sans-dessous --seuil 3` : 0 objet au-dessus du seuil sur les 27 GLB.
- `controle_studio.py` : 4 fichiers sur 27 signalés « envers visible », même cause probable que pour les conifères (cartes de feuilles). Découpe alpha, couleurs, matières de glace et os à vérifier dans Studio.
- Au loin, les houppiers d'olivier et de tamaris deviennent de gros disques et les brindilles de givre pâlissent sur ciel clair.
- Le creux de l'olivier est une niche profonde assombrie, pas un tronc traversant.
