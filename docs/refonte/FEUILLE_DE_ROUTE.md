# Feuille de route : finir le premier continent, étape par étape

Créée le 23 décembre 2026 à la demande du créateur : savoir exactement quoi faire, et dans quel ordre. **C'est la liste qui commande le travail**, à chaque réveil. Le fond reste dans `PLAN_DIRECTEUR.md` et `REFONTE_CARTE.md`.

**Mode d'emploi**
- On prend la première étape libre dont les dépendances sont faites. On ne saute pas de jalon.
- États : `FAIT` (relu et enregistré), `EN COURS` (agent nommé), `À FAIRE`, `ATELIER` (3D, session du nuage).
- Modèles : **opus** pour les grosses tâches, **sonnet** pour les moyennes et petites. Un domaine par agent, jamais deux sur les mêmes fichiers.
- Une étape n'est `FAIT` qu'avec sa preuve : tests verts, capture regardée, place enregistrée, GitHub à jour.

---

## Jalon 1. Le socle technique
| N° | Étape | Qui | Dépend de | Fini quand | État |
|---|---|---|---|---|---|
| 1.1 | Fusionner le code des deux sessions | opus | | toute la suite de tests passe | FAIT (6 063 tests passent ; un seul échec, la lumière du soir qui change trop vite, confié à `lumiere_monde`) |
| 1.2 | Brancher interface, histoire, mort, atelier, dangers (drapeaux) | pilote | 1.1 | drapeaux allumés un par un, tests verts | EN COURS (`demarrage`) |
| 1.3 | Trier le code : ce qui part dans la place, ce qui reste en réserve | pilote | 1.1 | liste écrite, aucun ancien monde chargé | EN COURS (`demarrage`) |
| 1.4 | Envoyer le code dans Studio et contrôler le démarrage | pilote | 1.2, 1.3 | aucune erreur au chargement | PRÉPARÉ par `demarrage`, exécuté par le pilote |
| 1.5 | Terrain par morceaux autour des joueurs, et horizon lointain | opus | | on traverse le continent sans trou, coût mesuré | EN COURS (`terrain_monde`) |
| 1.6 | Progression, prix et butin réglés sur le plan (niveau 20 en 2 h 30) | sonnet | | simulations vertes | FAIT hors jeu (niveau 20 en 2 h 30, revenus à 11 % près, aucune boucle de revente) |
| 1.7 | Lumière : rendu des shaders dans tout le jeu, saturation +15 % | opus | | 8,5 sur 10 sur huit heures et trois lieux | EN COURS (`lumiere_monde`) |
| 1.8 | Chaîne d'import et de pose des modèles | opus | | un lot posé sans retouche à la main | FAIT, à compléter par les intérieurs |
| 1.9 | Textures des bâtiments en ligne et installées | opus | | 41 matières nettes dans Studio | installées, à regarder de près (`pose`) |
| **1.11** | **Interface mobile : contrôle automatique des chevauchements, puis corrections** (`INTERFACE_MOBILE.md`) | opus | 1.1 | zéro chevauchement sur 11 écrans et tous les états, captures regardées | EN COURS (`interface_mobile`) |
| 1.12 | Publication privée régulière pour le téléphone du créateur | pilote | | une version par étape visible, liste de ce qu'il faut essayer | EN COURS (deuxième : 24 décembre, 0 h 37 : reflets, eau, Colosse et troncs solides) |
| **1.13** | **Végétation refaite et vent global** (`VEGETATION.md`) : herbe en vraie géométrie, feuillages, os, distribution, niveaux de détail | opus | | critères du §8 du cahier, vus dans six lieux | EN COURS (`vegetation`) |
| **1.14** | **Sols, chemins, rives et roches premium** (créateur, 24 décembre) : images travaillées, vrai micro-relief en géométrie, transitions fondues ; fin des matières d'origine de Roblox | opus | | avant et après de près et de loin, mémoire de textures mesurée | EN COURS (`sols`) |
| 1.10 | Textes en français et en anglais par clés | sonnet | 1.1 | aucun texte visible en dur | À FAIRE |

## Jalon 2. Les deux premières heures, parfaites (Val d'Aube)
| N° | Étape | Qui | Dépend de | Fini quand | État |
|---|---|---|---|---|---|
| 2.1 | Terrain, rivière et routes jusqu'à la porte d'Auréval | opus | | aucun trou, pentes praticables | FAIT |
| 2.2 | Colosse tombé posé, on peut monter dessus | opus | 1.8 | trajet calculé, version corrigée | FAIT (solide, 0 pièce traversable ; petits creux à finir) |
| 2.3 | Végétation : bosquets, bois dense, haies, buissons, fleurs | opus | 2.1 | belle du ciel et du sol, budget tenu | EN COURS (`vegetation`) |
| 2.4 | Import du village : forge, auberge, halle, clocher, 5 maisons | opus | 1.8 | planche relue | EN COURS (`pose`) |
| 2.5 | Plan et pose du village autour de la place | opus | 2.4 | on fait le tour à pied sans mur invisible | EN COURS (`pose`) |
| 2.6 | Charrette de Nell, deux ponts de route | sonnet | | posés, contrôlés | modèles FAITS (relus : 7 à 7,5 sur 10), à poser (`pose`) |
| 2.7 | 18 autres maisons, maison de la Doyenne, toits abîmés, ferme brûlée, champs, voiture blanche | ATELIER | | `PRÊT` | ATELIER |
| 2.8 | Habitants : Haldren, Odile, Nils et 40 villageois, visages, journées, répliques | sonnet | 1.1 | chacun a un lieu, un horaire, une voix | EN COURS (`habitants`) |
| 2.9 | Monstres du Val d'Aube (8, déjà refaits) : repaires, traces, comportements | sonnet | 1.4, 2.3 | niveaux 1 à 20 couverts | EN COURS (`monstres_val`) |
| 2.10 | Récolte, pêche, animaux | sonnet | 1.4, 2.3 | ressources du plan présentes | EN COURS (`recolte`) |
| 2.11 | Forge en cinq gestes, avec ses animations | opus | 1.4, 2.4 | première arme forgée et nommée | EN COURS (`forge`) |
| 2.12 | Cuisine et repas partagé | sonnet | 1.4 | la soupe de `c0_03` se joue à plusieurs | EN COURS (`cuisine`) |
| 2.13 | L'ouverture de 4 minutes : fête, ciel qui se fend, Colosse, marque | opus | 2.5, 1.4 | jouée en entier, version calme comprise | EN COURS (`ouverture`) |
| 2.14 | La Fêlure dans le ciel | sonnet | 1.7 | visible partout, discrète le jour | EN COURS (`ouverture`) |
| 2.15 | Brèchemoulin : pose, marché, moulin | opus | 2.6, ATELIER | on y vend sa farine | À FAIRE |
| 2.16 | Donjons : moteur commun, puis la Cave qui respire et le Dormeur | opus | | 1 à 5 joueurs, choix final | EN COURS (`donjons`) |
| 2.17 | Les dix quêtes du prologue, de bout en bout | opus | 1.4, 2.5 à 2.16 | jouées par simulation, puis en vrai | EN COURS (`prologue`) |
| 2.18 | Sons et musique du Val d'Aube | sonnet | 2.5 | ambiance, thème, cloche fêlée | EN COURS (`sons`) |
| 2.19 | Mesures sur téléphone et corrections | pilote | tout | 30 images par seconde | À FAIRE |
| **2.20** | **Essai du créateur sur son téléphone** | créateur | 2.19 | les critères du plan §23 | À FAIRE |

## Jalon 3. Auréval et la vie commune (chapitre 1)
| N° | Étape | Qui | État |
|---|---|---|---|
| 3.1 | Auréval : quartier des Portes, Grand Marché, Enclumes (immeubles déjà faits) | opus, ATELIER | À FAIRE |
| 3.2 | Bibliothèque, Tour et cathédrale : lieux séparés, extérieurs allégés | opus, ATELIER | À FAIRE |
| 3.3 | Tour de la Guilde : inscription, rangs, contrats, taverne | opus | À FAIRE |
| 3.4 | Factions publiques, réputation par ville, amitié | opus | À FAIRE |
| 3.5 | Marché par ville, coffres, passeurs, mules | opus | À FAIRE |
| 3.6 | Groupe, roue de phrases, échanges | sonnet | À FAIRE |
| 3.7 | Hautépine, Marches Sylvestres, règle de brume | opus, ATELIER | À FAIRE |
| 3.8 | Donjon de la Sylve, chapitre 1 complet | opus | À FAIRE (textes écrits par Atelier) |

## Jalon 4. Le monde s'ouvre (chapitres 2 et 3)
4.1 Côte des Brisants, Port-de-Mareval, Anse, marées · 4.2 Basses-Fanges, Croquevase, vase et vapeurs · 4.3 zones de combat, crime, prison (règles écrites par Atelier) · 4.4 boutiques louées, contrats entre joueurs · 4.5 faction secrète, enquêtes, marché des informations · 4.6 premier grand chantier, le Pas des Roseaux · 4.7 quêtes rares et secrets personnels · 4.8 donjons du Phare et des Noyés · 4.9 chapitres 2 et 3.

## Jalon 5. Les guildes (chapitres 4 et 5)
5.1 Steppes d'Ocre, Selvent, vent, montures · 5.2 Mer de Sable, Cantelame, chaleur et tempêtes · 5.3 guildes, étage privé, coffre, boss de guilde · 5.4 huit lieux à tenir · 5.5 évolutions du niveau 100 · 5.6 gravure, Réserve interdite · 5.7 Kourgane, Archives, chapitres 4 et 5.

## Jalon 6. L'hiver et le feu (chapitres 6 et 7)
6.1 Couronne Blanche, Vigile, froid · 6.2 hospice et cloître · 6.3 villes attaquées, Fêlure ouverte, boss de monde · 6.4 Verte Démesure, Feuillancre, Cruxmont · 6.5 Terres de Braise, Brasillon, air brûlant · 6.6 chefs-d'œuvre, paris de forge, maître et apprenti · 6.7 quatre donjons, chapitres 6 et 7.

## Jalon 7. La fin du continent (chapitre 8)
7.1 Confins Brisés, fractures · 7.2 Enclume Fendue · 7.3 prison, crypte, combat final, trois fins · 7.4 épilogue et cloche refondue · 7.5 chemin du Revenant, septième devise · 7.6 Salle des Chroniques.

## Jalon 8. Finitions et sortie
8.1 les 104 monstres (26 faits, 78 à faire par ATELIER) · 8.2 300 petits repères de route, 400 découvertes · 8.3 équilibrage complet par simulation · 8.4 anglais relu · 8.5 performances sur téléphone, région par région · 8.6 fêtes de saison · 8.7 règles Roblox, questionnaire, page du jeu · 8.8 accord du créateur, puis sortie.

---

## Ordre des prochains lancements
1. Depuis le 24 décembre, 1 h : 18 agents à la fois (demande du créateur), territoires dans `TERRITOIRES.md`.
2. Dès qu'une place se libère : `maisons_val` (2.7), `guilde` (3.3), `reputation` (3.4), `marche` (3.5), `groupe` (3.6), puis `textes` (1.10).
3. Code des jalons 3 et 4 : préparé derrière des drapeaux éteints. **L'essai du créateur (2.20) reste nécessaire avant d'ouvrir le jalon 3 dans le jeu.**
