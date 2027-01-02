# Entrées des donjons dans le monde (préfixe ent_)

Calculé hors de Studio (`python3 tools/carte/ent_ville.py` : 0 faute). Jamais posé ni vu dans Studio. Aucun terrain modifié. Planches : `art/preview/carte/ent_planche_{1,2}.png` (rendu maison, sol au pas grossier).

## Relevé
| Lieu | Avant | Maintenant | Terre-plein (x, z) | Chemin (studs, route) |
|---|---|---|---|---|
| La Cave qui respire | posée (`cave_entree`, plan de Brèchemoulin) | rien à faire | | |
| Galerie murée | prête (`cruxmont_bouche_mine`, plan de Cruxmont) | rien à faire | | |
| Crypte des Trois Couronnes | cathédrale (`nouveautés à intégrer/batiments/cathedrale`), non posée | c'est elle l'entrée : rien ajouté | | |
| Souterrains de la Sylve | un point | porche de racines | -280, -11304 | 700, gel |
| Galeries du Phare | phare prêt, non posé | phare + arche de falaise | -27242, 3378 | 95, corniche des Brisants |
| Moulins de la Digue (facultatif) | rien | deux vieux moulins + arche | -13372, 16377 | 2 600, sel brûlé |
| Marais des Noyés | rien | côtes de géant | 20578, 19264 | 4 400, roseaux |
| Kourgane du Premier Khan | tertre prêt, non posé | tertre + menhirs | -14479, 1703 | 5 600, ouest |
| Archives Ensablées | sphinge prête, non posée | sphinge + arche et obélisques | 2718, 22120 | 3 600, mirage |
| Col Gelé | rien | arches de glace | 730, -17156 | 120, gel |
| Temple-Colosse | repère prêt, non posé | temple + arche | 22950, -5903 | 2 750, racines |
| Faille d'Ardent | rien (le volcan est dans le relief : ne pas poser `mont_ardent`) | forge de basalte au fond du cratère, fumée | 11010, 5255 | 6 200, braise |
| L'Enclume Fendue | rien | porte fortifiée en ruine | -20468, -19954 | 16 200, ouest |

Boss de monde (`data/boss`, `WorldEventFlow.bosses`) : **aucune position** dans les données, donc rien à poser. À décider avant de leur faire un lieu.

## Poser (Studio, sous verrou)
1. `python3 tools/carte/ent_lots.py tous` a préparé `ent_1` à `ent_5` : envoyer les `_maillages.glb`, `noter`, relancer, envoyer les `.rbxm` (`tools/studio/LISEZMOI_POSE.md`). Fabrique : `bib = "ModelesEntrees"` pour les cinq.
2. Envoyer `art/export/envoi/pose/ent_entrees.rbxm`, puis `require(ent_pose.poser).poser("sylve")` (ou `poser()`). `retirer()` enlève tout et remet les arbres.
3. Le relief de la zone doit être installé avant.

## À brancher (rien touché)
- **Bug** `DungeonLocalHost.lua:1009-1011` : le rayon part de y=900 et ne voit que le terrain. Faille (y 1500) et crypte (y 2000) ne seront jamais trouvées, et les pierres seraient sous la dalle. Partir de 3000 et ajouter `Workspace.Carte.Entrees` au filtre.
- `entree.lieu` (`DungeonEntrees.lua` et plans de `donjons/`) : prendre les points « Terre-plein » ci-dessus (Sylve : le point actuel tombe sur la place de Hautépine).
- Repères de quête trop loin du terre-plein (rayon plus petit que l'écart) : `galeries_du_phare`, `marais_des_noyes`, `kourgane`(`_du_premier_khan`), `archives_ensablees`, `col_gele`, `temple_colosse`, `souterrains_de_la_sylve`.
- Noms sur les panneaux : ceux des textes de donjon, écrits seulement dans `docs/plans_villes/entrees/`.

## Limites
- Chemins très longs (Enclume 16 000 studs) : peut-être préférer un passeur. Pente des chemins retenus : 0,5 au plus (montée sur avancée), sauf la faille, 0,85.
- Grands repères posés sur sol inégal, donc enterrés au centre : sphinge 35 studs, kourgane 26, phare 19. À regarder en image dans Studio.
- Modèles manquants : aucun indispensable. Mieux à terme : moulin de digue en ruine (40 x 40, haut 60), fissure de lave géante pour la Faille (60 x 30, haut 50).
