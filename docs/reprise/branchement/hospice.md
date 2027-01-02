# Hospice (drapeau `hospice`, éteint)

Une mort (hors duel), à partir du niveau 20, laisse une blessure longue : 1 h réelle (elle passe aussi hors du jeu),
5 % de dégâts en moins. Soins : payer (12 écus par niveau pour l'heure, au prorata) ou aider des malades (10 min par
malade, 10 par jour, aucun écu gagné). Toute ville a son hospice (ou une pièce étiquetée `Hospice`).
Touchés : `DeathService.onReport` (nouveau), facteur `BlessureLongue` dans `CombatActionService`, champ `hospice`.

## Lignes du pilote

- `ServerConfig.features` : `hospice = false, -- blessure longue, soins, aide aux malades`
- `init.server.lua` : `startFeature("hospice", "HospiceService", function() return require(script.services.HospiceService) end)`
- `StringsExtra.lua` : `Hospice = optional("Hospice", "hospice"),`
- `RemoteDefinitionsExtra.lua` : `require("./remotes/Hospice") :: any,`
- `Hud.lua`, OPTIONAL_PAGES : `hospice = function() return require(script.Parent.pages.HospicePage) end,`
- `src/shared/logic/MenuEntries.lua` : entrée `hospice` (libellé `hospice_menu`, titre `hospice_titre`).
- `tests/FeatureFlags.spec.lua` : ajouter `"hospice"` aux deux listes.

## À savoir

- `HospicePage.start` écoute l'avis de blessure : le démarrer comme les autres pages.
- Le refus de soins de l'histoire (plan, chapitre 6) vise l'Hospice des Pèlerins : non fait.
- Rien n'est vérifié en Studio.
