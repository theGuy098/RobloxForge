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
