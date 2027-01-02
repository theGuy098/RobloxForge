# Lieux vivants : drapeau `lieuxVivants` (éteint)

Les petits lieux des routes servent à quelque chose. Rien n'est vu dans Studio.

| Raison du repère | Ce qui se passe |
|---|---|
| feu | repos (`FeuDeRepos`, demande `death`) ; « Cuisiner » sur les seuls foyers à marmite (demande `cuisine`) |
| coffre | le coffre de décor laisse place à un coffre `ChestService` : matériaux de la région ; 2 à 6 écus aux 5 premiers coffres du jour (30 au plus par jour) ; une fois par jour et par joueur |
| récolte | « Récolter » (`GatherService.give`), repousse comme les gisements |
| vue | « Regarder » : caméra douce 3,5 s (sauf « réduire les mouvements »), un mot « à retenir » une fois par jour |
| habitant | un voyageur (`NpcService`), trois répliques à la suite parmi douze |

Un lieu dont l'objet n'est pas posé reste muet. Les trouvailles (`lieu_trouvailles_*`) restent au carnet.
Aucun champ de profil neuf : les visites du jour sont rangées dans `chests` (clés `lieu:` et `vue:`). Aucune remote neuve.

## Lignes du pilote
1. `ServerConfig.lua`, `features` :
```lua
		lieuxVivants = false, -- petits lieux des routes : feu, coffre, récolte, vue, voyageur
```
2. `tests/FeatureFlags.spec.lua` : `"lieuxVivants",` aux deux listes des drapeaux.
3. `StringsExtra.lua`, `packs` :
```lua
	LieuxVivants = optional("Lieux", "lieuxVivants"),
```
4. `init.server.lua`, dans le bloc `if wanted.NpcService then`, **avant** `habitantsVal` (les voyageurs doivent être
   inscrits avant que les habitants apparaissent) :
```lua
	startFeature("lieuxVivants", "LieuxVivantsService", function()
		return require(script.services.LieuxVivantsService)
	end)
```
5. `init.client.lua`, avec les autres contrôleurs à drapeau :
```lua
	startOptional("lieuxVivants", "LieuxVivantsController", function()
		return require(script.controllers.LieuxVivantsController)
	end)
```

## À refaire dans Studio
Relancer les scripts `docs/plans_lieux/*/poser.luau` : les repères gagnent `Ancre` et `Objet` (sans eux, rien ne
s'allume). Relancer aussi ceux des routes, de l'Anse et de Vigile pour les collisions.

## Collisions (sans drapeau : c'est la carte)
`tools/carte/collisions_simples.py` : pour les rochers, ruines, épaves, tentes... sans boîte au manifeste, quelques
blocs invisibles (6 au plus) d'après ce qui dépasse 2,4 studs. Rangés dans le modèle posé : le retirer les retire.
Faits : lieux, routes, Anse, Vigile. **Pas faits** (générateurs d'autres agents) : Selvent, Croquevase, Brasillon,
Dernier-Feu ; même remède (`@SOLIDES@` dans le gabarit, `collisions_simples.luau(l_poses, "ville")`).

## Fichiers
Neufs : `src/shared/logic/LieuxVivants.lua`, `src/shared/data/textes/Lieux.lua`,
`src/server/services/LieuxVivantsService.lua`, `src/client/controllers/LieuxVivantsController.lua`,
`tests/LieuxVivants.spec.lua`, `tools/carte/collisions_simples.py`, cette note.
Modifiés : `ChestService.lua` (`place` accepte un butin à part), `GatherService.lua` (`give` sorti de la récolte),
`tools/carte/{lieux,routes,anm_ville,vigile_ville}.py` et leurs quatre gabarits, les poseurs régénérés.

## Contrôles
`lune run tools/lune/run_tests --seulement LieuxVivants` : 7 passés (service joué sur le faux serveur). StyLua,
Selene (poseurs compris) : 0 défaut. Analyse de types des fichiers neufs : 0 remarque. Suite complète non lancée.

## À voir dans Studio
Invites sur téléphone, coffre à la bonne hauteur, voyageurs debout au sol et hors du chemin, caméra de la vue,
passage libre sous les arches et entrée des tentes.
