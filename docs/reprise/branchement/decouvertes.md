# Découvertes de route (drapeau `decouvertes`, éteint)

Éteint : `DecouvertesService.start` ne fait rien (ni repère posé, ni champ, ni page).
65 lieux sur les 10 régions (6 ou 7 chacune) : vues, ruines, tombes, campements, secrets ; fr et en.
Fichiers : `logic/Decouvertes`, `data/DecouvertesData`, `data/textes/Decouvertes`, `data/remotes/Carnet`,
`services/DecouvertesService`, `ui/pages/CarnetPage`, `tests/Decouvertes.spec`,
`tools/interface/{scene,controler}_carnet` ; un type dans `DataSchema` (`decouvertes`).

Si `Carte.Lieux.<groupe>.Reperes.lieu_<id>` existe (vraie mise en scène, `lieux_routes.md`), aucun bloc n'est posé ;
la découverte marche pareil.

## Lignes du pilote
- `ServerConfig.features` : `decouvertes = false,` ; `FeatureFlags.spec.lua` : `"decouvertes"` dans les deux listes.
- `RemoteDefinitionsExtra.builders` : `require("./remotes/Carnet") :: any,` (une seule fois).
- `StringsExtra.packs` : `Decouvertes = optional("Decouvertes", "decouvertes"),`
- `init.server.lua` : `startFeature("decouvertes", "DecouvertesService", function() return require(script.services.DecouvertesService) end)`
- `MenuEntries` : SPECS `{ id = "carnet", key = "carnet_titre", shortcut = "Unknown", feature = "decouvertes" }` ;
  `"carnet"` dans WHEEL_ORDER (avant `guilde`) et SOCIAL_IDS ; compléter `tests/HudMenuEntries.spec.lua`.
- `Hud.OPTIONAL_PAGES` : `carnet = function() return require(script.Parent.pages.CarnetPage) end,`
- Continent seulement : il faut `terrainContinent` allumé, sinon aucun repère et aucune découverte.

## Chiffres inventés (à régler)
Rayon 24 studs, écart de hauteur 60 ; 25 écus par lieu, 60 pour un secret (environ 1 950 en tout) ; une fois par joueur.

## À regarder dans Studio (rien vu)
Repères (petites pièces sans collision, posés à la hauteur de la carte) : enterrés ou flottants ? Accès à pied :
sec, peu pentu et hors des routes sont testés sur le relief, le chemin pour y aller ne l'est pas. Décor des villes,
végétation et rochers posés dessus non vérifiés. Page à 640x360 (aperçu hors Roblox seulement).
