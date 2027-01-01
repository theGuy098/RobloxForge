# Hautépine : prête à poser en une séance

**Inventaire** : aucun modèle ne manque, aucun bâtiment à modéliser. 356 poses (258 bâtiments du plan, escaliers, clôtures, décor, pont), 1 887 arbres, 4 garde-corps. Le « pin noir » du plan est remplacé par `pin_sylvestre_droit`. Pas de drapeau : rien ne change dans le jeu tant que la ville n'est pas posée.

## Avant (créateur)
La pose **réécrit le terrain** du rectangle figé (x -2816 à 896, z -12672 à -8832) : lui demander son accord et faire une copie de la place.

## Pose (PC, sous verrou ; mode d'emploi : `tools/studio/LISEZMOI_POSE.md`)
1. Envoyer les 8 `art/export/envoi/pose/hautepine_{1..7,arbres}_maillages.glb`. Noter un à la fois : `python tools/carte/lots_village.py noter hautepine_1_maillages <numéro>` (de même `hautepine_arbres_maillages`).
2. `python tools/carte/hautepine_lots.py tous` écrit les 8 `.rbxm`. Les envoyer, les noter (`noter hautepine_1 <numéro>`, ..., `noter hautepine_arbres <numéro>`).
3. Fabrique, une fois par numéro, jusqu'à « 0 restent » : `(NUMERO, { secondes = 100, bib = "ModelesHautepine" })`.
4. `python tools/carte/hautepine_ville.py` (moins de 100 s ; lune, numpy, scipy, shapely, matplotlib) doit finir par « 0 faute(s) ». Envoyer `art/export/envoi/pose/hautepine_ville.rbxm` (refait à chaque fois, non suivi par git).
5. Dans Studio : `local outil = game:GetService("InsertService"):LoadAsset(NUMERO):FindFirstChild("Poseur", true).Parent` puis `local M = require(outil.Poseur)`. Dans l'ordre, chacun relancé avec le `debut` rendu tant qu'il répond « à suivre » :
   - `M.terrain(outil, { debut = 1, secondes = 100 })`
   - `M.batiments(outil, { debut = 1, secondes = 100 })`
   - `M.gardes(outil)`
   - `M.arbres(outil, { debut = 1, secondes = 100 })` (demande `ServerStorage.ArbresPetitesFeuilles`)
6. Verif sur quelques bâtiments de `workspace.Carte.Hautepine`, puis à pied.

## À regarder dans Studio
- L'arrivée (-1245, -10288) vers le nord : la vue la plus lourde, à mesurer sur téléphone.
- Terrasses de l'auberge et du pavillon, beffroi du clocher (escaliers, rambardes, on ne doit pas tomber), 4 garde-corps ajoutés.
- Lignes « À RELIRE » (trous de collision) affichées à l'étape 2. Couleurs du sol (cases 31 à 34), raccord au bord du rectangle, pont du Gel, bief.
- Le vieux chêne frôle la forge de sève (débords seulement).

## Lignes pour le pilote (positions fausses une fois la ville posée)
- `src/shared/data/histoire/Chapitre1.lua`, ligne 855 (Maëlis serait dans un mur de la forge) :
  `hautepine_habitant = { x = -966, z = -10692, nom = "maelis" },`
- Même fichier, ligne 882 (la 2e trace serait dans un mur) :
  `trace_2 = at(-673, -10904, "suivre", "Traces de pas", "Footprints"),`
- `src/shared/data/NightLightsData.lua`, à la fin de `ROOTS` : `{ path = { "Carte", "Hautepine" }, map = true },`
- Services de ville : positions bonnes, rien à changer. Puis `lune run tools/lune/run_tests --seulement Chapitre1` et `NightLights`.

## Prouvé / non prouvé
`python3 tools/carte/hautepine_ville.py` : 0 faute (murs mêlés, portes 4 x 8, accès à pied depuis l'arrivée, services, personnages et points du récit hors des murs, sol sous les bâtiments, garde-corps, 83 modèles tous dans les lots). Triangles vus : 487 265 au pire (arrivée), pour 500 000 ; place 295 000 à 391 000. Image : `art/preview/carte/hautepine_plan.png`.
Non vu dans Studio. Sol et collisions calculés ; les rambardes en maillage sont supposées arrêter le joueur ; le budget suppose que Roblox allège les bâtiments au loin (non mesuré). Les arbres lointains n'ont pas de collision. `poser.luau` passe stylua et selene mais n'a jamais tourné.
