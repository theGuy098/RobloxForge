# Croquevase (Basses-Fanges) : modèles 3D

## Livré (20 GLB principaux, `art/export/carte/croquevase/`, `manifeste.json`)
- Lot 1, maisons : `croquevase_maison_` `barque`, `vannier`, `anguilles`, `double`, `haute`, `pilotis` ;
  `barque` et `vannier` visitables, avec `_interieur`. LOD1 et LOD2.
- Lot 2, lieux : `auberge_croquevase`, `embarcadere_passeur`, `forge_croquevase`, `halle_aux_remedes`,
  `maison_sans_pont`, `officine_ysme`, `poste_de_la_levee`, `tour_aux_roseaux`. LOD1 seulement.
  Intérieurs séparés : auberge, forge, officine, poste. Halle et embarcadère sont ouverts.
- Planches : `art/preview/carte/croquevase_lot1.png`, `croquevase_lot2.png`.

## Pose
- z = 0 est le niveau `sol` du lot ; sur l'eau, la surface est à z = -3, les pieux descendent à -9.
- Façade vers -Y (GLB : Y haut, façade vers +Z). `_interieur` : même origine que le bâtiment.
- Portes : vantail séparé `_porte.glb` (et `_porte2`), au pivot donné par `portes` au manifeste.
- Collisions, points, lumières : au manifeste, `rot_z` en degrés.
- Plancher de verre de l'auberge : pièce `VerreSol`, clé `transparence` = 0,6. Clé propre à ce domaine,
  à vérifier dans le chargeur.
- Embarcadère : points `eau_barque_1` et `eau_barque_2` pour les barques de `art/export/carte/navires`
  (aucune barque n'est refaite ici).

## Refaire
    sh tools/blender/file4.sh art/blender/carte/croquevase_lot1.py --      (puis lot2)
    sh tools/blender/file4.sh art/blender/carte/croquevase_lot1.py -- --planche
    sh tools/blender/file4.sh tools/blender/controle_studio.py -- croquevase
    python3 tools/verifier_faces.py --sans-dessous --seuil 3 art/export/carte/croquevase/*.glb
Code commun : `art/blender/carte/croquevase_outils.py`. Options `--only`, `--vues`, `--angles`.

## Contrôles faits (hors Studio)
- `controle_studio.py` : 0 modèle en erreur. `verifier_faces.py` : 0 objet au-dessus de 3 %.
- Essai de marche simulé sur les collisions (embrasures et points atteints) : 14 modèles sur 14, dont
  le sommet de la tour.
- Emprises du plan : aucune alerte au lanceur. Pièces : 10 000 triangles au plus.

## Réserves
- Rien n'a tourné dans Roblox Studio : import, matières, néons, verre, escalier de la tour à essayer.
- Au-dessus de 1,5 Mo : `halle_aux_remedes` (1,9 Mo) et `auberge_croquevase` (1,6 Mo). Total 20 Mo.
- Collisions en boîtes : la marge « invisible » mesurée monte à environ 16 % (officine).
- Intérieurs sombres dans les rendus : prévoir les lumières du manifeste en jeu.

## Lot 3 (priorités 2 et 3) : `croquevase_lot3.py`, planche `croquevase_lot3.png`
- Maisons (LOD1 et LOD2, façades fermées) : souche, champignon, alambic, équerre, penchée, tourbier, galerie,
  noyée ; dépendances `croquevase_hangar_barque` et `croquevase_sechoir` ; lieu `maison_des_draps` + `_interieur`.
- Refaire : `sh tools/blender/file4.sh art/blender/carte/croquevase_lot3.py --` (puis `-- --planche`).
- Contrôles hors Studio : 0 en erreur, 0 face au-dessus de 3 %, portes atteintes à pied, salle des lits parcourue.
- Réserves : le toit aux draps n'est pas un point de jeu (échelle à essayer en jeu) ; la serre de l'alambic est
  opaque ; sous le chaume du tourbier et le toit de la souche, les boîtes s'écartent du maillage (13 à 21 %).
