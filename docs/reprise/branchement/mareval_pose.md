# Port-de-Mareval : ce qui manque (la ville est déjà en ligne)

La v2 a été publiée en privé le 28 décembre (400 poses, `docs/captures/mareval_v2/`). **Rien n'est reposé, déplacé,
remplacé ni supprimé.** Aucun terrain creusé. Tout ce qui suit est calculé sur `art/export/envoi/cote/` (relief et
poses), rien n'est essayé dans Studio.

## Pose (petite)

1. Ouvrir la place en Edit, là où `Workspace.Carte.Cote` existe.
2. Coller `docs/plans_villes/mareval/poser.luau` et le lancer ; relancer tant que la réponse commence par « à suivre ».
3. Il ne change que la **matière** du sol : 231 cases de talus pavé raide passent en craie, 1 816 cases d'herbe au pied
   des maisons hautes passent en pavé. `VIDER = true` remet les matières d'avant (gardées dans `Carte.Cote.SolMareval`).
4. `SLIM = false` par défaut dans le script (voir « Triangles »).

## À regarder dans Studio

- Le talus vers (-27575, 53, 1391).
- Les rues hautes : le pavé au pied des maisons ne doit pas faire une grande dalle grise. Sinon `VIDER = true`.
- La couleur : le pavé de la Côte est la matière `Pavement`, la craie `Limestone`.

## Lignes pour le pilote

### Positions d'histoire (`src/server/histoire/Chapitre2.lua` et `Chapitre3.lua`, non modifiés)

La ville posée a sa criée, sa capitainerie et la maison d'Oreline **sur le quai**. L'histoire envoie encore le joueur
dans la ville haute, à environ 300 studs. Tilda et Ronan sont en plus **dans une maison posée** (le joueur ne peut pas
les rejoindre à pied).

| Nom | Aujourd'hui | Proposé | Fichier |
|---|---|---|---|
| `criee_de_mareval` | -27430, 1010 | **-27734, 1035** | Chapitre2, `points` |
| `voiture_du_quai` | -27410, 1080 | **-27733, 1075** | Chapitre2, `points` |
| `port_de_mareval_marchand` | -27420, 1030 | **-27725, 1237** | Chapitre2, `marchand` |
| `port_de_mareval_capitaine` | -27500, 1050 | **-27695, 1182** | Chapitre2, `gens` |
| `port_marin` | -27440, 990 | **-27736, 1002** | Chapitre2, `gens` |
| `port_de_mareval_pecheuse` | -27470, 960 (dans un mur) | **-27753, 938** | Chapitre2, `gens` |
| `port_de_mareval_gardien` | -27455, 975 (dans un mur) | **-27732, 1089** (à côté de la voiture blanche, dont il descend) | Chapitre3, `gens` |

Les retours `c2_wenna` et `c3_oreille` (ville haute) restent libres et accessibles. Si les gens descendent au quai,
ils peuvent aussi y descendre (au choix : `{ x = -27734, z = 1035, y = 8 }`). Après ce changement, relancer les tests `Chapitre2`, `Chapitre3` et `HistoireComplete`.

### Services (`src/shared/data/ServicesVilleData.lua`, `port_de_mareval`)

| Service | Aujourd'hui | Proposé | Gêne |
|---|---|---|---|
| `passeur` | -27887.2, 5, 1280.1 | **-27883, 5, 1280** | le meuble toucherait une pile de sacs |
| `poste` | -27470, 59, 1064 | **-27474, 59, 1067** | le meuble toucherait le mur du poste de garde |

`coffre` : rien à changer. La gêne est calculée avec le meuble pris au plus large (orientation inconnue hors jeu).

### Rien à ajouter

Aucun repère invisible : le code lit les positions des données, pas des objets de la ville. Aucun modèle à envoyer.

## Contrôles

- 0 faute : rien dans l'eau hors quais, pont et navires ; chemin à pied vers chaque porte (209), chaque service et
  chaque point d'histoire (avec les positions proposées).
- Image : `art/preview/carte/mareval_plan.png` (regardée).
- Les chapitres cherchés : tous les `at(...)`, `person(...)` et retours de `src/server/histoire` à moins de 900 studs
  du centre ; seuls les chapitres 2 et 3 en ont.

## Triangles vus : le budget n'est PAS tenu aujourd'hui en jeu

| Vue (pire direction) | Modèles entiers | Avec versions lointaines |
|---|---|---|
| quai devant la criée | 1 328 254 | 320 092 |
| arrivée par la route | 1 702 138 | 337 328 |
| quai sud | 1 796 127 | 299 186 |
| quai nord | 1 492 891 | 329 327 |
| rue haute | 1 507 498 | 340 735 |

- « Entiers » est un calcul sans rien cacher (la mesure du 28 décembre dans Studio disait 846 837 depuis le quai).
- Le plafond de 500 000 n'est tenu **qu'avec** les versions lointaines (LOD1 au-delà de 150 studs, LOD2 au-delà de
  350). Les fichiers `_LOD1.glb` / `_LOD2.glb` existent, mais ils ne sont ni envoyés ni échangés en jeu : il faudrait
  les envoyer et écrire l'échange (aucun code ne le fait pour ces modèles ; `VilleLodController` ne sert que les
  anciens îlots). Je ne l'ai pas fait : il faudrait regrouper les modèles déjà posés et toucher au code client.
- Autre piste : `SLIM` (Roblox fabrique lui-même les versions lointaines). Il demande `StreamingEnabled`, reste en bêta
  et n'a jamais été essayé ici. La place n'a pas été vérifiée. Décision du pilote.

## Fichiers

- `tools/carte/mareval_ville.py`, `tools/carte/mareval_poser.gabarit.luau`
- `docs/plans_villes/mareval/pose.json`, `docs/plans_villes/mareval/poser.luau`
- `art/preview/carte/mareval_plan.png`

## Prouvé / non prouvé

- Prouvé hors Studio : positions libres et accessibles à pied sur le relief calculé ; `poser.luau` passe selene.
- Non prouvé : le script de peinture n'a jamais tourné dans Studio ; le sol et les collisions réels ; l'aspect du pavé ;
  les triangles réellement affichés.
