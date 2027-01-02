# Boss `wyrm_de_la_faille` : modèle 3D neuf `wyrm_faille`

Un serpent de roche que la faille traverse de part en part : son dos est un canyon de lumière entre deux rangs de dalles, sa mâchoire est fendue en deux, sa queue finit en fourche. Couleurs de la fiche (gris-vert, os pâle, lueur jaune sans rouge). Morphotype `Serpentiforme`, 10,8 studs (taille déjà inscrite dans `Bestiary.lua` et `catalogue.lua` : rien à y changer), 4 526 triangles, 18 pièces, texture 1024. Une articulation en plus : `Machoire` (enfant de `Tete`), qu'aucune pose ne bouge aujourd'hui ; la gueule est donc sculptée ouverte. Aucun drapeau.

| Quoi | Où |
|---|---|
| Script | `art/blender/bestiaire/wyrm_faille.py` |
| GLB, texture, manifeste, style, effets | `art/export/bestiaire/wyrm_faille/` (`.glb`, `.png`, `rig.json`, `jeu.json`, `effets.json`) |
| Planches | `art/preview/bestiaire/wyrm_faille.png` (3/4, tête, face, profil, dos, dessus), `wyrm_faille_poses.jpg` (poses du jeu) |

Refaire : `bash tools/verrou_blender.sh blender -b -P art/blender/bestiaire/kit.py -- wyrm_faille --express` (variables `RF_BESTIAIRE_ESSAIS=<dossier d'essais>`, `RF_LUNE=lune`).

## Inscription : rien n'est fait, fichiers partagés laissés au pilote
1. `docs/monstres/suivi_bestiaire.json` : une entrée sur le modèle de `contremaitre_pilon` : id `wyrm_faille`, nom « WYRM DE LA FAILLE », région « Coulées de Brasillon », morphotype `Serpentiforme`, hauteur 10,8, triangles 4 526, pièces 18, `style` recopié de `jeu.json`. Puis `python3 tools/monstres/gen_rigs_bestiaire.py`.
2. `src/shared/data/monstres/remplacements.lua`, dans `modeles` : `wyrm_de_la_faille = "wyrm_faille", -- boss, modèle fait exprès` (pas dans `prets`).
3. `tests/MonsterRemplacements.spec.lua` : retirer `wyrm_de_la_faille` de `BOSS_GARDES`, l'ajouter à `BOSS_FAITS_EXPRES`.
4. Modèle **à envoyer** : numéro dans `art/export/bestiaire/assets_ids.json`, puis `lune run tools/lune/inscrire_bestiaire`.
5. Studio : `InstallateurBestiaire.installerTout({ seulement = { "wyrm_faille" } })`. Vu et accepté : `lune run tools/lune/inscrire_bestiaire --prets wyrm_faille`, puis relancer l'installateur.
6. Tests : `MonsterRemplacements`, `MonstresRetires`, `Bestiary`, `Catalogue`.

Le style du jeu (`styles/cendres_vives.lua` : `morsure`, `rampant`, `souffle`, `plongeon`) convient : rien à changer. Facultatif : les effets `MonsterVfx.lua:315-320` gardent l'ancien brun-rouge `{ 98, 36, 32 }` ; `{ 111, 140, 134 }` irait avec le modèle.

## Contrôles
- Kit : 0 erreur, 0 avis ; GLB relu : triangles et noms justes, écart des pivots 0. `tools/verifier_faces.py` : 0 objet percé. Aucune pièce flottante ni face ouverte. `controle_bestiaire.luau` : 0 faute.

## À savoir
- La mort enroule le corps, mais la tête reste haute, yeux allumés : c'est la pose partagée des serpents.
- En marche, le corps ondule aussi de haut en bas : le jeu cale le point le plus bas au sol, une partie du corps peut donc décoller un peu.
- **Non testé** : tout Studio (envoi, installation, éclairage, contraste au sol, lisibilité sur téléphone).
