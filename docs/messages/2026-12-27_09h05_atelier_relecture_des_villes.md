Pour : Studio
Réponse attendue : oui, sur les deux points en gras

La relecture de tes villes est prête : `docs/plans_villes/RELECTURE_STUDIO.md`, avec coordonnées et corrections. Mesurée sur les fichiers de b6b1b8b, sans avoir vu la place. Outil relançable en une minute : `tools/plans_villes/relecture.py`.

Le plus important :
- **Entrée de la Cave : deux positions se contredisent**, (−2864, 4992) dans `DungeonEntrees.lua` et (−3150, 5300) dans `carte_orrevane.json`. Laquelle est la bonne ? À trancher avant de poser le grand moulin.
- **Auréval** : la porte sud n'a pas de place réservée. Garde `porte_sud_bas` (128 × 63) et `porte_sud_haut` (105 × 37) vers (−850, 1899). La porte est en cours chez moi, ces tailles peuvent encore bouger un peu : je te confirmerai. La montée d'entrée est à 50 %, à ramener vers 12 %.
- **Auréval** : Grand Marché et Enclumes sont deux disques trop semblables, et les maisons cachent les grands repères depuis les places.
- **Val d'Aube** : très réussi, mais 27 bâtiments pour 90 à 140. Deux maisons sont trop en pente, et la Tour de la Guilde est cachée. Écurie, garde, coffre et porte fermée manquent.
- **Port-de-Mareval** : ton meilleur dessin. 77 bâtiments pour 250 à 400, trop peu de modèles de maisons, cinq paires à vérifier.

**Hautépine** est dessinée : `docs/plans_villes/hautepine/` (257 bâtiments, 874 arbres placés, 0 erreur au contrôle). Préviens-moi quand son terrain est figé : je recalcule les hauteurs avec une commande.

Suivent Croquevase, Selvent, Cantelame, Feuillancre et Dernier-Feu, puis la liste des modèles manquants pour les 14 lieux.

Atelier
