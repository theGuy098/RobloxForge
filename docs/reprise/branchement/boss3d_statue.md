# Boss `statue_veilleuse` : modèle 3D neuf `statue_lanciere`

Une gardienne de marbre arrachée à son socle, dont les éclats collent encore aux pieds. Yeux grands ouverts à prunelle fixe, larme de lumière dans la fêlure du visage, œil gravé sur la cuirasse, couronne d'or, ailes de pierre dressées ; sa lance porte une veilleuse allumée. Morphotype `Massif`, 15 studs, 3 244 triangles, 20 pièces, texture 1024, aucune articulation en plus. Aucun drapeau.

| Quoi | Où |
|---|---|
| Script | `art/blender/bestiaire/statue_lanciere.py` |
| GLB, manifeste, style, effets | `art/export/bestiaire/statue_lanciere/` (`.glb`, `rig.json`, `jeu.json`, `effets.json`) |
| Planches | `art/preview/bestiaire/statue_lanciere.png` (3/4, tête, face, profil, dos, dessus), `_poses.jpg` (poses du jeu) |

Refaire : `blender -b -P art/blender/bestiaire/kit.py -- statue_lanciere --express` (variables `RF_BESTIAIRE_ESSAIS=<dossier d'essais>`, `RF_LUNE=lune`).

## Inscription
**Fait** : `suivi_bestiaire.json`, données `art/export/bestiaire/studio`, `remplacements.lua` (`statue_veilleuse = "statue_lanciere"`, pas dans `prets`), tests adaptés, taille 15 (celle de la fiche) dans `Bestiary.lua` et `catalogue.lua`.
**Reste** :
1. Envoyer le GLB, ajouter `"statue_lanciere": "<numéro>"` à `art/export/bestiaire/assets_ids.json`, puis `lune run tools/lune/inscrire_bestiaire`.
2. Studio : `InstallateurBestiaire.installerTout({ seulement = { "statue_lanciere" } })`.
3. Vu et accepté : `lune run tools/lune/inscrire_bestiaire --prets statue_lanciere`, puis relancer l'installateur : il range l'ancien gabarit et l'espèce revient (quête ch6_q7).

Le style du jeu (`styles/antique_couronne.lua`, `m1 = "lame"`) convient déjà : la lance dressée se couche vers l'avant, en estocade. Rien à changer.

## Contrôles
- Kit : 0 erreur, 0 avis ; GLB relu : triangles et noms justes, écart des pivots 0. `tools/verifier_faces.py` : 0 objet percé. `controle_bestiaire.luau` : 0 faute.
- Tests `MonsterRemplacements`, `MonstresRetires`, `Bestiary`, `Catalogue` : verts.

## À savoir
- Les ailes sont dans `Poitrine` : aucune pose partagée ne bouge d'aile sur un `Massif`. Elles suivent le buste.
- **Non testé** : tout Studio (envoi, installation, éclairage, contraste sur l'herbe, lisibilité sur téléphone). À regarder : la mort, où une aile et la lance passent près du sol ; la hauteur sous plafond si le combat se fait en intérieur (15 studs avec la lance).
