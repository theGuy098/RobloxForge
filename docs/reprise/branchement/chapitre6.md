# Chapitre 6 « La main brûlée » (drapeau `chapitre6`, éteint)

Fichiers : `src/server/histoire/Chapitre6.lua`, `tests/Chapitre6.spec.lua`. Serveur seulement (secret d'auteur).
Ne brancher qu'avec les chapitres 4 et 5 déjà branchés : sinon le récit sauterait de c3_08 à c6_01.

## Lignes exactes
`ServerConfig.lua`, `features` : `chapitre6 = false, -- histoire : chapitre 6 (demande story et les chapitres 4 et 5)`
(et `"chapitre6"` dans `tests/FeatureFlags.spec.lua`, compte augmenté de un.)

`src/server/histoire/Chapitre2Recit.lua` :
- avec les autres déclarations : `local Chapitre6: any` et `local ServerConfig: any`
- branche Roblox : `Chapitre6 = (require :: any)(here.Chapitre6)` et `ServerConfig = (require :: any)(shared.data.ServerConfig)`
- branche Lune : `Chapitre6 = (require :: any)("./Chapitre6")` et `ServerConfig = (require :: any)("../../shared/data/ServerConfig")`
- dans `assemble()`, remplacer la liste parcourue et la liste passée à `Recit.build` par une liste unique
  `chapitres` (2, 3, 4, 5), puis, avant la boucle des centres :
  `if ServerConfig.features.chapitre6 == true then table.insert(chapitres, Chapitre6) end`
  (et avant les chapitres 7 et 8 s'ils sont branchés).

Rien à changer dans `Suite.lua`, `RecitComplet.lua` (une quête écrite remplace son squelette) ni `Drapeaux.lua`.
`tests/HistoireSimulation.spec.lua` : une fois le drapeau allumé, son `checkEnd` et ses combinaisons sont à étendre.

## Tests
`lune run tools/lune/run_tests Chapitre6` : 13 passés (1 920 parcours, 12 classes, plus un passage sans aucun système).
Essai à part : chapitres 1 à 8 assemblés ensemble, `StoryFlow.validate` sans défaut, aucun nom ni point en double.

## Choix faits (à connaître)
- `selvent_khane`, `chef_de_chantier` (et `cantelame_donneur`) donnent leurs nouvelles par lettre, à la forge froide.
- Haldren au refuge, Nils à la halte, Mère Corvane et Morvane : scènes sur un point (`at`), personne n'est déplacé.
- Lunne et Thessa sont placées à la nouvelle Vigile-sur-Neige.
- Col Gelé : `DungeonService` ne l'ouvre pas, une chasse de 16 le remplace (sautée si aucun monstre).

## À regarder dans Studio
Hauteur du sol à tous les points (jamais vus en place), surtout montée, refuge et cathédrale (terrasse) ; le Haldren
du Val d'Aube reste visible alors que le récit le dit parti ; Nils reste aussi au village pendant c6_04.

## Non prouvé
Rien joué dans Studio. Niveaux 100 à 123 et récompenses jamais équilibrés. La chute de réputation à
Vigile-sur-Neige (−40) et les « Veilleurs te recherchent » ne sont que du texte : aucun système ne les applique.
