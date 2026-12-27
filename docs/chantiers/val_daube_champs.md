# val_daube_champs : la campagne autour du village (34 GLB)

## Ce qui existe (`art/export/carte/val_daube_champs/`, `manifeste.json`)
- Lot 1 : `muret_droit_16/32`, `muret_angle`, `muret_bout`, `muret_echalier`, `cloture_bois_16/32/angle`,
  `cloture_portail` + `cloture_portail_porte` (vantail à part, origine sur les gonds), `cloture_tressee`.
- Lot 2 : `haie_droite_a/b` (16), `haie_droite_32`, `haie_angle`, `haie_bout`, `haie_trouee`.
- Lot 3 : `meule_conique/coiffee/entamee`, `gerbes_ble`, `bottes_foin`, `epouvantail_a/b`, `ruches`,
  `brouette_outils`, `abreuvoir_pre`, `tas_de_bois`.
- Lot 4 : `parcelle_ble_mur`, `parcelle_ble_coupe`, `parcelle_choux`, `parcelle_vignes`, `parcelle_sillons`, `parcelle_lin` (32 x 32).
- Planches : `art/preview/carte/val_daube_champs_lot1..4.png`.
- Pas de LOD1/LOD2 (demande de la session principale : Studio utilise SLIM).

## Poser
- `niveau_sol` : hauteur, dans le modèle, à mettre au niveau du terrain (3 studs enterrés en général).
- `raccords` : bouts qui se raccordent (position, direction sortante). Angles : coin à l'origine, bras vers +X et +Y.
- Bout : raccord côté -X ; tourner de 180° pour l'autre extrémité.
- `collisions` : 4 boîtes au plus (`centre`, `taille`, `rot_z` en degrés, repère Blender ; Roblox = (x, z, -y)).
- Portail : `portes` donne le pivot (-3.95, 0) du vantail, ouverture d'environ 7,9 studs, ouvre vers +Y.
- Parcelles : une seule boîte pour le sol ; les cultures n'ont pas de collision. Rangs le long de X.

## Cartes de feuilles et de cultures
- Pièces avec `atlas` + `alpha: true` dans le manifeste : appliquer l'image (gris + alpha, teinte = `couleur`),
  `CanCollide` coupé. Les deux faces sont déjà dans le maillage.
- Haies : `art/export/vegetation/rameaux.png` (atlas des arbres de Studio).
- Herbe au pied, blé, lin, chaume : `textures/cultures.png` ; feuilles de chou et grappes : `textures/potager.png` (les deux à envoyer).
- Autres matières : variantes `RF_` des bâtiments (`pierre_lisse`, `bois`, `metal_martele`) et du village (`poutre`, `terre`, `chaume`).

## Refaire
    python3 art/blender/carte/val_daube_champs_atlas.py
    sh tools/blender/file4.sh art/blender/carte/val_daube_champs.py -- --lot 1 [--only nom] [--vues nom | --no-render]
    sh tools/blender/file4.sh tools/blender/controle_studio.py -- val_daube_champs
    python3 tools/verifier_faces.py art/export/carte/val_daube_champs/*.glb
Les scripts lisent les textures dans `<brouillon>/tex` (liens vers `art/export/batiments/textures` et
`val_daube_village/textures`) : après un redémarrage, recréer ces liens (chemin `BROUILLON` dans le kit).

## Contrôles (dernière passe)
- `controle_studio` : 0 modèle en erreur. `verifier_faces` : 0 objet au-dessus de 0,4 %.
- Au plus 8 pièces, 10 500 triangles par modèle ; parcelles 3 800 triangles au plus (choux : 8 900) ; 5,7 Mo en tout.

## Branchement
Aucun code. L'installateur doit poser les images d'`atlas` sur les pièces concernées.

## Non vérifié / limites
- Rien n'a été essayé dans Roblox Studio depuis les dernières corrections : aspect des cartes à alpha, teintes, échalier à pied.
- Les rendus sont faits dans Blender ; les couleurs en jeu peuvent différer.
- Les rameaux des haies droites débordent de 0,4 stud de chaque bout (pour fermer le raccord) ; le talus, lui, est net.
- Les cartes de blé et de lin peuvent dépasser d'environ 0,6 stud le bord de la parcelle.
