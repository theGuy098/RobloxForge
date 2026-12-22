# Cathédrale de la Braise Première

Cathédrale gothique flamboyante d'un culte imaginaire de la forge et de la lumière (devise : « Ce qui est forgé reste »), avec son cloître, le palais du Primat, sa crypte et sa prison. Aucun symbole religieux réel.

- **Emprise** : 2240 × 2240 studs, soit 627 × 627 m. **80,6 %** de cette surface est couverte et visitable (632 cases sur 784) ; le reste est occupé par cinq jardins et deux parvis latéraux, dont la Cour d'honneur. Devant la façade, le parvis pavé avance d'environ 130 studs au-delà de l'emprise.
- **Hauteurs** : nef 396 studs sous voûte (111 m), tours 770 studs (216 m), pointe de la flèche 1 230 studs (344 m).
- **Niveaux** : beffrois (+392), tribunes (+168), rez-de-chaussée, crypte (-56), prison (-112). Tout est relié par de vrais escaliers, sans téléportation.
- **Prison** : 34 cellules (24 dans la Galerie des Fers, 10 à l'isolement), grille entrouverte, 12 aménagements différents.

Pour importer et poser le bâtiment : voir [`RECONSTRUCTION.md`](RECONSTRUCTION.md). La prison est sous terre : si tu poses la cathédrale sur du terrain, l'option `creuser = true` est **obligatoire**.

## Chiffres du manifeste

| Kits | Meshes uniques | MeshParts posés | Triangles posés | Collisions | Lumières |
|---|---|---|---|---|---|
| 184 | 965 | 31 448 | 17 520 400 | 8 351 | 692 |

## Secteurs

Vue de dessus, façade en bas (Y négatif dans Blender). Limites entre secteurs : ±373 studs.

| Secteur | MeshParts | Contenu |
|---|---|---|
| A1 | 2 855 | Hospice, Réfectoire (sud), Baptistère (ouest), angle sud-ouest du Grand Cloître et de son jardin |
| B1 | 4 057 | façade, deux tours et beffrois, narthex, orgue, début de la nef, chapelles, parvis |
| C1 | 2 889 | Salle des Gardes, Grand Vestibule, Salle des Banquets, Cour d'honneur, sud de la Salle du Trône, escalier secret |
| A2 | 2 769 | Cuisines, Salle capitulaire, Dortoir, Galerie des Processions, Parvis des Forgerons, extrémité ouest du transept |
| B2 | 5 161 | nef, croisée, flèche, transept, avant-chœur, début de la crypte et presque toute la prison |
| C2 | 2 993 | nord de la Salle du Trône, appartements du Primat, Thermes, Archives, Salle des Cartes, Parvis des Fondeurs |
| A3 | 3 416 | Bibliothèque capitulaire, Jardin des Simples, Scriptorium, Trésor, Sacristie |
| B3 | 4 336 | chœur, sanctuaire, déambulatoire, chapelles hautes, crypte, ossuaire et salle des urnes |
| C3 | 2 972 | Jardin des Cendres, Nécropole, Atelier des Verriers, Fonderie, Grande Forge sacrée |

Pose toujours B1, B2 et B3 ensemble : la nef, la crypte et la prison les traversent.

## Salles

Coordonnées du centre de chaque salle en studs, repère Blender (X vers la droite, Y vers le fond, façade vers Y négatif). Dans Roblox, relativement à `position` : X identique, Z = -Y. Le sol du rez-de-chaussée est à 6 studs au-dessus du terrain ; ajoute 6 aux hauteurs de niveau.

### Rez-de-chaussée (0)

| Salle | Centre X, Y | Étendue (studs) | Hauteur | Contenu |
|---|---|---|---|---|
| Tour du Guet | -160, -1040 | 160 × 160 | tour | escalier jusqu'aux tribunes (+168) puis au beffroi (+392) ; bourdon et cloches |
| Tour des Cloches | 160, -1040 | 160 × 160 | tour | escalier jusqu'aux tribunes (+168) puis au beffroi (+392) ; bourdon et cloches |
| Grand vaisseau | 0, -160 | 1120 × 1920 | 396 | nef, transept et chœur : voûtes à 396 studs, bancs, stalles, jubé, maître-autel, chaire, lustres géants, bannières, statues sur les piles, deux colosses |
| Bas-côtés | 0, 0 | 1120 × 1920 | 154 | confessionnaux, gisants, reliquaires, vasques, statues ; tribunes accessibles au-dessus de la nef |
| Chapelle du Guet | -280, -1040 | 80 × 160 | 100 | autel, statues, lustre |
| Chapelle des Sonneurs | 280, -1040 | 80 × 160 | 100 | autel, statues, lustre |
| Chapelle de l'Aube | 0, 1040 | 160 × 160 | 154 | chapelle d'axe derrière le chœur, deux tombeaux à dais |
| Chapelle des Reliques | -200, 1040 | 240 × 160 | 100 | trois autels, reliquaires sous verre |
| Chapelle des Compagnons | 200, 1040 | 240 × 160 | 100 | trois autels, gisants |
| Jardin du Grand Cloître | -640, -560 | 480 × 480 | ciel ouvert | grande fontaine, parterres, arbres, cyprès, statues |
| Grand Cloître | -640, -560 | 640 × 640 | 100 | galerie voûtée : fresques, niches, tapis, vasques, bancs |
| Baptistère | -440, -1000 | 240 × 240 | 154 | fonts sous suspension monumentale |
| Hospice des Pèlerins | -840, -1000 | 560 × 240 | 100 | lits à rideaux, tables, cheminées |
| Réfectoire | -1040, -680 | 160 × 400 | 154 | tables dressées, cheminées, frises |
| Cuisines | -1040, -360 | 160 × 240 | 100 | fourneaux, plans de travail, provisions |
| Salle capitulaire | -480, -80 | 320 × 320 | 154 | table ronde et châsse, chacune dans un cercle de stalles à dais |
| Dortoir des Veilleurs | -880, -80 | 480 × 320 | 100 | couchettes, coffres, armoires |
| Galerie des Processions | -720, 120 | 800 × 80 | 100 | tapis, bas-reliefs, statues |
| Parvis des Forgerons | -840, 320 | 560 × 320 | ciel ouvert | cour plantée, fontaine, entrée latérale |
| Bibliothèque capitulaire | -920, 640 | 400 × 320 | 154 | rayonnages, tables de lecture, globes |
| Jardin des Simples | -480, 680 | 320 × 240 | ciel ouvert | fontaine et parterres |
| Galerie des Simples | -520, 640 | 400 × 320 | 100 | galerie de cloître meublée |
| Scriptorium | -960, 960 | 320 × 320 | 100 | pupitres de copistes |
| Trésor | -680, 960 | 240 × 320 | 100 | grande châsse d'or, monceaux d'or, coffres, vitrines |
| Sacristie | -440, 960 | 240 × 320 | 100 | seconde châsse, chapiers, armoires, autel |
| Salle des Gardes | 440, -1000 | 240 × 240 | 100 | râteliers, armures, lits |
| Grand Vestibule | 720, -1000 | 320 × 240 | 154 | colosse central, salons, vasques |
| Salle des Banquets | 1000, -1000 | 240 × 240 | 100 | grandes tables dressées |
| Cour d'honneur | 640, -640 | 480 × 480 | ciel ouvert | colosse, jardin ; escalier discret vers la prison |
| Galerie des Portraits | 360, -640 | 80 × 480 | 100 | tableaux, armures |
| Salle du Trône | 1000, -560 | 240 × 640 | 154 | trône, tapis, bannières, armures |
| Galerie du Primat | 600, -360 | 560 × 80 | 100 | tableaux, tapisseries, tapis |
| Chambre du Primat | 440, -200 | 240 × 240 | 100 | lit à baldaquin, salons |
| Cabinet du Primat | 640, -200 | 160 × 240 | 100 | table ronde du conseil, bureau, globe, bibliothèque murale, portraits |
| Thermes | 800, -200 | 160 × 240 | 100 | deux bassins |
| Oratoire privé | 1000, -160 | 240 × 160 | 100 | bancs, autel |
| Archives | 520, 40 | 400 × 240 | 100 | rayonnages, tables de lecture, globes |
| Salle des Cartes | 920, 40 | 400 × 240 | 100 | tables de cartes, globes |
| Parvis des Fondeurs | 840, 320 | 560 × 320 | ciel ouvert | cour plantée, fontaine, entrée latérale |
| Jardin des Cendres | 480, 680 | 320 × 240 | ciel ouvert | tombeau à dais, parterres |
| Galerie des Cendres | 520, 640 | 400 × 320 | 100 | galerie de cloître meublée |
| Nécropole des Maîtres | 920, 640 | 400 × 320 | 154 | colosse, tombeaux, gisants |
| Atelier des Verriers | 440, 960 | 240 × 320 | 100 | tables à vitraux, établis |
| Fonderie des Cloches | 680, 960 | 240 × 320 | 100 | cloches en cours, établis |
| Grande Forge sacrée | 960, 960 | 320 × 320 | 154 | double foyer géant, enclumes |
| 40 chapelles latérales | -280 ou 280, de -920 à 920 | 80 × 80 chacune | 100 | autel, gisants, statues, cierges ; chacune a son nom dans le script |

### Crypte (-56)

| Salle | Centre X, Y | Étendue (studs) | Hauteur | Contenu |
|---|---|---|---|---|
| Crypte des Fondateurs | 0, 560 | 480 × 480 | 46 | sarcophages, tombeaux à dais, braseros ; deux escaliers montent aux bas-côtés, deux descendent à la prison |
| Ossuaire | -320, 640 | 160 × 320 | 46 | murs de crânes et de fémurs, tas d'os |
| Salle des Urnes | 320, 640 | 160 × 320 | 46 | rayons d'urnes funéraires |
| Chambre du Puits | 440, -480 | 80 × 160 | 46 | palier de l'escalier secret |
| Cage du Puits | 440, -640 | 80 × 160 | 46 | palier de l'escalier secret |

### Prison (-112)

| Salle | Centre X, Y | Étendue (studs) | Hauteur | Contenu |
|---|---|---|---|---|
| Cage ouest | -200, 400 | 80 × 160 | 46 | arrivée d'escalier |
| Cage est | 200, 400 | 80 × 160 | 46 | arrivée d'escalier |
| Poste de garde | 0, 240 | 480 × 160 | 46 | tables, coffre à clés, râteliers, lits |
| Armurerie des geôliers | -160, 80 | 160 × 160 | 46 | râteliers, armures, enclume |
| Salle des Aveux | 160, 80 | 160 × 160 | 46 | deux pupitres d'interrogatoire, sans instrument de torture |
| Galerie des Fers | 0, -80 | 160 × 480 | 46 | couloir voûté, 24 cellules (12 par côté), rigole, cages, statues de geôliers |
| Fosse du Silence | 0, -440 | 160 × 240 | 46 | puits central enchaîné, statues, cages |
| Isolement ouest | -120, -440 | 80 × 240 | 46 | 6 cellules |
| Isolement est | 120, -480 | 80 × 160 | 46 | 4 cellules |
| Égout | 240, -360 | 320 × 80 | 46 | passage secret de la Fosse du Silence à la Cour d'honneur |
| Cage de l'égout | 440, -440 | 80 × 240 | 46 | arrivée d'escalier |

Les galeries (cloître, bas-côtés, galeries en L) sont données par le centre de leur rectangle englobant.

### Niveaux hauts

| Lieu | Centre X, Y | Hauteur | Accès |
|---|---|---|---|
| Tribunes ouest et est | ±120, -360 | +168 | escaliers des deux tours |
| Tribune d'orgue | 0, -1000 | +168 | relie les deux tribunes, vue sur toute la nef |
| Beffrois | ±160, -1040 | +392 | suite de l'escalier des tours |

### Escaliers vers les sous-sols

- Bas-côtés du chœur vers la crypte : X = ±200, Y = 560.
- Crypte vers la prison : X = ±200, Y = 400.
- Escalier secret : Cour d'honneur (440, -640), Chambre du Puits, puis l'égout jusqu'à la Fosse du Silence.

## Réglages conseillés dans Studio

Ce sont des valeurs de départ, non essayées dans Studio.

- **Lighting** : `Technology = Future`, `ClockTime = 17`, `Brightness = 2`, `Ambient = (96, 72, 50)`, `OutdoorAmbient = (120, 116, 122)`, `EnvironmentDiffuseScale = 0.5`.
- **Atmosphere** : `Density = 0.28`, `Haze = 1.5`, `Color = (199, 186, 170)`. **Bloom** : `Intensity = 0.5`, `Threshold = 1.6`, pour les vitraux et les flammes.
- **Prison** : une zone locale avec `Ambient` autour de (34, 30, 32) garde le contraste entre torches et soupiraux.
- **StreamingEnabled** : à activer obligatoirement. `StreamingMinRadius = 256`, `StreamingTargetRadius = 1024`. Au-delà, la silhouette lointaine demande un modèle simplifié, non fourni.
- Les ombres sont coûteuses : laisse `Shadows` désactivé sur les lumières ponctuelles.

## Limites connues

- Phase 2 (textures et détail) : toutes les matières opaques sont texturées, sauf flammes, braises et eau. Portail, nef, chœur, mobilier et prison sont refaits ; toits, arcs-boutants, triforium et quelques décors muraux gardent leur forme de la version 1, simplement texturée.
- Une décimation automatique tient le plafond de 18 millions de triangles : sur certains meubles posés en grand nombre, les courbes sont moins fines que dans les gros plans de statues.
- Les vues `plan_*.png` datent de la version 1 (couleurs unies) ; le plan, lui, n'a pas changé.
- Pose vérifiée hors de Studio seulement (positions, échelle, orientation) ; aspect et performances jamais mesurés dans Roblox. C'est un bâtiment lourd : essaie d'abord sur un téléphone modeste.
- Les portes et les grilles sont fixes, déjà ouvertes : aucune n'est animée.
- Les 34 cellules se partagent 4 coques et 12 aménagements : certains reviennent deux ou trois fois, jamais dans deux cellules voisines.
- Les 40 chapelles latérales reprennent les mêmes meubles dans des combinaisons différentes.
- Les meubles n'ont que des collisions simples (boîtes) ; les petits objets n'en ont pas.
- La Chambre du Puits et les cages d'escalier sont des lieux de passage peu meublés.
- Les lumières sont limitées à 700 : chaque travée n'a pas la sienne, règle l'ambiance générale en conséquence.
