# Chantier braise_cruxmont : Porte de Braise, Brasillon, Cruxmont

## Ce qui existe
| Lot | Contenu | État |
|---|---|---|
| 1 | `porte_braise_fermee`, `porte_braise_ouverte`, `porte_braise_cadre` + 2 vantaux animables, `muraille_cendre_a/b/c` | exporté, contrôlé, regardé |

Porte de Braise : une paire de tenailles géantes plantée dans la muraille (254 studs) ; les manches font l'arche, les mâchoires tiennent une braise. Huit médaillons = les huit feux ; le neuvième, à la clé, est un anneau vide.

- Scripts : `art/blender/carte/braise_cruxmont*.py` (kit, porte, vues, contrôle ; point d'entrée `braise_cruxmont.py`).
- Exports : `art/export/carte/braise_cruxmont/` (GLB, `_LOD1`, `_LOD2` pour la porte et la muraille, `manifeste.json`).
- Aperçus : `art/preview/carte/braise_cruxmont_*.png`.

## Manifeste
En plus du format commun : `styles` (couleur, matière Roblox et variante `RF_...` de chaque pièce), `porte`, `collisions` `[cx,cy,cz,tx,ty,tz,rz,pente]`, `points` (feu, lampe, pnj, garde...), `interieur` (second GLB au même endroit, à charger de près), `vantaux` et `raccord`.
Repère Blender (x, y, z) vers Roblox : (x, z, -y).

## Commandes
```sh
sh tools/blender/file4.sh art/blender/carte/braise_cruxmont.py -- --lot 1 --vue porte_fermee
python3 art/blender/carte/braise_cruxmont_controle.py
```

## Branchement par la session principale
1. Importer les GLB (sans fusion des meshes), un modèle par fichier.
2. Pour chaque pièce : `Color`, `Material`, `MaterialVariant` depuis `styles[style][piece]` ; `Glow` en Neon.
3. `CanCollide = false` sur les pièces, puis créer les boîtes de `collisions` (invisibles, ancrées) :
```lua
local c = b -- { cx, cy, cz, tx, ty, tz, rz, pente }
part.Size = Vector3.new(c[4], c[6], c[5])
part.CFrame = origine * CFrame.new(c[1], c[3], -c[2]) * CFrame.Angles(0, math.rad(c[7]), 0) * CFrame.Angles(math.rad(c[8]), 0, 0)
```
4. Porte : placée en (3 060, 3 650), façade vers le Val d'Aube. Modules de muraille de 160 studs, premier à x = ±200 du centre de la porte, puis tous les 160.
5. Ouverture (`c7_10`) : partir de `porte_braise_cadre` + les deux vantaux (gonds dans `vantaux`), tourner de 0 à ±82° en 8 à 12 s, puis remplacer par `porte_braise_ouverte`. L'état ouvert est propre à chaque joueur (chapitre 7) : l'afficher côté client.

## Pas vérifié
Rien n'a été importé dans Roblox Studio : collisions, variantes de matière et distances de LOD sont calculées, pas essayées.
