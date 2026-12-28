# Hautépine, bourg des bois (Marches Sylvestres)

Modèles : `art/export/carte/hautepine/` (GLB, `manifeste.json`, `controle_studio.json`). Planche : `art/preview/carte/hautepine_lot1.png`.
Code : `art/blender/carte/hautepine.py` (lanceur), `hautepine_socle.py` (copie réglée des outils du Val d'Aube), `hautepine_outils.py` (formes du bourg),
`hautepine_lot1.py`, `hautepine_planches.py`, `hautepine_parcours.py` (contrôle à pied, sans Blender).

## Ce qui existe : lots 1 et 2 sur 4
| Modèle | Triangles | Pièces séparées | Intérieur |
|---|---|---|---|
| `scierie_maelis` | 30 814 | `_porte`, `_roue` (roue à eau, arbre et rouet), `_scie` (lame, arbre et pignon) | `scierie_maelis_interieur` (11 278) : logis et mur d'outils de la halle |
| `pavillon_chasse` | 34 878 | `_porte` | `pavillon_chasse_interieur` (14 932) : salle des chasseurs |
| `auberge_hautepine` | 34 682 | `_porte`, `_porte2` | `auberge_hautepine_interieur` (14 900) : grande salle, chambrée |
| `fourreur_osvin` | 19 882 | | ouvert sur la rue, dans le même GLB |
| `clocher_brume` | 33 324 (+ LOD1, LOD2) | `_porte`, `_cloche` | salle de la corde, dans le même GLB |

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
Lot 3 (six maisons), lot 4 (passerelles, porte, palissade, petit mobilier).

## Lot 2 : vérifié le 27/12 (hors Studio)
- Planche : `art/preview/carte/hautepine_lot2.png`.
- Corrigé : plafond de la grande salle de l'auberge sans face inférieure (trou dans Roblox) ; comptoir ajusté pour que la place de l'aubergiste soit atteignable.
- `controle_studio` : 0 erreur. `hautepine_parcours.py` : 5 modèles ok, tous les points atteints. `verifier_faces --sans-dessous` : 0 objet au-dessus de 0,4 %
  (vu par dessous, seul `clocher_brume_LOD2` dépasse : 3,7 %).

## Lots 3 et 4 : faits le 27/12 (hors Studio ; remplacent « Reste » ci-dessus)
- `hautepine_lot3.py` : maisons `hautepine_maison_{pilotis,double,bardeaux,charbonnier,bucheron,racines}` (6 pièces, LOD1 et LOD2, portes `_porte`, `_porte2`) ; visitables : charbonnier, bucheron (`_interieur`).
- `hautepine_lot4.py` : `ecurie_brume`, `forge_seve`, `halle_aux_bois`, `maison_des_dix_lits` (+ `_interieur`, ruban noué sur le vantail), `porte_hautepine`, `poste_forestiers` (LOD1). Planches `hautepine_lot3.png`, `_lot4.png`.
- Contrôles : `controle_studio` 0 erreur ; `verifier_faces --sans-dessous` 0 objet au-dessus de 3 % ; `hautepine_parcours.py` : 17 modèles ok.
- Emprises du plan respectées à 0,6 stud près. Pilotis : passerelles à brancher sur les points `passerelle_*` (rambarde fermée, à ouvrir en Studio ou dans le script).
- Reste : passerelles, palissade longue, petit mobilier ; maisons P2 et P3, arbres géants, vieux chêne, hospice, dépendances, tribune.

## Lots 5 et 6 : faits le 28/12 (hors Studio)
- `hautepine_lot5.py` : maisons `archer`, `miel`, `cordiere`, `tronc`, `tanneur`, `hautepine_fumoir`, `hautepine_remise`, `hospice_mousses` (+ `_interieur`, visitable).
- `hautepine_lot6.py` : maisons `conteuse`, `trois_toits`, `veilleur`, `tribune_grande_chasse`, passerelles (`_droite` 16, `_courte` 8, `_plateforme`, `_escalier`), `hautepine_palissade` (24) et `_palissade_poteau`.
- Passerelles : tablier à 6, largeur 6, à assembler par les `raccords`. La plateforme n'a pas de garde-corps ; les angles de `rues` autres que 90 degrés restent à ajuster en Studio.
- Planches `hautepine_lot5.png`, `_lot6.png`. Produire avec les six modules (`--modules hautepine_lot1,...,hautepine_lot6 --lot 5`), sinon le manifeste perd des entrées.
- Contrôles : `controle_studio` 0 erreur ; `verifier_faces` 0 objet au-dessus de 3 % ; pas de ciel sous les toits visités ; `hautepine_parcours.py` ok, sauf les trois travées isolées (à 6 studs, atteintes une fois assemblées à l'escalier).
- Reste : petit mobilier. Les arbres géants et le vieux chêne sont dans `carte/arbres_villes`.
