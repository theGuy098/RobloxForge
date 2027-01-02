# Fêtes de saison (drapeau `fetesSaison`, éteint)

Éteint : `FetesService.start` ne fait rien, aucun fait n'est compté, aucun champ écrit, aucune page.
Fichiers : `logic/Fetes`, `data/FetesData`, `data/textes/Fetes`, `data/remotes/Carnet` (partagé avec `decouvertes`),
`services/FetesService`, `ui/pages/FetesPage`, `tests/Fetes.spec` ; quelques lignes sous drapeau dans `RepasService`
(un repas mangé compte) et un type dans `DataSchema` (`fetes`).

## Lignes du pilote
- `ServerConfig.features` : `fetesSaison = false,` ; `FeatureFlags.spec.lua` : `"fetesSaison"` dans les deux listes.
- `RemoteDefinitionsExtra.builders` : `require("./remotes/Carnet") :: any,` (une seule fois pour les deux drapeaux).
- `StringsExtra.packs` : `Fetes = optional("Fetes", "fetesSaison"),`
- `GameEvents.QUEST_RECEIVERS` : `{ service = "FetesService", flag = "fetesSaison" },`
- `init.server.lua` : `startFeature("fetesSaison", "FetesService", function() return require(script.services.FetesService) end)`
- `MenuEntries` : SPECS `{ id = "fetes", key = "fetes_titre", shortcut = "Unknown", feature = "fetesSaison" }` ;
  `"fetes"` dans WHEEL_ORDER (avant `guilde`) et SOCIAL_IDS (la roue principale est pleine). Compléter la liste
  attendue de `tests/HudMenuEntries.spec.lua`.
- `Hud.OPTIONAL_PAGES` : `fetes = function() return require(script.Parent.pages.FetesPage) end,` (start() déjà appelé).

## Chiffres inventés (à régler)
60 écus par activité, 150 de plus pour tout finir (330 au plus par fête et par an). Buts par fête : `FetesData`.
Annonce 15 s après l'arrivée. La cuisine n'est demandée que si `cuisine` est allumé.

## Pas fait
Bonus d'XP, butin et prix de `SeasonEventData` non appliqués ; cosmétiques et décors annoncés par ces données
inexistants. Avis `FetesAvis` et page jamais vus dans Studio. Champ abîmé : ni payé ni réécrit.

## Tests
`lune run tools/lune/run_tests Fetes` et `Decouvertes` ; page : `lune run tools/interface/controler_carnet tout tout`.
