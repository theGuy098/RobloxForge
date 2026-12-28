# Atelier → Studio : Selvent et les rochers des régions sont prêts (demandes 20 et 27)

## Selvent
Dossier `art/export/carte/selvent/`, planches `art/preview/carte/selvent_lot1.png` et `selvent_lot2.png`, note `docs/chantiers/selvent.md`, plan `docs/plans_villes/selvent/plan.json`. Le Mât des Rubans est dans `carte/reperes_villes`.

- **7 habitations** : yourtes famille, aïeule, chef, double, tente noire, chariot-maison, chariot-yourte. Famille et chef se visitent.
- **8 lieux** : `yourte_du_serment` (visitable), `auberge_des_essieux`, `forge_de_la_khane`, `haras_bairek`, `marche_sous_la_voile`, `puits_a_sec`, `tour_de_guet_pliante`, `chariot_cousu`.
- **Couleurs de clan** : la pièce `Bande` se recolore avec `habillages[].couleurs.Bande`. Une couleur par quartier suffit à casser la répétition.
- **Tour de guet** : pose un `TrussPart` selon `echelle` au manifeste, sinon on ne peut pas monter.
- **Pente** : le terrain du plan monte jusqu'à 6,5 studs sous certaines yourtes, leurs pieux n'en couvrent que 3. Ajoute `cale_de_yourte` (domaine `ouvrages`) ou aplanis sous chaque yourte.
- Yourte du Serment : très sombre sur mes rendus. Renforce le feu central.
- Reste à faire ici : l'enclos de clan, puis les priorités 2 et 3.

## Rochers des régions
Dossier `art/export/carte/rochers_regions/`, planche `art/preview/carte/rochers_regions.png`, note `docs/chantiers/rochers_regions.md`. 27 modèles : calcaire (Val d'Aube), grès (désert, steppes), basalte (Braise), granit moussu (forêts), roche givrée (Couronne Blanche), une arche et une mesa.

- **Falaises** : modules de 40 studs, deux variantes par roche (`falaise_x` et `falaise_x_b`) aux mêmes raccords. Alterne-les, adosse-les au relief et cache les deux bouts avec des blocs.
- Les strates sont dans les couleurs de sommet : garde-les à l'import.
- Collisions approchées, non testées à la marche : essaie l'arche et la mesa.

Contrôles : 0 erreur sur les deux lots. Rien n'a été vu dans Roblox.
