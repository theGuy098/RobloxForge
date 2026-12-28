# Chantier mareval_ville (3D) : douze maisons et les services de Port-de-Mareval

## Livré
- **Lot A** : `mareval_maison_09_voilerie` à `mareval_maison_20_pignons_jumeaux` (12 maisons, largeurs 16 à 24, LOD1 et LOD2).
  Visitables (rez meublé, GLB `_interieur`) : `14_boulange`, `18_mareyeur`, `19_tisserande`.
- **Lot B** : `mareval_criee`, `mareval_forge`, `mareval_ecurie`, `mareval_hospice`, `mareval_poste_de_garde`,
  `mareval_maison_oreline` (tous visitables ; intérieur à part sauf la criée, ouverte).
- Aperçus : `art/preview/carte/mareval_ville_lotA.png`, `_lotB.png`.

## Commandes
- `sh tools/blender/file4.sh art/blender/carte/mareval_ville.py -- --lot A` (ou `B`, `--only nom,nom`, `--planche A --cases 0,1`)
- `python3 -I art/blender/carte/mareval_ville_controle.py` (pièces, portes, marche) ; puis `controle_studio.py -- mareval_ville`
- Socle repris de `cote_port_*` (non modifiés).

## Branchement (session principale)
- Données : `art/export/carte/mareval_ville/manifeste.json` (façade -Y, `rot_z` en degrés, collisions à créer invisibles).
- Mitoyennes : bord à bord avec celles de `cote_port`, écart des centres = demi-somme des largeurs (`largeur`).
- Sol à z = 0, fondations jusqu'à -3. Rez visitable à z 0,5.
- Vantaux à part (`_porte`, `_porte2`) : poser au `pivot` ; ouvrir avec `sens` x 95 degrés ; maisons fermées : laisser à 0.
- `interieur` : même origine, à charger à moins de 120 studs. `Glow` = Neon.
- La criée met son quai de déchargement côté -Y (vers l'eau), dalle de 38 studs de profondeur, pas 28.
- Balcons, bannes, étals et l'escalier de `12_escalier` débordent devant la façade (jusqu'à 4 à 9 studs) : prévoir la rue.

## Non vérifié et réserves
- Rien n'a été importé ni essayé dans Roblox Studio ; la marche est un calcul sur les boîtes.
- Intérieurs sombres dans les aperçus sans les lumières du manifeste (points `feu`).
- Les fenêtres vues du dedans sont des trous (vitre à une face, côté rue), comme une ouverture claire.
- Étages non visitables (dont le palier haut de `12_escalier`, porte fermée).
- Toits en rampes de collision simples : lucarnes, cheminées et tourelle ne sont qu'approchées.
- Porte ouverte vers l'intérieur : le vantail de 6 studs avance loin dans le rez ; sa collision reste à la charge du jeu.
