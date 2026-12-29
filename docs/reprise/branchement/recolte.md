# Branchement : récolte, pêche, cuisine, faune (agent `recolte`)

Essai de bout en bout : `lune run tools/lune/run_tests RecolteServeur` (vrais services, faux serveur).

## Lignes à ajouter (pilote)
- `ServerConfig.features` : `recolte = false, peche = false, cuisine = false, fauneAmbiance = false,` et les quatre noms dans `tests/FeatureFlags.spec.lua`. Pour essayer : les ajouter au profil `tranche` (avec `habitantsVal` et `monstresVal`, déjà là).
- `init.server.lua`, après le bloc `habitantsVal` (avant les joueurs) :
```lua
startFeature("recolte", "GatherRegionService", function()
	return require(script.services.GatherRegionService)
end)
startFeature("peche", "PecheService", function()
	return require(script.services.PecheService)
end)
startFeature("cuisine", "RepasService", function()
	return require(script.services.RepasService)
end)
```
- `init.client.lua`, parmi les `startOptional` (noms différents exprès, `start` ne part qu'une fois) :
```lua
	startOptional("recolte", "RecolteController", function()
		return require(script.controllers.RecolteController)
	end)
	startOptional("peche", "PecheController", function()
		return require(script.controllers.RecolteController)
	end)
	startOptional("fauneAmbiance", "FauneAmbianceController", function()
		return require(script.controllers.FauneAmbianceController)
	end)
```
- `client/ui/Hud.lua`, dans `PLACE_PAGES` (la cuisine part de là, rien dans `init.client`) :
```lua
	{
		flag = "cuisine",
		name = "CuisinePage",
		load = function()
			return require(script.Parent.pages.CuisinePage)
		end,
	},
```
- `StringsExtra.lua`, dans `packs` : `Recolte = require("./textes/Recolte"),` et `Cuisine = require("./textes/Cuisine"),`. Les remotes sont déjà chargés.
- `ProgressionService.damageOf`, un facteur de plus : `* (1 + (tonumber(player:GetAttribute("RepasForce")) or 0))`.

## `recolte`
Gisements autour du joueur, plus 4 filons posés à 250-350 studs de la place (le premier tiré au sort était à 1 200). Le serveur vérifie distance, durée minimale, cadence et plafonds ; aucun écu ; `resourceGathered` part vers les quêtes. Jamais avec `GatherService`. Les plafonds survivent à une reconnexion sur le même serveur. `champi_pleurote` ajouté aux champignons (sinon 4 plats impossibles). Tutoriel : « récolter », « butin » (`monstresVal`) et « parler à Haldren » (`habitantsVal`) ne sont demandés que si leur drapeau est allumé.
Studio : gisements posés au sol (ni flottants ni enterrés), surtout les 4 filons ; la jauge au doigt ; l'outil en main.

## `peche`
Bouton « Pêcher » près de l'eau (touche L), un lancer, ferrer, maintenir. S'éloigner de 8 studs lâche la ligne.
Studio : le terrain a-t-il de l'eau là où la carte en met (la rivière la plus proche est à 340 studs) ; le bouton ne chevauche pas la barre de compétences.

## `cuisine`
6 lieux (table et foyer : place, auberge, halle). Sans partie étiquetée `TableRepas` / `FeuCuisine`, le serveur pose un repère invisible avec son invite (touche U, décalée des points de l'histoire). La soupe du panier à la place ne demande aucun ingrédient. Manger rend toute la vie et pose `RepasForce`, `RepasEndurance`... ; **seul `RepasForce` aura un effet après la ligne ci-dessus, les trois autres n'en ont aucun**, et les effets « régénération » et « protection » des garnitures ne sont pas branchés. La page annonce donc plus que ce qui agit.
Introuvables au Val d'Aube : viande de lapin, sel, miel, poivre (le sel vient du panier, « nature » ne coûte rien).
Studio : les repères sont invisibles, donc voir si une marmite et une table sont bien là (sinon demande de modèles) ; s'asseoir à table.

## `fauneAmbiance`
Client seul, au plus quelques groupes, 3 animés. Modèles pris dans `ReplicatedStorage.MonsterVisuals` (`tools/studio/installer_faune.luau`) ; sans eux, des boîtes et des boules : vérifier avant d'allumer.

## Non testé
Rien vu dans Studio : interfaces, contrôleurs client, hauteurs sur le vrai terrain, faune. `gestesVie` : voir `docs/animations/gestes_vie_branchement.md` §4 et §5 (non branché ici).
