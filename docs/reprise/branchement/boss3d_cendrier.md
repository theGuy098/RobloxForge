# Boss `cendrier_premier` : modèle 3D neuf `golem_fournaise`

Golem de cendre dont le ventre est un four de forge. Morphotype `Massif`, 13 studs, 5 104 triangles, 30 pièces, texture 1024, une articulation en plus (`Marteau`, enfant de `PoingD`). Aucun drapeau.

| Quoi | Où |
|---|---|
| Script | `art/blender/bestiaire/golem_fournaise.py` |
| GLB, manifeste, style, effets | `art/export/bestiaire/golem_fournaise/` (`.glb`, `rig.json`, `jeu.json`, `effets.json`) |
| Planches | `art/preview/bestiaire/golem_fournaise.png`, `_poses.jpg` (poses du jeu), `_echelle.jpg` (avec un personnage de 5 studs) |

Refaire : `blender -b -P art/blender/bestiaire/kit.py -- golem_fournaise --express` (variables `RF_BESTIAIRE_ESSAIS=<dossier d'essais>`, `RF_LUNE=lune`).

## Inscription
**Fait** : `suivi_bestiaire.json`, données `art/export/bestiaire/studio`, `remplacements.lua` (`cendrier_premier = "golem_fournaise"`, pas dans `prets`), tests adaptés, taille 13 dans `Bestiary.lua` et `catalogue.lua`.
**Reste** :
1. Envoyer le GLB, ajouter `"golem_fournaise": "<numéro>"` à `art/export/bestiaire/assets_ids.json`, puis `lune run tools/lune/inscrire_bestiaire`.
2. Studio : `InstallateurBestiaire.installerTout({ seulement = { "golem_fournaise" } })`.
3. Vu et accepté : `lune run tools/lune/inscrire_bestiaire --prets golem_fournaise`, puis relancer l'installateur : il range l'ancien gabarit et l'espèce revient.
4. **Style** : dans `styles/cendres_vives.lua`, `cendrier_premier.m1` : `"ecrasement"` devient `"lame"` (voir plus bas). Facultatif : couleurs de `MonsterVfx.lua:306-308`, `{ 46, 36, 38 }` deviennent `{ 154, 143, 138 }`.

## Contrôles
- Kit : 0 erreur, 0 avis. `tools/verifier_faces.py` : 0 objet percé. Données Studio générées et relues dans un dossier d'essai.
- `controle_studio.py` : aucun envers visible (0,0), mais il affiche « 30 pièces » en erreur : sa limite de 8 vise les décors. La limite du kit pour un boss est 45, celle du contrat 40.

## À savoir
- **Taille** : la fiche dit 14 studs ; modèle, `Bestiary.lua` et `catalogue.lua` sont à 13. Le modèle n'est pas remis à l'échelle en jeu.
- **Pose `ecrasement`** (`poses/Bipede.lua:242`) : à l'impact, les bras finissent à -2,2 rad, donc en arrière. Se voit aussi sur `tronc_grincheux`. C'est pourquoi le style choisi est `lame`.
- **Non testé** : tout Studio (envoi, installation, éclairage, contraste sur le basalte, contact au sol en mouvement, lisibilité à 60 studs).
