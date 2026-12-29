# Cantelame, ville de la Mer de Sable : lots 1 et 2

Scripts : `art/blender/carte/cantelame_lot1.py` (socle commun et maisons), `cantelame_lot2.py` (lieux uniques).
Exports : `art/export/carte/cantelame/` (GLB, LOD, vantaux, `manifeste.json`). Planches : `art/preview/carte/cantelame_lot1.png`, `_lot2.png`.

```
sh tools/blender/file4.sh art/blender/carte/cantelame_lot1.py -- [--only a,b] | --planche [--cases 0,3]   (idem lot2)
sh tools/blender/file4.sh tools/blender/controle_studio.py -- cantelame
python3 art/blender/carte/cantelame_lot1.py --controle      # budgets, portes 6 x 9, essai de marche
python3 tools/verifier_faces.py --sans-dessous --seuil 3 art/export/carte/cantelame/*.glb
```

## Contenu
- Lot 1, 7 maisons : `cantelame_echoppe` (visitable), `_maison_tour`, `_maison_terrasse` (visitable, terrasse par
  escalier), `_maison_graveur`, `_maison_moucharabieh`, `_maison_verrier`, `_maison_double` (passage praticable).
- Lot 2, 8 lieux : `tour_de_midi` (visitable, escalier jusqu'au balcon à 120), `atelier_mina` (visitable),
  `souk_des_lentilles`, `caravanserail_cantelame`, `citerne_aux_marches`, `forge_cantelame`,
  `maison_de_la_huitieme_heure`, `porte_du_pont` (praticables dehors et sous leurs arcs).

## Pose
- Origine au centre de l'emprise, façade -Y, z = 0 au sol. Tous les fichiers d'un même lieu au même point :
  `interieur` et `avec` du manifeste (`_interieur`, `tour_de_midi_sommet`, `_etals`, `_galeries`).
- Vantaux à part, pivot sur l'axe des gonds (`portes`). `rot_z` en degrés. Passages libres : `ouvertures`.
- Six pièces par maison, huit au plus par lieu. Les habillages se font en recolorant la pièce (volets : Wood,
  tissus : Cloth). `Glass` de `maison_verrier` contient aussi la faïence.
- Lumières : points `lumieres` du manifeste, nécessaires à l'intérieur (tour de midi très sombre sans elles).

## Contrôles (28/12)
`controle_studio` 0 erreur ; `verifier_faces` 0 objet au-dessus de 3 % ; `--controle` 0 erreur (boîtes de collision,
personnage simulé). Rien n'est vu ni marché dans Roblox Studio.

## Écarts et réserves
- Lot 3 (`cantelame_lot3.py`, planche `cantelame_lot3.png`) : `cantelame_maison_cour` (porte fermée, façade à y = -17, pièce `Volet` à recolorer)
  et `parc_des_dromadaires` (on y marche, LOD1). Piliers du souk refermés.
- Emprises dépassées de quelques studs : loge du moucharabieh (environ 4,5 sur la ruelle), auvents, congères,
  jarres ; `maison_double`, `maison_terrasse` et `graveur` environ 2 à 4 studs. Voir `emprise` au manifeste
  avant de poser dans une ruelle étroite.
- Forge : pas de demi-étage creusé (le terrain le remplirait) ; l'effet enterré vient des congères. Pas d'intérieur.
- Citerne : 18 de haut avec les coupolettes (16 demandés). Huitième Heure : 40,5 (38).
- Maisons fermées : une seule boîte de collision ; fenêtres sur fond sombre, sans lumière.
- LOD : maisons LOD1 et LOD2, lieux LOD1 ; pas de LOD pour intérieurs, étals et vantaux.

## Lot 4 (`cantelame_lot4.py`, planche `cantelame_lot4.png`)
- Maisons `porteur`, `colombier`, `arcade`, `badgir`, `angle`, `ecrasee`, `marchand` (façades fermées) ; `comptoir_de_l_eau` (on y entre,
  intérieur à part), `maison_des_ombres`, `porte_des_dunes` (passage de 11 studs, battants intégrés au modèle, fixes).
- Colombier 45 de haut pour 42, badgir 47,6 pour 48 ; portiques, auvents et perches débordent un peu : voir `emprise`.
- Fentes de toit refermées (lots 1 à 4) : murets descendus au toit, dalle sous le dessus des murs, pignons de la maison à cour, murs sur cour du marchand.
