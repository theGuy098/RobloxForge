# Boss `contremaitre_de_fer` : modèle 3D neuf `contremaitre_pilon`

Une chaudière de mine qui commande encore : son bras droit **est** un marteau-pilon à vapeur. Casque à lampe, moustache de tôle, dents serrées sur la braise, manomètre dans le rouge, deux cheminées inégales. Morphotype `Massif`, 12,5 studs, 3 328 triangles, 20 pièces, texture 1024, aucune articulation en plus. Aucun drapeau.

| Quoi | Où |
|---|---|
| Script | `art/blender/bestiaire/contremaitre_pilon.py` |
| GLB, manifeste, style, effets | `art/export/bestiaire/contremaitre_pilon/` (`.glb`, `rig.json`, `jeu.json`, `effets.json`) |
| Planches | `art/preview/bestiaire/contremaitre_pilon.png` (3/4, tête, face, profil, dos, dessus), `_poses.jpg` (poses du jeu) |

Refaire : `blender -b -P art/blender/bestiaire/kit.py -- contremaitre_pilon --express` (variables `RF_BESTIAIRE_ESSAIS=<dossier d'essais>`, `RF_LUNE=lune`).

## Inscription
**Fait** : `suivi_bestiaire.json`, données `art/export/bestiaire/studio`, `remplacements.lua` (`contremaitre_de_fer = "contremaitre_pilon"`, pas dans `prets`), tests adaptés, taille 12,5 (celle de la fiche) dans `Bestiary.lua` et `catalogue.lua`.
**Reste** :
1. Envoyer le GLB, ajouter `"contremaitre_pilon": "<numéro>"` à `art/export/bestiaire/assets_ids.json`, puis `lune run tools/lune/inscrire_bestiaire`.
2. Studio : `InstallateurBestiaire.installerTout({ seulement = { "contremaitre_pilon" } })`.
3. **Style**, en même temps que l'étape 4 : dans `styles/col_noir.lua`, `contremaitre_de_fer.m1` : `"ecrasement"` devient `"coup_poing"`. Le pilon part alors droit devant ; avec `ecrasement`, il finit derrière le dos.
4. Vu et accepté : `lune run tools/lune/inscrire_bestiaire --prets contremaitre_pilon`, puis relancer l'installateur : il range l'ancien gabarit et l'espèce revient (quête ch2_q8).

## Contrôles
- Kit : 0 erreur, 0 avis ; GLB relu : triangles et noms justes, écart des pivots 0. `tools/verifier_faces.py` : 0 objet percé. `controle_bestiaire.luau` : 0 faute.
- Tests `MonsterRemplacements`, `MonstresRetires`, `Bestiary`, `Catalogue` : verts.

**Non testé** : tout Studio (envoi, installation, éclairage, contraste sur la roche, lisibilité sur téléphone). À regarder : la mort, où le corps bascule sur le flanc avec le pilon en l'air, comme pour `golem_fournaise`.
