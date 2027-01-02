# Chefs-d'œuvre de forge, sans pari (inventaire/systemes n° 17) : branchement

Drapeau `chefsOeuvre`, éteint. Éteint : aucun service, aucun remote, aucun champ neuf.
Neufs : `data/ChefOeuvreData`, `logic/ChefOeuvre`, `services/ChefOeuvreService`, `ui/pages/ChefOeuvrePage`,
`data/remotes/ChefsOeuvre`, `data/textes/ChefsOeuvre`, `tests/ChefOeuvre.spec`, `tools/interface/{scene,controler}_chefs`.
Modifié : `DataSchema` (`data.chefsOeuvre`, `item.chef`, facultatifs).

## Règles (chiffres INVENTÉS)
Une pièce forgée par soi, de qualité 90 ou plus. Coût certain : 3 000 écus et 5 matériaux épiques ou légendaires.
Elle reçoit un rang (1er, 2e... chef-d'œuvre de son artisan), scintille en main, le geste « salut de l'arme » est joué.
Aucun avantage de force, aucun hasard. La qualité n'existe que sur les pièces forgées à la main (`forgeGestes`).

## Lignes à ajouter (pilote)
- `ServerConfig.features` : `chefsOeuvre = false,`
- `RemoteDefinitionsExtra` : `require("./remotes/ChefsOeuvre") :: any,`
- `StringsExtra.packs` : `ChefsOeuvre = optional("ChefsOeuvre", "chef"),`
- `init.server.lua` : `startFeature("chefsOeuvre", "ChefOeuvreService", function() return require(script.services.ChefOeuvreService) end)`
- `Hud.OPTIONAL_PAGES` : `chefsOeuvre = function() return require(script.Parent.pages.ChefOeuvrePage) end,`
- `MenuEntries` : `{ id = "chefsOeuvre", key = "chef_menu", shortcut = "Unknown", feature = "chefsOeuvre" }` et sa place.
- `FeatureFlags.spec.lua` : `"chefsOeuvre"` dans les deux listes.

## Non prouvé et à décider
- Jamais vu dans Studio (scintillement, geste, page en jeu).
- La signature compare le nom affiché, qui n'est pas unique sur Roblox (sans effet sur la force).
- Rang et série dans la fiche du sac : page unique seulement (`pageUnique`) ; l'ancien sac en icônes ne les dit pas.
  Les autres joueurs ne voient que l'éclat.

## Séries numérotées (guide §8.2, même drapeau)

Les 100 premiers chefs-d'œuvre d'un modèle (`defId`) portent un numéro (`item.serie`, 1 à 100 ; 0 : série complète).
`logic/Series` dans un `UpdateAsync` du magasin `Chefs_series_v1` : unique même entre serveurs, lié à la pièce. En
panne, la pièce est faite et payée une fois, le numéro vient à la prochaine ouverture de la page (même numéro si la
réponse avait seulement été perdue). Rien d'autre à brancher. Non vérifié en Studio.
