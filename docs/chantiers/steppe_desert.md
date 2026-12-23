# Chantier steppe_desert (3D) : Steppes d'Ocre, Mer de Sable, jungle

## Fini (envoyable)
- **Lot 1, végétation** (`art/blender/carte/steppe_desert_veg.py`, 20 modèles + LOD1) : 5 palmiers
  (droit, penché, bouquet, jeune, mort), 2 dattiers en fleurs, 4 acacias parasols, 3 touffes de
  hautes herbes (vent vers +X), 3 épineux, 3 tapis d'oasis (dont une mare). Aperçus `steppe_desert_lot1a/b.png`.
- **Lot 2, Arbre aux Rubans** (`steppe_desert_geants.py`, modèle `arbre_aux_rubans` + LOD1).
  Aperçus `steppe_desert_rubans.png` et `_pied.png`.

## En cours / reste
Lot 3 Ceiba-Mère (script écrit, pas encore vérifié), lot 4 Toits de Verre et Caravane figée,
lot 5 moulins, digue, pont du Couchant, lot 6 deux planches d'ensemble.

## Commandes
- `sh tools/blender/file4.sh art/blender/carte/steppe_desert_veg.py -- [--only nom] [--no-render]`
- `sh tools/blender/file4.sh art/blender/carte/steppe_desert_geants.py -- [--only rubans|ceiba]`
- `python3 art/blender/carte/steppe_desert_controle.py` (relit tous les GLB)

## Branchement
Aucun code à brancher : GLB et `art/export/carte/steppe_desert/manifeste.json`.
`Glass` = verre ou eau (transparence à régler), `Glow` = Neon.

## Non vérifié
Rien n'a été importé ni essayé dans Roblox Studio (collisions, taille des MeshPart, double face).
