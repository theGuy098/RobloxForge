# Suivi des lots 3D (session Atelier)

Fichier écrit par `tools/blender/suivi_3d.py` depuis `suivi_3d.json` : ne pas le modifier à la main.
Studio importe seulement les lots `PRÊT` : regardés en image, puis passés au contrôle des règles de Studio (envers des faces, pièces, poids, matériaux) sans erreur. **Rien n'a été essayé dans Roblox Studio ici.** Les réponses vont dans `RETOURS_STUDIO.md`.

Dossier : `art/export/carte/`. Triangles : somme des modèles complets, sans les versions lointaines (`_LOD1`, `_LOD2`).

| État | Lot | Fichiers | Modèles | Triangles | Aperçus | Date | Note |
|---|---|---|---|---|---|---|---|
| **À CORRIGER** | Colosse tombé | `val_daube_nature/` : `colosse_*` | 5 | 100 k | [1](../../art/preview/carte/val_daube_nature_colosse.png), [2](../../art/preview/carte/val_daube_nature_colosse_visage.png) | 23/12 | Allure validée, mais 3 à 10 % de faces à l'envers : ne pas importer avant la correction |
| **PRÊT** | Vigile-sur-Neige | `couronne_confins/` : `vigile_*` | 13 | 238 k | [1](../../art/preview/carte/couronne_confins_vigile.png) | 23/12 | Versions très lointaines à venir |
| **À CORRIGER** | Montée des Trois Cents Marches | `couronne_confins/` : `montee_*` | 11 | 80 k | [1](../../art/preview/carte/couronne_confins_montee.png) | 23/12 | Chaussures, escalier tournant et un mât : faces à l'envers |
| **PRÊT** | Muraille de Cendre | `braise_cruxmont/` : `muraille_*` | 3 | 29 k | [1](../../art/preview/carte/braise_cruxmont_porte_fermee.png) | 23/12 | Modules de 160 studs, voir braise_cruxmont.md |
| **À CORRIGER** | Porte de Braise | `braise_cruxmont/` : `porte_braise_*` | 5 | 97 k | [1](../../art/preview/carte/braise_cruxmont_porte_fermee.png), [2](../../art/preview/carte/braise_cruxmont_porte_ouverte.png) | 23/12 | 0,5 % de faces à l'envers en haut des tenailles |
| **À CORRIGER** | Arbre aux Rubans | `steppe_desert/` : `arbre_aux_rubans*` | 4 | 88 k | [1](../../art/preview/carte/steppe_desert_rubans.png), [2](../../art/preview/carte/steppe_desert_rubans_loin.png) | 23/12 | Rubans et tronc : faces à l'envers |
| **À CORRIGER** | Végétation steppe et désert | `steppe_desert/` : `palmier*`, `acacia*`, `dattier*`, `epineux*`, `herbes*`, `tapis*` | 20 | 190 k | [1](../../art/preview/carte/steppe_desert_lot1a.png), [2](../../art/preview/carte/steppe_desert_lot1b.png) | 23/12 | Dattiers et épineux : faces à l'envers |
