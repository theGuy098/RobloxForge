# Vigile-sur-Neige : prête à poser en une séance

**Posé** : 109 bâtiments du plan sur 109 (5 décalés de 12 studs au plus), 3 modules de galerie, forge en plein air, étals, mobilier, 88 lanternes, 3 braseros, 240 arbres sous la neige, neige tassée sur les rues, repères (services, portes des lieux, chapitre 6, sortie d'évasion). Le terrain n'est ni creusé ni remblayé : les terrasses du plan de Studio (`villes/nord_plan.py`) sont remplacées par des socles de pierre et des marches. Pas de drapeau : rien ne change tant que la ville n'est pas posée.

**Manque, listé et non inventé** : modèles d'auberge, de halle, d'écurie et de bâtiment de forge (les parcelles reçoivent étals, abreuvoir, enclume et foyer) ; personnages 3D des habitants. **Pas posé** : les 6 volées d'escalier (faites pour des terrasses de 9), 2 modules de galerie en (5825, -21940), la Montée des Pèlerins (hors ville).

## Avant (créateur)
La pose repeint les rues (réversible). Si le terrain de Vigile n'est pas encore écrit dans la place, l'écrire d'abord (`docs/refonte/RELIEF_VILLES.md`, `Ecrivain.zone` sur x 4096 à 7680, z -23680 à -20096) : **lui demander son accord** et copier la place.

## Pose (PC, sous verrou ; `tools/studio/LISEZMOI_POSE.md`)
1. `nord_1` et `nord_2` sont déjà en ligne. Pour `nord_3` (mâts) : `python tools/carte/villes/nord_habiller.py nord_3`, envoyer `nord_3.rbxm`, `python tools/carte/lots_village.py noter nord_3 <numéro>`.
2. Envoyer `art/export/envoi/pose/vgl_{1,2,3}_maillages.glb` ; noter un à la fois : `noter vgl_1_maillages <numéro>`.
3. `python tools/carte/vigile_lots.py tous` écrit les 3 `.rbxm` ; les envoyer, les noter (`noter vgl_1 <numéro>`).
4. Fabrique, pour `nord_1` à `nord_3` puis `vgl_1` à `vgl_3`, jusqu'à « 0 restent » : `(NUMERO, { secondes = 100, bib = "ModelesVigile" })`.
5. Lancer `docs/plans_villes/vigile/poser.luau` ; relancer tant que la réponse commence par « à suivre ». Tout retirer : `VIDER = true` en tête (rues remises comme avant). Seul `Workspace.Carte.Vigile` est touché.
6. Verif sur `workspace.Carte.Vigile`, puis à pied.

## À regarder dans Studio
- Socles et marches (chute de 4,7 studs au plus), portes, galeries.
- Aucune végétation déjà présente n'est connue du calcul.
- Fluidité sur téléphone : environ 1 150 maillages et 4 400 boîtes ; triangles calculés 470 000 au pire pour 500 000.
- Couleur de la neige tassée (matière Glacier) ; sinon `ORDRE_RUES = false`.

## Lignes pour le pilote
- `src/shared/data/NightLightsData.lua`, fin de `ROOTS` : `{ path = { "Carte", "Vigile" }, map = true },`
- `src/shared/data/GardesData.lua` : `sortieEvasion = { x = 6861, z = -20501 },` (la valeur calculée 6138, -21248 était encore dans le rayon de la ville, où patrouillent les gardes ; celle-ci est sur la Montée des pèlerins, hors du rayon). La valeur actuelle (5850, -20150) est à 225 studs de haut, sur un flanc (19 studs de dénivelé sur 24). La neuve : bord de la Montée, sol à 77, 1,7 de dénivelé, sec, reliée à la ville à pied, à 735 studs du centre. Puis tests `Gardes`.
- `ServicesVilleData.vigile_sur_neige` : x et z bons ; hauteurs du sol calculées : coffre 83,7 (écrit 86), passeur 76,5 (75), poste 102,6 (97).
- `Chapitre6.lua` : les 6 positions dans la ville sont bonnes, rien à changer. Refuge, montée, col et cloître sont hors de la ville : **non contrôlés**. Les modèles portent aussi leurs points « Lunne » et « Thessa » à l'intérieur des soins et du poste ; le chapitre les met dehors.

## Fichiers
`tools/carte/vigile_ville.py`, `vigile_poser.gabarit.luau`, `vigile_lots.py` ; `docs/plans_villes/vigile/{pose.json,poser.luau}` ; `art/preview/carte/vigile_plan.png` ; `art/export/envoi/pose/vgl_*` ; cette note.

## Prouvé / non prouvé
`python3 tools/carte/vigile_ville.py` (30 s) : 0 faute, 0 avis (rien dans l'eau, rien qui se traverse, portes libres, voies sans marche de plus de 1,2, chemin à pied du passeur à chaque porte, service, point et à la sortie d'évasion). `selene` sur `poser.luau` : 0. **Rien vu dans Studio** : `poser.luau` n'a jamais tourné, sol et collisions sont calculés.
