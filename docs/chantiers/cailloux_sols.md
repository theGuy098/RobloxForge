# cailloux_sols (demande 13)

Script `art/blender/carte/cailloux_sols.py` (outils : `petits_outils.py`). Exports `art/export/carte/cailloux_sols/` : 36 modèles, 130 à 310 triangles, `manifeste.json`.
Planche `art/preview/carte/cailloux_sols.png` (silhouette de 5,5 studs pour l'échelle ; cases 7 et 8 : bord de chemin sous la falaise, puis les cinq roches).

## Modèles (six par famille)
- `galet_{rond,plat,long,paire,trio,semis}` ; `caillou_enfonce_{a..f}` ; `plaque_{a..f}` ; `motte_{a..f}` ; `eclat_falaise_{a..f}` ; `racine_{a..f}`.
- À adosser côté +Y : `eclat_falaise_d` et `_f` (paroi), `racine_c` (tronc), `racine_e` (talus). `motte_f` : coupe de terre tournée vers -Y.

## Branchement
- Poser le GLB, z = 0 au sol, chaque pièce avec `couleurs_defaut`, `matieres`, `textures`.
- Par région : remplacer la couleur et la matière de `Rock` et `Galet` par `teintes_roche.<roche>` du manifeste ; `Terre` et `Tapis` (herbe) par `terre` et `tapis`.
- `collisions` vide = pièce sous 1 stud : `CanCollide` faux. Pas de version lointaine : ne plus afficher au-delà de 150 studs.
- Semis conseillé : clé `semis` du manifeste.

## Contrôles
`controle_studio.py` : 0 erreur. `verifier_faces.py` : 0 objet au-dessus de 0,4 %.

## Note et limites
- Qualité visuelle estimée : 7,5 à 8 sur 10. Roches et plaques au niveau de `rochers_regions` ; mottes un peu en dessous (peu de brins, à cause du budget).
- Jamais vu dans Roblox Studio ; collisions non testées à la marche.
- `racine_e` : 310 triangles, dix de plus que la demande.
