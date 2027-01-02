# Petits lieux le long des routes (préfixe lieu_)

But : jamais plus d'une minute de marche (960 studs) sans rien à voir. `python3 tools/carte/lieux.py` (après `routes.py`) : **0 trou, 0 faute** le 2 janvier 2027. Rien n'a été vu dans Studio : sol et emprises sont calculés.

Comptent comme « à voir » : villes (leur rayon), haltes et ponts des scripts `rte_`, entrées de donjon (agent `ent_`) à moins de 250 studs, lieux posés ici à moins de 220 studs. Bornes et panneaux ne comptent pas.

## Ce qui est prêt
- Les 65 lieux de `data/DecouvertesData` (non modifié) : une mise en scène d'après leur texte, le point du lieu reste libre. Un petit objet omis faute de place.
- 241 lieux ajoutés le long des routes, choisis par région : campements, sanctuaires, ruines, pierres, belvédères, épaves, fermes, champs. Les trous allaient jusqu'à 4 028 studs ; le pire est maintenant de 952. Détail par route : `docs/plans_lieux/trous.json`.
- 919 poses, 95 modèles du dépôt. Lieu le plus lourd : 23 700 triangles ; au plus 49 100 à moins de 768 studs.
- Images : `art/preview/carte/lieu_carte.png`, `lieu_planche_routes.png`, `lieu_planche_trouvailles.png` (vues de dessus, pas des rendus).

## Dans Studio
1. Le terrain doit être écrit à chaque endroit ; une pose sans terrain est sautée et comptée (« en attente de terrain »), relancer plus tard. On ne creuse jamais.
2. Poser les routes d'abord (`rte_`).
3. `python3 tools/carte/lieu_lots.py tous` ; envoyer `art/export/envoi/pose/lieu_*_maillages.glb` (8 fichiers), `lots_village.py noter`, relancer, envoyer `lieu_1` à `lieu_8`, puis la Fabrique avec `bib = "ModelesLieux"`.
4. Coller `docs/plans_lieux/<groupe>/poser.luau` (`lieu_<route>` ou `lieu_trouvailles_<région>`) ; relancer tant qu'il répond « à suivre ». Annuler : `VIDER = true`.

## À brancher (pour le pilote)
Les coffres, habitants, foyers et récoltes sont du **décor**. Chaque lieu a un repère invisible `Carte.Lieux.<groupe>.Reperes.lieu_<id>` avec les attributs `Genre` et `Raison` (feu, coffre, vue, récolte, habitant) : aucun service ne les lit encore. La vue et les lieux à découvrir marchent sans branchement.

## À regarder dans Studio
- Beaucoup de rochers, ruines, épaves et décors n'ont pas de collision livrée : on les traverse.
- En pente, les roches et ruines s'enfoncent un peu dans le sol ; vérifier qu'aucune ne flotte.
- Des lieux sont réduits à une ou deux pièces sur les versants raides (montée des pèlerins surtout).
- Les lieux nommés de `carte_orrevane.json` (42) et les entrées de donjons sont évités, pas construits ici.
