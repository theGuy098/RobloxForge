# rochers_regions (demande 27)

Script `art/blender/carte/rochers_regions.py` (options `--only`, `--planche`). Exports `art/export/carte/rochers_regions/` :
27 modèles, LOD1 partout, LOD2 pour falaises, arche et mesa, `manifeste.json`. Planche `art/preview/carte/rochers_regions.png`.

## Modèles
- `rocher_{calcaire,gres,basalte,granit,givre}_bloc` et `_amas` ; aiguilles : grès, basalte, givre ; dalles : calcaire, granit.
- `falaise_<roche>` et `falaise_<roche>_b` : 40 de large, façade vers -Y, raccords x = -20 et +20 communs aux deux ; poser tous les
  40 en alternant (planche : b, a au milieu ou l'inverse). Profondeur jusqu'à 24 (contreforts, éboulis). `arche_gres`, `mesa_gres`.
- Neige et mousse : seulement les replats et la crête, bord coupé dans les facettes.
- Matières : `Rock` seule, plus `Moss` (granit) ou `Snow` (givre). Base à z = -3, origine au sol.

## Branchement (session principale)
Poser le GLB, teinter chaque pièce avec `couleurs_defaut` (x couleur de sommet : les strates y sont), appliquer `matieres` et `textures`,
créer les `collisions` (boîtes, `rot_z` en degrés). `biomes` dit où employer chaque roche. Falaises : au-delà de 4 modules, mettre aussi des
blocs et des amas devant.

## Contrôles
`controle_studio.py` : 0 erreur. `verifier_faces.py --sans-dessous --seuil 3` : 0 objet.

## Non vérifié et limites
- Rien n'a été essayé dans Roblox Studio. Collisions approchées (boîtes à 0,5 à 2 studs de la surface), non testées à la marche.
- Falaises : dos plat à y = +8 et flancs plats, à adosser au relief et à fermer par des rochers aux deux bouts.
- Les replats sont aux mêmes hauteurs aux raccords : la ligne des bancs se suit d'un module à l'autre.
- Pas d'UV : textures `RF_` à appliquer par matière dans Studio.
