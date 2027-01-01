# Premiers pas (drapeau `premiersPas`)

Une phrase par système, la première fois qu'il sert, dans le bandeau du tutoriel (pas de second guidage). Jamais en
combat ni par-dessus un avis, une page ou un dialogue. « Vue » : `data.tutorial.done.vu_...` (profil inchangé).
Demande aussi `quests` et `guide` (sans `guide`, pas de ligne de but).

## Lignes du pilote
- `ServerConfig.lua`, features : `premiersPas = false,` (et dans le profil `tranche` si voulu).
- `StringsExtra.lua`, `packs` : `PremiersPas = optional("PremiersPas", "premiersPas"),`
- `client/init.client.lua`, après le bloc `tutorialHints` :
  `startOptional("premiersPas", "TutorialHint", function() return require(script.ui.TutorialHint) end)`
- Les remotes `vu_...` sont déjà dans `data/remotes/Quests.lua`.

## Première heure (estimation d'après les données de l'histoire ; trajets et combats réels non mesurés)
| Minutes | Demandé | Trou ou manque |
|---|---|---|
| 0-4 | lanterne, parler, toucher (c0_00, c0_01) | sac, marque : rien d'expliqué hors tutoriel |
| 4-6 | monter au niveau 2 (env. 2 min), puis combat, forge (c0_02) | forge jamais présentée |
| 8-15 | monter du niveau 2 au 4 : environ 7 min de chasse | plus long trou sans but d'histoire |
| 15-21 | récolte, fouille (c0_03), puis niveau 6 (env. 4 min) | métiers jamais présentés |
| 22-28 | repos (c0_04), puis niveau 8 (env. 5 min) | cuisine jamais présentée |
| 28-40 | escorte, donjon (c0_05, c0_06) | compétences sans explication |
| 40-60 | c0_07 à c0_10 et suite | guilde, monture, courrier, pêche jamais présentés |

Pendant les trous, la ligne de but dit « monte au niveau N » (`QuestGuide.openTraining`, déjà là). Seul cas sans but :
plus de quête liée ni d'histoire ; il affiche maintenant « Explore... ». **À décider** : raccourcir le trou 2 vers 4.

## Vérifié / pas vérifié
- `tests/PremiersPas.spec.lua` : 11/11. Specs voisines vertes ; `WiringStatic` échoue sur `remotes/FactionsVilles.lua`
  (autre travail).
- Pas vu à l'écran. Dans Studio : phrase à la première forge / établi / récolte / sac ; la ligne de but s'efface
  pendant les 9 s du bandeau et en combat au téléphone (règle existante, gardée pour éviter les chevauchements).
- Monture : la phrase attend que le joueur en possède une. Guilde : à moins de 150 studs du centre d'Auréval
  (`guilde` allumé). Guilde de joueurs : non présentée.
