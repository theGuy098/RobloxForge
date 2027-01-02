# Chapitre 4 « Le serment du vent » (c4_01 à c4_08, drapeau `chapitre4`, éteint)

Fichiers : `src/server/histoire/Chapitre4.lua`, `tests/Chapitre4.spec.lua`, cette note. Serveur seulement, aucun remote.
**À brancher avant les chapitres 5 à 8** : ils en ont besoin (la Khane, Selvent, l'ordre des niveaux).

## Lignes exactes
`ServerConfig.lua`, `features` (et `"chapitre4"` dans la liste du profil qui doit le jouer, par exemple `tranche`) :
`chapitre4 = false, -- histoire : chapitres 4 à 8 (demande story)`
`tests/FeatureFlags.spec.lua` : ajouter `"chapitre4"`, compte augmenté de un.

`src/server/histoire/Chapitre2Recit.lua` :
- déclarations, sous `local Chapitre3: any` : `local Chapitre4: any` et `local ServerConfig: any`
- branche Roblox : `Chapitre4 = (require :: any)(here.Chapitre4)` et `ServerConfig = (require :: any)(shared.data.ServerConfig)`
- branche Lune : `Chapitre4 = (require :: any)("./Chapitre4")` et `ServerConfig = (require :: any)("../../shared/data/ServerConfig")`
- dans `assemble()`, remplacer la boucle des centres et le `return` final par :
```lua
	local suivants = { Chapitre2, Chapitre3 }
	if ServerConfig.features.chapitre4 == true then
		table.insert(suivants, Chapitre4) -- puis 5, 6, 7, 8 ici, dans cet ordre
	end
	for _, chapitre in suivants do
		for id, centre in chapitre.centres do
			Lieux.centres[id] = centre
		end
	end
	return RecitComplet.complete(Recit.build({ Prologue, Chapitre1, table.unpack(suivants) }))
```
Les notes 5, 7 et 8 ajoutent leur chapitre sans condition : le mettre dans ce bloc (sans le 4, les niveaux sont refusés).
`Suite.lua`, `RecitComplet.lua`, `Drapeaux.lua` : rien à changer.

`tests/HistoireSimulation.spec.lua`, seulement si le drapeau est dans le profil par défaut : ajouter `serment` à
`combinations()` et la nouvelle fin (`c5_01`, `c0,c1,c2,c3,c4`).

## Tests
`lune run tools/lune/run_tests --seulement Chapitre4` : 10 passés (72 parties : 2 serments, 12 classes, sans service,
tout allumé, sans secours). Essai à part : chapitres 0 à 8 assemblés, `StoryFlow.validate` sans défaut, aucun doublon.

## Choix faits
- Mêmes quêtes, niveaux, titres, gestes du squelette et drapeau `serment`. Kourgane : chasse de 14, sinon 3 tambours.
  Forge : sans atelier, un geste à l'enclume. Comme au chapitre 3, ces remplaçants demandent `histoireSecours`.
- Selvent est déclarée par le chapitre (ni `NpcData` ni `ContinentData` ne la connaissent).

## Non prouvé ou manquant
- Rien joué dans Studio (positions d'après le plan de Selvent, vérifiées « au sec » seulement ; hauteurs non vues).
- Texte seul : prix doublés à Selvent, pèlerinage, étage de guilde, monture donnée, voiles qui bougent, danse.
- Niveaux et récompenses jamais équilibrés. Décors et personnages 3D : à envoyer.
