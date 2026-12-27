# Brèchemoulin : bourg meunier (chantier `brechemoulin`)

Bourg de meuniers sur sa hauteur venteuse : pierre blonde, volets bleu passé, tuiles roses, pignons à redents, girouettes, farine au sol. Tout est généré par script, rien n'a encore tourné dans Roblox Studio.

## Ce qui existe

Exports dans `art/export/carte/brechemoulin/` (GLB + `manifeste.json` + `controle_studio.json`), planches dans `art/preview/carte/brechemoulin_lot1..4.png` et `brechemoulin_services.png` (lot 5).

| Lot | Modèles |
|---|---|
| 1 | `grand_moulin` (repère, visitable, LOD1 et LOD2) + `_interieur`, `_ailes`, `_gouvernail`, `_rouet`, `_arbre` ; `cave_entree` (LOD1 et LOD2) |
| 2 | `halle_au_grain` (visitable) + `_interieur` ; `maison_meuniere` (visitable) + `_interieur` ; `maison_du_four` ; `maison_ancien_moulin` ; `maison_au_pigeonnier` |
| 3 | `maison_charretier` (visitable) + `_interieur` ; `maison_des_toiles` ; `maison_des_girouettes` ; `maison_grainetiere` ; décor : `pile_de_sacs`, `bascule_a_grain`, `grenier_sur_pilotis`, `girouette_coq`, `_epi`, `_chat`, `_moulinet` |
| 4 | `maison_des_veilleurs` (visitable) + `_interieur` ; `maison_longue` ; `maison_haute` ; `maison_du_tailleur_de_meules` |
| 5 | services, tous visitables, LOD1 et LOD2, `_interieur` : `auberge_de_la_meule`, `forge_du_rhabilleur`, `ecurie_de_nell` (porte à deux vantaux), `poste_d_ulric` |

Chaque porte a son vantail à part (`<nom>_porte.glb`, `<nom>_porte_haute.glb`...), origine sur l'axe des gonds, au sol.

## Scripts (`art/blender/carte/`)

- `brechemoulin.py` : `sh tools/blender/file4.sh art/blender/carte/brechemoulin.py -- --lot 2 [--only nom,nom] [--fast]` ; `--fast` saute les LOD (à ne pas employer pour le lot 1 avant livraison). `--vues nom --angles face,arriere,haut,cam:x;y;z;tx;ty;tz;focale [--dedans]` pour une image de travail, `--planche 1..4 [--cases 0,3]`.
- `brechemoulin_lot1..5.py` : les modèles ; `--planche services` refait la planche du lot 5 ; `brechemoulin_commun.py` : perron, balcon, auvent, linge, âtre, boulins ; `brechemoulin_roche.py` : rocher de la cave.
- `brechemoulin_outils.py` : ma bibliothèque ; elle hérite de `brechemoulin_socle.py`, copie figée de `val_daube_maisons_outils.py` (l'original changeait pendant le chantier).
- `python3 art/blender/carte/brechemoulin_controle.py [préfixe]` : pièces, triangles, emprise, passage libre 4 x 8 aux portes, solidité, murs invisibles. À compléter par `sh tools/blender/file4.sh tools/blender/controle_studio.py -- brechemoulin`.

## Où poser les services (lot 5)

Positions proposées, d'après `histoire/Gens.lua` (`postes`), le carrefour (−2940, 5060) et les trois routes de `RELIEF_VILLES.md`. Calcul à plat, non vérifié sur le terrain : aplanir chaque emprise (fondations de 3 studs). « Lacet » = rotation Roblox autour de Y.

| Modèle | Centre (x, z) | Façade, lacet | Emprise monde x ; z | Hauteur | Repère |
|---|---|---|---|---|---|
| `ecurie_de_nell` | −2984, 5018 | est, 90 | −2999..−2965 ; 4995..5043 | 42 | point `nell` = Nell (−2962, 5018) |
| `poste_d_ulric` | −2894, 5048 | ouest, −90 | −2911..−2884 ; 5029..5069 | 44 | point `garde_barriere` = Ulric (−2912, 5062) |
| `auberge_de_la_meule` | −3010, 5075 | est, 90 | −3023..−2991 ; 5051..5099 | 44 | à l'ouest, au nord de la route du Midi |
| `forge_du_rhabilleur` | −2938, 5125 | nord, 180 | −2956..−2918 ; 5111..5140 | 43 | au sud, entre Midi et Festival |

L'entrée de la Cave (−2864, 4992) reste à plus de 40 studs. L'écurie est à l'ouest de Nell pour laisser libre la vue vers la Tour de la Guilde (cap 355°). Les PNJ `brechemoulin_depart_*` de l'ancien monde (autour de 400, −700) ne sont pas concernés.

## Branchement par la session principale

1. **Repère** : 1 unité = 1 stud, Z haut, façade vers -Y dans le manifeste ; dans les GLB, Y haut et façade vers +Z. Sol à z = 0, fondations 3 studs plus bas : poser au niveau du sol, la pente est absorbée. Angles en degrés.
2. **Intérieurs** : `interieur` donne le GLB à poser à la même origine ; ses collisions, points et lumières sont dans sa propre entrée du manifeste.
3. **Portes** : `portes[i].vantail` au `pivot`, tourné de `rot_z` ; ouvrir vers l'intérieur = `sens` x 95 degrés. Sur les maisons où `visitable` est faux, laisser le vantail fermé.
4. **Moulin qui tourne** : `grand_moulin.mobiles` donne pour chaque pièce le fichier, le pivot, l'axe et les tours par minute (ailes, gouvernail, rouet, arbre). Animer côté client. Les ailes n'ont pas de collision ; elles passent devant la façade.
5. **Cave** : rendre la pièce `Brume` transparente (0,82) et sans collision (`transparence`, `sans_collision`). Points `donjon` (entrée du donjon), `souffle` et `brume` pour les effets de vent.
6. **Collisions** : poser les boîtes `collisions` (centre, taille, `rot_z` puis `pente` autour de l'axe X local) et couper celles des maillages.
7. **Couleurs** : sommets x `couleurs_defaut`. Sans couleurs de sommet, prendre `couleurs_moyennes`. Textures `RF_*` déjà livrées par le Val d'Aube et les bâtiments.
8. **Points utiles** : `points` (habitants, fumée, lits, marchande de grain, peseur, vigie...).

## Non vérifié

- Import, collisions, éclairage et animation dans Studio ; poids réel en jeu de plusieurs maisons côte à côte.
- Les escaliers et rampes n'ont été contrôlés que par le calcul ; à monter à pied, surtout ceux du moulin et le perron de `maison_haute`.
- Les échelles (`grenier_sur_pilotis`, tour des veilleurs, comble de la halle) sont des rampes ou des boîtes pleines : il faut une `TrussPart` ou un point d'interaction pour y grimper.
- Les girouettes sur mât ne sont solides que par leur mât ; la silhouette ne tourne pas (elle est dans la même pièce).

## Limites et suites possibles

- Lot 5 : la terrasse à créneaux du poste d'Ulric n'est pas accessible ; la roue à vent de la forge ne tourne pas. Domaine à 32,7 Mo sur 40.

- La vigie des veilleurs n'est pas reliée au premier plancher de la tour : elle se voit d'en bas, on n'y accède pas.
- Les images sont rendues par Blender : la lumière des intérieurs sera à régler dans le jeu avec `lumieres`.
- À faire si besoin : plan de pose du bourg sur la hauteur, variantes de teinte des maisons, girouettes en deux pièces pour les faire tourner.
