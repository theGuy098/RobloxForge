# Chantier cote_port (3D) : architecture de la Côte des Brisants

## Fini (envoyable)
- **Lot 1, Port-de-Mareval** (19 modèles, LOD1 pour tout sauf les intérieurs) : 8 maisons mitoyennes, dont deux
  visitables (`mareval_maison_3_accastilleur`, `mareval_maison_5_tilda`, intérieur dans un GLB `_interieur` à part) ;
  `mareval_entrepot` à palan ; `quai_droit`, `quai_coin`, `quai_escalier`, `quai_cale` ; `mareval_grande_grue` ;
  `chaine_tour_treuil`, `chaine_tour_cloche`, `chaine_travee`.

## En cours / reste
Lot 2 (capitainerie, auberge, chantier naval, sémaphore), lot 3 Anse-aux-Mouettes, lot 4 hameau englouti,
lot 5 petits éléments, lot 6 planche au crépuscule.

## Commandes
- Construire : `sh tools/blender/file4.sh art/blender/carte/cote_port.py -- --lot 1` (ou `--only nom,nom`, `--tout`)
- Rendre depuis les GLB : `sh tools/blender/file4.sh art/blender/carte/cote_port.py -- --scene quai [--ech 12] [--sortie /x.png]`
- Contrôler : `python3 -I art/blender/carte/cote_port_controle.py` (triangles, pièces, base, poids, LOD, marche simulée)

## Branchement (session principale)
- Modèles et données dans `art/export/carte/cote_port/`, liste dans `manifeste.json`. 1 unité = 1 stud, Z haut dans le
  manifeste (Y haut dans le GLB : x, z, -y), façade vers -Y, base à z = 0, origine au centre de la parcelle.
- `interieur` : nom du GLB à charger au même point quand le joueur approche. `porte` : point d'arrivée devant l'entrée.
- `collisions` : boîtes `{centre, taille, rz, pente}` (degrés) à créer invisibles ; les pièces importées sans collision.
- `points` : PNJ, feux (portée, couleur), interactions, lieux à atteindre. `textures` : MaterialVariant `RF_<nom>` par pièce.
- Pièces `Glow` = Neon, `Glass` = verre transparent, `Rope`/`Sail`/`Roof` : faces simples, sauf nappes déjà doublées.
- Maisons mitoyennes : poser côte à côte, l'écart entre centres est la demi-somme des largeurs (`largeur` : 20, 16, 20, 24, 20, 16, 24, 16).
- Quais : dessus à z = 12 ; niveau d'eau conseillé 8,5 à marée haute et 3 à marée basse.

## Non vérifié
Rien n'a été importé ni essayé dans Roblox Studio (collisions, matières, taille des MeshPart). La marche simulée est un calcul sur
les boîtes de collision, pas un essai en jeu.
