# Chantier couronne_confins (3D : Couronne Blanche et Confins Brisés)

## Commandes
```sh
sh tools/blender/file4.sh art/blender/carte/couronne_confins.py -- --lot vigile   # export + planche
#   options : --only a,b  --no-render  --vue nom  --interieur nom  --oeil nom (hauteur de joueur)
python3 art/blender/carte/couronne_confins_controle.py                            # relecture GLB + marche
```
Sources : `art/blender/carte/couronne_confins{,_lib,_rendu,_controle,_vigile,...}.py`.
Sorties : `art/export/carte/couronne_confins/` (GLB, LOD1, `manifeste.json`), planches `art/preview/carte/couronne_confins_<lot>.png`.

## Lot 1 : Vigile-sur-Neige (livré, 13 modèles)
- 7 maisons, sept plans et toits différents : `foyer` (lucarnes, porche, **intérieur**), `tisserande` (encorbellement,
  colombage, pignon peint, **intérieur**), `tourelle` (tour d'angle à toit conique), `croupe` (quatre pans, trois lucarnes),
  `en_l` (plan en L, pignon peint), `caves` (perchée, cave voûtée, escalier extérieur), `doyenne` (encorbellement,
  balcon, croupe). Pierre et volets différents pour chacune.
- `vigile_maison_soins_lunne` (cinq lits, apothicairerie), `vigile_poste_veilleurs` (corps de garde et tour à cloche),
  `vigile_bains_vapeur` (deux bassins), galerie couverte : `droite`, `angle`, `escalier` (grille de 16).
- Contrôle : 13 modèles, 16,2 Mo, 0 erreur (pièces, triangles, taille, poids, porte franchissable et PNJ, feux,
  bains, lits atteignables, par remplissage sur les collisions du manifeste).

## Lot 2 : Montée des Pèlerins (livré, 11 modèles)
`montee_refuge_trois_feux` (trois âtres, chalits, enclume dehors), `montee_chapelle_col`, escaliers `volee`/`palier`/`virage`
(rampes de collision), chaussures `adultes`/`jeunes`/`enfants`, trois mâts à cloches.

## Contrôle et trois distances (lots 1 et 2)
- `_LOD1` environ 30 %, `_LOD2` environ 5 % (enveloppes fermées des plus gros volumes, lumières comprises).
- `tools/blender/controle_studio.py -- couronne_confins` : 0 modèle en erreur (complet, LOD1, LOD2).
- `couronne_confins_controle.py` : 24 modèles, 0 erreur (poids, budgets, marche).

## Format
- Origine au centre de la base, façade vers -Y (repère Blender). Roblox : `(x, z, -y)`.
- Pièces (6 au plus) : `Stone`, `Wood`, `Trim` (ardoise, fer), `Snow`, `Accent`, `Glow` (Neon), `Glass` (eau des bains).
  Couleurs par modèle dans `couleurs_defaut`.
- Manifeste : `porte`, `collisions` (boîtes `centre`/`taille`/`rot_z` ; `type = "rampe"` monte vers +Y local),
  `points` (`feu`, `lumiere`, `fumee`, `vapeur`, `bain`, `pnj`, `patient`, `cloche`).

## Branchement (session principale)
Rien à ajouter au code Luau : ce sont des modèles à importer (réimport sans fusion des meshes), puis à poser avec leurs
collisions et leurs points lus dans le manifeste. Mettre `Glow` en Neon, `Glass` en eau translucide, `CanCollide` faux sur
les MeshPart.

## Non vérifié
Rien n'a été importé dans Roblox Studio : échelle, matières, éclairage, collisions réelles et performances restent à juger
en jeu. La marche est simulée à partir des boîtes du manifeste, pas avec la physique Roblox. Les étages ne sont pas
visitables (seul le rez-de-chaussée des maisons meublées l'est).

## Reste
En pause (priorité Brèchemoulin) : lot 3 fonderie de givre et Escalier des Nuages, lot 4 Dernier-Feu, lot 5 Village arrêté et
Enclume Fendue, lot 6 planches d'ensemble.
