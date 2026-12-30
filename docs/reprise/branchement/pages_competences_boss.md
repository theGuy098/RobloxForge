# Branchement : pages Compétences et Boss

Drapeaux `pageCompetences` et `pageBoss`, éteints. `LootService.lua` a changé sans drapeau : les chances d'équipement d'un boss (45 %, puis x0,4, trois tirages) viennent de `logic/BossButin`, mêmes valeurs qu'avant.

Fichiers : `src/client/ui/pages/{CompetencesPage,BossPage}.lua`, `src/server/services/BossConnusService.lua`, `src/shared/logic/{BossButin,CompetenceTexte}.lua`, `src/shared/data/remotes/Boss.lua`, `src/shared/data/textes/CompetencesBoss.lua`, `tests/CompetencesBoss.spec.lua`.

## Lignes à ajouter
- `ServerConfig.lua`, `features` : `pageCompetences = false,` et `pageBoss = false,` (profil d'essai : ajouter les deux noms à `tranche`).
- `FeatureFlags.spec.lua` : les deux noms, si la liste y est fermée.
- `StringsExtra.lua` : `CompetencesBoss = require("./textes/CompetencesBoss"),` sans `optional` (le titre et l'entrée de menu en dépendent ; sinon `optional` sur les deux drapeaux).
- `RemoteDefinitionsExtra.lua`, `builders` : `require("./remotes/Boss") :: any,`
- `init.server.lua` : si `features.pageBoss`, `require(services.BossConnusService).start()` après la création des remotes, avant ou après `WorldService` (il relit le monde au démarrage).
- `GameEvents.lua`, `QUEST_RECEIVERS` : `{ service = "BossConnusService", flag = "pageBoss" },`
- `MenuEntries.lua`, `SPECS` (après `characterSheet`) :
  `{ id = "competences", key = "competences_titre", shortcut = "Unknown", feature = "pageCompetences" },`
  `{ id = "boss", key = "boss_titre", shortcut = "Unknown", feature = "pageBoss" },`
  et dans `WHEEL_ORDER` : `"competences",` après `"classes",`, `"boss",` après `"quests",`.
- `Hud.lua`, `OPTIONAL_PAGES` :
  `competences = function() return require(script.Parent.pages.CompetencesPage) end,`
  `boss = function() return require(script.Parent.pages.BossPage) end,`
- `Glyphs.lua` (facultatif) : sans dessin pour `competences` et `boss`, la roue montre celui du destin.
- La roue a une limite d'entrées (`RadialMenu.MAX_ITEMS`) : relancer `tests/HudMenuEntries.spec.lua`.

## Choix faits
- La barre reste celle du serveur (les 4 de la classe, dans l'ordre) : aucun choix de compétences n'existe côté serveur.
- Un boss est connu quand on passe à 150 studs ou moins, ou qu'on le bat. Sauvegardé dans `storyFlags` (`boss_<id>`), 12 drapeaux au plus sur 100.
- Les boss retirés (modèle pas prêt) ne figurent pas, sauf s'ils sont déjà connus.

## Tests
`lune run tools/lune/run_tests CompetencesBoss` (11/11), `BossMondeServeur` (12/12).

## Dans Studio
Ouvrir les deux pages sur téléphone ; approcher le Vieux Crabe-Roi puis le battre, rouvrir la page Boss.

## Non testé
Studio ; la détection par proximité (`scan`, `start`) ; la Cave : connue seulement après une victoire (son boss n'a pas l'attribut `Boss`), son niveau n'est pas affiché. Les kills d'avant le branchement ne sont repris que si le drapeau `rewards` les avait comptés.
