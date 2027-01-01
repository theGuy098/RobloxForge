# Branchement : boutiques louées (PD §16.4)

Drapeau `boutiquesLouees` (éteint). Fichiers neufs : `data/BoutiquesData`, `logic/BoutiqueLouee`, `data/remotes/Boutiques`,
`data/textes/Boutiques`, `server/services/BoutiqueLoueeService`, `client/ui/pages/BoutiqueLoueePage`, `tests/BoutiqueLouee.spec`.

## Lignes à ajouter (fichiers réservés)
- `ServerConfig.lua`, `features` : `boutiquesLouees = false,` ; pour l'allumer, l'ajouter à la liste du profil,
  avec `"coffres"` (textes et repères des villes).
- `RemoteDefinitionsExtra.lua`, liste : `require("./remotes/Boutiques") :: any,`
- `StringsExtra.lua`, `packs` : `Boutiques = optional("Boutiques", "boutiquesLouees"),`
- `init.server.lua`, à côté de `guilde` :
  `startFeature("boutiquesLouees", "BoutiqueLoueeService", function() return require(script.services.BoutiqueLoueeService) end)`
- `client/ui/Hud.lua`, table `PLACE_PAGES` (même forme que les voisines) :
  `{ name = "BoutiqueLoueePage", flag = "boutiquesLouees", load = function() return require(script.Parent.pages.BoutiqueLoueePage) end },`

## Tests
Avant branchement, `WiringStatic` échoue sur `remotes/Boutiques.lua` (jamais référencé) : la ligne ci-dessus le règle.
`lune run tools/lune/run_tests --seulement BoutiqueLouee FeatureFlags WiringStatic RemotesAudit PagesStrings TextesEnDur`

## À regarder dans Studio (jamais vu)
- Comptoir : 24 studs à l'ouest du coffre de chaque ville (invite seule, sans meuble) ; vérifier qu'il n'est pas dans un mur.
- Page à 640x360 : liste puis fiche. Louer, vendre un objet, acheter avec un second compte, DataStore activé.

## Choix faits
- Taxe de vente = celle du marché (12 %, 6 % VIP), sinon l'étal la contourne. Un étal par ville et par joueur.
- Le vendeur encaisse tout seul à la reconnexion (et toutes les 5 min) ; les objets rendus attendent au « dépôt » de la
  page des étals (`data.boutiques.depot`), pas au coffre de la ville (MarketService réécrirait `data.market`).
- `data.boutiques` est un champ libre du profil (gardé par le schéma, essai dans le test) ; `sauvegarde` peut le borner.

## Pas fait (PD)
Vraie maison à décorer, vendeur PNJ visible, enchères sur les meilleurs emplacements. Pas de test du service ni de la
page (seule la logique est éprouvée). Chaque action attend une sauvegarde confirmée : quelques secondes.
