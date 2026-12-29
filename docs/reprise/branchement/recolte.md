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

## `recolte`
Gisements autour du joueur, plus 4 filons posés à 250-350 studs de la place (le premier tiré au sort était à 1 200). Le serveur vérifie distance, durée minimale, cadence et plafonds ; aucun écu ; `resourceGathered` part vers les quêtes. Jamais avec `GatherService`. Les plafonds survivent à une reconnexion sur le même serveur. `champi_pleurote` ajouté aux champignons (sinon 4 plats impossibles). Tutoriel : « récolter », « butin » (`monstresVal`) et « parler à Haldren » (`habitantsVal`) ne sont demandés que si leur drapeau est allumé.
Studio : gisements posés au sol (ni flottants ni enterrés), surtout les 4 filons ; la jauge au doigt ; l'outil en main.

## `peche`
Bouton « Pêcher » près de l'eau (touche L), un lancer, ferrer, maintenir. S'éloigner de 8 studs lâche la ligne.
Studio : le terrain a-t-il de l'eau là où la carte en met (la rivière la plus proche est à 340 studs) ; le bouton ne chevauche pas la barre de compétences.

## `cuisine`
6 lieux (table et foyer : place, auberge, halle). Sans partie étiquetée `TableRepas` / `FeuCuisine`, le serveur pose un repère invisible avec son invite (touche U). La soupe du panier ne demande aucun ingrédient.

**Pilote : `cuisine` peut être allumé dans le profil `tranche`** (testé hors Studio seulement). Ajouter `"cuisine",` près de `recolte` et `peche` dans `ServerConfig.profiles.tranche`, et corriger le commentaire du drapeau (« seul le bonus de force agit » n'est plus vrai).

Effets annoncés par la page, tous branchés (attribut posé par le serveur seul, perdu au départ, gardé à la réapparition, un nouveau repas remplace l'ancien) :

| Page | Attribut | Lu par |
|---|---|---|
| Dégâts + (viande, poivre) | `RepasForce` | `ProgressionService.damageOf` |
| Coups reçus - (légumes, sel) | `RepasEndurance` | `CombatService.hitPlayer` |
| Expérience des monstres + (farine, miel) | `RepasEsprit` | `ProgressionService.rewardKill` |
| Vie rendue toutes les 5 s (poisson, remplace « Agilité ») | `RepasRegeneration` | `RepasService` |
| Manger rend toute la vie | aucun | `RepasService` |

Non annoncé et non branché : les états « régénération » (herbe) et « protection » (champignon) de `CuisineData`. La vitesse n'est pas possible sans toucher à `MovementController`.

Premier plat au Val d'Aube : la soupe (poireau, navet, mélisse, touche « nature ») se récolte au niveau 1. Viande de lapin, sel, miel et poivre ne se récoltent pas au Val. Les plats de poisson demandent le métier au niveau 2.

Règles ajoutées : trois plats prêts au plus (le 4e est refusé, rien n'est perdu) ; des ingrédients proposés à un échange ne se cuisent pas. **Les plats prêts sont perdus au départ du joueur** (mémoire du serveur, aucun champ du profil ne s'y prête : il en faudrait un dans `DataSchema`), alors que les ingrédients sont déjà dépensés.

Noms des 30 grillades : déjà corrects dans `gen_recipes.py` et les catalogues (regénération identique après `stylua`), un test les surveille. Les fichiers 3D de `nouveautés à intégrer` gardent l'ancien accord, non affiché.

Studio : les repères sont invisibles, voir si une marmite et une table sont là (sinon demande de modèles) ; s'asseoir à table ; la ligne d'effets sur téléphone.

## `fauneAmbiance`
Client seul, au plus quelques groupes, 3 animés. Modèles pris dans `ReplicatedStorage.MonsterVisuals` (`tools/studio/installer_faune.luau`) ; sans eux, des boîtes et des boules : vérifier avant d'allumer.

## Non testé
Rien vu dans Studio : interfaces, contrôleurs client, hauteurs sur le vrai terrain, faune. `gestesVie` : voir `docs/animations/gestes_vie_branchement.md` §4 et §5 (non branché ici).
