# Boss `meunier_fendu` : modèle 3D neuf `meunier_moulin`

Un moulin qui s'est levé. Son torse de planches est fendu du col à la ceinture, retenu par deux ferrures ; la roue de ses ailes est dans son dos ; il a arraché la quatrième pour s'en faire une lame, et son poing gauche tient une meule. Chapeau de meunier, barbe d'épis, trémie au ventre. Morphotype `Massif`, 10,4 studs (taille déjà inscrite dans `Bestiary.lua` et `catalogue.lua` : rien à y changer), 3 606 triangles, 20 pièces, texture 1024. Une articulation en plus : `Rotor` (enfant de `Poitrine`, rotation autour de l'axe avant-arrière). Aucune pose ne la fait tourner aujourd'hui. Aucun drapeau.

| Quoi | Où |
|---|---|
| Script | `art/blender/bestiaire/meunier_moulin.py` |
| GLB, texture, manifeste, style, effets | `art/export/bestiaire/meunier_moulin/` (`.glb`, `.png`, `rig.json`, `jeu.json`, `effets.json`) |
| Planches | `art/preview/bestiaire/meunier_moulin.png` (3/4, tête, face, profil, dos, dessus), `meunier_moulin_poses.jpg` (poses du jeu) |

Refaire : `bash tools/verrou_blender.sh blender -b -P art/blender/bestiaire/kit.py -- meunier_moulin --express` (variables `RF_BESTIAIRE_ESSAIS=<dossier d'essais>`, `RF_LUNE=lune`).

## Inscription : rien n'est fait, fichiers partagés laissés au pilote
1. `docs/monstres/suivi_bestiaire.json` : une entrée sur le modèle de `contremaitre_pilon` : id `meunier_moulin`, nom « MEUNIER FENDU », région « Sillons de sel », morphotype `Massif`, hauteur 10,4, triangles 3 606, pièces 20, `style` recopié de `jeu.json`. Puis `python3 tools/monstres/gen_rigs_bestiaire.py`.
2. `src/shared/data/monstres/remplacements.lua`, dans `modeles` : `meunier_fendu = "meunier_moulin", -- boss, modèle fait exprès` (pas dans `prets`).
3. `tests/MonsterRemplacements.spec.lua` : ajouter `meunier_fendu = "meunier_moulin"` à `BOSS_FAITS_EXPRES`.
4. Modèle **à envoyer** : numéro dans `art/export/bestiaire/assets_ids.json`, puis `lune run tools/lune/inscrire_bestiaire`.
5. Studio : `InstallateurBestiaire.installerTout({ seulement = { "meunier_moulin" } })`. Vu et accepté : `lune run tools/lune/inscrire_bestiaire --prets meunier_moulin`, puis relancer l'installateur.
6. Tests : `MonsterRemplacements`, `MonstresRetires`, `Bestiary`, `Catalogue`.

Le style du jeu (`styles/champs_de_sel.lua` : `lame`, `lourd`, `tourbillon`, `ruee`) convient : rien à changer.

## Contrôles
- Kit : 0 erreur, 0 avis ; GLB relu : triangles et noms justes, écart des pivots 0. `tools/verifier_faces.py` : 0 objet percé. Aucune pièce flottante ni face ouverte. `controle_bestiaire.luau` : 0 faute.

## À savoir
- Ce boss avait déjà un modèle de deuxième génération (`art/export/monstres_v2/lot_02.glb`), laissé intact et toujours en jeu. Le nouveau ne sert qu'une fois déclaré prêt.
- La mort : il bascule sur le flanc, mais la meule et une aile touchent le sol avant le corps, qui reste soulevé (comme `contremaitre_pilon`). À regarder en premier dans Studio.
- **Non testé** : tout Studio (envoi, installation, éclairage, contraste au sol, lisibilité sur téléphone).
