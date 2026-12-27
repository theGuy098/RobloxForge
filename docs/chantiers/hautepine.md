# Hautépine, bourg des bois (Marches Sylvestres)

Modèles : `art/export/carte/hautepine/` (GLB, `manifeste.json`, `controle_studio.json`). Planche : `art/preview/carte/hautepine_lot1.png`.
Code : `art/blender/carte/hautepine.py` (lanceur), `hautepine_socle.py` (copie réglée des outils du Val d'Aube), `hautepine_outils.py` (formes du bourg),
`hautepine_lot1.py`, `hautepine_planches.py`, `hautepine_parcours.py` (contrôle à pied, sans Blender).

## Ce qui existe : lot 1 sur 4
| Modèle | Triangles | Pièces séparées | Intérieur |
|---|---|---|---|
| `scierie_maelis` | 30 618 | `_porte`, `_roue` (roue à eau, arbre et rouet), `_scie` (lame, arbre et pignon) | `scierie_maelis_interieur` (7 324) : logis et mur d'outils de la halle |
| `pavillon_chasse` | 34 682 | `_porte` | `pavillon_chasse_interieur` (12 616) : salle des chasseurs |

8 pièces au plus par modèle, 10 000 triangles au plus par pièce, environ 55 x 56 et 59 x 45 studs.

## Brancher
Repère Blender (Z en haut, façade vers -Y, z = 0 au sol), studs, degrés. Dans le GLB : Y en haut, façade vers +Z.
1. Poser le bâtiment ; l'intérieur (`interieur`) se pose à la **même origine**. Le soubassement descend à 3 studs sous le sol.
2. `portes` : poser `vantail` au `pivot`, tourné de `rot_z` ; ouvert = `rot_z + angle_ouvert`.
3. `mobiles` : poser `fichier` au `pivot` ; tourner autour de `axe` (X) à `vitesse` tours par minute. La scie tourne à l'envers de la roue, 2,9 fois plus vite.
   Leurs collisions sont des boîtes fixes, déjà dans `collisions` du bâtiment.
4. `eau` (scierie) : deux boîtes à remplir par Studio, le chenal de bois et la fosse sous la roue. Il faut un ruisseau en hauteur derrière, ou un réservoir.
5. `collisions` : `centre`, `taille`, rotation = Rz(`rot_z`) x Rx(`pente`). Prendre celles du bâtiment **et** de l'intérieur. Mailles sans collision.
6. `raccords` (pavillon) : bord de terrasse libre, plancher à 6 studs, où se branchera une passerelle du lot 4 ; `rot_z` = direction de sortie.
   **Tant qu'elle n'est pas posée, la rambarde y a un trou de 6,8 studs.**
7. `points` : places de PNJ et repères de jeu. `lumieres` : vertes pour les lanternes à brume, orange pour les feux.
8. Matières et textures : une par pièce (`matieres`, `textures`) ; les nuances sont dans les couleurs de sommet. Pièces `Rondin` = écorce, `Peau` = fourrure.

## Refaire
```
L=art/blender/carte/hautepine.py
sh tools/blender/file4.sh $L -- --lot 1            (ou --only scierie_maelis)
sh tools/blender/file4.sh $L -- --vues pavillon_chasse --angles face,haut,arriere
sh tools/blender/file4.sh $L -- --planche 1        (se reprend si elle est coupée)
python3 art/blender/carte/hautepine_parcours.py
sh tools/blender/file4.sh tools/blender/controle_studio.py -- hautepine
```

## Contrôles passés (par calcul, hors Roblox)
- `controle_studio` : 0 erreur. `verifier_faces` : aucun objet au-dessus de 0,4 %.
- Embrasures de 4 x 8 libres ; tous les points de jeu atteints à pied depuis le dehors (9 sur 9 à la scierie, 11 sur 11 au pavillon), porte ouverte.

## Limites
- Rien n'a été ouvert dans Roblox Studio.
- Collisions : 113 et 131 boîtes, bâtiment et intérieur réunis ; un peu plus que les 100 visées.
- Les GLB des deux bâtiments pèsent 1,9 et 2,1 Mo (budget courant : 1,5 Mo).
- Surface traversable à hauteur de joueur (plus de 0,6 stud hors des boîtes) : 1,4 et 1,1 % à la scierie (dehors, dedans), 1,6 et 6,2 % au pavillon.
  Il reste les racines, des lanternes, les lustres et les trophées en hauteur, de petits objets.

## Reste
Lot 2 (`auberge_hautepine`, `fourreur_osvin`, `clocher_brume`), lot 3 (six maisons), lot 4 (passerelles, porte, palissade, petit mobilier).
