# Fiche de poses : Lances

> Fichier généré par `lune run tools/lune/generate_combat_docs` : ne pas modifier à la main.

Arme tenue : main droite. Longueur : 3.7 studs. Famille : melee.

## Combo d'attaque de base

| Coup | Durée (s) | Impact (s) | Enchaînement dès (s) | Avancée (studs) | Poses clés (instant) |
|---|---|---|---|---|---|
| 1 | 0.4 | 0.16 | 0.24 | 1.2 | guard (0) → w1 (0.09) → s1 (0.16) → f1 (0.23) → T1 (0.4) |
| 2 | 0.38 | 0.14 | 0.23 | 0.8 | T1 (0) → w2 (0.07) → s2 (0.14) → f2 (0.22) → T2 (0.38) |
| 3 | 0.44 | 0.2 | 0.26 | 0.8 | T2 (0) → w3 (0.12) → s3 (0.2) → f3 (0.28) → T3 (0.44) |
| 4 (finisher) | 0.6 | 0.3 | 0.36 | 3 | T3 (0) → w4 (0.15) → m4 (0.23) → n4 (0.27) → s4 (0.3) → h4 (0.4) → guard (0.6) |

## Poses

Repère du personnage, en studs : x vers sa droite, y vers le haut, z vers l'arrière.
Un champ absent reprend la valeur de la pose précédente.

| Pose | Bassin | Buste | Main d'arme | Direction de l'arme | Autre main |
|---|---|---|---|---|---|
| guard | lean 8, roll 0, x 0, y -0.52, yaw -30, z 0 | lean 6, tilt 0, yaw -18 | 0.9 ; -1.2 ; -0.05 | -0.18 ; 0.12 ; -1 |  |
| w1 | lean 4, yaw -36 | yaw -30 | 0.95 ; -1.1 ; 0.5 | -0.12 ; 0.05 ; -1 |  |
| s1 | lean 14, y -0.68, yaw -8 | lean 12, yaw -6 | 0.55 ; -0.75 ; -0.85 | -0.03 ; 0.03 ; -1 |  |
| f1 | — | — | 0.5 ; -0.7 ; -0.98 | — |  |
| T1 | lean 8, y -0.52, yaw -20 | lean 6, yaw -12 | 0.85 ; -1.05 ; -0.25 | -0.15 ; 0.12 ; -1 |  |
| w2 | lean 0, y -0.36, yaw -30 | lean -4, yaw -24 | 0.9 ; -0.8 ; 0.45 | -0.1 ; 0.12 ; -1 |  |
| s2 | lean 4, y -0.42, yaw -10 | lean 2, yaw -6 | 0.5 ; -0.25 ; -0.85 | -0.04 ; 0.2 ; -1 |  |
| f2 | — | — | 0.45 ; -0.2 ; -0.98 | -0.02 ; 0.22 ; -1 | — |
| T2 | lean 8, y -0.6, yaw -30 | lean 10, yaw -18 | 0.55 ; -1.2 ; -0.3 | 0.7 ; -0.2 ; -0.68 |  |
| w3 | lean 10, y -0.75, yaw -38 | lean 14, yaw -26 | 0.6 ; -1.3 ; -0.25 | 0.8 ; -0.3 ; -0.52 | — |
| s3 | lean 18, y -0.95, yaw 0 | lean 22, yaw 0 | 0.35 ; -1.35 ; -0.8 | 0 ; -0.34 ; -1 | — |
| f3 | lean 12, y -0.82, yaw 30 | lean 14, yaw 22 | -0.35 ; -1.25 ; -0.55 | -0.85 ; -0.28 ; -0.45 | — |
| T3 | lean 8, y -0.6, yaw -25 | lean 8, yaw -15 | 0.75 ; -1.1 ; 0.2 | -0.1 ; 0.05 ; -1 |  |
| w4 | lean 22, y -0.72, yaw -30 | lean 18, yaw -25 | 0.95 ; -1 ; 0.65 | -0.1 ; 0.03 ; -1 |  |
| m4 | lean 24, yaw -18 | — | — | — | — |
| n4 | — | — | 0.68 ; -0.86 ; -0.4 | — |  |
| s4 | lean 24, y -0.92, yaw -5 | lean 20, yaw -6 | 0.5 ; -0.75 ; -1.1 | 0 ; 0.02 ; -1 |  |
| h4 | — | — | 0.48 ; -0.72 ; -1.15 | — | — |

## Capacités

| Capacité | Briques et paramètres |
|---|---|
| Charge du héraut | `dash_slash` (arcs 1, debris true, distance 18) |
| Cercle de garde | `whirlwind` (radius 8, turns 1) |
