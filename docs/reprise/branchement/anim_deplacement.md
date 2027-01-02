# Branchement : déplacements du joueur (drapeau `animDeplacement`)

Éteint : rien ne change. Testé hors Studio, **jamais vu dans le jeu**.

## Lignes du pilote
- `ServerConfig.lua`, `features` : `animDeplacement = false, -- nage, escalade, saut, chute, blessé, allure de l'arme`
- `tests/FeatureFlags.spec.lua` : `"animDeplacement"` aux listes où figure `"animMetiers"`.
- Rien dans `init.client.lua` : `AnimPlayer` lit le drapeau au chargement et charge lui-même `DeplacementCorps`.

## Pourquoi AnimPlayer bloquait l'eau et la paroi
Il n'avait aucune pose pour elles : la garde debout aurait écrasé la nage de Roblox. Il coupait donc l'action et rendait la main. Drapeau allumé :
| État | Posture | Attaque |
|---|---|---|
| Nage | nos poses | **nouveau** : elle va au bout, les bras frappent, les jambes nagent, le corps se redresse |
| Escalade | nos poses | coupée, comme avant (les mains sont prises) |
| Assis, mort | inchangé | coupée, comme avant |

À décider : frapper en nageant. L'animation était coupée avant ; les dégâts viennent du serveur, que je n'ai pas modifié.

## Ce qu'on voit
- **Nage** : crawl en surface, brasse sous l'eau, pédalage sur place ; le corps s'incline selon la montée ou la descente.
- **Escalade** : échelle si l'obstacle est un `TrussPart`, sinon paroi. Le cycle suit la hauteur gagnée (2,4 et 2 studs), recule en descendant, s'arrête à l'arrêt.
- **Saut, chute, arrivée** : trois poids. Léger : dagues, arcs. Moyen : épées, lances, bâtons. Lourd : haches, masses, fléaux, arbalètes. L'arrivée joue dès 38 studs/s de chute, jamais en courant ni pendant un coup. Arme en main : jambes seules. Les grosses chutes restent à `animMetiers`.
- **Course** : penché, roulis et torsion propres à chaque arme, calés sur la jambe réelle ; la course de Roblox reste dessous.
- **Blessé** : sous 25 % de vie, jusqu'à 30 %. Dos voûté, pas inégal ; main gauche au côté seulement sans arme en main. Le dos se redresse en 0,07 s au premier coup. La vitesse ne change pas.
- En selle : rien, `MontureAffichage` garde le corps.

## Fichiers
Poses et réglages : `src/shared/data/gestes/Deplacement.lua`. Choix : `src/shared/logic/Deplacement.lua`. Articulations : `src/client/controllers/combat/DeplacementCorps.lua`. Crochet : `AnimPlayer.lua`.

## Tests et planche
`lune run tools/lune/run_tests --seulement Deplacement`. Planche : `art/preview/animations/deplacement.png`, refaite par `tools/apercus/exporter_deplacement.luau` puis `planche_vie.py`.

## À regarder dans Studio
Sens et angle du nageur, hauteur du corps à la surface, distance des mains au mur, passage de l'eau à la berge, allure de la course avec chaque arme, état des **autres** joueurs (`GetState` vu de loin).
