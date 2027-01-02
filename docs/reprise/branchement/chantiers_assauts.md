# Branchement : grands chantiers et villes attaquées

Drapeaux existants `worldState`, `chantiers`, `cityAttacks`, laissés éteints. Serveur : **rien à ajouter** (`init.server.lua` démarre déjà les deux services ; `CityAttackService` charge lui-même `AssautMonstres`). Remotes : déjà inscrits.

## À ajouter par le pilote
- `src/shared/data/StringsExtra.lua`, dans `packs` (require direct, pas `optional` : les deux drapeaux s'en servent) : `Chantier = require("./textes/Chantier"),`
- `src/client/init.client.lua`, à côté de `WorldEventBanner` (après le HUD, la page s'inscrit sur son écran) :
```lua
if ServerConfig.features.worldState then
	startOptional("chantiers", "ChantierController", function()
		return require(script.controllers.ChantierController)
	end)
	startOptional("cityAttacks", "AssautBanniere", function()
		return require(script.ui.AssautBanniere)
	end)
end
```
- Conseillé, `src/shared/logic/HudLayout.lua` : mettre `"AssautVisible"` dans `BANNER_ATTRIBUTES` après `"BossBarVisible"`, pour que butin, saison et conseils lui laissent la place.
- `ServerConfig.lua` : les commentaires « pas encore d'écran » et « sans monstres d'assaut » sont dépassés.

## Tests
`lune run tools/lune/run_tests --seulement AssautVagues` (6), `ChantierPage` (4), `Chantier` (6), `CityAttack` (6).

## À regarder dans Studio
- Chantier : invite « Voir le chantier » sur le site et au centre des villes ; deux appuis pour donner ; prendre une caisse en ville, la livrer.
- Assaut : bannière, porte annoncée, 3 vagues, monstres retirés à la fin ou quand la porte tombe, récompenses.

## Non prouvé, limites
- Services, invites et monstres jamais lancés dans Roblox (types vérifiés, règles testées). Page et bannière : faux Roblox seulement, 0 faute.
- Les monstres attendent devant la porte (hors des murs) ; ils ne marchent pas sur la ville. La porte perd sa vie par les points de la bataille.
- Espèces : modèles prêts de la région, sinon celles du Val d'Aube.
- Les étapes d'un chantier se voient dans la page seulement : aucun modèle 3D des paliers.
- Don : compté une fois ; un serveur tué brutalement avant l'écriture (15 à 60 s) perd le compte des derniers dons.
- Données à revoir : aucun matériau ne commence par `metal_` (le métal n'accepte que `minerai_`) ; les plats de `CookingData` n'ont pas de nom anglais.
