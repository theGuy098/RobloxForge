# Chantier val_daube_nature : lieux de l'histoire et campagne (Val d'Aube, Marches Sylvestres)

Modèles 3D par script Blender. Rien n'est branché ni testé dans Roblox Studio.

## Ce qui existe
| Lot (`--lot`) | Modèles | Position (x, z Roblox) |
|---|---|---|
| `colosse` | `colosse_haut`, `_bas`, `_tete`, `_main_fermee`, `_main_ouverte` | (-100, 7 450), déjà posé |
| `aube` | `tour_haute_garde` (passage libre, vantail dégondé fixe) | (-3 190, 3 190) |
| `aube` | `ferme_brulee` | (-2 870, 8 940) |
| `aube` | `pont_casse`, `pont_casse_chantier`, `pont_casse_repare` | (-4 480, 8 350) |
| `lueurs` | `lueurs_pierre_levee`, `_pierres_trio`, `_porte_pierres`, `_autel`, `_lanternes_tombees`, `_passerelle_droite`, `_passerelle_coude`, `_fleurs` | Champ des Lueurs (-1 580, 5 450) |
| `voiture` | `voiture_blanche` + `voiture_blanche_porte` | mobile |

Fichiers : `art/export/carte/val_daube_nature/` (GLB, `_LOD1.glb`, `_LOD2.glb`, `manifeste.json`), planches `art/preview/carte/val_daube_nature_*.png`.

## Relancer
```sh
sh tools/blender/file4.sh art/blender/carte/val_daube_nature.py -- --lot aube --only ferme_brulee   # exporter
sh tools/blender/file4.sh art/blender/carte/val_daube_nature.py -- --planche voiture_blanche        # rendre (aussi lueurs, pont_casse, ferme_brulee, tour_haute_garde)
sh tools/blender/file4.sh tools/blender/controle_studio.py -- val_daube_nature lueurs_              # contrôle Studio (préfixes)
sh tools/blender/file4.sh art/blender/carte/val_daube_nature_collisions.py -- voiture_blanche       # écarts boîtes / forme, passage des portes
python3 art/blender/carte/val_daube_nature_controle.py                                              # relire, marche simulée (sans Blender)
```

## Branchement (session principale)
1. Importer les GLB sans fusion ; pour chaque pièce, lire `pieces` du manifeste : `Color`, `Material`, `MaterialVariant` (`RF_*`, déjà installées par `tools/studio`).
2. Repère : Roblox = (x, z, -y) des positions du manifeste. `quat_wxyz` est en repère Blender ; `rot_z` est en degrés.
3. MeshPart en `CanCollide = false`, et créer les boîtes `collisions` invisibles.
4. `niveau_sol` : hauteur du terrain dans le modèle, à enfoncer d'autant.
5. Portes : `portes` donne `vantail`, `pivot` (axe des gonds) et `sens`. Un vantail se pose au `pivot`.

## Par lieu
- **Tour** : repère géant ; garder LOD1 et LOD2 visibles de très loin. On monte jusqu'à la guette.
- **Ferme** : aucun nom de famille, ni dans les fichiers ni dans les pièces. Le montant à encoches porte des traits, sans texte.
- **Pont** : les trois états ont la même origine, on remplace l'un par l'autre au même CFrame. Le cassé est barré.
- **Lueurs** : modules posables seuls. Passerelles : dessus à 1,4 stud, 6 de large, `raccords` dans le manifeste. Étiquettes des lanternes vierges : les points `nom_*` donnent leur place, le texte vient du jeu.
- **Voiture** : avant et timon vers -Y, sans chevaux, médaillon vide. La même portière sert des deux côtés (`vantail_rot_z` 0 ou 180). Pièce `Glass` : `Transparency` 0,7. Embrasure de 3,9 x 7,35 studs, plus petite que la règle 4 x 8 : monter par une invite plutôt qu'à pied.

## Le Colosse
- Les quatre parties (haut, bas, tête, main) ont **la même origine**. `niveau_sol = 5`.
- La main droite est à part : remplacer `main_fermee` par `main_ouverte`. Le cartouche de la paume est vide : `points.devise_centre`, `devise.taille`, `normale`, `droite` pour un SurfaceGui. Le texte n'est **pas** dans le modèle, exprès (secret, PD §3).
- Montée : plaque, avant-bras, bras, épaule, torse, ceinture, cuisse, tibia. Points `acces_*` atteints dans la simulation, avec des sauts.
- Pose `debout` prête dans le script (`--lot debout --sortie <dossier>`), non livrée : 4 parties, 81 000 triangles.

## Limites connues
- Tour : 274 boîtes de collision (cible 150 non atteinte : mur rond et escalier en colimaçon).
- LOD1 de la ferme : environ 3 % des brins d'herbe et 10 % des faces de pétales ont perdu leur envers à l'allègement ; le modèle proche est complet.
- Petites pierres de calage, rubans, lanternes pendues : sans collision, voulu.

## Non vérifié
Poids réel dans Studio, rendu des variantes, néons sous l'éclairage du jeu, montée et passage des portes avec un vrai personnage.
