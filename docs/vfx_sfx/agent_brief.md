# Brief d'exécution (sous-agents) : écrire les mises en scène d'UNE catégorie

Tu n'inventes rien. Tu traduis, couche par couche, le plan que je te donne dans ton message en un
fichier de données Luau. Tu n'as ni liberté de vocabulaire, ni liberté de structure.

## Étapes (dans l'ordre, sans en sauter)
1. Lis intégralement : `src/shared/data/combat/FxSpec.lua` (vocabulaire et bornes),
   `src/shared/data/combat/FxDsl.lua` (L et P), `src/shared/data/combat/fx/epees.lua` (modèle de forme et
   de densité), `docs/vfx_sfx/fx_directions.md` (§1, §3, §4, §5).
2. Écris UNIQUEMENT `src/shared/data/combat/fx/<ta_catégorie>.lua` (il existe, il contient `return {}`).
   Ne modifie aucun autre fichier.
3. Le fichier commence par `--!strict`, un commentaire d'une à deux lignes, puis
   `local FxDsl = require("../FxDsl")` et `local L, P = FxDsl.L, FxDsl.P`, puis `return { ... }`.
   Chaque clé de coup (`m1_1`…, brique) contient ses phases ; chaque phase est `P(arc, { L(...), ... })`.
   `arc` : une des valeurs net | onde | eclats | dechire pour les `swing` de mêlée ; `nil` ailleurs ; pour
   les catégories de tir et de bâton, `swing` prend aussi `nil`.
4. Respecte les bornes de FxSpec.params à la lettre (min/max de chaque champ). Une valeur hors bornes
   fait échouer le test. Ne mets jamais un champ qui n'est pas dans la liste de l'effet.
5. Respecte le nombre de couches : swing 3–6, hit 4–8 (finisher 8–12), cast 3–5, release 4–8,
   impact 6–12. Au plus 3 effets d'écran (shake, hitstop, fov, tint, vignette) par phase.
6. Chaque phase `hit`, `impact`, `release` contient : un cœur blanc (`c = "white"` ou `c2 = "white"` ou
   un `flash`) ET une couche teintée (`c = "primary"`, `"secondary"` ou `"dark"`).
7. Aucune phase ne doit être identique à une autre (même catégorie) ni à celle d'`epees.lua`. Varie au
   moins `roll`, `length`, `at`, `lift`, `n`, `count`, nombre de couches.
8. Formate : `export PATH=$PATH:~/bin; stylua src/shared/data/combat/fx/<cat>.lua`.
9. Teste : `export PATH=$PATH:~/bin; lune run tools/lune/run_tests FxSpec 2>&1 | grep -E "<cat>|Total"`.
   Lis chaque ligne `ÉCHEC` qui contient ta catégorie, corrige, relance, jusqu'à ce qu'aucune ligne
   ne contienne ta catégorie. Les échecs des AUTRES catégories ne te concernent pas.
10. Réponds par : le nombre de phases écrites, le nombre total de couches, et « tests de <cat> : verts ».
   N'ajoute aucun commentaire de ta part, aucune suggestion.

## Interdits
Inventer un effet / un champ / un ancrage / une couleur ; réécrire FxSpec, FxDsl ou un autre fichier ;
laisser un TODO ; utiliser `t` > 1,5 ; mettre plus de 14 couches ; copier-coller une phase à l'identique.
