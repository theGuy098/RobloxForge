# Modèles 3D demandés par Studio à Atelier

Règle du créateur, 27 décembre 2026 : quand un modèle 3D manque, **Studio ne le fabrique pas**. Il l'écrit ici, garde un emplacement libre dans le jeu, et passe à autre chose en attendant de le recevoir.

**Studio** : une ligne par modèle ou petite famille, jamais de doublon (chercher d'abord dans `docs/refonte/INVENTAIRE_MODELES.md` et `SUIVI_3D.md`). **Atelier** : passe l'état à `EN COURS`, puis `PRÊT` avec le dossier. Studio passe à `POSÉ`.
Priorité : 1 = bloque une ville ou une quête en cours ; 2 = bientôt utile ; 3 = plus tard.

Exigences communes : niveau de détail final, aucune forme simple ; solide, boîtes de collision au manifeste, portes libres sur 4 × 8 studs ; trois distances pour les grands modèles, SLIM pour les maisons ; matières mates ; faces contrôlées.

| N° | P. | Modèle | Pour quoi, où | Précisions | Demandé par | État |
|---|---|---|---|---|---|---|
| 1 | 1 | Porte sud d'Auréval (bas et haut) | entrée de la capitale, (-850, 1899) | emprises réservées 128 × 63 et 105 × 37 | ville_aureval | PRÊT (`docs/chantiers/aureval_portes.md`) |
| 2 | 1 | Sapin, épicéa, pin, cèdre : 2 ou 3 formes chacun | Hautépine (874 arbres au plan), Vigile, Montée | niveau des 24 arbres à petites feuilles (`art/blender/vegetation/serie2.py`, `plantes_gen.py`) : cartes de rameaux de 15 à 40 aiguilles ou touffes, vraie écorce, tronc solide, versions moyenne (2 000 triangles) et loin (500) | vegetation | PRÊT : `carte/coniferes`, note `docs/chantiers/coniferes.md` |
| 3 | 1 | Auberge, forge, écurie de Nell, poste d'Ulric | Brèchemoulin | relevés par ta relecture §4 | pose | PRÊT (`docs/chantiers/brechemoulin.md`, lot 5) |
| 4 | 1 | Écurie du passeur, poste de garde | Val d'Aube, (-545, 7045) et (-500, 6775) | ta relecture §1 | pose | PRÊT (`val_daube_maisons_c`) |
| 5 | 1 | Douze maisons de port, une vraie criée | Port-de-Mareval | aujourd'hui 8 modèles pour 71 maisons | ville_cote | À FAIRE |
| 6 | 1 | Forge, écurie, hospice, poste de garde, maison d'Oreline | Port-de-Mareval | ta relecture §3 | ville_cote | À FAIRE |
| 7 | 2 | Halle du Grand Marché (Halle des Échos) | Auréval | | ville_aureval | À FAIRE |
| 8 | 2 | Tour de la Guilde, Bibliothèque, cathédrale : extérieurs allégés | Auréval, Montée | 60 000 triangles au plus, version très lointaine | ville_aureval, ville_nord | À FAIRE |
| 9 | 2 | Bords des immeubles `ville_*` à refermer | Auréval | déjà « à corriger » chez toi | ville_aureval | À FAIRE |
| 10 | 2 | Pin maritime, tamaris, oliviers | Mareval, Anse, Corniche | même niveau que la ligne 2 | vegetation | À FAIRE |
| 11 | 2 | Arbres de givre, sapins enneigés | Couronne Blanche | même niveau | vegetation | À FAIRE |
| 12 | 2 | Touffes d'herbe et plantes de pré : 8 à 12 familles | tout le Val d'Aube | brins fins, hauteurs variées, fleurs ; carreaux de 8 studs, 250 à 1 300 triangles, 4 os de vent (V1 à V4) si possible ; essai de départ : `art/export/vegetation/herbe.glb` | vegetation | À FAIRE |
| 13 | 2 | Galets, cailloux enfoncés, plaques, mottes, éclats de falaise, racines | bords des chemins, rives, pied des parois | petites pièces partagées, 50 à 300 triangles, 4 à 6 formes chacune | sols | À FAIRE (Studio, voir A_FAIRE_DANS_STUDIO.md) |
| 14 | 3 | Palmiers, arbres tropicaux, cyprès, acacias | Mer de Sable, Verte Démesure, Steppes | même niveau que la ligne 2 | vegetation | À FAIRE |
| 15 | 3 | Buissons au niveau A | partout | les séries `buissons_a/b/c` sont à 7-7,5 : les reprendre plus tard | vegetation | À FAIRE |
| 16 | 1 | Navires amarrés : cogue marchande, sloop de pêche, grand trois-mâts des Passeurs | Port-de-Mareval, bassin de 350 × 340 studs | aucun navire au niveau final : `navire_passeurs` fait 1 114 triangles ; ligne d'eau notée au manifeste, voiles ferlées, passerelle posée sur un quai à 5 studs au-dessus de l'eau | ville_cote | À FAIRE |
| 17 | 2 | Barque à flot, trois formes, sans cale ni butte de sable | Mareval, Anse-aux-Mouettes | aujourd'hui une seule barque, reprise de `cotes/` | ville_cote | À FAIRE |
| 18 | 2 | Escalier de ville en pierre de craie (volée, palier, départ), mur de soutènement et parapet | terrasses de Mareval (18 studs de haut entre deux rues) | aujourd'hui `montee_escalier_volee` sans sa neige ; talus en terrain nu | ville_cote | PRÊT (`docs/chantiers/ouvrages.md`) |
| 19 | 2 | Maisons de village au niveau A : palafittes et cabanes de marais, grande maison de halle | Croquevase (Basses-Fanges) | aujourd'hui seulement `archi_b/fanges_*` à 6 (blocs colorés) ; pièces modulaires ou maisons entières, intérieurs pour 2 ou 3 ; 14 maisons, hangar, séchoir, 9 bâtiments uniques et aulne noyé : liste exacte dans `docs/plans_villes/croquevase/plan.json`, clé `modeles_a_faire` | inventaire | À FAIRE |
| 20 | 2 | Maisons de village au niveau A : caravansérail, yourtes et tentes détaillées, halle | Selvent (Steppes d'Ocre) | aujourd'hui `archi_b/steppes_*` à 6 ; `acacia_parasol_a` et l'Arbre aux Rubans sont déjà A ; 13 tentes et chariots, enclos, séchoir, 11 bâtiments uniques : liste exacte dans `docs/plans_villes/selvent/plan.json`, clé `modeles_a_faire` | inventaire | À FAIRE |
| 21 | 2 | Maisons de village au niveau A : maisons de sable, souk, badgir, cité troglodyte | Cantelame (Mer de Sable) | aujourd'hui `archi_b/sable_*` à 6 | inventaire | À FAIRE |
| 22 | 2 | Maisons de village au niveau A : bambou et pierre moussue, ateliers, escaliers | Feuillancre (Verte Démesure) | aujourd'hui `archi_b/verte_*` à 6 ; Cruxmont est déjà A | inventaire | À FAIRE |
| 23 | 3 | Camp du Dernier-Feu : tentes, palissade, foyer central, tour de guet | Dernier-Feu (Confins Brisés) | aucun modèle ; les ruines de `ruines_bataille` (B) peuvent servir de décor | inventaire | À FAIRE |
| 24 | 2 | Maisons de Hautépine au-delà de la scierie et du pavillon : 8 à 10 maisons de bois, boutique, auberge, scierie noire | Hautépine, Marches Sylvestres | `sylvestres_*` (archi_a) est à 8 en pièces modulaires ; manquent des maisons entières avec portes et intérieurs ; 16 modèles de maisons et d'annexes : liste exacte dans `docs/plans_villes/hautepine/plan.json`, clé `modeles_a_faire` | inventaire | EN COURS (Atelier) : auberge, fourreur, clocher, scierie et pavillon PRÊTS |
| 25 | 2 | Intérieurs meublés des maisons, auberges et boutiques | Auréval, Hautépine, Croquevase, Selvent, Cantelame, Feuillancre | A seulement pour Val d'Aube, Brèchemoulin, Mareval, Vigile, Brasillon, Cruxmont | inventaire | À FAIRE (Studio pose les meubles existants ; Atelier fait les pièces manquantes) |
| 26 | 2 | Ponts de route au niveau A : arc de pierre, bois couvert, suspendu à pylônes, gué avec pierres, pont de lianes, radeau-bac | les 18 routes (priorité route_de_l_ouest, route_de_la_sylve, route_des_caravanes) | seuls `pont_festival`, `pont_midi`, `pont_basalte`, `pont_grille` et `pont_casse*` sont A ; `mobilier/pont_*` est à 7,5 sans texture | inventaire | À FAIRE |
| 27 | 2 | Rochers au niveau A, texturés : falaises, blocs, aiguilles, mesas, arches | 10 régions (reliefs et bords de route) | tous les rochers (`rochers`, `volcan`, `glace_cristaux`) sont B à 7-7,5, sans texture ; à refaire dans le style des maisons A | inventaire | À FAIRE |
| 28 | 3 | Ruines, tombes, épaves, armes plantées et palissades au niveau A | Cimetière des Nefs (Côte), Dix Mille Lances (Steppes), Champ des Géants (Confins) | `ruines_bataille` et `cotes` : silhouettes bonnes, surfaces lisses (B) | inventaire | À FAIRE |
| 29 | 3 | Bornes, relais de poste, panneaux, croix de chemin, hameaux de bord de route | les 18 routes | `mobilier/borne_milliaire`, `panneau_route` sont à 7,5 : à refaire au niveau A | inventaire | À FAIRE |
| 30 | 3 | Mangrove, bambous, arbres brûlés de Braise, arbres corrompus, arbres des Confins | Basses-Fanges, Verte Démesure, Terres de Braise, Confins Brisés | même niveau que la ligne 2 ; aujourd'hui `arbres_c` (mangrove, banian) et `terres_corrompues` à 6-7 | inventaire | À FAIRE |
| 31 | 3 | Roseaux, nénuphars, joncs et plantes de rive | Basses-Fanges, lacs, rives du Val d'Aube | aucune plante aquatique au niveau A | inventaire | À FAIRE |
| 32 | 3 | Mobilier de ville au niveau A : étals, fontaines, statues, puits, lampadaires, remparts | Auréval et villes de toutes régions | `art/export/carte/mobilier` (57 modèles) est à 7,5, faible texture ; `premium/mobilier_premium` à 6 | inventaire | À FAIRE |
| 33 | 3 | 249 consommables (plats, potions, élixirs) et les 16 plats de `CuisineData` : modèle et icône | sac, repas, marché | même chaîne que les 2 294 matériaux (`art/blender/materiaux`, icône 256 px par planche de 16) ; des familles de formes recolorées suffisent ; liste : `ConsumableData.lua` | pilote | À FAIRE |
| 34 | 1 | Mât des Rubans | Selvent, place du Serment | 44 × 44, haut 190, haubans ; c'est le repère de la ville, visible de très loin | plans des villes (Atelier) | À FAIRE |
| 35 | 2 | Barque plate de transport | Croquevase, trois lignes d'eau | 6 × 16, quatre places, un rameur | plans des villes (Atelier) | À FAIRE |
| 36 | 2 | Pont en dos d'âne en bois | Croquevase, entre les îlots | large de 7, 7 studs libres dessous | plans des villes (Atelier) | PRÊT (`docs/chantiers/ouvrages.md`) |
| 37 | 3 | Brise-vent de feutre | Selvent, près de chaque feu de clan | 60 × 6, haut 16, courbé | plans des villes (Atelier) | PRÊT (`docs/chantiers/ouvrages.md`) |
