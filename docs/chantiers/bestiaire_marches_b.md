# Bestiaire, Marches B : lynx mousseux, hibou augure, sanglier chênelame

## État
| Monstre | État | Triangles | Pièces |
|---|---|---|---|
| lynx_mousseux | fini (tous les livrables, grille `fidelite.md`) | 4785 (+14 %) | 26 |
| hibou_augure | forme et couleurs seulement | environ 5240 (+14 %, à revérifier) | 15 |
| sanglier_chenelame | forme et couleurs seulement | environ 6580 (+10 %) | 26 |

## Fichiers
- Scripts : `art/blender/bestiaire/{lynx_mousseux,hibou_augure,sanglier_chenelame}.py`.
- Lynx : `art/export/bestiaire/lynx_mousseux/`, `art/preview/bestiaire/lynx_mousseux.{png,gif}`.

## Contrôles du lynx (27 décembre)
`kit.py --tout` : 0 erreur, 0 avis ; `tools/verifier_faces.py` : 0 objet au-dessus de 0,4 % (pire : 0,4 %).

## Film : palette du kit à corriger
La palette GIF du kit (MEDIANCUT) délave les yeux ambrés et le vert. Le film du lynx a été fait avec un lanceur de brouillon
qui mêle MEDIANCUT et MAXCOVERAGE (`scratchpad/bestiaire/outil/film.py`, même arguments que `kit.py`). Un simple `--tout` ou `--anim`
par `kit.py` réécrit le film délavé. Proposé à l'auteur du kit : dans `kit_anim.filmer`, moitié des couleurs par MEDIANCUT, moitié par MAXCOVERAGE.

## Reste à faire
1. Hibou : relire la forme (pupilles, ailes), animations, effets, `--tout`, film, `fidelite.md`.
2. Sanglier : derniers lichens à relire, animations, effets, `--tout`, film, `fidelite.md`.

## Non vérifié
Rien n'a été essayé dans Roblox Studio. Aucun branchement de code (le modèle est des données).
