# Branchement : maîtrise d'arme par famille (drapeau `maitriseArmes`, éteint)

Fichiers neufs : `data/MaitriseArmesData`, `data/remotes/MaitriseArmes`, `data/textes/MaitriseArmes`,
`logic/MaitriseArmes` (s'appuie sur `logic/Mastery`, jusque-là jamais appelé), `services/MaitriseArmesService`,
`client/ui/pages/MaitriseArmesPage`, `tests/MaitriseArmes.spec`, `tools/interface/{scene,controler}_armes`.
Modifiés : `DataSchema` et `DataHealth` (champ facultatif `maitriseArmes`), `CombatActionService` (un facteur),
`combat/CombatFx` (couleur de la traînée), `EmoteData` (table `gagnes`, geste `salut_maitre`), `EmoteController`
et `GestureService` (geste gagné), `tests/support/FauxServeur` (signal d'attribut).

## Lignes pour le pilote
- `ServerConfig.features` : `maitriseArmes = false,`
- `RemoteDefinitionsExtra` : `require("./remotes/MaitriseArmes") :: any,`
- `StringsExtra.packs` : `MaitriseArmes = optional("MaitriseArmes", "maitriseArmes"),`
- `init.server.lua`, après ProgressionService et DataService :
  `startFeature("maitriseArmes", "MaitriseArmesService", function() return require(script.services.MaitriseArmesService) end)`
- `logic/MenuEntries` : `{ id = "maitriseArmes", key = "armes_menu", shortcut = "Unknown", feature = "maitriseArmes" },`
  dans `SPECS`, et `maitriseArmes` dans la liste d'ordre et la table des ids (comme `bannieres`).
- `Hud.lua`, `OPTIONAL_PAGES` : `maitriseArmes = function() return require(script.Parent.pages.MaitriseArmesPage) end,`

## Règles (chiffres inventés, à valider)
- Un monstre abattu = 20 d'expérience pour la famille de l'arme tenue ; rien s'il a plus de 10 niveaux de moins que
  le joueur. Les mannequins ne passent pas par `rewardKill`. Courbe et niveaux 1 à 100 : `Mastery`.
- Titres : Novice 1, Initié 10, Adepte 25, Expert 50, Maître 100.
- Traînées : argent 10, braise 25, givre 50, or 100. Salut de l'arme : niveau 25 dans une famille.
- Puissance : +0,5 % de dégâts de la famille aux niveaux 25, 50, 75, 100 (+2 % au plus).
- Rythme : environ 5 000 monstres pour le niveau 50, 23 000 pour le 100.

## À trancher par le pilote
Le panneau du destin a déjà douze branches « Maîtrise d'arme » (`DestinyData`, +0,6 % de dégâts par niveau, tous les
monstres comptent, même très faibles). Elles ne sont pas touchées : deux compteurs du même nom. Si les deux sont
allumés, renommer ou retirer l'un des deux.

## Tests
`--seulement MaitriseArmes` (8 verts). Après branchement : `WiringStatic`, `RemotesCroises`, `RemotesAudit`,
`FeatureFlags`, `PagesStrings`, `HudMenuEntries`. Page : `lune run tools/interface/controler_armes 640x360 tout`.

## Non prouvé
Rien vu dans Studio : couleur de la traînée, geste du salut (l'arme à la main), avis de niveau. Page dessinée hors
Roblox seulement. Un dégât à distance parti avant un changement d'arme compte pour l'arme tenue à la mort du monstre.
