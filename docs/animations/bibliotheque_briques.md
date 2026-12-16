# Bibliothèque de briques d'ultimes et de capacités

> Fichier généré par `lune run tools/lune/generate_combat_docs` : ne pas modifier à la main.

Une brique est une chorégraphie paramétrable, construite sur le vocabulaire de poses de chaque
catégorie. Les dégâts et les portées viennent de `shared/data/combat/Balance`. Un ultime enchaîne
une à quatre briques ; il est composé à partir des données de l'arme (`shared/logic/combat/Profiles`).

## Mêlée (épées, dagues, lances, haches, masses, fléaux)

| Brique | Paramètres : min / max / défaut | Durée par défaut (s) | Impacts |
|---|---|---|---|
| `dash_slash` | arcs 1 / 3 / 2 ; debris (oui ou non, oui) ; distance 6 / 20 / 14 | 0.66 | 1 |
| `leap_slam` | distance 4 / 14 / 9 ; fissures 0 / 10 / 5 ; radius 5 / 12 / 8 | 0.92 | 1 |
| `whirlwind` | radius 5 / 10 / 7 ; turns 1 / 3 / 1 | 0.76 | 1 |
| `flurry` | count 3 / 6 / 4 | 0.8 | 4 |
| `wave` | cross (oui ou non, non) ; range 12 / 30 / 20 ; speed 60 / 120 / 85 ; width 3 / 8 / 5 | 0.76 | 1 |
| `charged_strike` | charge 0.2 / 0.6 / 0.35 ; radius 6 / 10 / 8 | 1 | 1 |
| `rising` | height 1 / 3 / 1.6 | 0.64 | 1 |
| `pierce` | range 8 / 16 / 12 | 0.62 | 1 |

## Arcs

| Brique | Paramètres : min / max / défaut | Durée par défaut (s) | Impacts |
|---|---|---|---|
| `volley` | count 2 / 5 / 3 | 0.89 | 3 |
| `charged_shot` | charge 0.2 / 0.6 / 0.35 ; range 40 / 60 / 50 | 0.93 | 1 |
| `backflip_shot` | count 1 / 5 / 3 ; distance 8 / 14 / 11 | 0.87 | 3 |
| `rain` | count 8 / 20 / 14 ; radius 6 / 12 / 9 | 0.95 | 3 |
| `fan_shot` | angle 20 / 60 / 40 ; count 3 / 7 / 5 | 0.6 | 1 |
| `kneel_shot` | range 40 / 60 / 48 | 0.85 | 1 |
| `spin_shot` | count 4 / 10 / 6 | 0.74 | 6 |
| `ground_shot` | radius 5 / 9 / 7 | 0.66 | 1 |

## Arbalètes

| Brique | Paramètres : min / max / défaut | Durée par défaut (s) | Impacts |
|---|---|---|---|
| `volley` | count 2 / 5 / 3 | 0.62 | 3 |
| `charged_shot` | charge 0.2 / 0.6 / 0.35 ; range 40 / 60 / 50 | 0.93 | 1 |
| `backflip_shot` | count 1 / 5 / 3 ; distance 8 / 14 / 11 | 0.87 | 3 |
| `rain` | count 8 / 20 / 14 ; radius 6 / 12 / 9 | 0.95 | 3 |
| `fan_shot` | angle 20 / 60 / 40 ; count 3 / 7 / 5 | 0.6 | 1 |
| `kneel_shot` | range 40 / 60 / 48 | 0.85 | 1 |
| `spin_shot` | count 4 / 10 / 6 | 0.74 | 6 |
| `ground_shot` | radius 5 / 9 / 7 | 0.66 | 1 |

## Bâtons

| Brique | Paramètres : min / max / défaut | Durée par défaut (s) | Impacts |
|---|---|---|---|
| `bolt` | count 1 / 4 / 2 | 0.6 | 2 |
| `channel` | duration 0.8 / 2 / 1.2 ; radius 5 / 9 / 7 ; ticks 3 / 8 / 5 | 1.68 | 5 |
| `nova` | radius 7 / 12 / 9 | 0.9 | 1 |
| `meteor` | count 1 / 5 / 2 ; radius 6 / 10 / 8 | 1.14 | 2 |
| `beam` | range 20 / 40 / 30 ; width 2 / 5 / 3 | 1 | 3 |
| `whirl` | radius 6 / 10 / 8 ; turns 1 / 2 / 1 | 0.8 | 1 |
| `leap_cast` | height 1 / 3 / 1.5 ; radius 6 / 9 / 7 | 0.95 | 1 |
| `summon` | count 4 / 10 / 6 ; radius 6 / 10 / 8 | 1.05 | 2 |
