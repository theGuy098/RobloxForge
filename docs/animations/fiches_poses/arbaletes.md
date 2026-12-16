# Fiche de poses : Arbalètes

> Fichier généré par `lune run tools/lune/generate_combat_docs` : ne pas modifier à la main.

Arme tenue : main gauche. Longueur : 2.2 studs. Famille : crossbow.

## Combo d'attaque de base

| Coup | Durée (s) | Impact (s) | Enchaînement dès (s) | Avancée (studs) | Poses clés (instant) |
|---|---|---|---|---|---|
| 1 | 0.34 | 0.1 | 0.2 | 0 | guard (0) → aim (0.06) → aim (0.1) → recoil (0.15) → guard (0.34) |
| 2 | 0.34 | 0.1 | 0.2 | 0 | guard (0) → aim (0.06) → aim (0.1) → recoil (0.15) → guard (0.34) |
| 3 | 0.5 | 0.1 | 0.3 | 0 | guard (0) → aim (0.1) → recoil (0.14) → low (0.2) → string (0.27) → pull (0.38) → trigger (0.45) → guard (0.5) |
| 4 (finisher) | 0.75 | 0.45 | 0.45 | -2.5 | guard (0) → kneel (0.22) → kneel (0.45) → kneelRecoil (0.52) → kneel (0.62) → guard (0.75) |

## Poses

Repère du personnage, en studs : x vers sa droite, y vers le haut, z vers l'arrière.
Un champ absent reprend la valeur de la pose précédente.

| Pose | Bassin | Buste | Main d'arme | Direction de l'arme | Autre main |
|---|---|---|---|---|---|
| guard | lean 6, roll 0, x 0, y -0.42, yaw -6, z 0 | lean 6, tilt 0, yaw -8 | -0.05 ; -0.1 ; -1.5 | 0 ; 0 ; -1 | 0.3 ; 0.05 ; -0.6 |
| aim | — | lean 8 | -0.05 ; -0.08 ; -1.52 | — | — |
| recoil | z 0.14 | lean -3 | -0.05 ; 0.08 ; -1.36 | 0 ; 0.14 ; -1 | 0.32 ; 0.2 ; -0.45 |
| low | — | lean 14 | -0.05 ; -0.65 ; -1.25 | 0 ; -0.35 ; -0.94 | 0.3 ; -0.45 ; -0.6 |
| string | — | — | — | — | 0.05 ; -0.6 ; -0.95 |
| pull | — | lean 10 | — | — | 0.3 ; -0.6 ; -0.4 |
| trigger | — | — | — | — | 0.32 ; -0.4 ; -0.6 |
| kneel | lean 8, y -1.28 | lean 6 | -0.05 ; -0.1 ; -1.45 | 0 ; 0 ; -1 | 0.3 ; 0.05 ; -0.55 |
| kneelRecoil | y -1.2, z 0.45 | lean -10 | -0.05 ; 0.2 ; -1.2 | 0 ; 0.25 ; -0.97 | 0.32 ; 0.3 ; -0.35 |

## Capacités

| Capacité | Briques et paramètres |
|---|---|
| Bond arrière | `backflip_shot` (count 3, distance 12) |
| Salve en éventail | `fan_shot` (angle 40, count 5) |
