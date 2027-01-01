# Branchement : combats des boss qui n'en avaient pas (agent phases_boss)

Drapeau `bossPhasesNouveaux` (éteint). **Les fiches sont prêtes et simulées, mais aucun service ne les joue encore dans le monde** : allumer le drapeau seul ne change rien. Rien n'est vu dans Studio.

Fichiers : `src/shared/data/boss/` (`Formes`, `Catalogue`, une fiche par boss), `src/shared/data/textes/BossNouveaux.lua`, `tests/BossNouveaux.spec.lua`.

## À brancher (pilote)
1. `ServerConfig.lua` `features` : `bossPhasesNouveaux = false,` (et `FeatureFlags.spec.lua`).
2. `StringsExtra.lua` : `BossNouveaux = optional("BossNouveaux", "bossPhasesNouveaux"),`
3. Le jouer (à écrire) : `Catalogue.pour(espece, ServerConfig.features)` rend une fiche au format de `logic/DungeonBoss` (`new`, `tick`, `hurt`, `stagger`), comme `DungeonRun` le fait pour un donjon ; annonces par le même message `BossTelegraph` que `DungeonLocalHost.telegraph`. Côté monde, les 11 créatures sont aujourd'hui des monstres rares (`creatures_rares`, `Boss = false`, PV x1,6) : il faut que `WorldService` leur donne `healthSeconds` x dégâts de référence, `Boss = true`, et coupe leurs attaques ordinaires (`MonsterService`).
4. Poses : ajouter dans `data/monstres/gestes_attaques.lua`, `boss`, la ligne `[id] = { [attaque] = skill.gesture }` de chaque fiche (gestes communs déjà vérifiés pour chaque corps).
5. `gardien_de_la_forge` (quête c8_09) n'a ni modèle ni apparition : à poser au repère `gardien_de_la_forge`.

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
`lune run tools/lune/run_tests BossNouveaux` (5/5, imprime le tableau). Après branchement : `StringsExtra FeatureFlags`.

## Non prouvé
Durées calculées avec les dégâts de référence (plus courtes avec une bonne arme). Le joueur simulé se place sans erreur quand il réagit : le ressenti au téléphone reste à régler. Lisibilité des zones nombreuses (pétales, bordées) à regarder dans Studio.
