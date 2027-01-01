# Branchement : combats des boss qui n'en avaient pas (agent phases_boss)

Drapeaux `bossPhasesNouveaux` **et** `bossTelegraph` (il faut les deux : sans le second le joueur ne verrait pas les zones). Éteints : rien ne change. Rien n'est vu dans Studio.

Fichiers : `src/shared/data/boss/`, `src/shared/data/textes/BossNouveaux.lua`, `src/server/services/BossMondeCombat.lua` (neuf), `tests/{BossNouveaux,BossMondeCombat}.spec.lua`.
Raccords : `WorldService.lua` (création, gardien, coups, réapparition), `MonsterService.lua` (un boss piloté ne poursuit ni n'attaque), `DungeonService.lua` (`bossKilled` à la victoire, sans drapeau : succès et quêtes seulement, ni butin ni XP en plus), un test ajouté à `DungeonService.spec.lua`.

## Fichiers réservés (pilote)
- `ServerConfig.lua` : le drapeau et le texte sont déjà déclarés. Pour essayer, ajouter `"bossPhasesNouveaux",` au profil qui a déjà `"bossTelegraph"` (commentaire du drapeau : « service prêt »).
- Aucun `init` : `WorldService` démarre le service. Aucun remote neuf.
- `data/monstres/gestes_attaques.lua`, table `boss` (autre agent) : `[id] = { [attaque] = skill.gesture }` de chaque fiche pour les poses (gestes vérifiés pour chaque corps).

## Ce qui se passe en jeu
- Le repaire de la créature rare n'en a plus qu'une : boss endormi, réveil à 45 studs, attaques annoncées, vie pour un joueur = `healthSeconds`, renforcé par combattant (`BossScaling`, même sans `bossEchelle`).
- Plus personne à 90 studs pendant 6 s : il rentre, vie rendue, anciens coups oubliés. Mort : butin de boss partagé, un `bossKilled` par vainqueur, retour après 900 s.
- `gardien_de_la_forge` : niveau 191, modèle `golem_duo_noir_blanc` x2 (les espèces de forge du bestiaire sont retirées tant que leur modèle n'est pas prêt). Posé à (9760, -16720), replat sec de la terrasse de la cathédrale : à plus de 250 studs de tout point d'histoire (test : plus de 150) et hors des villes. Il ne frappe pas à plus de 90 studs : aucune scène de c8_09 n'est à sa portée. Hauteur : le terrain, sinon la carte si `terrainContinent` est allumé, sinon il n'apparaît pas.

## À regarder dans Studio
Zones visibles et au bon endroit (sol en pente), taille du boss face à ses zones, la poussée de certaines attaques, le replat du gardien (bâtiments de la cathédrale : non vérifiés ici).

## Boss (simulation : joueur moyen au niveau du boss, le vrai moteur `DungeonBoss`)
Seul : 60 combats. Trois : 40. Sans esquiver, personne ne gagne (0 %). Toutes les attaques ont au moins 1,2 s de signal.

| Boss | Niveau, lieu | Son idée | Phases | Seul : victoires, durée | Trois : victoires, durée |
|---|---|---|---|---|---|
| golem_livre_rose | 19, Bibliothèque | pages en éventail, le livre qui se referme | 3 | 88 %, 3 min 25 | 100 %, 2 min 33 |
| chauve_souris_geode | 23, Galerie murée | coques sur les côtés, gueule devant | 3 | 100 %, 3 min 25 | 100 %, 2 min 33 |
| golem_duo_noir_blanc | 25, Galerie murée | une moitié puis l'autre | 3 | 100 %, 3 min 42 | 100 %, 2 min 45 |
| trex_rouge_flamme | 32, braises | ruée qui laisse des braises, halo qui retombe | 3 | 90 %, 3 min 34 | 100 %, 2 min 39 |
| mage_horloge | 34, Bibliothèque | aiguilles qui tournent, tic-tac dehors/dedans | 4 | 96 %, 3 min 37 | 100 %, 2 min 42 |
| djinn_soleil_noir | 35, désert | éclipse : près ou loin, étoile à 4 branches | 3 | 86 %, 3 min 34 | 100 %, 2 min 39 |
| dragon_sakura_blanc | 36, jungle | six pétales, se tenir entre deux | 3 | 95 %, 3 min 34 | 100 %, 2 min 39 |
| dragon_lune_orange | 37, steppe | devant et derrière (croissant, queue, pleine lune) | 3 | 100 %, 3 min 42 | 100 %, 2 min 45 |
| oni_tambours | 39, volcan | le rythme : avancer dans ce qui vient de frapper | 3 | 95 %, 3 min 42 | 100 %, 2 min 45 |
| baleine_navire_squelette | 42, côte | bordées de canons, marée en rouleaux | 3 | 93 %, 3 min 42 | 100 %, 2 min 45 |
| baleine_navire_etoile | 44, Fêlure | constellation à retenir | 4 | 88 %, 3 min 45 | 100 %, 2 min 48 |
| gardien_de_la_forge | 191, forge | soufflet, marteau à parer, trempe | 3 | 85 %, 3 min 50 | 100 %, 2 min 52 |

## Tests
`BossNouveaux` 5/5, `BossMondeCombat` 10/10 (drapeaux éteints, réveil, trois joueurs, phase, départ, mort, gardien et sa distance), `DungeonService` 20/20, `BossMondeServeur` 12/12, `DungeonSimulation` 35/35.

## Non prouvé
Durées calculées avec les dégâts de référence (plus courtes avec une bonne arme). Le joueur simulé se place sans erreur quand il réagit. Le dessin côté client, l'animation et le modèle agrandi du gardien n'ont pas été vus.
