# Chantier val_daube_nature : lieux de l'histoire et campagne (Val d'Aube, Marches Sylvestres)

Modèles 3D par script Blender. Rien n'est branché ni testé dans Roblox Studio.

## Ce qui existe
| Lot | Modèles | État |
|---|---|---|
| Colosse tombé | `colosse_haut`, `colosse_bas`, `colosse_tete`, `colosse_main_fermee`, `colosse_main_ouverte` | exporté, relu, regardé |

Fichiers : `art/export/carte/val_daube_nature/` (GLB, `_LOD1.glb`, `manifeste.json`), aperçus `art/preview/carte/val_daube_nature_*.png`.

## Relancer
```sh
sh tools/blender/file4.sh art/blender/carte/val_daube_nature.py -- --lot colosse   # exporter
sh tools/blender/file4.sh art/blender/carte/val_daube_nature.py -- --vue colosse --final   # rendre
python3 art/blender/carte/val_daube_nature_controle.py                             # relire et contrôler (sans Blender)
```

## Le Colosse
- Les quatre parties (haut, bas, tête, main) ont **la même origine** : les poser au même CFrame. `niveau_sol = 5` : enfoncer le modèle de 5 studs.
- La main droite est à part pour pouvoir s'ouvrir (septième devise) : remplacer `main_fermee` par `main_ouverte`. Le cartouche de la paume est vide : le manifeste donne `points.devise_centre`, `devise.taille`, `normale`, `droite` pour un SurfaceGui. Le texte n'est **pas** dans le modèle, exprès (secret, PD §3).
- Montée : plaque appuyée sur l'avant-bras, puis bras, épaule, torse, ceinture, cuisse, tibia. Les `collisions` du manifeste contiennent ce sentier (rampes) et les volumes. Points `acces_*` atteints dans la simulation, avec des sauts.
- Pose `debout`, bras ouverts, prête dans le script (`--lot debout --sortie <dossier>`), non livrée : 4 parties, 81 000 triangles.

## Branchement (session principale)
1. Importer les GLB sans fusion ; pour chaque pièce, lire `pieces` du manifeste : `Color`, `Material`, `MaterialVariant` (`RF_*`, déjà installées par `tools/studio`).
2. Repère : Roblox = (x, z, -y) des positions du manifeste. `quat_wxyz` est en repère Blender.
3. MeshPart en `CanCollide = false`, et créer les boîtes `collisions` invisibles.
4. Positions : `colosse_*` (-100, 7 450) (`carte_orrevane.json`).

## Non vérifié
Poids réel dans Studio, rendu des variantes, montée avec un vrai personnage.
