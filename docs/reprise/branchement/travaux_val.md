# Petits travaux du Val d'Aube (drapeau `travauxVal`, avec `story`)

Six travaux intercalés dans le prologue (données : `data/histoire/TravauxVal.lua`), 2 ou 3 répliques, XP qui manquait.
Après la cave, le joueur est ramené au Val. Éteint : rien ne change.

## Lignes du pilote
- `ServerConfig.lua`, features : `travauxVal = false,` (et profil `tranche` si voulu).
- `StringsExtra.lua`, `packs` : `TravauxVal = optional("TravauxVal", "travauxVal"),` (textes lus aussi par le client).
- `travauxVal` allumé avec `peche`, `cuisine`, `recolte` éteints : gestes simples à la place.
- Guilde de joueurs (premiers pas, niveau 10) : rien à brancher.

## Première heure, joueur simulé (estimation : 16 studs/s, durées supposées par geste ; combats non mesurés)
| Partie | Avant (minutes) | Après (minutes) |
|---|---|---|
| lanterne, La main bandée | 0-3 | 0-3 |
| chasse imposée niv. 2 | 3-5 | - |
| farine d'Odile | - | 3-4 |
| Le métal du colosse (forge) | 5-10 | 4-9 |
| chasse imposée niv. 4 | 10-17 | - |
| ruban de Nils, clôture de Bastien | - | 9-12 |
| Le pain d'abord (récolte, cuisine) | 17-19 | 12-14 |
| chasse imposée niv. 6 | 19-23 | - |
| poisson pour Mahaut (pêche) | - | 14-15 |
| Trois toits | 23-25 | 15-17 |
| chasse imposée niv. 8 | 25-30 | - |
| plat de Nils, bois pour l'hiver | - | 17-20 |
| La charrette de Nell | 30-35 | 20-25 |
| chasse niv. 10 | 35-36 | - |
| cave, Dormeur, premier livre | 36-49 | 25-38 |

Chasse imposée par le niveau : 19 min avant, 0 après (test). Jamais deux chasses de suite (test).
Reste au-delà de 3 min : le donjon de la cave (durée de jeu, pas un trou).

## Vérifié / pas vérifié
- `tests/TravauxVal.spec.lua` (récit entier avec travaux, 12 parties, six mondes), `HistoireComplete` verts.
- Pas vu dans Studio : placement des 13 nouveaux points (piquets, ruban, sac, rive au nord à environ 300 studs),
  pêche à cet endroit (l'eau y est d'après la carte), retour après la cave.
- Les habitants Mahaut et Bastien parlent depuis un point devant chez eux (comme au prologue), pas depuis leur
  personnage. La flèche pendant la pêche suit le point de la rive.
- Le poisson demandé est un gardon, mais toute prise compte.
