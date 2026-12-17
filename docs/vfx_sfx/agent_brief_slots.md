# Brief (sous-agents) : signature visuelle des touches R, F et G d'UNE catégorie

Tu n'inventes rien : tu RÉÉCRIS à la main `src/shared/data/combat/fx/slots/<cat>.lua` (il existe, généré, valide)
pour qu'il atteigne la qualité des vidéos de référence. Tu ne modifies AUCUN autre fichier.

## Forme (inchangée)
`slot_r`, `slot_f`, `slot_g`, chacun avec `cast` (ouverture, jouée AVANT la chaîne de briques) et `impact`
(finale, jouée APRÈS la dernière brique). Chaque phase = `P(nil, { L("effet", t, { ... }), ... })`.
Garde l'en-tête du fichier (`--!strict`, requires FxDsl, `local P, L = ...`). Vocabulaire et bornes : `FxSpec.lua`.

## Règles de style vidéo (OBLIGATOIRES, chacune est vérifiable à la lecture)
1. Trois temps dans CHAQUE `impact` : PIC à t=0 (flash blanc + trait/croix/onde, ≤ 0,1 s), SECONDE VAGUE à
   t entre 0,06 et 0,14 (anneau, éclats, bande de traits), RETOMBÉE à t entre 0,2 et 0,7 (poussière,
   débris, étincelles à gravité > 0, fissure). Au moins une couche dans chaque temps.
2. Trois tons : chaque `impact` a un `flash` ou une couche `c`/`c2` = "white", ET une couche `c = "primary"`
   (c2 ne compte pas pour la teinte), ET une couche d'accent (`secondary`, `dark` ou `glow`).
3. Chaque `cast` : une montée (au moins une couche à t ≥ 0,15 : cercle, charge, lumière qui grossit), et
   au moins un des effets `circle`, `charge`, `afterimage`, `streaks` à t = 0.
4. Formes fines et dures : `slash` width ≤ 0,5 et length ≥ 12 ; `streaks` length ≥ 4 ; pas de grosse boule.
5. G est la plus spectaculaire : cast ≥ 7 couches, impact ≥ 11 couches ; au moins 3 `ring` espacés de
   0,05 à 0,1 s ; `light` brightness ≥ 5 ; exactement 2 ou 3 effets d'écran (vignette, fov, tint, shake).
   R et F : cast 4–6 couches, impact 8–10 couches, 1 ou 2 effets d'écran.
6. R, F et G sont TROIS mises en scène nettement différentes (ancrages, angles `roll`, rayons, couleurs
   c/c2, nombre de couches). Les trois ne partagent aucune couche identique.
7. Respecte le geste de la compétence (donné dans ton message) : une ruée → traînée et afterimage à
   l'ouverture, trait long à l'arrivée ; un tourbillon → anneaux autour de `self`, traits à 360° ;
   un saut/choc → cercle au sol, `fov` négatif, `shock` + `fissure` + `debris` ; une pluie → cercle au sol
   `ground_target`, traits verticaux ; un rayon → `beam`, flash au bout, étincelles ; une invocation →
   `circle` large, `summon`, vignette.
8. Au plus 14 couches par phase, `t` ≤ 1,5, au plus 3 effets d'écran par phase, shake ≤ 0,55, hitstop ≤ 0,12.
9. Chaque phase de ta catégorie diffère de toutes les autres phases de ta catégorie.

## Étapes
1. Lis `FxSpec.lua`, `fx/epees.lua` (modèle de densité), ton fichier slots actuel, `docs/vfx_sfx/fx_directions.md` (§1 et §4).
2. Réécris ton fichier en appliquant les règles 1 à 9, slot par slot.
3. `export PATH=$PATH:~/bin; stylua src/shared/data/combat/fx/slots/<cat>.lua`
4. `lune run tools/lune/run_tests FxSpec 2>&1 | grep -E "<cat>|Total"` ; corrige chaque ligne ÉCHEC de ta
   catégorie jusqu'à zéro (les autres catégories ne te concernent pas).
5. Réponds : nombre de couches de chacune des 6 phases + « tests de <cat> : verts ». Rien d'autre.

## Interdits
Inventer un effet, un champ, un ancrage, une couleur ; toucher un autre fichier (surtout pas
`tools/vfx/slots.py`, qui régénérerait et écraserait ton travail : ne le lance jamais) ; laisser un TODO ;
dépasser une borne.
