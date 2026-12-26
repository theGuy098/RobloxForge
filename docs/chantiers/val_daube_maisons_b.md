# Maisons du Val d'Aube, deuxième série (7 maisons)

Modèles : `art/export/carte/val_daube_maisons_b/` (GLB, `manifeste.json`, `controle_studio.json`).
Code : `art/blender/carte/val_daube_maisons.py` (lanceur), `_outils.py` (bibliothèque), `_lot1.py`, `_lot2.py`, `_lot3.py`, `_planches.py`.
Planches : `art/preview/carte/val_daube_maisons_b_lot{1,2,3}.png`.

## Ce qui existe
| Modèle | Triangles | Silhouette et métier | Intérieur |
|---|---|---|---|
| `maison_doyenne` | 19 238 | doyenne du village | `maison_doyenne_interieur` (14 642) |
| `maison_apiculteur` | 19 667 | apiculteur, ruches de paille et de bois | non |
| `maison_toit_a_abimee` / `_reparee` | 18 196 / 16 934 | école : toit brisé, clocheton, balançoire | `maison_toit_a_interieur` (4 134), le même pour les deux états |
| `maison_toit_b_abimee` / `_reparee` | 18 740 / 18 194 | charron : tour carrée, hangar à roues | non |
| `maison_toit_c_abimee` / `_reparee` | 15 386 / 14 050 | pêcheur : toit en coque de barque | non |
| `maison_potier` | 19 306 | potier : deux toits décalés, four-bouteille | `maison_potier_interieur` (7 500) |
| `maison_sabotier` | 19 444 | sabotier : chalet de rondins, sabot géant | non |

Chaque maison a son vantail `<nom>_porte.glb`. 6 pièces au plus, 10 000 triangles au plus par pièce, 40 x 44 studs au plus au sol.
Le soubassement descend à 3 studs sous l'origine : poser l'origine au niveau de la porte, le terrain peut baisser de 3 studs autour.

## Brancher
Repère Blender (Z en haut, façade vers -Y, z = 0 au sol), en studs, angles en degrés. Dans le GLB : Y en haut, façade vers +Z.
1. Poser le GLB du bâtiment. L'intérieur (`interieur`) se pose à la **même origine**.
2. Pour chaque entrée de `portes` : poser `vantail` au `pivot`, tourné de `rot_z` ; ouvert = `rot_z + angle_ouvert`.
   `visitable: false` = la porte est un décor, un bloc plein la ferme derrière.
3. Créer les boîtes de `collisions` (`centre`, `taille`, `rot_z`, `pente` ; rotation = Rz(rot_z) x Rx(pente)), celles du bâtiment et de l'intérieur.
   Les mailles elles-mêmes restent sans collision.
4. `points` : repères de jeu (PNJ, fumée, étal, `toit_trou`). `lumieres` : lumières ponctuelles.
5. Matières : une par pièce, dans `matieres` ; `textures` donne la texture ; les nuances sont dans les couleurs de sommet.
   `Divers` est en SmoothPlastic sans trame. Tapis et tissus d'intérieur : pièce `Tissu`.

**Toits abîmés.** `etat` vaut `abimee` ou `reparee`, `autre_etat` nomme l'autre modèle. Même origine, mêmes murs, même vantail :
pour réparer, remplacer le modèle **et ses collisions** (décombres, échelle et charrette changent), garder l'intérieur et la porte.

## Refaire
```
L=art/blender/carte/val_daube_maisons.py
sh tools/blender/file4.sh $L -- --lot 2
sh tools/blender/file4.sh $L -- --only maison_potier
sh tools/blender/file4.sh $L -- --vues maison_potier --angles face,haut,arriere
sh tools/blender/file4.sh $L -- --planche 3
sh tools/blender/file4.sh tools/blender/controle_studio.py -- val_daube_maisons_b
```
`--domaine` change le dossier de sortie, `--modules` charge d'autres catalogues.
Ajouter une maison : une fonction décorée `@modele(...)` dans un fichier de lot (voir `maison_sabotier`) ; murs, toits, portes, fenêtres et
meubles de `_outils.py` posent leurs boîtes eux-mêmes.

## Contrôles passés (par calcul, hors Roblox)
- `controle_studio` : 0 erreur sur tous les GLB.
- `verifier_faces` : 0,4 % au plus, sauf le vantail de `maison_toit_b` (deux états) : **0,6 %, au-dessus du seuil**. Effet de mesure et non trou :
  volumes tous fermés, une seule colonne de pixels sur une arête, 0,1 % en `--grille 320` et 0,0 % en 480. `maison_potier` est à 0,38 %.
- Collisions des extérieurs : 0,1 à 2,1 % de surface traversable, 0,1 à 5,1 % de paroi invisible. Les flancs enfouis dans une autre boîte ne
  comptent plus. Le maximum (5,1 %) est `maison_toit_c_abimee`.
- Collisions des intérieurs : 6,5 à 18,2 % de surface traversable, surtout des charpentes hautes et des objets accrochés aux murs.
- Embrasure de 4 x 8 libre dans les maisons visitables, boîtes du bâtiment et de l'intérieur réunies.

## Pas vérifié
- Rien n'a été ouvert dans Roblox Studio : matières, lumières, battants et collisions y restent à essayer.
- Aucun parcours à pied n'a été calculé dans les intérieurs ; seule l'embrasure l'a été.
- Pose sur le vrai terrain du village (pentes, voisinage) non essayée.

## Reste possible
- Pas de versions lointaines, comme demandé.
