# Fiche de poses : Bâtons de feu

> Fichier généré par `lune run tools/lune/generate_combat_docs` : ne pas modifier à la main.

Arme tenue : main droite. Longueur : 4.5 studs. Famille : staff.

## Combo d'attaque de base

| Coup | Durée (s) | Impact (s) | Enchaînement dès (s) | Avancée (studs) | Poses clés (instant) |
|---|---|---|---|---|---|
| 1 | 0.42 | 0.18 | 0.25 | 0.6 | guard (0) → w1 (0.1) → s1 (0.18) → f1 (0.26) → T1 (0.42) |
| 2 | 0.42 | 0.18 | 0.25 | 0 | T1 (0) → w2 (0.1) → s2 (0.18) → f2 (0.26) → T2 (0.42) |
| 3 | 0.44 | 0.2 | 0.26 | 0 | T2 (0) → r1 (0.05) → r2 (0.09) → r3 (0.12) → r4 (0.15) → s3 (0.2) → f3 (0.28) → T3 (0.44) |
| 4 (finisher) | 0.85 | 0.5 | 0.51 | 0 | T3 (0) → raise (0.18) → channel (0.43) → slam (0.5) → hold (0.64) → guard (0.85) |

## Poses

Repère du personnage, en studs : x vers sa droite, y vers le haut, z vers l'arrière.
Un champ absent reprend la valeur de la pose précédente.

| Pose | Bassin | Buste | Main d'arme | Direction de l'arme | Autre main |
|---|---|---|---|---|---|
| guard | lean 4, roll 0, x 0, y -0.36, yaw -10, z 0 | lean 4, tilt 0, yaw -10 | 0.9 ; -0.95 ; -0.7 | 0.08 ; 0.92 ; -0.38 | -0.85 ; -0.95 ; -0.45 |
| w1 | yaw -26 | yaw -30 | 1 ; -0.6 ; 0.15 | 0.15 ; 0.6 ; -0.6 | -0.6 ; -0.5 ; -0.9 |
| s1 | lean 12, y -0.55, yaw 2 | lean 14, yaw 8 | 0.45 ; -0.35 ; -1.5 | -0.02 ; 0.12 ; -1 | -0.35 ; -0.25 ; -1.55 |
| f1 | — | — | 0.45 ; -0.32 ; -1.58 | — | -0.35 ; -0.2 ; -1.62 |
| T1 | lean 6, y -0.42, yaw -6 | lean 6, yaw 0 | 0.65 ; -0.65 ; -1 | -0.3 ; 0.55 ; -0.75 | -0.7 ; -0.75 ; -0.9 |
| w2 | yaw 24 | yaw 35 | -0.35 ; -0.35 ; -0.75 | -0.85 ; 0.35 ; -0.35 | -1.1 ; -0.7 ; -0.2 |
| s2 | lean 12, y -0.55, yaw -6 | lean 12, yaw -6 | 0.45 ; -0.35 ; -1.5 | 0 ; 0.1 ; -1 | -1 ; -0.55 ; -0.5 |
| f2 | yaw -18 | yaw -22 | 1.2 ; -0.45 ; -1 | 0.55 ; 0.12 ; -0.83 | — |
| T2 | lean 6, y -0.42, yaw -12 | lean 4, yaw -10 | 0.75 ; -0.6 ; -1 | 0.1 ; 0.85 ; -0.45 | -0.85 ; -0.85 ; -0.55 |
| r1 | — | lean -4, yaw -12 | 0.75 ; -0.35 ; -1.15 | 0 ; 1 ; -0.05 | — |
| r2 | — | — | 0.8 ; -0.35 ; -1.2 | 1 ; 0 ; -0.05 | — |
| r3 | — | — | 0.75 ; -0.4 ; -1.2 | 0 ; -1 ; -0.05 | — |
| r4 | — | — | 0.65 ; -0.35 ; -1.2 | -1 ; 0 ; -0.05 | — |
| s3 | lean 4, y -0.45, yaw -4 | lean -4, yaw 4 | 0.45 ; -0.25 ; -1.55 | 0 ; 0.15 ; -1 | -0.9 ; -0.4 ; -0.6 |
| f3 | — | lean -8 | 0.45 ; -0.18 ; -1.55 | 0 ; 0.25 ; -0.97 | — |
| T3 | — | lean 4, yaw -6 | 0.75 ; -0.75 ; -0.95 | 0.05 ; 0.85 ; -0.5 | -0.8 ; -0.8 ; -0.6 |
| raise | lean -6, y -0.3, yaw 0 | lean -10, yaw 0 | 0.3 ; 0.55 ; -0.45 | 0 ; 1 ; 0 |  |
| channel | lean -8 | lean -13 | 0.3 ; 0.65 ; -0.35 | — | — |
| slam | lean 18, y -1.42, yaw 0 | lean 26, yaw 0 | 0.35 ; -1.8 ; -1 | 0 ; 0.95 ; -0.32 |  |
| hold | — | lean 29 | — | — | — |

## Capacités

| Capacité | Briques et paramètres |
|---|---|
| Pilier de feu | `meteor` (count 1, radius 7) |
| Brasier canalisé | `channel` (duration 1.2, radius 6, ticks 5) |
