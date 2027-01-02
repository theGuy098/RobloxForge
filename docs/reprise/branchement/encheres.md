# Hôtel des ventes aux enchères (inventaire/systemes n° 23) : branchement

Drapeau `encheres`, éteint. Éteint : le service ne démarre pas, aucun remote, aucun champ neuf.
Neufs : `logic/Encheres`, `services/EnchereService`, `ui/pages/EncherePage`, `data/remotes/Encheres`,
`data/textes/Encheres`, `tests/Encheres.spec`, `tools/interface/{scene,controler}_encheres`.
Modifiés : `DataSchema` (champ facultatif `encheres`), `logic/Courrier` (`encheresFinies`, dépôt à récupérer),
`CourrierPage` et `textes/Courrier` (lieu « encheres »), `tests/ProfilChampsNeufs` (sixième champ).

## Pourquoi pas `logic/Auction`
`Auction` vend à prix fixe, à l'unité, sans mise ni fin avec gagnant. Il n'est pas touché (ses tests restent).
`Encheres` reprend le mécanisme prouvé des contrats (document par ville, opérations numérotées, `NomMagasin`).

## Règles (chiffres INVENTÉS, dans `Encheres.rules`)
- Lot entier : matériau, consommable (999 au plus), objet ou livre (à l'unité). Durée 12 h, 24 h ou 48 h.
- Frais et taxe : ceux du marché (`MarketData.rates`, VIP compris). Les frais sont perdus, même si rien ne se vend.
- Mise : au moins la mise de départ, puis +5 %. La somme est bloquée ; le dépassé est remboursé aussitôt.
- Une mise ne se retire pas. Le vendeur ne peut retirer son lot que sans mise. Pas de mise sur son propre lot.
- Mise dans les 5 dernières minutes : la fin recule à 5 minutes.
- Par ville : 5 lots par vendeur, 10 lots menés par joueur, 100 lots en tout.
- Vendeur ou gagnant absent : l'argent et l'objet attendent dans le document, puis au dépôt « À récupérer ».
- Aucun hasard, aucun Robux.

## Lignes à ajouter (pilote)
- `ServerConfig.features` : `encheres = false,`
- `RemoteDefinitionsExtra` : `require("./remotes/Encheres") :: any,` (sans elle, `WiringStatic` échoue).
- `StringsExtra.packs` : `Encheres = optional("Encheres", "encheres"),`
- `init.server.lua` : `startFeature("encheres", "EnchereService", function() return require(script.services.EnchereService) end)`
- `Hud.OPTIONAL_PAGES` : `{ flag = "encheres", name = "EncherePage", load = function() return require(script.Parent.pages.EncherePage) end },`
- `FeatureFlags.spec.lua` : `"encheres"` dans les deux listes.
- Aucune entrée de menu : la page s'ouvre par l'invite « Enchères » posée en ville (ou depuis le Courrier).

Tests : `lune run tools/lune/run_tests --seulement Encheres Courrier ProfilChampsNeufs TextesEnDur WiringStatic`
Page : `lune run tools/interface/controler_encheres 640x360 fr`

## Vérifié ici
13 tests : séquestre, remboursement, fin, opération rejouée, coupure avant et après l'écriture, serveur coupé avant
de régler, deux serveurs, vendeur et gagnant absents, simulation de 600 actions avec coupures (écus et fer conservés).
Page dessinée hors Roblox à 640x360 en français : 0 faute.

## Non prouvé et à regarder
- Jamais vu dans Studio, ni vrai DataStore, ni deux vrais serveurs. Autres tailles et anglais : non contrôlés.
- L'invite est posée à 9 studs du coffre (axe z) : vérifier qu'elle ne tombe pas dans un mur, ville par ville.
- Un lot fini n'est réglé qu'au prochain passage (vendeur, gagnant ou autre mise) : pas d'horloge côté serveur.
- Deux comptes complices peuvent se passer des écus par une enchère (comme par un échange) ; la taxe en retient une part.
- Les dettes d'absents restent dans le document de la ville (limite Roblox 4 Mo) : à surveiller si le jeu grandit.
