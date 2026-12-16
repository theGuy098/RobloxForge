# Fiche de poses : Haches

> Fichier généré par `lune run tools/lune/generate_combat_docs` : ne pas modifier à la main.

Arme tenue : main droite. Longueur : 2.6 studs. Famille : melee.

## Combo d'attaque de base

| Coup | Durée (s) | Impact (s) | Enchaînement dès (s) | Avancée (studs) | Poses clés (instant) |
|---|---|---|---|---|---|
| 1 | 0.52 | 0.24 | 0.31 | 1.2 | guard (0) → w1 (0.16) → s1 (0.24) → f1 (0.32) → T1 (0.52) |
| 2 | 0.56 | 0.26 | 0.34 | 1.2 | T1 (0) → w2 (0.18) → s2 (0.26) → f2 (0.34) → T2 (0.56) |
| 3 (finisher) | 0.8 | 0.42 | 0.48 | 1.5 | T2 (0) → w3 (0.28) → w3h (0.35) → s3 (0.42) → f3 (0.55) → guard (0.8) |

## Poses

Repère du personnage, en studs : x vers sa droite, y vers le haut, z vers l'arrière.
Un champ absent reprend la valeur de la pose précédente.

| Pose | Bassin | Buste | Main d'arme | Direction de l'arme | Autre main |
|---|---|---|---|---|---|
| guard | lean 6, roll 0, x 0, y -0.56, yaw -22, z 0.15 | lean 4, tilt 0, yaw -26 | 1.05 ; -0.5 ; -0.6 | 0.5 ; 0.8 ; 0.33 |  |
| w1 | yaw -34, z 0.25 | lean -6, tilt 6, yaw -45 | 0.95 ; 0.55 ; 0.15 | 0.35 ; 0.8 ; 0.5 | — |
| s1 | lean 16, y -0.75, yaw 5, z -0.2 | lean 20, tilt -8, yaw 8 | 0.15 ; -0.6 ; -1.35 | -0.3 ; -0.25 ; -0.92 | — |
| f1 | yaw 20 | lean 24, yaw 34 | -0.5 ; -1.15 ; -0.85 | -0.55 ; -0.7 ; -0.45 | — |
| T1 | y -0.65, yaw 14 | lean 14, tilt 0, yaw 30 | -0.45 ; -0.85 ; -0.85 | -0.75 ; -0.25 ; -0.6 | — |
| w2 | lean 8, yaw 26, z 0 | lean 8, yaw 55 | -0.5 ; -0.45 ; -0.55 | -0.65 ; 0.1 ; 0.75 | — |
| s2 | lean 12, y -0.75, yaw -5, z -0.2 | lean 14, yaw -5 | 0.4 ; -0.4 ; -1.35 | 0.05 ; 0 ; -1 | — |
| f2 | yaw -30 | lean 10, yaw -55 | 1.2 ; -0.45 ; -0.5 | 0.7 ; 0 ; 0.72 | — |
| T2 | y -0.55, yaw -24 | lean 4, yaw -38 | 0.95 ; -0.35 ; -0.35 | 0.5 ; 0.5 ; 0.7 | — |
| w3 | lean -10, y -0.35, yaw 0, z 0.1 | lean -18, yaw 0 | 0.15 ; 0.95 ; 0.15 | 0.05 ; 0.7 ; 0.72 |  |
| w3h | lean -12 | — | 0.15 ; 1 ; 0.25 | 0.05 ; 0.55 ; 0.83 | — |
| s3 | lean 22, y -1, z -0.25 | lean 32 | 0.2 ; -1.15 ; -1.35 | 0 ; -0.75 ; -0.66 | — |
| f3 | — | lean 34 | 0.2 ; -1.2 ; -1.3 | — | — |

## Capacités

| Capacité | Briques et paramètres |
|---|---|
| Fendoir tournoyant | `whirlwind` (radius 7, turns 2) |
| Fracas | `leap_slam` (distance 10, fissures 5, radius 8) |
