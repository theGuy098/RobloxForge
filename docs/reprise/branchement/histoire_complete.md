# Histoire entière, du prologue à c8_12 (agent histoire_complete)

Rien à brancher : tout suit les drapeaux déjà posés (`chapitre4`, `donjonsChapitres`, `donjonsFin`).

## Changé
- c4_06 vise `kourgane_du_premier_khan` (repère du même nom ajouté) ; `Suite.lua` : ce donjon et `crypte_des_trois_couronnes`.
- c8_04 et c8_07 : objectif `dungeon`, les trois fissures et les trois couronnes en `standIn`.
- Positions de Selvent de `selvent_pose.md` (9 points, dont les 4 au-delà de la rivière : aucun texte ne demande de la traverser). Elles visent la ville posée.
- `tests/Chapitre8.spec.lua` : les points des remplaçants comptent ; un test de plus (remplaçant sans service).
- Neuf : `tests/HistoireComplete.spec.lua`, `HistoireCompleteReprises.spec.lua`, `tests/support/JoueurComplet.lua`.

## Deux blocages trouvés et corrigés (hors chapitres)
- `StoryFlow.required` : un donjon remplacé par un trajet de points comptait 1 au lieu de 3.
- Sans `histoireSecours`, le geste qui remplace un donjon fermé n'était jamais montré ni accepté : `StoryFlow.touchable`, utilisé par `pointOf` et par deux lignes de `StoryService` (`gesturePoint`, `onInteract`).

## Lancer
`lune run tools/lune/run_tests --seulement HistoireComplete` et, en parallèle, `--seulement HistoireCompleteReprises` (environ 30 s de processeur chacun ; bien plus long quand la machine est chargée).

## Limites
- Garder `histoireSecours` allumé avec `chapitre4` : sans lui, un métier ou des monstres éteints bloquent toujours (forge, cuisine, chasse), comme avant. Les mondes testés sans lui supposent monstres et métiers allumés.
- `StoryService`, `NpcService` et `DungeonService` ne sont pas exécutés : le test reproduit leurs contrôles. Terrain, collisions, combats et entrées de donjon : rien vu dans Studio.
