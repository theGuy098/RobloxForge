# Feuillancre : prête à poser en une séance

224 bâtiments, 37 arbres porteurs, la Fleur-Mère, 31 planchers (27 à 62 studs), 167 passerelles, 3 rampes, garde-corps, 84 lampes, 4 feux et 4 bassins, 12 repères. **Aucun terrain modifié.** Aucun modèle ne manque (28 au dépôt). Rien n'a été vu dans Studio.

## Pose (PC, sous verrou ; `tools/studio/LISEZMOI_POSE.md`)
Avant : copie de sécurité de la place.

1. Envoyer `art/export/envoi/pose/flc_1_maillages.glb` à `flc_8_maillages.glb`. Noter un à la fois : `python tools/carte/lots_village.py noter flc_1_maillages <numéro>`.
2. `python tools/carte/flc_lots.py tous` écrit les 8 `.rbxm` (pas `lots_village.py preparer` : il refuse les consoles). Les envoyer, noter (`noter flc_1 <numéro>`, ...).
3. Fabrique, une fois par numéro, jusqu'à « 0 restent » : `(NUMERO, { secondes = 100, bib = "ModelesFeuillancre" })`.
4. `python3 tools/carte/feuillancre_ville.py` (3 min) doit finir par « 0 faute(s) ». Envoyer `art/export/envoi/pose/flc_ville.rbxm` (refait à chaque fois, non suivi par git).
5. Studio : `local d = game:GetService("InsertService"):LoadAsset(NUMERO):FindFirstChild("flc_pose", true)` puis `local M = require(d.poser)` et `M.poser({ debut = 1, secondes = 100 })`, relancé avec le `debut` rendu tant qu'il répond « à suivre ».
Annuler : `M.retirer()`.

## À regarder dans Studio
- Monter à pied par le Tronc Couché, la Vrille et la Racine aux Marches ; coudes et arrivées des passerelles (trous, scintillement des plaques de raccord).
- Passerelles étirées (18 ramenée à 10 pour les nervures de côté), consoles à la hauteur des planchers, lames des bords.
- Lignes « À RELIRE » de l'étape 2 (murs du nid et du bambou sans boîte par endroits).
- Poids sur téléphone : 390 000 à 420 000 triangles vus (calcul), environ 1 500 maillages, 16 600 boîtes et 7 400 pièces ajoutées. Le nombre de pièces est le point à mesurer.
- La Fleur-Mère est posée en bouton. Ses états ouverts (jusqu'à 90 de large) ne sont pas contrôlés contre la Vrille.

## Retouches au plan (faites par le script)
- L'Atelier d'Ombeline n'avait pas de plancher sous lui (il aurait flotté) : Plancher des Copistes prolongé.
- Planchers des Serres et des Rideaux rognés là où la Corolle passait trop bas au-dessus.
- La porte de la Maison étreinte reste close (liane) : exprès.

## Lignes pour le pilote (après la pose seulement)
- `src/shared/data/ServicesVilleData.lua`, `feuillancre` : `coffre = { 24808, 53, -8291 }`, `passeur = { 24907, 12.5, -7791 }`, `poste = { 25073, 38, -8088 }` (l'ancien passeur tombe devant la porte d'une maison ; un étal de marché tient à 24796, 53, -8304).
- `src/server/histoire/Chapitre7.lua` : Ombeline est aujourd'hui en 24700, -8260, au sol près de la fleur, loin de son atelier. Bonne valeur : `24495, -8309` (hauteur 57). Et `dessin_d_ombeline = at(24499, -8307, ...)`. Vérifier que le code qui les place trouve le plancher à 57 et pas un toit.
- `src/shared/data/NightLightsData.lua`, dans `ROOTS` : `{ path = { "Carte", "Feuillancre" }, map = true },`

## Prouvé / non prouvé
`python3 tools/carte/feuillancre_ville.py` : 0 faute (rien dans l'eau ni enterré ; bâtiments et troncs qui se traversent ; rien à travers un plancher ; portes dégagées et atteintes à pied ; chaque chemin, plancher, repère et habitant atteint à pied depuis l'arrivée ; pentes de 21 % au plus ; pas de bord d'où tomber). `poser.luau` et `ouvrages_N.luau` : stylua et selene propres, jamais exécutés.
Limites du calcul : grille de 1 stud, garde-corps comptés 1,6 d'épaisseur ; les états de la fleur, les personnages en mouvement et la collision des maillages de Roblox ne sont pas simulés.

## Fichiers
`tools/carte/{feuillancre_ville.py, flc_sorties.py, flc_lots.py}`, `docs/plans_villes/feuillancre/{pose.json, poser.luau, ouvrages_1..3.luau}`, `art/export/envoi/pose/flc_{1..8}*`, `art/preview/carte/flc_plan.png`, cette note, `.claude/agents_journal/feuillancre_pose.md`.
