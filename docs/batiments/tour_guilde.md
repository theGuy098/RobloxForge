# Tour de la Guilde des Lames d'Azur

Quartier général d'une guilde d'aventuriers très riche : deux lames de cristal vrillées, réunies à l'arrière en V, ouvertes à l'avant sur un atrium de 13 étages. Forme et nom inventés. Structure entièrement blanche, verre clair qui laisse voir les étages, filets d'or, lumière bleue la nuit.

- **Emprise** : 1 120 × 1 500 studs, soit 314 × 420 m, île ronde et pont compris.
- **Hauteurs** : pointe Est à environ 1 764 studs (494 m), pointe Ouest à environ 1 460 (409 m), toit de l'atrium à 1 080 (302 m).
- **13 niveaux visitables**, tous les 80 studs (22 m). Chaque aile fait environ 130 studs de large (36 m).
- **Circulation** : un grand escalier central relie tous les niveaux, sans téléportation. Deux ascenseurs sont prévus par script.

Importer et poser le bâtiment : voir [`RECONSTRUCTION.md`](RECONSTRUCTION.md).

## Chiffres du manifeste

| Kits | Meshes uniques | MeshParts posés | Triangles posés | Collisions | Lumières |
|---|---|---|---|---|---|
| 217 | 839 | 28 057 | 17 969 604 | 5 046 | 561 |

## Phase 2 : détail et textures

- Repris en détail : pont, balustrades, parvis, portail, façades vitrées, poutres blanches (colliers et rotules), arcades, balcons, sols et plafonds à caissons, escalier, colonnes, lustres, bannières brodées, arbres, jardinières, fontaines, statues et bustes à visage sculpté, bibliothèques, sièges, canapés, lits, coffres, vitrines, bureaux, armoires, armures, trophées, monstre, griffons, aquariums, bassin et cascade, trois grandes fresques en relief, loggias plantées.
- Trois variantes de jardinière, vase, buste et fauteuil, deux d'arbre, massif et lit, réparties au hasard de façon reproductible.
- Chambres et suites (niveaux 8 et 9) éclairées par 46 grappes de lanternes. Proue Ouest bordée de rives lumineuses à chaque étage.
- Gros plans : `art/preview/batiments/tour_guilde/detail_*.png`.

## Secteurs

Vue de dessus, façade en bas. Limites entre secteurs : X = 0 et Y = 0.

| Secteur | MeshParts | Contenu |
|---|---|---|
| A1 | 1 679 | avant gauche : proue et pointe Ouest, bout des ailes Ouest, moitié du portail et des jardins |
| A2 | 12 232 | arrière gauche : presque toutes les salles Ouest, moitié du noyau, de l'atrium et du restaurant |
| B1 | 1 326 | avant droit : proue et pointe Est, terrasse d'envol, bout des ailes Est |
| B2 | 12 820 | arrière droit : presque toutes les salles Est, autre moitié du noyau, de l'atrium et du restaurant |

Pose toujours **les quatre secteurs** : l'atrium, l'escalier et les façades passent d'un secteur à l'autre. Un seul secteur suffit pour un essai.

## Salles

Centre de chaque salle en studs, repère Blender (X vers la droite, Y vers le fond, façade vers Y négatif, Z = hauteur du sol). Dans Roblox, par rapport à `position` : X identique, hauteur = Z, profondeur = -Y. Les ailes sont en biais, à 30 degrés de l'axe : l'étendue est donnée le long de l'aile. L'étage 0 est le rez-de-chaussée ; Est = à droite sur le plan.

| Niveau | Aile | Salle | Centre X, Y | Z | Étendue | Contenu |
|---|---|---|---|---|---|---|
| 0 | Est | Hall des quêtes | 149, 242 | 12 | 320 × 100 | comptoir, bornes et tableaux de primes, salons, statues |
| 0 | Est | Salle des contrats | 284, 8 | 12 | 220 × 100 | bureaux, tables rondes, rayonnages, coffres |
| 0 | Ouest | Salle des trophées | -149, 242 | 12 | 320 × 100 | trophées de dragon, crânes géants, vitrines, boucliers |
| 0 | Ouest | Ménagerie des vaincus | -284, 8 | 12 | 220 × 100 | monstres éclairés sous vitrine, cuves, crâne géant |
| 1 | Est | Taverne du Lustre | 159, 224 | 92 | 360 × 100 | longues tables, cheminée, canapés, tonneaux |
| 1 | Est | Cuisines | 294, -10 | 92 | 180 × 100 | fourneaux, plans de travail, étagères, tonneaux |
| 1 | Ouest | Salon des joueurs | -139, 259 | 92 | 280 × 100 | tables de jeu, piano, fauteuils, globe |
| 1 | Ouest | Salle de banquet | -274, 25 | 92 | 260 × 100 | tables dressées, fresque du dragon, bannières |
| 2 | Est | Armurerie | 149, 242 | 172 | 320 × 100 | râteliers, armures, établis, vitrines |
| 2 | Est | Galerie des boucliers | 279, 16 | 172 | 200 × 100 | murs de boucliers, niches, statues |
| 2 | Ouest | Grande forge | -149, 242 | 172 | 320 × 100 | fourneaux, enclumes, bras mécaniques, établis |
| 2 | Ouest | Atelier des runes | -279, 16 | 172 | 200 × 100 | tables gravées, cuves, bras mécaniques |
| 3 | Est | Arène d'entraînement | 149, 242 | 252 | 320 × 100 | arène, gradins, mannequins, râteliers |
| 3 | Est | Vestiaire des duellistes | 274, 25 | 252 | 180 × 100 | armoires, bancs, armures |
| 3 | Ouest | Stand de tir | -139, 259 | 252 | 280 × 100 | cibles, râteliers, mannequins |
| 3 | Ouest | Dojo | -269, 34 | 252 | 240 × 100 | mannequins, râteliers, niches, vasques |
| 4 | Est | Laboratoire d'alchimie | 149, 242 | 332 | 320 × 100 | chaudrons, cuves, tables et étagères de potions |
| 4 | Est | Réserve d'ingrédients | 274, 25 | 332 | 180 × 100 | étagères de potions, tonneaux, plantes |
| 4 | Ouest | Infirmerie | -139, 259 | 332 | 280 × 100 | lits de soin, potions, vasques |
| 4 | Ouest | Serre médicinale | -269, 34 | 332 | 240 × 100 | arbres, massifs, palmiers, cuves |
| 5 | Est | Bibliothèque tactique | 149, 242 | 412 | 320 × 100 | rayonnages, échelles, bureaux, globe |
| 5 | Est | Cabinet des cartes | 269, 34 | 412 | 160 × 100 | cartes murales, table holographique, globes |
| 5 | Ouest | Observatoire | -139, 259 | 412 | 280 × 100 | télescopes, globes, table holographique |
| 5 | Ouest | Scriptorium | -264, 42 | 412 | 220 × 100 | pupitres, rayonnages, lampes |
| 6 | Est | Salle de guerre | 149, 242 | 492 | 320 × 100 | table holographique, cartes murales, consoles, armures |
| 6 | Est | Poste de veille | 269, 34 | 492 | 160 × 100 | consoles, télescopes |
| 6 | Ouest | Salle du conseil | -139, 259 | 492 | 280 × 100 | grande table, trône, bannières, bibliothèques |
| 6 | Ouest | Salle des serments | -264, 42 | 492 | 220 × 100 | statues, boucliers, niches |
| 7 | Est | Grands bains | 149, 242 | 572 | 320 × 100 | bassins, cascade, transats, palmiers |
| 7 | Est | Vestiaire des bains | 264, 42 | 572 | 140 × 100 | armoires, bancs, vasques |
| 7 | Ouest | Bains de glace | -139, 259 | 572 | 280 × 100 | bassins, cascade, statues |
| 7 | Ouest | Salon de repos | -264, 42 | 572 | 220 × 100 | transats, aquarium mural, plantes |
| 8 | Est | Dortoir de l'aile Est | 179, 190 | 652 | 440 × 100 | 11 chambres : lit, bureau, armoire, bibliothèque, coffre, tableaux |
| 8 | Ouest | Dortoir de l'aile Ouest | -189, 172 | 652 | 480 × 100 | 12 chambres, même équipement, décors alternés |
| 9 | Est | Suites de l'aile Est | 179, 190 | 732 | 440 × 100 | 5 suites : grand lit, salon, bibliothèque, tableaux |
| 9 | Ouest | Suites de l'aile Ouest | -189, 172 | 732 | 480 × 100 | 6 suites, même équipement, décors alternés |
| 10 | Est | Coffre-fort | 139, 259 | 812 | 280 × 100 | porte blindée, tas d'or, lingots, statues de gardiens |
| 10 | Est | Salle des lingots | 244, 77 | 812 | 140 × 100 | étagères de lingots, tas d'or, coffres |
| 10 | Ouest | Galerie des reliques | -129, 276 | 812 | 240 × 100 | vitrines, crânes, aquarium mural, globes |
| 10 | Ouest | Banque de la guilde | -249, 68 | 812 | 240 × 100 | comptoirs, coffres, lingots |
| 11 | Est | Suite du maître de guilde | 129, 276 | 892 | 240 × 100 | lit monumental, bassin, piano, cheminée, trésor |
| 11 | Est | Bureau du maître | 234, 94 | 892 | 180 × 100 | bureau, trône, table holographique, bibliothèque |
| 11 | Ouest | Galerie des maîtres | -129, 276 | 892 | 240 × 100 | portraits, bustes, statues |
| 11 | Ouest | Salon privé et cave | -244, 77 | 892 | 220 × 100 | canapés, cheminée, tonneaux, bouteilles |
| 12 | Est | Hangar des griffons | 169, 207 | 972 | 400 × 100 | griffons, stalles, sellerie ; ouvre sur la terrasse d'envol |
| 12 | Ouest | Jardin céleste | -184, 181 | 972 | 460 × 100 | arbres, palmiers, massifs, vasques, statues, bancs |

### Lieux hors des ailes

| Lieu | X, Y | Z | Contenu |
|---|---|---|---|
| Rive et pont | 0, de -778 à -300 | 0 à 10 | point d'arrivée conseillé, pont, lampadaires |
| Atrium | 0, -40 | 12 | grande rose des vents, squelette de dragon et lustre suspendus |
| Escalier et paliers | 0, 400 environ | tous niveaux | volées de 36 studs de large, œuvres aux murs |
| Galeries | le long de l'atrium | tous niveaux | balcons devant les salles, à chaque étage |
| Restaurant panoramique | 0, 678 | 892 | en surplomb derrière le noyau, niveau 11 ; piano, aquarium, tables |
| Terrasse d'envol | 325, -92 | 972 | niveau 12, au bout du hangar des griffons ; dirigeable amarré |
| Jardins de l'île | ±410, 170 | 10 | parterres, bassins, bancs |

## Ascenseurs

Le plan contient un script serveur désactivé, `Ascenseurs`, dans son dossier `Scripts`.

1. Pose d'abord les quatre secteurs.
2. Glisse `Ascenseurs` dans `ServerScriptService`.
3. Coche `Enabled` dans ses propriétés, puis lance avec F5.

Chaque cabine s'appelle depuis une borne à l'étage et se dirige avec 13 boutons. **Ce script se compile, mais n'a jamais tourné dans Studio.** S'il ne marche pas, l'escalier suffit pour atteindre tous les niveaux.

## Réglages conseillés dans Studio

Valeurs de départ, non essayées dans Studio.

- **Lighting** : `Technology = Future`, `ClockTime = 14`, `Brightness = 2.5`, `Ambient = (92, 98, 112)`, `OutdoorAmbient = (135, 145, 160)`, `EnvironmentDiffuseScale = 0.6`, `EnvironmentSpecularScale = 1`. De nuit : `ClockTime = 21`.
- **Atmosphere** : `Density = 0.22`, `Haze = 1`, `Color = (200, 215, 235)`. **Bloom** : `Intensity = 0.4`, `Threshold = 1.8`.
- **Streaming** : `StreamingEnabled = true`, `StreamingMinRadius = 256`, `StreamingTargetRadius = 1024`. De loin, la tour demanderait un modèle simplifié, non fourni.

## Limites connues

- Rien n'a été essayé dans Roblox Studio : ni l'import, ni l'éclairage, ni les ascenseurs. Les performances ne sont pas mesurées.
- Les contrôles faits hors de Studio : 175 points de passage sur 175 atteints à pied par simulation, et pose simulée des 28 057 pièces sans erreur.
- Les loggias de façade, la terrasse haute plantée et les pointes sont décoratives : on n'y accède pas.
- Textures : chaque matière appelle une `MaterialVariant` nommée `RF_<texture>`, à créer avant la pose (voir `RECONSTRUCTION.md`). Le verre, les lumières et les feuilles restent volontairement sans texture.
- 18 millions de triangles posés pour tout le bâtiment : le streaming est indispensable. À mesurer dans Studio.
- Pièces encore simples, seulement texturées et biseautées : arène et gradins, forge, bar, piano, dirigeable, plateforme d'envol.
