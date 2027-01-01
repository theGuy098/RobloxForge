# Branchement : récolte et pêche des autres régions (agent `recolte_regions`)

Données seules, derrière les drapeaux `recolteRegions` et `pecheRegions`. Essai : `lune run tools/lune/run_tests RecolteRegions` (36 passés).

## Fichiers (tous neufs)
- `src/shared/data/recolte/` : `Commun.lua`, `SteppesOcre`, `MerDeSable`, `CouronneBlanche`, `VerteDemesure`, `TerresDeBraise`, `ConfinsBrises`.
- `src/shared/data/peche/` : `Commun.lua`, `MarchesSylvestres`, `CoteDesBrisants`, `BassesFanges`, les six ci-dessus.
- `tests/RecolteRegions.spec.lua`.

La récolte de la Côte et des Basses-Fanges n'est pas ici : elle est dans la version de `GatherRegions.lua` de l'autre session (`claude/orrevane-encours-1229`).

## Raccords (pilote)
`ServerConfig.features` : `recolteRegions = false, pecheRegions = false,` et les deux noms dans `tests/FeatureFlags.spec.lua`.

`GatherRegions.lua`, juste avant `GatherRegions.regions = regions` (`recolte` doit aussi être allumé) :
```lua
for id, name in { steppes_d_ocre = "SteppesOcre", mer_de_sable = "MerDeSable", couronne_blanche = "CouronneBlanche", verte_demesure = "VerteDemesure", terres_de_braise = "TerresDeBraise", confins_brises = "ConfinsBrises" } do
	regions[id] = require("./recolte/" .. name) :: any
end
```
Si l'analyse refuse le chemin calculé, écrire six lignes `regions.<id> = require("./recolte/<Nom>")`.

`PecheData.lua`, juste avant `PecheData.regions = regions` :
```lua
regions.marches_sylvestres = require("./peche/MarchesSylvestres")
regions.cote_des_brisants = require("./peche/CoteDesBrisants")
regions.basses_fanges = require("./peche/BassesFanges")
regions.steppes_d_ocre = require("./peche/SteppesOcre")
regions.mer_de_sable = require("./peche/MerDeSable")
regions.couronne_blanche = require("./peche/CouronneBlanche")
regions.verte_demesure = require("./peche/VerteDemesure")
regions.terres_de_braise = require("./peche/TerresDeBraise")
regions.confins_brises = require("./peche/ConfinsBrises")
```

`PecheService.lua` ne connaît que le Val (`REGION_ID`, `FISH_LEVEL = 10`). **Sans ce changement, les tables de pêche ne servent pas** (et partout on pêche les poissons du Val) :
- `local Region = require(Shared.logic.Region)`.
- Dans `cast`, après avoir trouvé l'eau : choisir `region` selon `Region.regionAt(x, z)` si `ServerConfig.features.pecheRegions == true`, avec repli sur `PecheData.get("val_d_aube")` ; la variable locale `region` sert alors pour la météo et `Peche.weights`.
- Garder par joueur le niveau `(region :: any).level or 10` au lancer, et le passer à `GatherRules.xp` dans `reward` à la place de `FISH_LEVEL`.

## Choix et calculs
- Revenu vendu aux PNJ : 60 à 110 % de la cible du plan §16.2 au niveau moyen de la région (mêmes hypothèses qu'au Val). La pêche : au niveau `level` de l'eau.
- Terres de Braise et Confins : leurs bois et herbes valent beaucoup plus que la cible ; des matières communes de niveau inférieur et des poids faibles ramènent le revenu dans la fourchette.
- Steppes d'Ocre : les matières « des salines » du catalogue sont de niveau 1 ; le revenu vient des minerais et cultures de niveau 3 à 4.
- La mer n'est pas pêchable (`Peche.findWater` : rivières et lacs). Les poissons de mer placés en rivière d'estuaire ou en eau douce sont un choix de jeu, le catalogue n'ayant que 30 poissons.
- Quatre gisements posés près de la ville de chaque région, hors de son rayon.

## Non prouvé
Rien vu dans Studio : hauteur des gisements sur le vrai terrain, arbres ou décor qui les gêneraient, eau visible là où la carte en met. Les gisements n'ont pas de garde sur les repaires de monstres ni sur les bâtiments hors villes (le service écarte déjà les points pris dans un bâtiment).
