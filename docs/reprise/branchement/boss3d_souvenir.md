# Boss `souvenir_du_premier_forgeron` : modèle 3D neuf `forgeron_spectral`

**Livré** : modèle neuf, aucun drapeau. Aucun modèle existant au bon niveau (seul l'ancien `art/export/monstres/antique_couronne.glb`, première génération, intact).
- Source `art/blender/bestiaire/forgeron_spectral.py` ; export `art/export/bestiaire/forgeron_spectral/` (GLB, texture, `rig.json`, `jeu.json`, `effets.json`).
- Images `art/preview/bestiaire/forgeron_spectral{.png,_poses.jpg,_echelle.png}` (la dernière avec un personnage de 5 studs).
- Idée : le spectre sort de sa première enclume. Foyer dans la poitrine, couronne rompue devant, marteau géant, lingot dans la pince, halo à trois orbes.
- `Flottant`, 5 187 triangles, 12 pièces, texture 1024. Articulations en plus : `Halo` (Corps, rotation autour de Z) et `AnneauBas` (Corps). Aucune pose ne les fait tourner aujourd'hui.

**Refaire** : `blender -b -P art/blender/bestiaire/kit.py -- forgeron_spectral --express`

## Inscription
**Fait** : `suivi_bestiaire.json`, données `art/export/bestiaire/studio`, `remplacements.lua` (`souvenir_du_premier_forgeron = "forgeron_spectral"`, pas dans `prets`), tests adaptés, taille 13 dans `Bestiary.lua` et `catalogue.lua`.
**Reste** :
1. Envoyer le GLB, ajouter `"forgeron_spectral": "<numéro>"` à `art/export/bestiaire/assets_ids.json`, puis `lune run tools/lune/inscrire_bestiaire`.
2. Studio : `InstallateurBestiaire.installerTout({ seulement = { "forgeron_spectral" } })`.
3. Vu et accepté : `lune run tools/lune/inscrire_bestiaire --prets forgeron_spectral`, puis relancer l'installateur : il range l'ancien gabarit et l'espèce revient. Rien à écrire dans `retires.lua`.

## Contrôles
- Kit : 0 erreur, 0 avis. `verifier_faces.py` : 0,0 %.
- `controle_studio.py` : envers visible 0,04 % (limite 0,4 %). Il signale « 12 pièces » : sa limite de 8 vise les décors de la carte ; le kit en permet 45 à un boss.
- Chaîne d'inscription essayée dans une copie jetable avec un faux numéro (sous l'ancien nom) : `Retires.retiree` rend faux une fois le modèle prêt.

**Non testé** : Studio, l'envoi du GLB, l'installateur réel. À regarder : mort et coup d'écrasement (l'enclume penche avec le corps), lisibilité sur téléphone.
