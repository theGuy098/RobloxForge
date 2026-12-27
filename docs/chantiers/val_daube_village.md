# Village du Val d'Aube : lieux, maisons, fête

Modèles : `art/export/carte/val_daube_village/` (GLB, textures, `manifeste.json`).
Code : `art/blender/carte/val_daube_village*.py`. Aperçus : `art/preview/carte/val_daube_village_{lot1,maisons,fete}.png`.
`moulin_brechemoulin` appartient à un autre agent : ses GLB ne sont jamais réexportés ici, seule son entrée du manifeste a été passée en degrés.

## Ce qui existe
- **Lieux** : auberge_lueur (+_salle, +_etage), forge_haldren (+_atelier, +_chambre), halle_marche, tour_cloche, cloche_felee, cloche_refondue.
- **Maisons** : longere et colombage (avec intérieur), equerre, perron, ronde, tisserands, grande_ferme, pigeonnier (sans intérieur, `visitable: false`).
- **Fête** : 4 lanternes du ciel, 2 guirlandes, mât, 5 étals, estrade, banc, table, puits, four à pain.

## Manifeste
Repère Blender (X, Y, Z en haut, façade vers -Y), en studs. **Tous les angles en degrés** (`angles: "degres"`), pente comprise.
- `collisions` : `{centre, taille, rot_z, pente}` ; rotation = Rz(rot_z) x Rx(pente). Boîtes de murs, sols, toits, pignons, souches, poutres, escaliers, gros meubles. Maison sans intérieur : murs pleins.
- `portes` : `{nom, position, largeur, hauteur, vantail, pivot, rot_z, sens, cote, angle_ouvert, ouvrable}`.
  - `vantail` = GLB du battant fermé, origine sur les gonds, au sol. Un même GLB peut servir plusieurs portes.
  - Poser au `pivot`, tourné de `rot_z` ; ouvrir = `rot_z + sens x angle_ouvert` (vue de dessus, sens inverse des aiguilles).
  - `cote` = 1 si le battant fermé part vers +X depuis les gonds, -1 vers -X.
  - `position` = point au sol devant la porte. `ouvrable: false` = porte décorative.
- `points`, `lumieres` : repères de jeu (PNJ, foyer, attaches, enseigne).

Portes particulières : cave du perron et demi-porte d'étable de la longère (fermées, décor) ; grange de la grande ferme (deux grands battants
qui s'ouvrent dehors, renfoncement de 4,5 studs derrière) ; chambre close de la forge.

Versions lointaines : Studio simplifie lui-même (SLIM). Le script n'en fabrique plus sans `--lointain` ; celles des cloches sont retirées.

## Matières
Une matière Roblox par pièce ; les nuances sont dans les couleurs de sommet. Papier, cire et pains : pièce `Papier` (intérieurs) ou `Foliage`
(dehors), en SmoothPlastic sans trame. Lanternes du ciel : le ruban (`AccentB`, couleur du joueur) et le papier (`Papier` éteint, `Glow` allumé) restent à part.

## Refaire
```
sh tools/blender/file4.sh art/blender/carte/val_daube_village.py -- --lot lieux|maisons|fete --no-render
sh tools/blender/file4.sh art/blender/carte/val_daube_village.py -- --only maison_ronde --no-render
sh tools/blender/file4.sh art/blender/carte/val_daube_village.py -- --planche maisons|lieux|fete
```
Contrôles :
```
sh tools/blender/file4.sh tools/blender/controle_studio.py -- val_daube_village
sh tools/blender/file4.sh art/blender/carte/val_daube_village_solide.py -- auberge_lueur --detail
python3 art/blender/carte/val_daube_village_controle.py
```
`solide` mesure la part du maillage sans boîte à moins d'un stud (« traversé »), les murs invisibles, et balaie une embrasure de 4 x 8 dans chaque
porte ouvrable. `controle` vérifie formats, poids, portes, et calcule un parcours à pied de la porte à chaque point de PNJ.

## Limites connues
- Rien n'a été essayé dans Studio par ce chantier : collisions, battants et parcours sont vérifiés par calcul.
- Les modèles posés au sol sont ouverts en dessous (`verifier_faces.py` le signale) : ne pas les surélever.
- Le mât, les cordes, fanions et lanternes n'ont pas de boîtes en hauteur ; `etal_soupe` : la marmite dépasse de sa boîte de comptoir.
- Halle : les deux fermes de bout, qui crevaient le toit, ont été retirées.

- 27/12 : pignons de `maison_longere` menés jusque dans le chaume (trou au pignon -X), GLB réexporté. Image : `art/preview/carte/val_daube_maisons_c_longere_pignons.png`.
  Les LOD1 et LOD2 gardent l'ancien pignon. `verifier_faces --sans-dessous` : 0 objet au-dessus de 0,4 % ; `controle_studio` : 0 erreur.
