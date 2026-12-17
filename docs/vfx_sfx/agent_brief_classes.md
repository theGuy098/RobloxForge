# Brief (sous-agents) : mises en scène des compétences de classe, quelques FAMILLES

Fichier : `src/shared/data/combat/fx/classes/groupeN.lua` (N donné dans ton message ; tu es seul sur ce fichier ; il contient tes 3 familles). Chaque famille F a deux entrées :
`F` (compétence normale) et `F_big` (lourde / ultime), chacune avec `cast` et `impact`.
`cast` = préparation sur le lanceur ; `impact` = arrivée sur la cible. Couleurs = celles de la classe
(`primary`, `secondary`, `glow`), donc RIEN de spécifique à une couleur dans tes choix.

## Règles de style vidéo (chacune vérifiable)
1. `impact` en trois temps : PIC à t=0 (flash blanc + trait/croix/onde), SECONDE VAGUE t 0,06–0,14 (anneau,
   éclats), RETOMBÉE t 0,2–0,7 (poussière, débris, étincelles à gravité > 0, fissure).
2. Trois tons dans chaque `impact` : un `flash` ou `c/c2 = "white"`, une couche `c = "primary"`, une
   couche d'accent (`secondary`, `dark` ou `glow`).
3. `cast` : au moins une couche à t ≥ 0,15 (montée) et un des effets circle / charge / afterimage / streaks à t = 0.
4. Formes fines et dures : slash width ≤ 0,5 et length ≥ 12 ; streaks length ≥ 4 ; pas de grosse boule.
5. Taille des couches : normale : cast 4–6, impact 7–10 ; `_big` : cast 6–8, impact 10–14, avec au moins
   2 `ring` espacés de 0,05–0,1 s, `light` brightness ≥ 5 et 2 ou 3 effets d'écran.
6. Normale et `_big` d'une même famille partagent le geste mais `_big` est nettement plus riche.
7. Gestes : taille = trait diagonal net ; seisme = cercle au sol, shock, fissure, debris ; foudre = bolt, flash,
   anneau ; pluie = cercle au sol (ground_target), traits verticaux ; colonne = beam vertical, flash, anneaux ;
   givre = shards, anneau au sol, tint froid ; flammes = scorch, sparks gravity négative, light ; vide =
   circle sombre, vignette, sparks lents ; vent = streaks 360°, anneaux, poussière ; soin = anneaux montants,
   sparks gravity négative, light douce (PAS de shake) ; trait = slash long + croix ; egide = anneaux
   concentriques sur `self`, flash ; chaines = anneaux verticaux (flat 0) ; estoc = streaks étroits spread ≤ 12,
   anneau en tête ; runes = circle + cross au sol.
8. Au plus 14 couches, t ≤ 1,5, au plus 3 effets d'écran par phase, shake ≤ 0,55, hitstop ≤ 0,12.
9. Aucune entrée n'est identique à une autre.

## Étapes
1. Lis `FxSpec.lua`, `fx/epees.lua` (densité), ce fichier-brief, et les entrées actuelles de tes familles dans `classes.lua`.
2. Réécris ton fichier à la main (garde l'en-tête et la forme `return { famille = {cast, impact}, famille_big = {...}, ... }`).
3. `export PATH=$PATH:~/bin; stylua src/shared/data/combat/fx/classes/groupeN.lua`
4. `lune run tools/lune/run_tests FxSpec 2>&1 | grep -E "classes|Total"` ; corrige jusqu'à ce qu'aucun ÉCHEC
   « compétences de classe » ne mentionne tes familles.
5. Réponds : couches de chacune de tes phases + « tests de mes familles : verts ». Rien d'autre.

## Interdits
Inventer un effet, un champ, un ancrage ou une couleur ; toucher une famille qui n'est pas la tienne ou un
autre fichier ; lancer `tools/vfx/classes_fx.py` (il écraserait le travail de tous) ; laisser un TODO.
