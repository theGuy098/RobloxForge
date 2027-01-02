# Selvent : prête à poser en une séance

**Posé** : 320 bâtiments du plan sur 320 (32 décalés de 8 studs au plus), mât complet, 14 feux, 25 panneaux de brise-vent, 82 lampes, 124 arbres, cales et marches de bois, terre battue sur les rues et le Rond, repères invisibles (services, habitants, chapitre 4). Aucun bâtiment à modéliser. Pas de drapeau : rien ne change dans le jeu tant que la ville n'est pas posée. La forme du terrain ne bouge pas.

**Manque, listé et non inventé** : jalons à rubans de la Course des Mille ; personnages 3D des habitants (à envoyer) ; 17 panneaux de brise-vent et 5 lampes sans place libre. Aussi : l'« Escalier de l'Eau » n'est pas posé (pente douce, on descend à pied).

## Avant (créateur)
La pose repeint la matière du sol des rues (réversible). Si le terrain de Selvent n'est pas encore écrit dans la place, il faut l'écrire d'abord (`docs/refonte/RELIEF_VILLES.md`, `Ecrivain.zone` sur x -16640 à -13312, z 10112 à 13440) : **lui demander son accord** et copier la place.

## Pose (PC, sous verrou ; `tools/studio/LISEZMOI_POSE.md`)
1. Envoyer les 8 `art/export/envoi/pose/slv_{1..8}_maillages.glb` ; noter un à la fois : `python tools/carte/lots_village.py noter slv_1_maillages <numéro>`.
2. `python tools/carte/selvent_lots.py tous` écrit les 8 `.rbxm` ; les envoyer, les noter (`noter slv_1 <numéro>`).
3. Fabrique, pour chaque numéro, jusqu'à « 0 restent » : `(NUMERO, { secondes = 100, bib = "ModelesSelvent" })`.
4. Lancer `docs/plans_villes/selvent/poser.luau` ; relancer tant que la réponse commence par « à suivre ». Tout retirer : `VIDER = true` en tête (rues remises comme avant).
5. Verif sur `workspace.Carte.Selvent`, puis à pied.

## À regarder dans Studio
- Entrer dans les yourtes visitables (famille, chef, Serment, blanche) : portes libres. Les tentes d'Atelier n'ont que leurs boîtes de collision.
- Cales et marches sous les portes, chariots en pente, échelle de la Tour pliante, brise-vent.
- Fluidité sur téléphone : environ 3 400 maillages et 15 000 boîtes. Triangles calculés : 365 000 au pire, pour 500 000.
- Rues : couleur de la terre, bords.

## Lignes pour le pilote
`src/shared/data/NightLightsData.lua`, fin de `ROOTS` : `{ path = { "Carte", "Selvent" }, map = true },`

`src/server/histoire/Chapitre4.lua`, `Chapitre4.points` (seuls x et z changent), une fois la ville posée :

| Point | Avant | Après | Pourquoi |
|---|---|---|---|
| puits_de_selvent | -15194, 11760 | -15217, 11779 | à 29 studs du puits |
| voile_du_feu_1 | -14690, 11450 | -14619, 11470 | à 75 studs de la forge |
| voile_du_feu_2 | -14680, 11435 | -14624, 11474 | idem |
| voile_du_feu_3 | -14668, 11425 | -14629, 11485 | idem |
| enclume_du_vent | -14663, 11463 | -14632, 11470 | à 32 studs de l'enclume |
| traces_2 | -15640, 12220 | -15390, 12190 | de l'autre côté de la rivière (à la nage) |
| traces_3 | -15860, 12330 | -15365, 12320 | idem |
| herbe_haute | -15900, 12350 | -15340, 12440 | idem |
| monture_sauvage | -15915, 12358 | -15325, 12458 | idem |

Les autres positions de Selvent et les 4 personnages sont bonnes. Lances, kourgane et Arbre aux Rubans sont ailleurs : non contrôlés. `ServicesVilleData.selvent` : rien à changer. Puis `lune run tools/lune/run_tests --seulement Chapitre4` et `NightLights`.

## Fichiers
`tools/carte/selvent_ville.py`, `selvent_poser.gabarit.luau`, `selvent_lots.py` ; `docs/plans_villes/selvent/{pose.json,poser.luau}` ; `art/preview/carte/selvent_plan.png` ; `art/export/envoi/pose/slv_*` ; cette note.

## Prouvé / non prouvé
`python3 tools/carte/selvent_ville.py` : 0 faute, 0 avis (rien dans l'eau, murs qui ne se traversent pas, portes libres, pente des rues, chemin à pied depuis l'arrivée jusqu'à chaque porte, personnage, service et point). `selene` sur `poser.luau` : 0. Rien vu dans Studio : sol et collisions calculés, `poser.luau` n'a jamais tourné.
