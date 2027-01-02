# Branchement : voyager

**Drapeau** : `voyage` (à créer, éteint). Éteint : carte, écran et profil comme avant.

**Lignes réservées à ajouter**
- `ServerConfig.lua`, dans `features` : `voyage = false, -- carte à toucher, route au sol, brouillard, monture qui suit`
- `init.server.lua`, à côté de `passeurs` :

```lua
startFeature("voyage", "VoyageService", function()
	return require(script.services.VoyageService)
end)
```

Côté `init.client` : bloc `startOptional("voyage", …)`, qui charge aussi `CarteTrajet` (sinon la balade emporterait le récit).

**Ce que ça fait** : les 14 villes se touchent sur la carte (fiche : distance par la route, durée à pied et à monture, niveau conseillé, services allumés, faction) ; « Mon but » si une quête a un lieu ; « Y aller » pose des chevrons au sol le long des routes (visibles par ce joueur seul), un panneau en haut (il remplace le guide de quête le temps du trajet) ; en selle, « Suivre » mène la monture et s'arrête : blessure, combat, monstre à 45 studs, doigt sur le bâton, descente, passage bloqué. Brouillard autour du non découvert ; une ville inconnue ne montre que le trajet et le niveau.

**Fichiers** : neufs `logic/{Itineraire,Trajet}.lua`, `data/textes/Trajet.lua`, `controllers/VoyageController.lua`, `ui/CarteTrajet.lua`, `services/VoyageService.lua`, `tests/Voyage.spec.lua`, `tools/interface/{controler,scene}_voyage.luau`. Modifiés : `CartePage`, `CarteController`, `remotes/Voyage.lua` (`VoyageEtat`), `HudLayout` (`voyage`, `VoyageVisible`).

**Choix à connaître** : les villes visitées vont dans le champ existant `discovered` (celui des passeurs) ; les chemins parcourus ne rouvrent le brouillard que pendant la visite (aucun champ neuf). Avec `voyageLibre` aussi allumé, « Y aller » guide ; l'appui long téléporte toujours.

**Tests** : `lune run tools/lune/run_tests --seulement Voyage HudLayout CarteVue` ; `lune run tools/interface/controler_voyage tout tout`.

**Dans Studio (rien n'y est essayé)** : « Suivre » avancera-t-il avec `Humanoid:MoveTo` sans que les commandes du téléphone le coupent ; chevrons sur les ponts et sous les arbres ; tournants serrés à monture ; murs de ville entre le bout de route et le centre ; monture en pleine course sur terrain pas encore écrit (`terrainContinent`) ; morceaux de routes reliés tout droit (les trous des tracés : Dernier-Feu, Racines, Mirage).
