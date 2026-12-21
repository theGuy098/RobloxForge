# Rigs et animations des 38 monstres des fiches

## Principe
Les 38 monstres modélisés d'après les fiches (`assets_src/monstres/NN_slug/`) sont riggés sur les **squelettes existants**
(`src/shared/data/monstres/squelettes.lua`) et animés par les **modules de poses existants**
(`src/shared/logic/monstres/poses/`). Aucun nouveau système d'animation : marche, course, M1 (12 styles), charge, cône
(variantes), réaction, étourdi, mort, repos viennent des poses du morphotype.

| Morphotype | Poses | Monstres |
|---|---|---|
| Quadrupede | `Quadrupede.lua` (existant) | 01 05 10 14 15 16 18 21 24 26 28 32 35 |
| Volant | `Volant.lua` (existant) | 08 11 13 17 23 25 30 33 36 38 |
| Flottant | `Flottant.lua` (existant) | 03 04 06 09 19 |
| Amorphe | `Amorphe.lua` (existant) | 12 |
| Bipede / BipedeBestial / Massif | **`Bipede.lua` (nouveau)** | 02 34 37 (Massif) · 07 22 27 29 31 (BipedeBestial) · 20 (Bipede) |

`Generique` n'animait que « Racine » (aucun membre). `Bipede.lua` l'enveloppe : il garde le mouvement du corps entier
(rebond, élan, allures) et y ajoute les membres (foulée, bras opposés, coups de poing, griffes, morsure, balayage du cône…).
Branché dans `Poses.lua` pour `Bipede`, `BipedeBestial` et `Massif`. Test : `tests/PosesBipede.spec.lua`
et `luau tools/monstres/lua/test_bipede.luau`.

## Outils
1. `tools/blender/blender --background --python tools/monstres/rig_fiches.py -- [NN ...]` : pour chaque monstre, oriente le
   museau vers -Y, pose au sol, rattache chaque pièce à une articulation (nom de pièce, puis géométrie), coupe les jambes en
   haut/milieu/bas, calcule les pivots, fusionne par (articulation, matériau), décime (≈3 000 triangles) et écrit
   `art/export/rigs_fiches/<id>.glb` (+ `.json`). Réglages par monstre : `tools/monstres/rig_config.json`
   (morphotype, style de M1, allure, règles de nom `regles`, cap forcé `cap_deg`).
2. `python3 tools/monstres/gen_rigs_fiches.py` : écrit `src/shared/data/monstres/rigs_fiches.lua`
   (morphotype, hauteur, style, allure, pivots, centres des pièces ; format de `rigs.lua`).
3. `python3 tools/monstres/anim_preview.py <id> --anims marche,course,m1,...` : exécute le module de poses avec le CLI Luau
   et rend les images dans Blender (planches `art/export/rigs_fiches/apercus/<id>/<anim>.png`).
   Le CLI Luau se télécharge sur github.com/luau-lang/luau (variable `LUAU` pour son chemin).
4. `python3 tools/monstres/qa_rigs.py` : planches de contrôle (`art/export/rigs_fiches/qa_N.png`) : couleurs réelles,
   couleur par articulation, vue de dessus.

## Limites connues
- Affectation automatique : quelques pièces décoratives vont à l'articulation la plus proche ; certains monstres n'ont pas
  toutes leurs articulations (ex. 12 fleur, 20 mante : rigs minimaux). À affiner par `regles` dans `rig_config.json`.
- Les monstres figés dans la pose de leur capture (golems 34, 37, 02) ont des membres peu séparés : leurs animations sont
  lisibles mais moins nettes.
- Reste à faire en Studio : importer les GLB (`rigs_fiches/<id>.glb`) sans fusion des maillages, créer Parts d'articulation
  et Motor6D comme `tools/studio/installer_rigs.luau` (à adapter à `rigs_fiches.lua`), puis valider les animations en jeu.
