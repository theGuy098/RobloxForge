# Réserve interdite et gravure (drapeau `reserveGravure`, éteint)

Serveur seul décide. Gravure (après `c5_03`) : une formule écrite à l'avance, jamais de texte libre ; sur une arme
(ligne `grave` de son histoire, elle la suit) ou sur un de ses livres (`profil.reserveGravure.livres`). Le nom libre
filtré existe déjà (Atelier, « Nommer »), il n'est pas refait. Réserve (après `c5_04`, près d'un bibliothécaire,
étiquette `ClassShop`) : cinq livres rares contre des actes, une fois chacun, gratuits.

## Lignes du pilote

- `ServerConfig.features` : `reserveGravure = false, -- gravure par formules sûres et livres rares mérités`
- `init.server.lua` : `startFeature("reserveGravure", "ReserveGravureService", function() return require(script.services.ReserveGravureService) end)`
- `StringsExtra.lua` : `ReserveGravure = optional("ReserveGravure", "reserveGravure"),`
- `RemoteDefinitionsExtra.lua` : `require("./remotes/ReserveGravure") :: any,`
- `Hud.lua`, OPTIONAL_PAGES : `reserveGravure = function() return require(script.Parent.pages.ReserveGravurePage) end,`
- `MenuEntries.lua` : entrée `reserveGravure` (libellé `reserve_menu`, titre `reserve_titre`), comme `maitriseArmes`.
- `tests/FeatureFlags.spec.lua` : ajouter `"reserveGravure"` aux deux listes.

## À savoir

- La page Atelier affiche la phrase dans l'histoire de l'objet grâce aux clés `gravure_*` (donc après StringsExtra).
- Un livre cédé ne garde pas sa gravure chez le nouveau propriétaire (les livres n'ont pas d'histoire).
- Rien n'est vérifié en Studio. Sans le drapeau `histoire`, `c5_03` et `c5_04` restent hors d'atteinte.
