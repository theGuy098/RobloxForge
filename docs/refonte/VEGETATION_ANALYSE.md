# Végétation : analyse avant refonte (VEGETATION.md §7)

23 décembre 2026. Une page : ce qui existe, ce qu'on garde, remplace ou refactorise.

## Chaîne actuelle
`Wind.lua` (direction et force selon l'heure) → utilisé par `Hazard` seulement. `LightingRig.install` pose un `GlobalWind` fixe (7, 0, 3), sans lien avec `Wind`. `PlanVegetation` décide où pousse un arbre, `planter_zone.luau` pose la version lointaine (3 040 arbres au Val d'Aube, étiquette `ArbrePremium`), `ArbresLodController` montre près de la caméra une copie proche ou moyenne prise dans `ReplicatedStorage.ModelesArbres`, `ColorationArbres` et `PalettesArbres` teintent. `VegetationController` fabrique autour du joueur des arbres en boules, des buissons et 4 brins par touffe avec des `Part`, et les balance un par un ; `MapAnimController` possède la boucle unique. L'herbe visible est la décoration du terrain (`GrassLength` 0,7).

## Défauts constatés
1. Trois vents sans rapport : `Wind.lua`, `GlobalWind` fixe, sinus locaux de `VegetationController`.
2. Les 80 arbres premium n'ont aucun os : ils sont immobiles.
3. Herbe : rase, uniforme, sans espèces, sans terre ni transition ; vue de près, une texture.
4. Feuillages : une même case de planche partout, étages en galettes, peu de jeunes pousses.
5. `VegetationController` : boules et cylindres, une pièce par brin, coût par pièce ; style de l'ancien jeu.

| Élément | Décision | Raison |
|---|---|---|
| `Wind.lua` | **garder**, étendre (rafale, calme, vague), fonctions pures | déjà testé, même vent pour tous et pour les règles de jeu |
| `Workspace.GlobalWind` | **piloter** depuis le contrôleur de vent | herbe du terrain, nuages, particules et végétaux d'accord |
| `MapAnimController` (boucle) | **garder** : la seule boucle d'image | pas de système en parallèle |
| `ArbresLod`, `ArbresLodController` | **garder**, brancher les os des copies proches au vent | l'échange par distance marche ; la version loin reste fixe |
| `PlanVegetation`, `planter_zone` | **refactoriser** à l'étape 4 : altitude, pente, eau, sol, voisins, arbustes | même entrée, mêmes données |
| `ColorationArbres`, `PalettesArbres` | **garder** ; ajouter le rôle herbe | un modèle, tous les biomes |
| `arbres_gen.py`, `planche_feuilles.py` | **refactoriser** : squelette, os, jeunes pousses, trouées | chaîne sans Blender, rapide, à graine fixe |
| `VegetationController` | **remplacer** le contenu (herbe et plantes en vraie géométrie), garder `start` et `step` | appelé par `MapAnimController` ; les boules disparaissent |
| Décoration du terrain | **garder** en fond, au-delà des touffes | gratuite, suit `GlobalWind` |
| Buissons `nature_premium` | **remplacer** par deux arbustes pilotes, puis la série | jamais posés, jugés mauvais par leur auteur |
| `PlateauDensity` | **garder** : règle de densité de l'ancien plateau | encore testé |
