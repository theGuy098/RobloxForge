# Croquevase : prête à poser en une séance

**Rien n'est creusé ni remblayé.** Le plan d'Atelier prévoyait des canaux (bassin et Miroir, eau à 16,5) ; le terrain est figé, donc la ville est posée **à sec** : maisons sur pieux, pontons au-dessus du sol. Aucun plancher n'est sous 17,5 : si le créateur accepte un jour de creuser (à lui demander avant), l'eau passera dessous.

## Pose (PC, sous verrou ; mode d'emploi : `tools/studio/LISEZMOI_POSE.md`)
Avant : copie de sécurité de la place, contrôle en lecture.

1. Envoyer les 7 fichiers `art/export/envoi/pose/crq_1_maillages.glb` à `crq_7_maillages.glb` (1,8 à 6 Mo). Noter chacun, un à la fois : `python tools/carte/lots_village.py noter crq_1_maillages <numéro>`.
2. Relancer `python tools/carte/lots_village.py preparer <lot> ...` (écrit le `.rbxm`) :
   - `crq_1 croquevase/croquevase_maison_{barque,vannier,anguilles,double,haute,pilotis}`
   - `crq_2 croquevase/croquevase_maison_{souche,champignon,alambic,equerre,penchee}`
   - `crq_3 croquevase/croquevase_maison_{tourbier,galerie,noyee} croquevase/croquevase_hangar_barque croquevase/croquevase_sechoir cotes/cabane_marais_pilotis`
   - `crq_4 croquevase/{auberge_croquevase,halle_aux_remedes,embarcadere_passeur,forge_croquevase}`
   - `crq_5 croquevase/{officine_ysme,poste_de_la_levee,maison_des_draps,maison_sans_pont,tour_aux_roseaux}`
   - `crq_6 reperes_b/souche_noyee`
   - `crq_7 arbres_a/Arbre_saule_tetard_0{1,2,3} terres_corrompues/arbre_tordu_c fantastique/champi_cloche_geant arbres_villes/croquevase_aulne_noye`
3. Envoyer les 7 `.rbxm`, noter chacun (`noter crq_1 <numéro>`).
4. Fabrique, une fois par numéro de lot : `(NUMERO, { secondes = 100, bib = "ModelesCroquevase" })`, jusqu'à « 0 restent ».
5. Lancer `docs/plans_villes/croquevase/poser.luau` en un seul appel (112 Ko). Il pose 260 bâtiments (`sol=garder`), puis pontons, ponts, marches, lampes, 407 arbres et les repères, dans `Workspace.Carte.Croquevase`. Relançable : il remplace ce dossier. Si le Studio refuse un texte aussi long, le mettre dans un ModuleScript et le `require`.
6. Verif sur quelques bâtiments, puis à pied : arrivée par la route de Braise, Chaussée, Rive Haute, tour des îlots, chaque service.

## À regarder dans Studio
- Trous de collision signalés par `preparer` : `Wall` de l'auberge (5,7 %), de l'embarcadère (4,2 %), de la halle (2,9 %) ; `Stone` de la forge (2,2 %).
- La Souche (environ 320 x 370 studs, racines comprises) n'a ni porte ni boîtes : collision de maillage. Sa place dans le bassin à sec et son aspect sont à juger.
- La Tour aux Roseaux : entrée et escalier non contrôlés par le calcul.
- Pontons, marches et appuis sont des pièces simples (planches, bois, pavés) ajoutées par le poseur.
- La végétation sauvage déjà présente dans Studio n'est pas connue du calcul : la dégager si elle traverse les maisons.
- Fluidité sur téléphone : environ 1 500 maillages et 11 500 boîtes de collision. Vérifier que le streaming est actif.
- Les barques (`navires/barque_plate_croquevase`) ne sont pas posées : pas d'eau.

## Ce qui change par rapport au plan
- 260 bâtiments sur 261 : la cabane du lot 55 est retirée (porte impossible à atteindre). 24 bâtiments décalés de 14 studs au plus.
- 12 arbres retirés (dans un bâtiment ou sur une rue).
- Auberge, poste et maisons sur pieux : on entre par leur propre escalier ; leur porche a un garde-corps à moins de 8 studs de la porte, le passage se fait sur le côté.

## Lignes pour le pilote
- `src/shared/data/ServicesVilleData.lua`, `croquevase` : les positions écrites sont bonnes. Seules les hauteurs bougent un peu : `passeur = { 17702.6, 18.9, 16461.5 }`, `poste = { 17277.8, 29.0, 16516.5 }`.
- Marché calculé à côté du coffre : (17611,4 ; 18,4 ; 16735,7). Devant la forge : (17352,9 ; 28,6 ; 16458,6).
- Mère Corvane (17250, 16590) et Ysmé (17280, 16620), positions du récit (`Chapitre3.lua`) : libres et accessibles, sol 20,0 et 20,4. Elles sont loin de la Souche et de l'officine du plan.
- Les repères invisibles sont aussi dans `Workspace.Carte.Croquevase.Reperes`.

## Refaire et contrôler
`python3 tools/carte/croquevase_ville.py` (environ 9 min) : **0 faute** le 1er janvier 2027.
Contrôlés : emprises sans chevauchement ; terrain jamais au-dessus d'un plancher ; pieux et socles jusqu'au sol ; portes atteintes à pied et libres ; pontons au-dessus du sol et de 17,5 ; rues sans marche de plus de 1,2 (hors fleuve, porté par les ponts de Studio) ; bâtiments et services reliés à l'arrivée ; 372 000 triangles vus au pire pour 500 000.

Vue de dessus : `art/preview/carte/croquevase_plan.png`. **Rien n'a été vu dans Studio** : sol, collisions et triangles sont calculés. Aucun test de jeu lancé.
