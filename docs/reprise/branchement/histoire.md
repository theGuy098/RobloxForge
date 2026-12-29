# Histoire : prologue et chapitres finissables (drapeau `histoireSecours`, éteint)

## Branchement (pilote)
- `ServerConfig.lua`, dans `features` : `histoireSecours = false, -- l'histoire ne bloque jamais (StoryFlow.readiness) : à voir en Studio`
- `ServerConfig.lua`, profil `tranche`, dans `features` : `"histoireSecours",` (et `val_daube` si le créateur le veut).
- Rien d'autre : aucun remote, aucun texte.
- Les noms lus : `monstresVal`, `dungeons`, `forgeGestes`, `recolte`, `cuisine` ; services `ForgeService`, `GatherService`, `CraftingService`, `ClassService`.
- N'allumer `cuisine` que si `RepasService` est bien lancé : l'histoire ne valide alors plus au simple toucher.

## Ce que fait le drapeau
- Système absent : remplaçant, sinon étape sautée. Compteur d'une vieille sauvegarde ramené dans les bornes.
- `monstresVal` éteint : plus de verrou de niveau (rien à chasser).
- Habitants de Brèchemoulin et Hautépine placés au poste du récit (ils restaient aux coordonnées de l'ancienne carte).
- `habitantsVal` éteint : l'histoire ouvre elle-même les personnages du village (`openValDAube`).
- Entrée de donjon sans terrain : la provisoire. Arrivée à Hautépine signalée à sa nouvelle place.
- Flèche : toujours un endroit (bête la plus proche pour chasser ou monter de niveau).

## Tests
`lune run tools/lune/run_tests --seulement HistoireSecours` (aussi StoryFlow, HistoireSimulation, Chapitre2, Chapitre3).

## À regarder dans Studio (profil `tranche`)
Haldren et les habitants présents ; flèche à chaque étape du prologue ; sol à Brèchemoulin, sur la route et à Hautépine
(profil sans `terrainContinent`) ; boule à toucher au chaudron, aux toits, à l'entrée de la cave.

## Non prouvé ou manquant
- Rien joué dans Studio. Les services Roblox (StoryService) ne sont vérifiés que par les types et Selene.
- Tour de Haute-Garde et moulin : bâtiment non posé par le village ; le point retombe au sol à (-3190, 3190).
- Donjon `marais_des_noyes` : DungeonService ne l'ouvre pas, une chasse le remplace.
- Niveaux : avec les monstres, il faut monter jusqu'à 17 (prologue) au Val d'Aube ; équilibre à jouer.
- Les textes des étapes et des scènes ne changent pas quand une étape est remplacée ou sautée.
