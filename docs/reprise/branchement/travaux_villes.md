# Travaux des villes, chapitres 1 à 8 (drapeau `travauxVilles`, avec `story`)

Un petit travail par chapitre (`src/server/histoire/TravauxVilles.lua`, textes au serveur seulement), avec un mot
sur un système s'il est allumé (guilde, faction, donjon, monture, maison, enchères, guilde de joueurs, contrats), et
des charrettes vers les lieux déjà connus. Éteint : rien ne change.

## Lignes du pilote
- `ServerConfig.lua`, features : `travauxVilles = false,`. Rien d'autre (aucun texte partagé, aucun remote).

## Avant / après (joueur simulé ; marche à pied en ligne droite à 16 studs/s ; chasse avec la seule XP du récit)
| Chapitre | Marche de retour > 3 min, avant (min) | après | Chasse imposée avant (min, pire) | après |
|---|---|---|---|---|
| 1 | 92 | 37 (c1_07) | 15 (4) | 10 (4) |
| 2 | 78 | 0 | 2 (1) | 0 |
| 3 | 188 | 0 | 4 (1) | 0 |
| 4 | 0 | 0 | 682 (120) | 675 (118) |
| 5 | 36 | 22 (c5_04) | 1267 (236) | 1262 (236) |
| 6 | 60 | 0 | 1858 (292) | 1853 (287) |
| 7 | 0 | 0 | 3628 (519) | 3623 (519) |
| 8 | 55 | 55 (c8_05, c8_12) | 4757 (580) | 4752 (580) |

Deux étapes identiques de suite : aucune réelle (les doublons vus sont des variantes selon les choix).

## Décision à prendre (créateur)
Des chapitres 4 à 8, les verrous de niveau demandent environ 270 heures de chasse avec l'XP du récit seule (46 trous
de plus de 4 min). De petits travaux ne peuvent pas combler cela sans fausser la courbe. Il faut choisir : baisser les
niveaux des quêtes, grossir leur XP, ou assumer la chasse (contrats, donjons) et le dire au joueur.

## Limites
- La charrette part quand l'objectif s'ouvre juste après le précédent. Après une attente de niveau, pas de
  charrette (pour ne pas arracher le joueur à un combat) : c1_07 (1er objectif), c5_04, c8_05, c8_12.
- Positions des travaux : près du centre des villes, jamais vues ; à contrôler dans Studio (sol, eau, murs), comme
  la charrette.
