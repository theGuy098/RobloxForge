# Branchement : donjons des chapitres 3 à 5 (agent donjons_a)

Drapeau : `donjonsChapitres` (éteint), en plus de `dungeons`. Fichiers : `src/server/donjons/{MaraisDesNoyes,KourganeDuPremierKhan,ArchivesEnsablees}.lua`, `src/shared/data/textes/DonjonsSuite.lua`, `tests/DonjonsChapitres3a5.spec.lua` ; `tests/DungeonSimulation.spec.lua` complété (trois lieux ; les robots tiennent des repères différents en `maintien`, utile aussi aux chapitres 6 à 8).
Chaque plan porte son `choix` (format DungeonChoix) et son `entree` (format DungeonEntrees) : **rien à écrire dans DungeonChoix, DungeonEntrees ni DungeonFiches** (les fiches y sont déjà).

## Lignes à ajouter
1. `ServerConfig.lua`, dans `features` : `donjonsChapitres = false,` (et `FeatureFlags.spec.lua`).
2. `StringsExtra.lua`, dans `packs` : `DonjonsSuite = optional("DonjonsSuite", "donjonsChapitres"),`
3. `DungeonService.lua`, juste au-dessus de `local deps: Deps` (se cumule avec le bloc `donjonsFin`) :
```lua
if (require(Shared.data.ServerConfig) :: any).features.donjonsChapitres == true then
	local DungeonEntrees = require(script.Parent.Parent.donjons.DungeonEntrees) :: any
	local ouverts = (require(Shared.logic.StoryFlow) :: any).DUNGEONS
	for _, def in {
		require(script.Parent.Parent.donjons.MaraisDesNoyes) :: any,
		require(script.Parent.Parent.donjons.KourganeDuPremierKhan) :: any,
		require(script.Parent.Parent.donjons.ArchivesEnsablees) :: any,
	} do
		table.insert(all, def)
		defs[def.id] = def
		DungeonChoix[def.id] = def.choix
		DungeonEntrees[def.id] = def.entree
		ouverts[def.id] = def.levelMin
	end
end
```
Ne pas écrire `StoryFlow.DUNGEONS` en dur : drapeau éteint, les quêtes attendraient un donjon fermé.
`RecitComplet.lua` lit `DungeonEntrees` à son chargement : s'il passe avant DungeonService, le guidage garde les repères des chapitres (mêmes coordonnées, rien à faire a priori).

## Quêtes à relier
- `c3_06` : rien (`marais_des_noyes`, `standIn` déjà écrits).
- `Chapitre4.lua`, `c4_06` : dans l'objectif `type = "dungeon"` seulement, `target = "kourgane"` → `"kourgane_du_premier_khan"` (le `reach` `kourgane` est un repère : ne pas le toucher). Même chose dans `Suite.lua:228` (squelette).
- `c5_06` : cible `archives_ensablees` déjà juste.
- Les choix de fin demandent `c3_05`, `c4_05`, `c5_05` finies.

## Tests
`lune run tools/lune/run_tests DonjonsChapitres3a5` (24) ; `DungeonSimulation` (35, prévoir plus de 110 s) ; puis `--seulement ParcoursTranche`, `Chapitre4`.

## Studio / non prouvé
Rien vu dans Studio : entrées `attente` (-600, 7175 / 7215 / 7255) au sol à vérifier, force des courants, gestes de boss sans animation connue. Modèles d'emprunt : Mère des Noyés = `fleur_carnivore`, Archiviste = `mage_horloge` (les leurs ne sont pas envoyés). Les trois choix de fin sont inventés : à valider par le créateur. « Vase », « rafales » et « sable » sont trois réglages du même courant (souffle + abris), pas un système neuf ; la chaleur ne blesse pas. Le plan des Archives n'utilise pas le bâtiment géant.
