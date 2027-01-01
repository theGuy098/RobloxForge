# Branchement : donjons des chapitres 6 à 8 (agent donjons_b)

Drapeau : `donjonsFin` (éteint), en plus de `dungeons`. Fichiers : `src/server/donjons/{ColGele,TempleColosse,FailleDArdent,EnclumeFendue,CrypteDesTroisCouronnes}.lua`, `src/shared/data/textes/DonjonsFin.lua`, `tests/DonjonsChapitres6a8.spec.lua`.
Chaque plan porte son `choix` (format DungeonChoix) et son `entree` (format DungeonEntrees). La fiche existe déjà dans `DungeonFiches.lua` (rien à ajouter).

## Lignes à ajouter
1. `ServerConfig.lua`, dans `features` : `donjonsFin = false,` (et `FeatureFlags.spec.lua`).
2. `StringsExtra.lua`, dans `packs` : `DonjonsFin = optional("DonjonsFin", "dungeons"),`
3. `DungeonService.lua` : `local StoryFlow = require(Shared.logic.StoryFlow)` (s'il n'y est pas) ; puis juste au-dessus de `local deps: Deps` :
```lua
if (require(Shared.data.ServerConfig) :: any).features.donjonsFin == true then
	local DungeonEntrees = require(script.Parent.Parent.donjons.DungeonEntrees) :: any
	for _, def in {
		require(script.Parent.Parent.donjons.ColGele) :: any,
		require(script.Parent.Parent.donjons.TempleColosse) :: any,
		require(script.Parent.Parent.donjons.FailleDArdent) :: any,
		require(script.Parent.Parent.donjons.EnclumeFendue) :: any,
		require(script.Parent.Parent.donjons.CrypteDesTroisCouronnes) :: any,
	} do
		table.insert(all, def)
		defs[def.id] = def
		DungeonChoix[def.id] = def.choix
		DungeonEntrees[def.id] = def.entree
		StoryFlow.DUNGEONS[def.id] = def.levelMin
	end
end
```
`StoryFlow.DUNGEONS` est rempli ici, sous drapeau : ne pas l'écrire en dur, sinon drapeau éteint les quêtes attendraient un donjon fermé.
`RecitComplet.lua` lit `DungeonEntrees` à son chargement : s'il se charge avant DungeonService, le guidage ignore ces entrées (à vérifier ; sinon y ajouter les cinq `entree`).

## Quêtes à relier
- `c6_02`, `c7_04`, `c7_06` : objectif `dungeon` et `standIn` déjà écrits, rien à changer.
- `Chapitre8.lua`, `c8_04`, après le `reach` `enclume_fendue` :
  `{ type = "dungeon", target = "enclume_fendue", standIn = { type = "reach", target = "enclume_fendue" }, label = { "Traverser l'Enclume Fendue", "Cross the Split Anvil" } },`
- `Chapitre8.lua`, `c8_07`, après le `reach` `crypte` :
  `{ type = "dungeon", target = "crypte_des_trois_couronnes", standIn = { type = "reach", target = "crypte" }, label = { "Forcer la crypte", "Force the crypt" } },`
- Cible fautive signalée par l'inventaire : `Suite.lua:565` `"crypte"` → `"crypte_des_trois_couronnes"` (squelette ignoré depuis que c8 est écrit). Le repère `crypte` du chapitre 8 est juste : ne pas le renommer.

## Tests
`lune run tools/lune/run_tests DonjonsChapitres6a8`, puis `--seulement Chapitre8` et `ParcoursTranche`.
Pour chronométrer dans `DungeonSimulation.spec.lua` (fait à la main ici, 25/25) : ajouter `{ "ColGele", "col", 104 }, { "TempleColosse", "temple", 137 }, { "FailleDArdent", "faille", 148 }, { "EnclumeFendue", "enclume", 175 }, { "CrypteDesTroisCouronnes", "crypte", 186 }` à la liste, et faire tenir aux robots des repères différents pour `puzzle.kind == "maintien"` (sinon le temple attend le secours).

## Studio / non prouvé
Rien vu dans Studio. Boss portant un modèle d'emprunt : faille (`oni_tambours`), enclume (`mage_horloge`). Gestes de boss et `attente` des entrées à vérifier. Choix de fin de donjon et noms neutres inventés : à valider par le créateur. Les étapes `c8` ajoutées (et leur `standIn` `reach` sans donjon) ne sont pas testées.
