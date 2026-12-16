# Fiche de poses : Arcs

> Fichier généré par `lune run tools/lune/generate_combat_docs` : ne pas modifier à la main.

Arme tenue : main gauche. Longueur : 2.4 studs. Famille : bow.

## Combo d'attaque de base

| Coup | Durée (s) | Impact (s) | Enchaînement dès (s) | Avancée (studs) | Poses clés (instant) |
|---|---|---|---|---|---|
| 1 | 0.4 | 0.26 | 0.24 | 0 | guard (0) → quiver (0.05) → nock (0.11) → draw (0.21) → release (0.26) → follow (0.32) → ready (0.4) |
| 2 | 0.36 | 0.23 | 0.22 | 0 | ready (0) → quiver (0.04) → nock (0.1) → draw (0.19) → release (0.23) → follow (0.29) → ready (0.36) |
| 3 | 0.36 | 0.23 | 0.22 | 0 | ready (0) → quiver (0.04) → nock (0.1) → draw (0.19) → release (0.23) → follow (0.29) → ready (0.36) |
| 4 (finisher) | 0.7 | 0.52 | 0.42 | -1.5 | ready (0) → quiver (0.08) → nock (0.17) → kneel (0.3) → full (0.5) → release (0.52) → recoil (0.6) → guard (0.7) |

## Poses

Repère du personnage, en studs : x vers sa droite, y vers le haut, z vers l'arrière.
Un champ absent reprend la valeur de la pose précédente.

| Pose | Bassin | Buste | Main d'arme | Direction de l'arme | Autre main |
|---|---|---|---|---|---|
| guard | lean 4, roll 0, x 0, y -0.36, yaw -15, z 0 | lean 4, tilt 0, yaw -55 | -0.35 ; -0.55 ; -1.6 | 0 ; 0 ; -1 | 0.25 ; -0.55 ; -0.55 |
| quiver | — | — | -0.3 ; 0.05 ; -1.55 | — | 0.55 ; 0.85 ; 0.75 |
| nock | — | — | -0.25 ; 0.2 ; -1.45 | 0 ; 0 ; -1 | -0.1 ; 0.2 ; -1 |
| draw | — | yaw -62 | -0.15 ; 0.45 ; -2.25 | — | 0.12 ; 0.55 ; -0.1 |
| release | — | — | -0.15 ; 0.45 ; -2.3 | 0 ; -0.05 ; -1 | 0.45 ; 0.65 ; 0.45 |
| follow | — | — | -0.2 ; 0.3 ; -2.1 | 0 ; -0.15 ; -1 | 0.65 ; 0.55 ; 0.65 |
| ready | — | yaw -55 | -0.25 ; 0.15 ; -1.8 | 0 ; 0 ; -1 | 0.45 ; 0.2 ; 0.2 |
| kneel | lean 6, y -1.2 | — | — | — | — |
| full | — | lean 6, yaw -66 | -0.1 ; 0.5 ; -2.3 | — | 0.2 ; 0.55 ; 0.05 |
| recoil | y -1, z 0.35 | — | -0.15 ; 0.6 ; -2.15 | 0 ; 0.1 ; -1 | 0.65 ; 0.7 ; 0.55 |

## Capacités

| Capacité | Briques et paramètres |
|---|---|
| Pluie de flèches | `rain` (count 14, radius 9) |
| Flèche perforante | `charged_shot` (charge 0.35, range 55) |
