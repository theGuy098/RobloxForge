# Marché des informations (FEUILLE DE ROUTE 4.5) — drapeau `marcheInfos`, éteint

Un informateur (petit personnage encapuchonné, près du coffre de chaque ville) vend des renseignements vrais,
vérifiés au moment de l'achat, et rachète ce que le joueur a vu lui-même. Éteint : le service ne fait rien
et la page n'est pas chargée.

## Lignes du pilote
- `ServerConfig.lua`, `features` : `marcheInfos = false,` (+ les deux listes de `FeatureFlags.spec.lua`).
- `init.server.lua` : `startFeature("marcheInfos", "MarcheInfosService", function() return require(script.services.MarcheInfosService) end)` (après les services `worldEvents` et `rifts`).
- `RemoteDefinitionsExtra.lua` : `require("./remotes/MarcheInfos") :: any,`
- `StringsExtra.lua`, `packs` : `MarcheInfos = optional("MarcheInfos", "marcheInfos"),`
- `client/ui/Hud.lua`, `PLACE_PAGES` : `{ flag = "marcheInfos", name = "InformateurPage", load = function() return require(script.Parent.pages.InformateurPage) end },`
- `DataSchema.lua` (`sauvegarde`) : champ facultatif `marcheInfos = { jour, achats, gains, infos, vus, vendus }`. Un champ abîmé est refusé sans être réécrit.

## Règles (chiffres inventés, à régler : `data/MarcheInfosData`)
| Renseignement | Prix | Durée | Demande le drapeau |
|---|---|---|---|
| Grand monstre dehors, ou son retour | 60 | jusqu'à la fin ou au retour | `worldEvents` |
| Direction du lieu non trouvé le plus proche | 40 | 1 h | `decouvertes` |
| Matière demandée et non vendue dans cette ville | 30 | 30 min | aucun |
| Route menacée (faille, sinon tempête de sable) | 25 | celle du danger | `rifts` ou `hazards` |

- Rien à dire : rien n'est payé. Un seul renseignement valide par genre, 8 achats par jour (jour UTC).
- Rachat : faille vue de près (40, dans les 24 h), lieu trouvé (15, une fois pour toujours) ; 100 écus par jour.
- Aucun hasard, aucun Robux, aucune position de joueur, rien de l'histoire. La matière est la somme anonyme des
  demandes que le marché montre déjà (`MarketService.shortage`, ajouté ; `WorldEventService.lastKill`, ajouté).

## Choix à dire au créateur
- « Revendre ce qu'on a vu » = le raconter à un informateur, pas le vendre à un autre joueur.
- Le grand monstre n'est pas racheté comme témoignage (il n'a pas de corps posé dans le monde à ce jour).
- La vente du grand monstre suit le planning des annonces ; son corps est posé par `bossDeMonde` (note boss_de_monde.md).

## Vérifications
`lune run tools/lune/run_tests MarcheInfos` (9/9) ; `controler_informateur 640x360 fr|en` (0 faute).
Avant branchement, `RemotesCroises` et `WiringStatic` signalent les deux remotes : normal.

## À regarder dans Studio, non testé
Hauteur et place de l'informateur dans les 14 villes (il peut gêner un meuble ou un bâtiment), invite près du
coffre, achat, faille vue puis revendue. Rien n'a été vu dans Studio ; prix non équilibrés.

## Fichiers
`shared/data/MarcheInfosData`, `shared/logic/MarcheInfos`, `shared/data/textes/MarcheInfos`,
`shared/data/remotes/MarcheInfos`, `server/services/MarcheInfosService`, `client/ui/pages/InformateurPage`,
`tests/MarcheInfos.spec`, `tools/interface/{controler,scene}_informateur.luau`.
