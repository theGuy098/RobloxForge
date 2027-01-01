# Courrier (au retour : ventes, commandes, guilde, à récupérer) : branchement

Drapeau `courrier`, éteint. Éteint : aucun service ne charge `CourrierService`, aucun journal écrit, aucun champ neuf.
Neufs : `logic/Courrier`, `services/CourrierService`, `ui/pages/CourrierPage`, `data/remotes/Courrier`, `data/textes/Courrier`,
`tests/Courrier.spec`, `tools/interface/{scene,controler}_courrier`. Quelques lignes sous drapeau dans les services
`MarketService`, `BoutiqueLoueeService`, `ContratJoueurService`, `GuildeJoueursService`.

## Lignes à ajouter (pilote)
- `ServerConfig.features` : `courrier = false,` (et `"courrier"` dans la liste d'un profil pour l'allumer).
- `RemoteDefinitionsExtra` : `require("./remotes/Courrier") :: any,` (sans elle, `WiringStatic` échoue).
- `StringsExtra.packs` : `Courrier = optional("Courrier", "courrier"),`
- `init.server.lua` : `startFeature("courrier", "CourrierService", function() return require(script.services.CourrierService) end)`
- `MenuEntries` : SPECS `{ id = "courrier", key = "courrier_menu", shortcut = "Unknown", feature = "courrier" }` ;
  `"courrier"` dans WHEEL_ORDER (avant `guilde`) et dans SOCIAL_IDS (la roue principale est pleine). Liste de
  `tests/HudMenuEntries.spec.lua` à compléter.
- `Hud.OPTIONAL_PAGES` : `courrier = function() return require(script.Parent.pages.CourrierPage) end,`
- `Hud.wheelEntries`, avant `add` : `if id == "courrier" and optionalPages.courrier then caption = optionalPages.courrier.caption() end`
  (sortir `wheelText(key)` dans une variable `caption`).
- `FeatureFlags.spec.lua` : `"courrier"` dans les deux listes.
- `DataSchema` (`sauvegarde`) : champ facultatif `courrier = { n, lu, lignes (30 au plus), vus }`, gardé tel quel
  aujourd'hui (testé). Document de ville et de guilde : champ `courrier` en plus (30 lignes par destinataire).

Tests : `lune run tools/lune/run_tests --seulement Courrier ContratJoueur BoutiqueLouee GuildeJoueurs TextesEnDur WiringStatic`
Page : `lune run tools/interface/controler_courrier tout tout`

## Choix faits
- La page ne fait que lire. Les ventes d'étal restent versées par le service d'étal, comme avant.
- Halles : les annonces d'un absent sont retirées, donc pas de vente hors ligne ; les ventes pendant la partie sont notées.
- Les nouvelles datent du moment où le drapeau est allumé (aucun historique avant).
- Un seul avis, 12 s après l'arrivée ; pastille sur la marque (en haut à gauche) tant que ce n'est pas lu.

## À regarder dans Studio (jamais vu)
Avis au retour, pastille sur la marque, page à 640x360, boutons « Ouvrir » (la page visée dit d'approcher si on est loin),
deux comptes avec DataStore : vendre à l'étal, livrer une commande, déposer au coffre de guilde.

## Non prouvé
Vrai DataStore et deux vrais serveurs. Dépôt de guilde et vente aux Halles : éprouvés en logique, pas par leurs services
avec le drapeau allumé. Aperçu dessiné hors Roblox, polices approchées.
