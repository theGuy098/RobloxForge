# Branchement : contrats de la Guilde au-delà du Val d'Aube (agent `contrats_guilde`)

Drapeau `contratsRegions`, éteint (demande `guilde`). 125+ contrats, 9 régions, niveaux 21 à 200. Fichiers neufs : `src/shared/data/contrats/` (Catalogue + 9 régions), `src/shared/logic/ContratsRegions.lua`, `src/shared/data/textes/ContratsRegions.lua`, `tests/ContratsRegions.spec.lua`.

## Lignes à ajouter
1. `ServerConfig.features` : `contratsRegions = false,` ; le nom dans `tests/FeatureFlags.spec.lua`.
2. `StringsExtra.lua`, dans `packs` : `ContratsRegions = optional("ContratsRegions", "contratsRegions"),`
3. `GuildeService.lua`, après les `require` :
```lua
local ServerConfig = require(Shared.data.ServerConfig)
if (ServerConfig.features :: any).contratsRegions == true then
	(require(Shared.logic.ContratsRegions) :: any).installer(Contrats, function(drapeau: string)
		return (ServerConfig.features :: any)[drapeau] == true
	end)
end
```
`tests/GuildeService.spec.lua` charge ce service avec un faux `require` : le relancer après l'ajout.

## Ce qu'il faut allumer avec
Un contrat n'est proposé que si on peut le finir : lieux `terrainContinent` ; chasse dehors `monstresVal` + `repairesSylve` / `repairesCote` ; récolte `recolte` + `repairesSylve` / `repairesCote` / `recolteRegions` ; donjons `dungeons` (+ `donjonsChapitres` / `donjonsFin`). Sinon, les contrats des paliers 2 et 3 du Val prennent la place.
Steppes et au-delà n'ont aucun monstre dehors : leur chasse se fait en donjon. « Boss » = finir le donjon (aucun fait « boss de donjon » n'est émis).

## Tests
`lune run tools/lune/run_tests Contrats` (23), puis `--seulement StringsExtra`, `FeatureFlags`, `GuildeService`.

## Studio / non testé
Rien vu dans Studio : arrivée détectée à chaque lieu (`ct_*`), sol praticable sur le trajet (seuls les lieux sont contrôlés au sec, à vol d'oiseau), lisibilité de la page. Gain à l'heure simulé sans trajet ni mort, donjon compté 20 min. Onglet Artisanat : seuls les contrats du Val.
