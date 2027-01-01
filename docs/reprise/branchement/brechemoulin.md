# Brèchemoulin : prêt à poser en une séance

**Inventaire** : rien ne manque en 3D. `brm_1` à `brm_4` avaient le grand moulin, la cave, la halle, 12 maisons et le décor. Auberge, forge, écurie de Nell et poste d'Ulric existaient (`art/export/carte/brechemoulin`, lot 5) sans lot. Le moulin réparé du 28/12 est `val_daube_village/moulin_brechemoulin` : posé en second moulin au nord-ouest (le grand moulin reste sur la Cave). S'il ne plaît pas, retirer sa ligne.

**Ne pas utiliser `brm_1.json` à `brm_4.json`** : faits par un ancien outil (vantaux et ailes en double à l'origine, pas de `Mobiles`). Leurs `_maillages.glb` restent bons.

## Pose (PC, sous verrou ; mode d'emploi : `tools/studio/LISEZMOI_POSE.md`)
1. Envoyer `brm_2_`, `brm_3_`, `brm_4_maillages.glb` (dans `art/export/envoi/pose`), puis `brm_6_` et `brm_10_maillages.glb`. Noter chacun : `python tools/carte/lots_village.py noter brm_2_maillages <numéro>` (un à la fois).
2. `python tools/carte/lots_village.py preparer <lot> ...` :
   - `brm_5 brechemoulin/{grand_moulin,cave_entree}` (GLB déjà en ligne)
   - `brm_6 brechemoulin/{auberge_de_la_meule,forge_du_rhabilleur,ecurie_de_nell,poste_d_ulric}`
   - `brm_7 brechemoulin/{halle_au_grain,bascule_a_grain,grenier_sur_pilotis,pile_de_sacs,girouette_chat,girouette_coq,girouette_epi,girouette_moulinet,maison_ancien_moulin,maison_au_pigeonnier}`
   - `brm_8 brechemoulin/{maison_charretier,maison_des_girouettes,maison_des_toiles,maison_des_veilleurs,maison_du_four}`
   - `brm_9 brechemoulin/{maison_du_tailleur_de_meules,maison_grainetiere,maison_haute,maison_longue,maison_meuniere}`
   - `brm_10 val_daube_village/moulin_brechemoulin`
3. Envoyer les `.rbxm` de `brm_5` à `brm_10`, et les noter.
4. Fabrique, une fois par numéro de lot : `(NUMERO, { secondes = 100, bib = "ModelesBrechemoulin" })`, jusqu'à « 0 restent ».
5. Lancer `docs/plans_villes/brechemoulin/poser.luau` en un seul appel.
6. Verif sur `workspace.Carte.Brechemoulin`, puis à pied : carrefour, couloir de la Cave, montée au moulin, chaque porte.

## À regarder dans Studio
- Trous de collision signalés par `preparer` : rocher de la cave (9,6 %), pierre de quelques maisons (2 à 4 %).
- Talus entre la Cave (y 71) et le grand moulin (y 94). Ailes des deux moulins : elles tournent au bon endroit.

## Lignes pour le pilote (positions fausses une fois les bâtiments posés)
- `src/shared/data/histoire/Gens.lua`, `Gens.postes` : Jorna est dans le rocher de la cave.
  `brechemoulin_habitant = { x = -2880, z = 5019, nom = "jorna" },`
- `src/shared/data/ServicesVilleData.lua`, `brechemoulin` : la guérite tombait à côté de l'écurie, loin d'Ulric.
  `poste = { -2893, 69.6, 5051 },`
- Puis `lune run tools/lune/run_tests --seulement ServicesVille` et `MobilierServices`.
- `fond_de_la_cave` et `le_dormeur` sont dans le rocher mais à portée (14) depuis le couloir : laissés.

## Prouvé / non prouvé
`python3 tools/carte/brechemoulin_ville.py` : 27 poses, 0 faute (chevauchements, portes 4 x 8, rues, accès à pied, personnages) ; 419 315 triangles dehors pour 500 000 (546 961 si tous les intérieurs sont chargés). Image : `art/preview/carte/brechemoulin_plan.png`. Rien n'a été vu dans Studio ; le sol « fini » est calculé. Aucun test de jeu lancé.
