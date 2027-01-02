# Contrats entre joueurs : branchement

**Drapeau** `contratsJoueurs`, éteint. Éteint : rien ne change (le service sort tout de suite, la page n'est pas chargée).

**Lignes à ajouter**
- `ServerConfig.lua`, `features` : `contratsJoueurs = false,`
- `init.server.lua`, après `startFeature("guilde", ...)` : `startFeature("contratsJoueurs", "ContratJoueurService", function() return require(script.services.ContratJoueurService) end)`
- `client/ui/Hud.lua`, table `PLACE_PAGES` : `{ flag = "contratsJoueurs", name = "ContratsJoueursPage", load = function() return require(script.Parent.pages.ContratsJoueursPage) end },`
- `RemoteDefinitionsExtra.lua` : `require("./remotes/ContratsJoueurs") :: any,`
- `StringsExtra.lua`, `packs` : `ContratsJoueurs = optional("ContratsJoueurs", "contratsJoueurs"),` (sans elle, titre affiché en clé brute).
- `FeatureFlags.spec.lua` : ajouter `"contratsJoueurs"` aux deux listes (vers les lignes 70 et 170).
- `DataSchema.lua` (`sauvegarde`), commentaire : champ facultatif `contratsJoueurs = { seq, ops, towns, depot }` (accepté et gardé tel quel aujourd'hui, testé).

**Tests** : `lune run tools/lune/run_tests --seulement ContratJoueur FeatureFlags StringsExtra DemarrageEssai TextesEnDur`

**Choix (à dire au créateur)**
- Taxe du marché sur la paie du livreur (12 %, 6 % VIP, 1 écu au moins) ; pas de frais de publication.
- Durées 1, 3 ou 7 jours ; 5 commandes par joueur et par ville ; 999 unités, 1 000 000 écus au plus ; livraison partielle permise.
- Objet à fabriquer : une famille (« épées », « casque »), rareté et niveau minimum, signé par un artisan, neuf. La forge ne laisse pas choisir un modèle précis.
- Paie immédiate au livreur ; l'auteur reçoit à sa prochaine venue : écus sur lui, biens au dépôt des contrats de la ville. Dépôt à part : `MarketService` réécrit `data.market`.
- Repère `ContratVille` posé à 9 studs du coffre (ni Tour ni auberges pour l'instant).

**À regarder dans Studio** (services API activés ; en Studio le magasin est en mémoire) : invite près du coffre ; publier, livrer à deux comptes, retirer ; annuler (appui maintenu) ; page sur téléphone ; « Voir plus » pour choisir l'objet à livrer.

**Non testé / manque** : vrai DataStore et vraies limites de débit, deux vrais serveurs, rendu réel. Pas de baisse de réputation de commerce en cas de retard. Message « un contrat t'a payé » visible seulement page ouverte. Une seule clé DataStore par ville (200 contrats au plus).
