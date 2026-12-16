# Fiche de poses : Masses

> Fichier généré par `lune run tools/lune/generate_combat_docs` : ne pas modifier à la main.

Arme tenue : main droite. Longueur : 3.1 studs. Famille : melee.

## Combo d'attaque de base

| Coup | Durée (s) | Impact (s) | Enchaînement dès (s) | Avancée (studs) | Poses clés (instant) |
|---|---|---|---|---|---|
| 1 | 0.6 | 0.28 | 0.36 | 1 | guard (0) → w1 (0.21) → s1 (0.28) → f1 (0.36) → T1 (0.6) |
| 2 | 0.62 | 0.3 | 0.37 | 1 | T1 (0) → w2 (0.22) → s2 (0.3) → f2 (0.38) → T2 (0.62) |
| 3 (finisher) | 0.9 | 0.5 | 0.54 | 2 | T2 (0) → c3 (0.2) → w3 (0.34) → w3b (0.43) → s3 (0.5) → h3 (0.66) → guard (0.9) |

## Poses

Repère du personnage, en studs : x vers sa droite, y vers le haut, z vers l'arrière.
Un champ absent reprend la valeur de la pose précédente.

| Pose | Bassin | Buste | Main d'arme | Direction de l'arme | Autre main |
|---|---|---|---|---|---|
| guard | lean 10, roll 0, x 0, y -0.6, yaw -14, z 0 | lean 12, tilt 0, yaw -10 | 0.55 ; -1.2 ; -0.75 | 0.12 ; -0.42 ; -0.9 |  |
| w1 | lean 6, x 0.25, yaw -36 | lean 6, yaw -45 | 1.05 ; -0.9 ; 0.1 | 0.65 ; -0.25 ; 0.72 | — |
| s1 | lean 12, x 0, y -0.7, yaw 0 | lean 16, yaw 0 | 0.35 ; -1.05 ; -1.2 | 0 ; -0.18 ; -1 | — |
| f1 | roll 6, x -0.3, y -0.66, yaw 32 | lean 14, tilt -8, yaw 45 | -0.65 ; -0.95 ; -0.65 | -0.8 ; -0.12 ; 0.58 | — |
| T1 | roll 0, x -0.2, yaw 24 | lean 14, tilt 0, yaw 30 | -0.55 ; -1.05 ; -0.55 | -0.7 ; -0.55 ; 0.45 | — |
| w2 | lean 14, y -0.82, yaw 28 | lean 18, yaw 40 | -0.65 ; -1.3 ; -0.45 | -0.7 ; -0.55 ; 0.45 | — |
| s2 | lean 6, x 0, y -0.55, yaw 0 | lean 8, yaw -4 | 0.2 ; -0.6 ; -1.35 | 0.05 ; -0.05 ; -1 | — |
| f2 | lean -4, y -0.32, yaw -26 | lean -8, yaw -36 | 1 ; 0.45 ; -0.4 | 0.55 ; 0.8 ; 0.2 | — |
| T2 | y -0.45, yaw -18 | lean 0, yaw -20 | 0.75 ; 0.15 ; -0.5 | 0.35 ; 0.9 ; 0.25 | — |
| c3 | lean 10, y -0.95 | lean 14 | 0.55 ; -0.4 ; -0.7 | 0.2 ; 0.7 ; 0.6 | — |
| w3 | lean -10, y -0.2, yaw 0 | lean -18, yaw 0 | 0.15 ; 0.95 ; 0.1 | 0.05 ; 0.55 ; 0.83 |  |
| w3b | — | — | 0.15 ; 1 ; 0.05 | 0 ; 0.9 ; 0.4 | — |
| s3 | lean 24, y -1.15, z -0.2 | lean 34 | 0.15 ; -1.25 ; -1.25 | 0 ; -0.85 ; -0.52 | — |
| h3 | — | lean 36 | — | — | — |

## Capacités

| Capacité | Briques et paramètres |
|---|---|
| Onde de choc | `leap_slam` (distance 6, fissures 8, radius 11) |
| Balayage titanesque | `charged_strike` (charge 0.4, radius 9) |
