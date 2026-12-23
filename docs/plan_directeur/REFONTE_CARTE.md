# Refonte de la carte du premier continent

Ce document dit à la session principale **quoi faire, comment le faire et quels détails obtenir** pour construire le monde d'Orrevane dans Roblox Studio.

- La demande complète du créateur, mot pour mot : [`sources/BRIEF_CARTE_CREATEUR.md`](sources/BRIEF_CARTE_CREATEUR.md). **À lire en entier d'abord.** Sa liste de contrôle est en §12.
- Ce que le monde raconte : [`PLAN_DIRECTEUR.md`](PLAN_DIRECTEUR.md).
- Les positions exactes : [`donnees/carte_orrevane.json`](donnees/carte_orrevane.json). **Ce fichier fait autorité** ; les tableaux d'ici en sont tirés.
- Les cartes : [`images/carte_orrevane.png`](images/carte_orrevane.png) (vue d'ensemble) et [`images/carte_lieux.png`](images/carte_lieux.png) (lieux, donjons, passages gardés).

![Carte d'Orrevane](images/carte_orrevane.png)

---

## 1. Ce qu'on construit

- Un continent de **60 km de large** (1 km = 1 000 studs), dessiné, 10 régions, 14 villes et camps, 11 donjons, 42 lieux importants, 18 routes.
- La carte dessinée **remplace** l'actuelle. Les anciens modèles sont gardés et replacés, avec des nouveaux là où il en manque.
- **Le but n'est pas la taille.** C'est qu'un joueur, où qu'il soit, voie toujours quelque chose qui lui donne envie d'avancer.

### Trois règles qui passent avant toutes les autres
1. **Remplir avant d'agrandir.** Une région se construit à partir de ses routes et de ses lieux, pas à partir de son contour.
2. **Une petite zone parfaite d'abord.** Cinq zones d'essai validées par le créateur (§10), puis on étend avec la même qualité.
3. **Rien n'est supprimé sans raison écrite, rien n'est publié sans accord.** On travaille sur une copie de la place.

---

## 2. Échelle et repères

| Mesure | Valeur |
|---|---|
| Repère | x vers l'est, z vers le sud, y vers le haut ; origine au centre du continent |
| Données de relief | `docs/carte/` est dessiné deux fois trop grand : **multiplier x, z et hauteurs par 0,5** |
| Marche / course / monture | 16 / 26 / 35 studs par seconde |
| Un kilomètre | 1 min 02 à pied, 38 s en courant, 29 s à cheval |
| Personnage | environ 5 studs ; une porte 8 à 9 ; un étage 14 à 16 |
| Plus haut sommet | environ 2 800 studs après accentuation des chaînes |
| Mer de nuages | entre 1 400 et 1 600 studs ; la cathédrale est au-dessus, vers 2 000 |

Réduire les hauteurs de moitié aplatit les montagnes. On **accentue donc les chaînes** (Couronne Blanche, Cruxmont, volcan) et on aplanit sous les villes. Le script `simulations/carte/relief.py` est l'endroit où le faire, pas la retouche à la main.

---

## 3. Ce que Roblox permet (documentation officielle)

| Sujet | Fait | Conséquence pour nous |
|---|---|---|
| **Taille du terrain** | ±32 000 cases **de 4 studs**, soit ±128 000 studs | **le continent tient dans un seul lieu.** `docs/carte/rapport_echelle.md` se trompe d'unité |
| **Écriture du terrain** | 4 194 304 cases³ au plus par appel | écrire par morceaux |
| **Fichier du lieu** | 100 Mo au plus | le gros du terrain est généré au lancement depuis les données (`TerrainService`) ; les zones clés sont sculptées à la main |
| **Terrain étendu** (`Expanded Terrain`, à activer) | jusqu'à 62 matières peintes, dont 41 à nous | une palette de sols par région ; tester sur une copie |
| **Terrain mince** | moins de 16 cases d'épaisseur peut disparaître de loin | pas de falaise ni de plateau fin comme une feuille |
| **Modèles lointains** (`SLIM`) | de loin, Roblox remplace un modèle fixe par une version légère | **seulement pour ce qui est placé dans Studio**, pas pour ce que le serveur crée au lancement |
| **Morceau visible** | un modèle de 20 000 triangles au plus par maillage | découper |
| **Précision** | non documentée ; un utilisateur signale des défauts vers 50 000 studs | nos bords sont à 30 000 : tester tôt en marchant aux quatre extrémités |

**La conséquence la plus importante** : villes, bâtiments, repères et ponts doivent être **placés dans Studio par des scripts de construction**, pas créés par `CityService` au lancement. Sinon, on ne voit pas une ville avant d'être dessus.

### Un lieu principal, et des lieux à part
Lieu principal : tout le continent. Lieux séparés, par une porte et un court fondu : les intérieurs des trois bâtiments géants, les donjons, les étages de guilde. Sur le continent, les géants ont un **extérieur allégé** (objectif : 60 000 triangles au plus), visible de très loin.

---

## 4. Le ciel : la Fêlure
Le seul repère visible de partout [R48]. Une ligne d'or à 9 000 studs de haut, qui part du Val d'Aube (−250, 7 150) et finit au-dessus de la cathédrale (9 500, −16 500). Tracé : clé `fissure` du JSON, un tronc et huit branches.

- Dessinée **chez le joueur** (petit objet lointain qui suit la caméra), jamais dans le terrain. Coût presque nul.
- Une branche se referme quand le joueur finit le chapitre qui lui correspond.
- De jour : une cicatrice pâle, discrète. Au crépuscule : elle s'allume. La nuit : elle éclaire un peu les nuages.
- Elle sert de boussole : **la suivre vers le nord mène toujours à la cathédrale.**

---

## 5. Les villes, les routes, les passages

### 5.1 Villes

| Lieu | x, z | Rayon | Altitude | Région | Repères visibles depuis la place |
|---|---|---|---|---|---|
| Auréval | −1 000, −1 000 | 4 000 | 117 | Val d'Aube | Bibliothèque (dôme) (2,3 km), Tour de la Guilde (5,2 km) |
| Val d'Aube | −250, 7 150 | 900 | 71 | Val d'Aube | Mont Ardent (11,4 km) |
| Brèchemoulin | −2 950, 5 050 | 600 | 73 | Val d'Aube | Bibliothèque (dôme) (8,5 km), Tour de la Guilde (10,5 km), Cathédrale (flèche) (24,9 km) |
| Hautépine | −1 000, −10 750 | 1 700 | 41 | Marches Sylvestres | Cime des Hérons (2,4 km), Tour de la Guilde (6,0 km), Cathédrale (flèche) (12,0 km) |
| Port-de-Mareval | −27 450, 1 000 | 1 700 | 56 | Côte des Brisants | **aucun : à corriger** |
| Anse-aux-Mouettes | −25 300, 11 950 | 600 | 3 | Côte des Brisants | Phare des Brisants (8,6 km), Tour de la Guilde (27,6 km), Cathédrale (flèche) (44,9 km) |
| Croquevase | 17 250, 16 600 | 1 700 | 27 | Basses-Fanges | Mont Ardent (13,0 km), Cathédrale (flèche) (34,0 km) |
| Selvent | −15 000, 11 750 | 1 500 | 29 | Steppes d'Ocre | **aucun : à corriger** |
| Cantelame | −1 500, 20 300 | 1 700 | 34 | Mer de Sable | Mont Ardent (19,6 km) |
| Vigile-sur-Neige | 5 850, −21 900 | 1 600 | 99 | Couronne Blanche | Cathédrale (flèche) (6,5 km) |
| Feuillancre | 24 700, −8 250 | 1 600 | 12 | Verte Démesure | Temple-Colosse (3,1 km), Cathédrale (flèche) (17,3 km) |
| Cruxmont | 16 700, −4 850 | 1 400 | 404 | Verte Démesure | Temple-Colosse (5,9 km), Cathédrale (flèche) (13,7 km) |
| Brasillon | 13 700, 8 350 | 1 300 | 618 | Terres de Braise | Mont Ardent (4,1 km) |
| Dernier-Feu | −9 650, −9 150 | 500 | 83 | Confins Brisés | Tour de la Guilde (6,9 km), Cathédrale (flèche) (20,5 km) |

### 5.2 Routes

| Route | De, vers | Longueur | À pied | En courant | À cheval | Chapitre |
|---|---|---|---|---|---|---|
| Route du Festival | Val d'Aube → Brèchemoulin | 4,1 km | 4,3 min | 2,6 min | 2,0 min | 0 |
| Route de la Farine | Brèchemoulin → Auréval | 7,1 km | 7,4 min | 4,6 min | 3,4 min | 0 |
| Route de la Sylve | Auréval → Hautépine | 11,9 km | 12,5 min | 7,7 min | 5,7 min | 1 |
| Route de l'Ouest | Auréval → Port-de-Mareval | 35,7 km | 37,2 min | 22,9 min | 17,0 min | 2 |
| Corniche des Brisants | Port-de-Mareval → Anse-aux-Mouettes | 13,2 km | 13,7 min | 8,4 min | 6,3 min | 2 |
| Route des Roseaux | Val d'Aube → Croquevase | 26,3 km | 27,4 min | 16,9 min | 12,5 min | 3 |
| Route des Caravanes | Auréval → Selvent | 23,0 km | 23,9 min | 14,7 min | 10,9 min | 4 |
| Route du Sel | Selvent → Anse-aux-Mouettes | 16,5 km | 17,2 min | 10,6 min | 7,8 min | 4 |
| Route du Midi | Brèchemoulin → Cantelame | 18,9 km | 19,7 min | 12,1 min | 9,0 min | 5 |
| Piste du Sel brûlé | Selvent → Cantelame | 18,0 km | 18,7 min | 11,5 min | 8,6 min | 5 |
| Piste du Mirage | Cantelame → Croquevase | 25,7 km | 26,8 min | 16,5 min | 12,2 min | 5 |
| Route du Gel | Hautépine → Vigile-sur-Neige | 18,9 km | 19,7 min | 12,1 min | 9,0 min | 6 |
| Montée des Pèlerins | Vigile-sur-Neige → Cathédrale | 10,9 km | 11,4 min | 7,0 min | 5,2 min | 6 |
| Route de l'Est | Auréval → Cruxmont | 23,5 km | 24,5 min | 15,1 min | 11,2 min | 7 |
| Route des Racines | Cruxmont → Feuillancre | 18,3 km | 19,0 min | 11,7 min | 8,7 min | 7 |
| Route du Fer | Brasillon → Cruxmont | 25,1 km | 26,1 min | 16,1 min | 12,0 min | 7 |
| Route de Braise | Croquevase → Brasillon | 10,4 km | 10,9 min | 6,7 min | 5,0 min | 7 |
| Sentier du Dernier Feu | Auréval → Dernier-Feu | 17,0 km | 17,7 min | 10,9 min | 8,1 min | 8 |

### 5.3 Passages gardés entre régions

| Passage | x, z | Entre | Ce qu'on y voit |
|---|---|---|---|
| Porte de Braise | 3 060, 3 650 | Val d'Aube → Terres de Braise | falaise de basalte (Muraille de Cendre), porte close ; s'ouvre au chapitre 7 |
| Porte du Midi | −4 810, 11 130 | Val d'Aube → Mer de Sable | poste au col, dernière fontaine, stèle des disparus |
| Grande Haie | 6 290, −4 420 | Val d'Aube → Verte Démesure | mur d'épines géantes, tunnel végétal, poste des Lames |
| Grande Fracture | −9 390, −5 000 | Steppes d'Ocre → Confins Brisés | le sol s'arrête : dalles flottantes, corde des Passeurs |
| Borne du Couchant | −7 770, −1 770 | Val d'Aube → Steppes d'Ocre | départ des convois vers la côte, tableau des escortes |
| Borne du Sel | −7 520, 6 870 | Val d'Aube → Steppes d'Ocre | départ des caravanes |
| Pas des Roseaux | 810, 10 550 | Val d'Aube → Basses-Fanges | gorge à ouvrir : premier grand chantier des joueurs |

### 5.4 Quartiers d'Auréval

| Quartier | x, z | Rayon | Altitude | Pente | Rôle | S'ouvre |
|---|---|---|---|---|---|---|
| Quartier des Portes | −700, 2 200 | 850 | 201 | 0,29 | arrivée du sud, auberges, écuries, passeur | prologue |
| Grand Marché et Halle des Échos | −700, −500 | 800 | 131 | 0,23 | marché de la capitale, halle entre serveurs, banque | prologue |
| Quartier des Enclumes | −3 000, −900 | 900 | 132 | 0,27 | siège de la Guilde des Enclumes, grandes forges, fonderies | prologue |
| Quartier des Savoirs | 700, −2 600 | 1 700 | 103 | 0,17 | Grande Bibliothèque, écoles, copistes, papetiers | prologue (étages publics) |
| Quais du Miroir | −2 700, −3 650 | 750 | 109 | 0,27 | port du lac, bac et pont vers la Tour de la Guilde | chapitre 1 |
| Quartier des Tisserands | −3 000, 900 | 800 | 110 | 0,24 | tailleurs, teinturiers, tanneurs, boutiques à louer | chapitre 2 |
| Ville Basse | −2 300, 2 200 | 700 | 85 | 0,15 | marché noir des informations, Sans-Sceau, ruelles | chapitre 3 |
| Quartier des Lices | 800, 1 300 | 750 | 133 | 0,35 | champ de courses, arène publique, casernes, fêtes | chapitre 4 |
| Colline des Veilleurs | 2 150, 350 | 750 | 131 | 0,41 | hospice, temple de l'aube, Apaisés | chapitre 6 |
| Vieille Ville murée | 2 100, −900 | 600 | 119 | 0,15 | ruines de l'Âge des Sceaux sous la fissure | chapitre 8 |

## 6. Les dix régions

Chaque fiche dit ce qu'on voit, ce qu'on sent, ce qui est dangereux, et ce qui reste à fabriquer. Les modèles cités existent dans `art/export/carte/<domaine>/` ; aucun n'est encore branché dans le jeu. Les positions des villes et des lieux sont dans `donnees/carte_orrevane.json`. Les espèces de monstres sont au §13.2 du plan directeur.

**La règle de région** [R52] passe par un seul système (`HazardService`, `HazardData`) : une jauge, ce qui la remplit, ce qui la vide, un abri, et des objets **fabriqués par des joueurs** qui la ralentissent. Elle ralentit, elle affaiblit, elle prévient toujours ; elle ne tue jamais d'un coup.

### 6.1 Val d'Aube · niveaux 1 à 20 · prologue
*Le matin, l'herbe mouillée, une lanterne qu'on a oublié d'éteindre.*
- **Couleurs** : blé `#C9B36A`, ombre verte `#4F6B45`, accent lanterne `#F2B85A`.
- **Relief** : une vallée entre deux collines [R49], collines douces, rivière, prés, haies. Prairie 69 %, bocage 16 %.
- **Règle** : aucune. C'est la région où l'on respire.
- **Plantes** : `Arbre_marronnier_01`, `Arbre_poirier_fleurs_01`, `Arbre_orme_01`, `Arbre_saule_tetard_01`, `Buisson_noisetier_01`, `Buisson_aubepine_01`, `BuissonB_roseaux_01`.
- **Décor** : `rocher_moyen_a`, `rocher_gros_a`, `puits_pierre`, `charrette_foin`, `pont_pierre_arc`, `borne_milliaire`, `colonne_brisee_couchee`, `statue_sans_tete`.
- **Animaux** : cerf, lapin, renard, mouton, héron, perdrix.
- **Ce que le lieu raconte** : des lanternes tombées dans les champs, chacune avec un nom. Un colosse couché que les enfants escaladent déjà. Une ferme brûlée que personne ne regarde en passant.
- **À fabriquer** : maisons rurales, champs, clôtures, herbes et fleurs, colosse tombé, Tour de Haute-Garde, lanternes, ferme brûlée.
- **On sort** : au nord, la haie devient forêt ; à l'est, l'herbe jaunit puis brûle avant la Porte de Braise.

### 6.2 Marches Sylvestres · 15 à 40 · chapitre 1
*Tu entends quelqu'un marcher. Tu t'arrêtes. Lui aussi.*
- **Couleurs** : mousse `#5C6E4A`, ombre bleu-vert `#2C3B3A`, accent luciole `#B9D67A`.
- **Relief** : bois serrés, ravins, clairières rares. Feuillus 66 %, bois féerique 17 %.
- **Règle, la brume** : hors des sentiers balisés, la boussole tourne et la carte s'efface autour de toi. Lanternes, cloches et poudre de luciole la repoussent. La nuit, elle descend plus bas.
- **Plantes** : `Arbre_chataignier_01`, `Arbre_charme_01`, `Arbre_if_millenaire_01`, `Arbre_lumiere_01`, `BuissonB_fougeres_01`, `champi_petit_amas`.
- **Décor** : `eboulis_mousse`, `menhir_grave`, `cercle_fees_pierres`, `pierres_dressees`, `luciole_balise_a`, `sylvestres_maison`, `sylvestres_boutique`, `sylvestres_maison_souche`, `sylvestres_passerelle`.
- **Animaux** : sanglier, cerf, biche, loup, écureuil, hibou.
- **Ce que le lieu raconte** : des rubans blancs aux arbres, un par marqué recherché. Une souche avec une petite lame plantée, trop belle pour être oubliée là.
- **À fabriquer** : cloches et balises de brume, scierie, souche de l'Apprentie, un arbre géant. La Cime des Hérons existe (`Repere_CimeHerons`).
- **On sort** : au nord, les feuillus deviennent sapins, puis neige ; à l'ouest, les troncs se tordent et le sol se fend.

### 6.3 Côte des Brisants · 20 à 50 · chapitre 2
*Tout ce que la mer rend sent un peu le fer.*
- **Couleurs** : craie `#D8D3C4`, ombre ardoise `#3E4E59`, accent phare `#E8A24A`.
- **Relief** : falaises blanches 24 %, lande 22 %, prairie 21 %, roche 18 %, plages 6 %.
- **Règle, les marées** : un cycle de 40 minutes, comme le jour. À marée basse, des passages, des épaves et un hameau s'ouvrent. Une cloche sonne quand il faut remonter. Harnais, bottes de vase et barques aident.
- **Plantes** : `BuissonB_lande_01`, `BuissonC_bruyere_01`, `Buisson_genet_01`, `Arbre_frene_01`.
- **Décor** : `falaise_calcaire_a`, `falaise_arche_a`, `falaise_arche_b`, `dalle_lande_plate`, `epave_galion_60`, `epave_barque_14`, `phare_tour_80`, `ponton_droit_16`, `cabane_pecheur_pilotis`, `barque_pecheur_12`, `bouee_cloche_15`.
- **Animaux** : mouette, mouton, chèvre, buse, lapin.
- **Ce que le lieu raconte** : des bateaux tournés vers la terre, comme s'ils fuyaient le large. Une table encore mise dans une maison sous l'eau.
- **À fabriquer** : maisons de port, sémaphore, hameau englouti, herbe de dune, poissons et phoques.
- **On sort** : à l'est, la lande sèche et le vent tourne : la steppe.

### 6.4 Basses-Fanges · 35 à 65 · chapitre 3
*Ici, on frappe avant d'entrer dans l'eau.*
- **Couleurs** : tourbe `#5A5140`, ombre `#2A332E`, accent lotus `#C88FB0`.
- **Relief** : marais 26 %, mangrove 22 %, bois mouillés 20 %, champignons géants 8 %. Rien n'est haut : ce sont les arbres qui font les murs.
- **Règle, la vase et les vapeurs** : hors des pontons, marche ralentie de 40 % ; la nuit, les vapeurs brouillent la vue et le son. Raquettes, masques et encens aident.
- **Plantes** : `Arbre_aulne_01`, `Arbre_saule_tetard_02`, `paletuvier_echasses_a`, `nenuphar_geant`, `BuissonB_roseaux_02`, `champi_parasol_geant`, `arbre_tordu_a`.
- **Décor** : `eboulis_mousse`, `epave_mangrove`, `fanges_cabane`, `fanges_boutique`, `fanges_halle`, `fanges_ponton`, `fanges_lanterne`, `cabane_marais_pilotis`.
- **Animaux** : héron, canard, oie, sanglier, grue.
- **Ce que le lieu raconte** : des bols posés au bord de l'eau, pleins, propres. Quelqu'un les remplit chaque soir.
- **À fabriquer** : les Sept Cloches, le sanctuaire, la souche géante de Croquevase, arbres morts, grenouilles, sangsues.
- **On sort** : au nord, l'eau chauffe et sent le soufre ; à l'ouest, elle devient sel puis sable.

### 6.5 Steppes d'Ocre · 45 à 80 · chapitre 4
*On voit arriver quelqu'un une heure avant de connaître son nom.*
- **Couleurs** : ocre `#C98B4A`, ombre `#6B4630`, accent ruban `#D8483A`.
- **Relief** : savane 55 %, canyons 32 %, steppe 4 %, salines 2 %.
- **Règle, le vent** : il change de direction à chaque quart de journée (environ 10 minutes). Dans le dos, +10 % de vitesse ; de face, −10 %. Il dévie les flèches et porte ton odeur aux bêtes. Rubans et manches à air le montrent ; empennages et capes le domptent.
- **Plantes** : `Arbre_baobab_01`, `BuissonB_steppe_01`, `BuissonB_epineux_01`.
- **Décor** : `mesa_gres_large`, `butte_terrasses_a`, `arche_gres`, `sel_croute`, `kourgane_tertre`, `lance_geante`, `carcasse_chariot_a`, `enclos_steppe`, `steppes_yourte`, `steppes_grande_tente`, `steppes_halle`, `steppes_caravanserail`.
- **Animaux** : bison, aurochs, cheval, aigle, vautour.
- **Ce que le lieu raconte** : dix mille lances plantées, toutes penchées du même côté, sauf une.
- **À fabriquer** : acacias, hautes herbes qui montrent le vent, Arbre aux Rubans, moulins, pont du canyon.
- **On sort** : au sud, l'herbe s'espace, puis le sable ; au nord, le sol s'arrête (Grande Fracture).

### 6.6 Mer de Sable · 70 à 105 · chapitre 5
*Le désert ne cache rien. Il attend que tu regardes au bon moment.*
- **Couleurs** : sable `#E3C188`, ombre violette `#6E5872`, accent verre `#7FC4C0`.
- **Relief** : désert de pierre 55 %, canyons 19 %, côte 11 %, oasis 4 %, **dunes 2 % seulement**. À corriger : au moins 25 % de vraies dunes autour de Cantelame et de l'erg central.
- **Règle, chaleur, froid et tempêtes** : le jour, la soif ; la nuit, le froid. Une tempête aveugle, **et découvre des lieux enterrés pendant un moment**. Gourdes, tentes, voiles et capes doublées.
- **Plantes** : `cactus_colonne`, `cactus_candelabre`, `cactus_boule`.
- **Décor** : `dune_barkhane`, `dune_crete_longue`, `fulgurite_arbre`, `ruine_colonnes_sable`, `ruine_arche_sable`, `obelisque_brise`, `obelisque_balise`, `squelette_geant`, `puits_oasis`, `sable_maison`, `sable_souk`, `sable_badgir`.
- **Animaux** : vautour, cigogne, buse, mouflon.
- **Ce que le lieu raconte** : une caravane entière prise dans le verre, un homme la main levée, comme s'il disait bonjour.
- **À fabriquer** : palmiers (aucun modèle), ville de verre, lézards, fennecs, dromadaires.
- **On sort** : au nord, la Porte du Midi et sa dernière fontaine ; à l'est, le sol devient mou.

### 6.7 Couronne Blanche · 90 à 135 · chapitre 6
*Au-dessus des nuages, on n'entend plus que sa respiration. Et une cloche.*
- **Couleurs** : neige `#E6ECF2`, ombre `#5B6E86`, accent ivoire doré `#D9B56D`.
- **Relief** : taïga 38 %, fjords 17 %, hauts pics 12 %, toundra 10 %. Chaînes à accentuer ; mer de nuages entre 1 400 et 1 600 studs ; **la cathédrale au-dessus** [R50].
- **Règle, le froid** : la jauge monte avec l'altitude et le vent. Fourrures, soupes, feux et refuges. Partager un feu réchauffe plus vite.
- **Plantes** : `Arbre_sapin_givre_01`, `Arbre_pin_cembro_01`, `Arbre_givre_cristal_01`, `BuissonB_givre_01`.
- **Décor** : `eboulis_neige`, `arete_neige_260`, `serac_moyen`, `iceberg_a`, `congere_a`, `cabane_trappeur_a`, `cabane_trappeur_b`, `cairn_grand`, `pont_suspendu_module`, `pic_sans_nom`.
- **Animaux** : élan, bouquetin, loup, aigle, ours.
- **Ce que le lieu raconte** : le long de la Montée, des chaussures bien rangées. De plus en plus petites.
- **À fabriquer** : maisons de Vigile, refuge, fonderie, escalier dans le vide, mer de nuages, rennes, ours blancs.
- **On sort** : au sud, la neige devient pluie sous les sapins.

### 6.8 Verte Démesure et monts de Cruxmont · 100 à 140 · chapitre 7
*Rien n'est à ta taille. Même les fleurs te regardent de haut.*
- **Couleurs** : vert profond `#2F6B3E`, ombre `#17332B`, accent orchidée `#E07A9B`. À Cruxmont : gris bleu `#66707A`, accent rouille `#B0603A`.
- **Relief** : jungle 55 %, forêt de nuages 12 %, mangrove 10 %, bambous 9 %.
- **Règle, la hauteur et la pluie** : trois étages, le sol sombre, les branches, la canopée. La pluie rend les lianes glissantes et ouvre des cascades. Cordes, crochets et planeurs de toile.
- **Plantes** : `Arbre_ceiba_01`, `Arbre_banian_01`, `Arbre_bambou_01`, `fougere_arbre_c`, `grande_feuille`.
- **Décor** : `rideau_lianes_40`, `racine_geante_a`, `cascade_levre_b`, `pyramide_degres_b`, `idole_geante`, `pont_lianes_a`, `sanctuaire_bambou`, `temple_colosse`, `verte_maison_bambou`, `verte_pont_liane`.
- **Animaux** : puma, dinde, faucon, écureuil.
- **Ce que le lieu raconte** : les mêmes colosses que celui du Val d'Aube, debout, les bras ouverts. Ils protégeaient quelque chose.
- **À fabriquer** : plateformes de Feuillancre, maisons de mine de Cruxmont, Ceiba-Mère (le plus grand ceiba actuel fait 47 studs ; il en faut dix fois plus), singes, perroquets, grenouilles.
- **On sort** : à l'ouest, la Grande Haie ; au sud, les feuilles roussissent sous la cendre.

### 6.9 Terres de Braise · 120 à 165 · chapitre 7
*Le sol est tiède. C'est lui qui te touche.*
- **Couleurs** : basalte `#3B3638`, ombre `#1E1A1C`, accent lave `#FF6A2B`.
- **Relief** : plaine de cendres 41 %, geysers 28 %, hauts pics 23 %, forêt pétrifiée 5 %, volcan 2 %. **À corriger : les pics portent de la neige**, il faut du basalte et de la cendre.
- **Règle, l'air brûlant** : la chaleur monte près de la lave ; après une éruption, **les coulées changent de lit** et rebouchent ou ouvrent des chemins. Bottes d'obsidienne, onguents, abris de pierre.
- **Plantes** : `tronc_calcine_a`, `tronc_petrifie_a`, `souche_fendue`, `Arbre_petrifie_01`.
- **Décor** : `basalte_colonnes_a`, `basalte_orgue`, `obsidienne_eclats`, `fumerolle_cheminee`, `geyser_cratere`, `bassin_prismatique`, `lave_riviere_droite`, `ossements_brules`, `forge_naturelle`, `mont_ardent`, `porte_col_ruinee`.
- **Animaux** : bouquetin, corbeau, vautour, aigle.
- **Ce que le lieu raconte** : des empreintes de pas dans la cendre durcie. Elles vont vers le volcan. Il n'y a pas de retour.
- **À fabriquer** : Brasillon et toute l'architecture volcanique, Porte de Braise, nid du Phénix, salamandres et insectes de cendre.
- **On sort** : à l'ouest, la Muraille de Cendre, qu'on voit depuis le premier village et qu'on ne franchit qu'au chapitre 7.

### 6.10 Confins Brisés · 160 à 200 · chapitre 8
*Le chemin continue. C'est le monde autour qui s'est arrêté.*
- **Couleurs** : violet cendre `#5E5468`, ombre `#24202C`, accent or fêlé `#E9C46A`.
- **Relief** : terres corrompues 61 %, côte rocheuse 13 %, forêt pétrifiée 7 %, champ de bataille 5 %. Dalles flottantes près de la Fracture.
- **Règle, les fractures** : par endroits, on pèse trois fois moins, ou le temps passe plus lentement. Toujours visible : la poussière y tombe vers le haut, ou plus du tout. Lests et pierres sans poids.
- **Plantes** : `arbre_tordu_c`, `racines_noires`, `epines_geantes`, `Arbre_petrifie_02`.
- **Décor** : `pic_corrompu_b`, `cristal_corrompu_amas`, `faille_corrompue`, `monolithe_runique`, `brasier_corrompu`, `pierre_flottante_c`, `crane_titan`, `epee_geante_brisee`, `bras_titan`, `cage_thoracique_titan`, `yourte_nomade_a`.
- **Animaux** : corbeau, hibou, et presque rien d'autre. Le silence est voulu.
- **Ce que le lieu raconte** : un village propre, réparé, parfait. Un enfant y saute à la corde depuis mille ans.
- **À fabriquer** : camp du Dernier-Feu, Village arrêté, Enclume Fendue, créatures propres.
- **Réservé** : `Repere_ArbreMonde` et `epee_du_titan` sont pour les continents suivants. Ne pas les poser.

---

## 7. Remplir sans entasser

### 7.1 Le vide, mesuré
Relevé sur les données : 70 points d'intérêt pour 2 664 millions de studs carrés de terre. La distance médiane jusqu'au plus proche est de 2 300 à 3 700 studs selon la région. Le plus long trou est sur la Route des Roseaux : **19 000 studs, 12 minutes de course sans rien**. Au total, les trois quarts des routes traversent des tronçons sans aucun lieu à moins de 1 000 studs. C'est le travail principal de cette refonte.

### 7.2 Six sortes de vide, six réponses

| Vide | Signe | Réponse |
|---|---|---|
| géographique | plat jusqu'à l'horizon | plis, ravins, rivière, ressaut |
| visuel | tout a la même couleur | changement de sol, arbre seul, lumière |
| de jeu | rien à faire | ressource, trace, rencontre, énigme |
| de variété | dix fois le même rocher | familles de modèles, compositions |
| de repères | on ne sait pas où aller | silhouette au loin, route visible |
| de distance | trop long | raccourci à gagner, passeur, pont |

### 7.3 Trois densités

| Densité | Part du monde | Exemples | Règle |
|---|---|---|---|
| **forte** | 10 % | villes, abords de donjon, camps, grands lieux | on voit trois choses à la fois |
| **moyenne** | 35 % | bords de route, forêts riches, vallées | on voit toujours la prochaine |
| **sauvage** | 55 % | crêtes, dunes, fonds de marais | peu de choses, mais belles : une cascade, une grotte, une vue |

### 7.4 Le rythme
- **Sur une route : une petite chose tous les 1 000 studs environ**, soit 40 secondes en courant et 30 à cheval. Pour 310 000 studs de routes, cela fait environ 300 petits repères.
- **Hors des routes : environ 400 découvertes**, regroupées près des reliefs, de l'eau et des lieux importants, jamais en grille.
- Ces deux nombres sont une hypothèse de départ. On les règle dans les zones d'essai (§10).
- Pour tenir ce volume sans répéter : **60 compositions** (par exemple « charrette cassée, traces de roue, lettre »), chacune en trois variantes et habillée par sa région.
- **Une découverte sur trois donne autre chose qu'un coffre** : une vue, un raccourci, un animal, une rumeur, une page.

### 7.5 La hiérarchie des lieux

| Rang | Nombre visé par région | Se voit de | Exemple |
|---|---|---|---|
| repère géant | 1 | 5 000 studs et plus | Mont Ardent |
| majeur | 2 à 3 | 1 500 | Arbre aux Rubans |
| régional | 3 à 5 | 600 | Refuge des Trois-Feux |
| petit | 25 à 45 | 150 | puits, stèle, tente |
| secret | 3 à 5 | jamais annoncé | Souche de l'Apprentie |
| passager | 2 à 4 à la fois | selon l'événement | caravane, feu de camp, blessé |

### 7.6 Ce qu'on voit de loin
Sur chaque sommet et chaque entrée de ville, on doit voir **au moins deux destinations**. Le calcul de vue (clé `vues` du JSON) montre des trous à corriger :

| Où | Problème | Correction |
|---|---|---|
| Port-de-Mareval | aucun grand repère visible | relever la colline du phare, ou couper un col vers lui |
| Selvent | aucun | relever la Kourgane, mât de rubans géant au centre |
| Pierres-qui-boivent, Arches du Géant, Vallée des Obélisques, Plaine des Cheminées, Cent Marches, Village arrêté, Champ des Géants | le lieu ne voit aucun autre repère | chacun devient son propre repère, plus haut, et une trouée est ouverte vers le suivant |

La Fêlure, elle, se voit de partout.

### 7.7 Les routes
Elles suivent le relief et l'eau, jamais une règle.

| Type | Largeur | Aspect |
|---|---|---|
| principale | 18 à 24 studs | pavés usés au milieu, bornes, haltes, ponts de pierre |
| secondaire | 10 à 14 | terre, deux ornières, herbe au centre |
| sentier | 4 à 6 | se perd, se retrouve |
| ancienne | 6 à 20 | dalles soulevées, moitié mangée par la forêt, mène à une ruine |

Chaque route raconte qui la prend : crottin et fers perdus sur la Route des Caravanes, rubans blancs sur la Montée des Pèlerins. Tous les 3 000 à 4 000 studs, une halte sûre.

### 7.8 Travaux sur le relief

| Endroit | Travail |
|---|---|
| **Pas des Roseaux** (900, 11 300) | fermé au départ. Une gorge et un pont, **premier grand chantier des joueurs**. Sans lui, aller du Val d'Aube à Croquevase demande un détour de 44 km |
| **Montée des Pèlerins** près de (11 065, −17 200) et (9 645, −16 484) | tailler des lacets dans la roche |
| Col Gelé (600, −17 200) | abaisser |
| Terres de Braise | remplacer la neige des pics |
| Mer de Sable | ajouter les dunes |
| Sous chaque ville | aplanir par terrasses, pas par un disque plat |
| Chaînes | accentuer jusqu'à environ 2 800 |

### 7.9 Les bords et les portes
Les régions trop fortes se défendent d'abord **par le paysage** : Muraille de Cendre, Grande Haie, Grande Fracture. Avant le danger, trois avertissements : le sol change, la musique se retire, la marque pique. Un joueur têtu peut essayer ; il aura été prévenu.

### 7.10 Un monde vivant
- **Animaux** : ils boivent à l'aube, mangent le jour, dorment à couvert. Ils fuient le bruit et le feu. 37 espèces existent (`WildlifeData`), à rattacher aux nouvelles régions.
- **Monstres** : un repaire, un territoire, un chemin entre les deux. On trouve des traces avant de les trouver, eux.
- **Air** : insectes, feuilles, poussière, brume, sons d'oiseaux par région et par heure, dessinés chez le joueur seulement, coupés quand le téléphone peine.
- **Simulation selon la distance** : complète à moins de 200 studs, simple jusqu'à 600, arrêtée au-delà.

---

## 8. Construire une ville

| Taille | Maisons | Diamètre |
|---|---|---|
| Auréval | environ 1 500, par quartiers qui ouvrent peu à peu | 8 000 |
| Ville | 250 à 400 | 2 600 à 3 400 (Brasillon et Cruxmont sont un peu petites : à élargir si le relief le permet) |
| Val d'Aube | **90 à 140** [R49] | 1 800 |
| Village | 40 à 60 | 1 200 |
| Dernier-Feu | 15 à 20 abris | petit |

1. **Le lieu d'abord** : pourquoi une ville ici ? Eau, col, mine, port. Le plan part de là.
2. **La place et la fête** : dessiner la place pour l'événement de la ville (§7.1 du plan directeur).
3. **Les rues suivent la pente.** `CityPlan` dessine aujourd'hui une ville ronde et plate en grille : bon pour les tests, pas pour nous.
4. **Par ville : 24 à 30 modèles de maisons et 6 à 8 bâtiments uniques**, faits avec le skill `batiments-modeles-3d`. Maison : 3 000 à 8 000 triangles. Bâtiment unique : 20 000 à 60 000.
5. **Intérieurs** [R56] : tous les lieux utiles, plus une maison sur cinq. Les autres ont des fenêtres habitées : lumière, ombre qui passe, odeur de soupe.
6. **Aucune ville ne ressemble à une autre** : matière des murs, forme des toits, bruit, odeur, façon de saluer.
7. **Le grand village du Val d'Aube est fait à la main**, maison par maison : c'est la première chose que tout le monde verra.

Bâtiments utiles partout : auberge avec tableau de contrats, forge, halle, coffre de ville, écurie du passeur, hospice ou guérisseur, poste de garde, maison du maître, une porte fermée qui intrigue.

---

## 9. La technique

### 9.1 Budgets à tenir sur un téléphone modeste

| Mesure | Cible |
|---|---|
| Images par seconde | 30 stables, partout, aussi un soir de marché |
| Triangles affichés | moins de 1 000 000 |
| Appels de dessin | moins de 1 000 |
| Mémoire | à mesurer en phase 0, puis à figer ici |
| Entrée dans une ville en courant | aucun trou visible, aucun à-coup |

Les deux chiffres du milieu viennent des conseils de Roblox pour les petits appareils. On mesure ; on ne devine pas.

### 9.2 Le chargement autour du joueur
- `StreamingEnabled` allumé (réglage à vérifier dans Studio : il n'est pas écrit dans `default.project.json`), rayon minimal 64, rayon visé 1 024, `StreamOutBehavior` *Opportunistic*, pause si le sol n'est pas chargé. À régler en jeu.
- `Player:RequestStreamAroundAsync` **avant** une téléportation, un passage de passeur ou une cinématique.
- **SLIM** pour les repères, villes et ponts : `Model.LevelOfDetail = Enum.ModelLevelOfDetail.SLIM`. Seulement des modèles fixes et ancrés, placés dans Studio et enregistrés ; pas des milliers ; découper les très grands. Attendre une ou deux minutes après la publication pour juger.
- La très grande distance (Fêlure, cathédrale, volcan, crêtes) est dessinée chez le joueur avec des silhouettes légères.
- Petites pierres, herbes, fleurs : sans collision, sans ombre portée, posées près du joueur à partir d'une graine fixe, donc identiques pour tous.

### 9.3 Migrer le code, dans cet ordre
Aucune de ces listes n'est à renommer à la main partout : une table de correspondance d'abord.

| Ancienne région | Nouvelle | |
|---|---|---|
| `rives` | `val_d_aube` | |
| `sylve_grise` | `marches_sylvestres` | |
| `brume_noire` | `basses_fanges` | |
| `champs_de_sel` | `steppes_d_ocre` | |
| `sablerune` | `mer_de_sable` | |
| `cendres_vives` | `terres_de_braise` | |
| `couronne_blanche` | `couronne_blanche` | |
| `col_noir` | `verte_demesure` | monts de Cruxmont |
| `antique_couronne` | `confins_brises` | |
| *(nouvelle)* | `cote_des_brisants` | espèces à reprendre du catalogue |

1. **`RegionMap.lua`** (à créer) : cette table, lue par tout le reste.
2. **`ContinentData.lua`** régénéré depuis `carte_orrevane.json` par un script, jamais à la main.
3. **`Relief.lua`, `ReliefStyle.lua`** : aujourd'hui, ils inventent le relief et ne lisent aucune carte. Ils doivent lire hauteurs et biomes. Une grille réduite de `simulations/carte/sortie` est à tester : taille, mémoire, vitesse.
4. **`MapLayout.lua`, `PlateauData.lua`** et ce qui en dépend (`PlateauService`, `CliffWallService`, `CaveService`, `HighVillageService`) : l'ancien plateau n'existe plus. Les grottes et ponts de corde sont **replacés** dans les monts de Cruxmont ; chaque retrait est justifié par écrit.
5. **`TerrainService.lua`, `TerrainStyle.lua`** : matières par biome.
6. **`WorldService.lua:462`** : le rayon qui cherche le sol part de 900 studs. Trop bas pour des sommets à 2 800. Vérifier aussi les services de récolte, coffres, lieux, marché et téléportation.
7. **`CityService`, `CityPlan`** : ne construisent plus les villes ; ils donnent portes, étals et points de PNJ aux villes placées dans Studio.
8. **PNJ, marché, réputation, quêtes, cinématiques** : huit villes aujourd'hui, quatorze demain. Les quatre `relais_*` disparaissent : leurs PNJ et quêtes déménagent vers les haltes.
9. **`PoiExtraData`, `PoiPlan`, `GatherData`, `WildlifeData`** (celui-ci est généré : changer `tools/gen/gen_wildlife.py`).
10. **`MusicData`, `WeatherData`, `Minimap`, `MapRender`** : largeur de carte à diviser par deux.
11. **Contrôles** : `tools/lune/check_map_zones.luau` et les tests de carte.

Deux pièges : les noms d'arbres et de décors de `src/shared/data/monde/biomes.lua` **ne correspondent à aucun modèle** (le vrai lien est la clé `biomes` de chaque `manifeste.json`) ; et `docs/carte/` est à l'échelle double.

---

## 10. Méthode : cinq zones d'essai, puis le reste

Chaque zone fait environ 2 000 × 2 000 studs et doit être **finie comme pour la sortie**.

| Ordre | Zone | Où | Ce qu'elle prouve |
|---|---|---|---|
| 1 | **Habitée** : le grand village | Val d'Aube (−250, 7 150) | qu'on a envie d'y vivre |
| 2 | **Plaine** : Champ des Lueurs | (−1 580, 5 450) | qu'un pré n'est pas vide |
| 3 | **Forêt** : Relais des Cloches à brume | (−350, −6 290) | la règle de brume, la densité |
| 4 | **Montagne** : des Trois-Feux à la cathédrale | (9 840, −20 100) à (9 500, −16 500) | le relief, le froid, la vue lointaine |
| 5 | **Sauvage** : Arches du Géant | (−29 840, −5 520) | la mer, la marée, et la précision au bord du monde |

| Phase | Travail | Porte de sortie |
|---|---|---|
| A | mesures, table des régions, relief lu par le jeu, marche aux quatre extrémités | le sol est juste et stable |
| B | cinq zones d'essai | **le créateur valide chacune, en jeu, sur téléphone** |
| C | routes et haltes entre Val d'Aube, Brèchemoulin, Auréval et Hautépine | un trajet sans trou d'ennui |
| D | régions dans l'ordre des chapitres | une région finie avant la suivante |
| E | secrets, animaux, sons, petits riens | |
| F | contrôle complet : déplacements, performance, lisibilité, intérêt | §12 entièrement coché |

Quand plusieurs agents travaillent : **un domaine par agent, jamais deux sur le même fichier ou la même zone**. On relit chaque livraison en images et en jeu, et on renvoie avec des corrections précises.

---

## 11. Ce qui est prouvé et ce qui ne l'est pas

| Vérifié | Pas vérifié |
|---|---|
| les positions de tous les lieux sont dans la bonne région (script) | rien n'a été ouvert dans Roblox Studio |
| les modèles cités existent dans les dossiers | leur aspect et leur poids une fois importés |
| les limites de Roblox viennent de la documentation | la fluidité sur téléphone |
| les vides des routes sont mesurés sur les données | les vues à travers les arbres et les maisons |
| | le nombre idéal de petites découvertes |

**Demander l'accord du créateur avant** : la fin de chaque zone d'essai ; tout retrait d'un lieu ou d'un système ; l'activation du terrain étendu sur la vraie place ; toute publication.

---

## 12. Contrôle : la demande du créateur, point par point

À cocher **dans le jeu**, pas sur le papier.

- [ ] **Audit** : relief, routes, villes, faune, monstres, chargement ; les six vides distingués → §7.1, §7.2
- [ ] **Géographie** : les rivières descendent vers un lac ou la mer ; les montagnes séparent, les vallées relient ; les forêts suivent le climat → §6, §7.8
- [ ] **Régions** : dans chacune, couleurs, plantes, roches, météo, animaux, monstres, ressources, maisons, activités et règle propres ; reconnaissable en une capture sans carte → §6
- [ ] **Passages** entre régions progressifs, sauf les murs voulus → §6, §7.9
- [ ] **Densité** forte, moyenne, sauvage ; aucun objet posé sans raison → §7.3
- [ ] **Repères** géants, moyens, petits ; deux destinations depuis chaque sommet → §7.5, §7.6
- [ ] **Lieux** : six rangs, pas de grille, en grappes → §7.4, §7.5
- [ ] **Vivant** : animaux et monstres ont un repaire et des habitudes ; ambiance par heure → §7.10
- [ ] **Routes** : quatre types, aucune ligne droite, haltes, traces → §7.7
- [ ] **Histoire sans texte** : chaque région et chaque lieu raconte quelque chose → §6
- [ ] **Exploration** : aucune minute à cheval sans rien de neuf sur une route → §7.4
- [ ] **Carte 2D** : fidèle au terrain, lisible, lieux par importance → §9.3
- [ ] **Performance** : budgets tenus sur téléphone ; le monde n'est jamais créé d'un seul coup ; mêmes objets pour tous → §9
- [ ] **Méthode** : cinq zones validées avant d'étendre → §10
- [ ] **Qualité** : rien supprimé sans justification, rien publié sans accord → §11
- [ ] **Villes** : une matière, un maître, une fête, des intérieurs utiles et une maison ouverte sur cinq → §8
- [ ] **La phrase du créateur** : « Ne remplis pas la map, construis un monde. »
