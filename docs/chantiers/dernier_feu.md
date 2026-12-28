# Dernier-Feu : camp de survivants (Confins Brisés)

## Ce qui existe
- `art/blender/carte/dernier_feu_lot1.py` : 11 modèles de priorité 1 et le socle commun (teintes, toiles, boucliers, lances, os, essai de marche, planche).
- `art/blender/carte/dernier_feu_lot2.py` : 6 modèles de priorité 2 et la palissade (`palissade_travee` 24, `palissade_angle` 12 + 12, `palissade_porte` 24).
- `art/export/carte/dernier_feu/` : GLB, `_LOD1`, `_LOD2`, vantaux, `manifeste.json`, `controle_studio.json` (21 entrées au manifeste, 13,6 Mo, 65 GLB).
- Planches : `art/preview/carte/dernier_feu_lot1.png`, `dernier_feu_lot2.png`.
- Tous les noms portent le préfixe `dernier_feu_`, comme dans `plan.json`.

## Refaire
    sh tools/blender/file4.sh art/blender/carte/dernier_feu_lot1.py --            (lot2 de même ; --only a,b ; --vite sans LOD)
    sh tools/blender/file4.sh art/blender/carte/dernier_feu_lot1.py -- --planche
    sh tools/blender/file4.sh art/blender/carte/dernier_feu_lot1.py -- --marche   (les deux lots, d'après le manifeste)
    sh tools/blender/file4.sh tools/blender/controle_studio.py -- dernier_feu
S'appuie sur `selvent_lot1.py` et `brechemoulin_outils.py` (importés, non modifiés) : un changement là-bas touche ce domaine.

## Pose dans Studio
- Façade -Y, z = 0 au `sol` du lot, pieux jusqu'à -3. `rot_z` en degrés. Matière et couleur par pièce au manifeste.
- `Glow` = Neon : c'est le feu. Poser `PointLight` et particules aux `lumieres` et aux points `feu*`, fumée aux points `fumee`.
- Ouverts, on y entre : tente rapiécée, abris, huttes, yourte, tente longue, marmite, étal, piquet, foyer, enclos, tente des blessés, tente de Tarn.
- `tente_de_tarn_interieur.glb` : même origine que la tente, ses collisions sont dans sa propre entrée.
- Forge bâchée : `forge_bachee_porte.glb` est le pan de bâche lacé, fermé par défaut (porte qui intrigue) ; l'intérieur est complet derrière.
- Palissade : travée répétée tous les 24 selon X, dehors vers -Y ; l'angle a son origine au coin (bras vers -X et +Y) ; porte à deux vantaux.
- Les vantaux (forge, palissade) n'ont pas de boîte au manifeste : leur donner une collision quand ils sont fermés.
- Tour de guet : poser une `TrussPart` sur l'échelle (points `echelle_bas`, `echelle_haut`), la plate-forme a ses boîtes.

## Contrôles passés (hors Studio)
- `controle_studio.py` : 0 modèle en erreur. `verifier_faces.py --sans-dessous --seuil 3` : 0 objet au-dessus.
- Essai de marche (joueur de rayon 1, haut de 5,5) : 17 modèles, 0 bloqué. C'est une simulation sur les boîtes, pas une partie jouée.
- Rayons vers le haut depuis l'intérieur des 9 toits fermés : aucun ciel hors de l'embrasure de la porte.
- Pièce la plus lourde : 7 984 triangles ; modèle le plus lourd : 17 922 (étal), 852 Ko au plus par fichier.

## Réserves
- Rien n'est vu dans Roblox Studio (textures, Neon, collisions en jeu).
- Débords d'emprise de moins de 0,7 stud : forge, piquet, tour, abri de lances, hutte de dalles, tente longue, enclos.
- Palissade porte : 4,5 de profondeur ; travée : 8 (contreforts à l'arrière).
- Les pierres de l'enclos tiennent à des cordes modélisées : Parts `Anchored` inutiles, mais aucune animation de flottement.
- Les sols (disques de dalles) peuvent dépasser d'un relief en pente : à juger à la pose.
- L'épée plantée géante du repère du plan n'est pas refaite (`ruines_bataille/epee_geante_droite`).
