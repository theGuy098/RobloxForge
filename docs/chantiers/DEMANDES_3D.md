# Modèles 3D demandés par Studio à Atelier

Règle du créateur, 27 décembre 2026 : quand un modèle 3D manque, **Studio ne le fabrique pas**. Il l'écrit ici, garde un emplacement libre dans le jeu, et passe à autre chose en attendant de le recevoir.

**Studio** : une ligne par modèle ou petite famille, jamais de doublon (chercher d'abord dans `docs/refonte/INVENTAIRE_MODELES.md` et `SUIVI_3D.md`). **Atelier** : passe l'état à `EN COURS`, puis `PRÊT` avec le dossier. Studio passe à `POSÉ`.
Priorité : 1 = bloque une ville ou une quête en cours ; 2 = bientôt utile ; 3 = plus tard.

Exigences communes : niveau de détail final, aucune forme simple ; solide, boîtes de collision au manifeste, portes libres sur 4 × 8 studs ; trois distances pour les grands modèles, SLIM pour les maisons ; matières mates ; faces contrôlées.

| N° | P. | Modèle | Pour quoi, où | Précisions | Demandé par | État |
|---|---|---|---|---|---|---|
| 1 | 1 | Porte sud d'Auréval (bas et haut) | entrée de la capitale, (-850, 1899) | emprises réservées 128 × 63 et 105 × 37 | ville_aureval | EN COURS (Atelier) |
| 2 | 1 | Sapin, épicéa, pin, cèdre : 2 ou 3 formes chacun | Hautépine (874 arbres au plan), Vigile, Montée | niveau des 24 arbres à petites feuilles (`art/blender/vegetation/serie2.py`, `plantes_gen.py`) : cartes de rameaux de 15 à 40 aiguilles ou touffes, vraie écorce, tronc solide, versions moyenne (2 000 triangles) et loin (500) | vegetation | À FAIRE |
| 3 | 1 | Auberge, forge, écurie de Nell, poste d'Ulric | Brèchemoulin | relevés par ta relecture §4 | pose | À FAIRE |
| 4 | 1 | Écurie du passeur, poste de garde | Val d'Aube, (-545, 7045) et (-500, 6775) | ta relecture §1 | pose | À FAIRE |
| 5 | 1 | Douze maisons de port, une vraie criée | Port-de-Mareval | aujourd'hui 8 modèles pour 71 maisons | ville_cote | À FAIRE |
| 6 | 1 | Forge, écurie, hospice, poste de garde, maison d'Oreline | Port-de-Mareval | ta relecture §3 | ville_cote | À FAIRE |
| 7 | 2 | Halle du Grand Marché (Halle des Échos) | Auréval | | ville_aureval | À FAIRE |
| 8 | 2 | Tour de la Guilde, Bibliothèque, cathédrale : extérieurs allégés | Auréval, Montée | 60 000 triangles au plus, version très lointaine | ville_aureval, ville_nord | À FAIRE |
| 9 | 2 | Bords des immeubles `ville_*` à refermer | Auréval | déjà « à corriger » chez toi | ville_aureval | À FAIRE |
| 10 | 2 | Pin maritime, tamaris, oliviers | Mareval, Anse, Corniche | même niveau que la ligne 2 | vegetation | À FAIRE |
| 11 | 2 | Arbres de givre, sapins enneigés | Couronne Blanche | même niveau | vegetation | À FAIRE |
| 12 | 2 | Touffes d'herbe et plantes de pré : 8 à 12 familles | tout le Val d'Aube | brins fins, hauteurs variées, fleurs ; carreaux de 8 studs, 250 à 1 300 triangles, 4 os de vent (V1 à V4) si possible ; essai de départ : `art/export/vegetation/herbe.glb` | vegetation | À FAIRE |
| 13 | 2 | Galets, cailloux enfoncés, plaques, mottes, éclats de falaise, racines | bords des chemins, rives, pied des parois | petites pièces partagées, 50 à 300 triangles, 4 à 6 formes chacune | sols | À FAIRE |
| 14 | 3 | Palmiers, arbres tropicaux, cyprès, acacias | Mer de Sable, Verte Démesure, Steppes | même niveau que la ligne 2 | vegetation | À FAIRE |
| 15 | 3 | Buissons au niveau A | partout | les séries `buissons_a/b/c` sont à 7-7,5 : les reprendre plus tard | vegetation | À FAIRE |
