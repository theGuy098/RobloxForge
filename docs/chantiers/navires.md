# Chantier navires (3D) : demandes 16, 17 et 35

Modèles dans `art/export/carte/navires/` (GLB, `_LOD1`, `_LOD2`, `manifeste.json`), script `art/blender/carte/navires.py`,
planche `art/preview/carte/navires.png`. `controle_studio` et `verifier_faces` : 0 erreur. **Rien n'est essayé dans Roblox Studio.**

## Repère
z = 0 = ligne d'eau (`ligne_d_eau` au manifeste). Proue vers +X, passerelle et quai du côté -Y (GLB : +Z). Poser le modèle
avec son origine à la hauteur de l'eau.

## Mesures
| Modèle | Longueur × largeur × haut (hors tout) | Tirant d'eau | Pont | Triangles (LOD1 / LOD2) |
|---|---|---|---|---|
| `trois_mats_passeurs` | 165,5 × 43,6 × 112,6 (coque 124 × 30) | 9,9 | 7 à 8 ; gaillard 11,8 ; dunette 13,5 | 29 860 (9 852 / 1 640) |
| `cogue_marchande` | 86,8 × 37,6 × 72,8 (coque 70 × 25) | 6,8 | 6 à 8,2 ; châteaux 12 et 11 | 17 576 (5 800 / 964) |
| `sloop_peche` | 66,6 × 21,1 × 47,3 (coque 46 × 16) | 4,6 | 3,4 à 4,9 | 11 242 (3 708 / 612) |
| `barque_rames` | 17,4 × 6,0 × 5,2 | 1,2 | plancher 0,2 | 2 638 (860 / 144) |
| `barque_mat` | 20,1 × 7,1 × 15,1 | 1,4 | 0,2 | 2 988 (984 / 164) |
| `barque_tableau` | 14,6 × 7,2 × 7,4 | 1,2 | 0,2 | 2 972 (972 / 160) |
| `barque_plate_croquevase` | coque 16 × 6,7 (21,5 avec l'aviron) × 5,4 | 0,6 | 0,25 | 2 602 (856 / 148) |

8 pièces au plus : `Coque`, `Carene`, `Pont`, `Bois`, `Voile`, `Corde`, `Fer`, `Glow` (Neon). Collisions simples, `points` et
`lumieres` au manifeste. Les MeshPart s'importent **sans collision** ; créer les boîtes invisibles.

## Amarrage à Port-de-Mareval (bassin de 350 × 340)
Les données (`VillePlanData`, plan directeur, `cote_port`) ne donnent **pas** la position du bassin : à choisir dans Studio.
Règles : quai dont le dessus est 5 au-dessus de l'eau ; bord du quai à y = -(demi-largeur de coque + 3) du navire, soit
18 (trois-mâts), 15,5 (cogue), 11 (sloop) studs du centre.
Avec les modules `quai_droit` de `cote_port` (dessus z = 12, face mer à y = -8) : eau à z = 7 dans le repère du quai
(entre la marée haute 8,5 et la basse 3 conseillées), navire tourné de 180°, centre à y = -8 - (demi-largeur + 3).
Disposition conseillée : trois-mâts et cogue bout à bout sur le grand côté (compter 270 studs avec 15 de jeu), sloop sur un
côté perpendiculaire, barques près de `quai_escalier` (eau libre, sans passerelle).

## Passerelle et amarres (repère du modèle, x, y, z)
| Modèle | Pied sur le quai | Arrivée sur le pont | Amarres côté quai |
|---|---|---|---|
| trois-mâts | (9 ; -23,2 ; 5) | (9 ; -14,8 ; 7) | (-38 ; -19,5 ; 5) et (42 ; -19,5 ; 5) |
| cogue | (-2 ; -20,6 ; 5) | (-2 ; -12,2 ; 6) | (-22 ; -17 ; 5) et (26 ; -17 ; 5) |
| sloop | (-4 ; -11,8 ; 5) | (-4 ; -7,7 ; 3,45) (elle descend) | (-23 ; -12,5 ; 5) et (20 ; -12,5 ; 5) |

La passerelle et les amarres font partie du GLB : sans quai à la bonne hauteur, elles flottent.

## Barques et Croquevase
Barques : point `amarre` à la proue, `rameur` et `passager`. Barque plate : `place_1` à `place_4`, `rameur` à la poupe (-X),
à déplacer le long des `lignes_eau` de `docs/plans_villes/croquevase/plan.json`. Lanterne à 4,8 : passe sous les ponts (7).

## Branchement et réserves
Aucun code à ajouter. Studio pose les modèles (demandes 16, 17, 35).
- Marche (passerelle, escaliers, ponts) non simulée ni essayée.
- La planche montre l'état final (refaite après les dernières retouches).
- Pas d'intérieur sous le pont ; écoutilles et portes peintes, closes. Le trois-mâts seul est pensé pour la visite.
