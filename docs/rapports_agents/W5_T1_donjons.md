# Rapport W5_T1_donjons : donjons instanciés, boss mondiaux planifiés, événements saisonniers (suggestions #75, #76, #77)

## 1. Fichiers créés (aucun fichier existant modifié)

- `src/shared/data/DungeonData.lua` (données : 5 donjons, règles de salles, difficultés, énigmes, butin)
- `src/shared/logic/DungeonGen.lua` (pur : génération et validation des plans)
- `tests/DungeonGen.spec.lua` (46 tests, dont le test de 200 graines)
- `src/shared/logic/WorldBossSchedule.lua` (pur : créneaux UTC, unicité, annonces, classement)
- `tests/WorldBossSchedule.spec.lua` (49 tests)
- `src/shared/data/SeasonEventData.lua` (calendrier de 6 événements)
- `src/shared/logic/SeasonEvents.lua` (pur : dates civiles UTC, événements actifs, prochains, bonus cumulés plafonnés)
- `tests/SeasonEvents.spec.lua` (35 tests)
- `docs/donjons_evenements.md` (tableaux des donjons, du calendrier, planning proposé des boss mondiaux, intégration, limites)
- `docs/rapports_agents/W5_T1_donjons.md` (ce fichier)

Fichier généré et ignoré par git : `sourcemap.json` (commande rojo de la consigne, listé dans `.gitignore`).

Note git : `src/shared/data/DungeonData.lua`, `src/shared/logic/DungeonGen.lua` et `tests/DungeonGen.spec.lua` figurent déjà dans le commit `140d9f5` (« Vague 3-4 »), créé pendant ce travail. `git status` ne montre donc que les corrections faites après ce commit (formatage stylua, nettoyage selene, correction de type). Aucun commit n'a été fait par ce lot.

## 2. Comportement

- **DungeonData** : 5 donjons (Galeries du Phare, Moulins de la Digue, Souterrains de la Sylve, Marais des Noyés, Col Gelé), chacun rattaché à une zone réelle et à un boss réel de cette zone. Aucun placeholder. Niveaux inclus dans ceux de la zone, groupe 3 à 5 joueurs, durée cible 20 à 35 min, énigme parmi 4 mécaniques, butin normal et héroïque, difficulté héroïque ×1,6 de récompense.
- **DungeonGen.generate(def, seed, difficulty)** : plan de 7 à 14 salles, chemin principal de 5 à 8 salles (entrée, combats, énigme, repos, boss), branches qui finissent par un trésor, deux boucles au plus, couloirs rectilignes sur grille sans chevauchement. Difficulté croissante sur le chemin principal, monstres pris dans la zone du donjon. Déterministe. Renvoie `nil` plus une raison si la définition ou la difficulté est invalide.
- **DungeonGen.validate(plan)** : contrôle la taille, les chevauchements géométriques, les couloirs (voisinage, rectitude, bords), la connexité, l'atteignabilité du boss, les culs-de-sac (seuls trésor et boss sont admis), la présence d'un repos avant le boss, les salles non vides, les effectifs, les espèces, les niveaux.
- **WorldBossSchedule** : créneaux toutes les 3 h par boss (décalage propre, fenêtre de 25 min), en UTC seulement. `active`, `next`, `activeOne` (un seul boss actif, le premier ouvert l'emporte), `overlaps` et `conflicts`, `announce` (pré-alerte T−10, alerte T−1, apparition, éclipse ou mort), `rank` (plancher 100 dégâts, part minimale 2 %, paliers légendaire, épique, rare, commun, ex æquo départagés par identifiant).
- **SeasonEvents** : 6 événements (moisson d'Aureval, nuit des cendres, invasion gobeline, marché des brumes, solstice de glace à cheval sur le nouvel an, grande chasse). Dates civiles UTC calculées sans `os.date`. `active`, `upcoming`, `combinedBonus` (somme par type, plafond +40 %), `validate` (bonus ≤ +25 % par événement, dates valides).

## 3. Lignes de branchement à faire par l'orchestrateur

Aucune ligne n'est requise aujourd'hui : les cinq modules sont purs et ne sont référencés par aucun `init` ni service. Les branchements viendront avec les services à créer (non possédés par ce lot) :

1. Futur `src/server/services/DungeonService.lua` : `local DungeonGen = require(...)` puis `DungeonGen.generate(def, seed, difficulty)` ; le module de données est `DungeonData`.
2. Futur service d'annonces des boss mondiaux : lire l'horloge du serveur, appeler `WorldBossSchedule.activeOne(now, defs)` et `WorldBossSchedule.announce(now, def, killedAt)`, puis diffuser le message. Une remote serveur vers client d'annonce doit être déclarée dans `src/shared/data/RemoteDefinitions.lua` (à rédiger au format existant de ce fichier, non modifié ici).
3. Futur service des événements : `SeasonEvents.combinedBonus(now)` pour l'XP, le butin et les prix ; `SeasonEvents.active(now)` pour le décor et les quêtes.
4. Données de planning des boss mondiaux : pas de fichier dédié dans ce lot (la configuration est dans `WorldBossSchedule.config`) ; le planning proposé est dans `docs/donjons_evenements.md`, section 2.

## 4. Résultats des commandes

- `lune run tools/lune/run_tests DungeonGen` : 46 passés, 0 échoué (dont le test de 200 graines : connexité, chevauchement, boss atteignable, bornes, aucune salle vide, aucun cul-de-sac hors trésor et boss).
- `lune run tools/lune/run_tests WorldBossSchedule` : 49 passés, 0 échoué.
- `lune run tools/lune/run_tests SeasonEvents` : 35 passés, 0 échoué.
- `stylua` sur les 8 fichiers : formatés.
- `selene` sur les 8 fichiers : 0 erreur, 0 avertissement.
- `luau-lsp analyze` sur les 8 fichiers : aucune erreur de type dans les fichiers sources. Les seuls messages restants concernent les globales TestEZ (`describe`, `it`, `expect`) dans les specs, comme pour les specs existantes.
- Statistiques de contrôle sur 200 graines (fichier temporaire supprimé) : 7 à 14 salles réparties uniformément ; salles d'élite, d'énigme, de trésor et boucles présentes.

## 5. Limites, points fragiles, à valider en Studio

- Tout est vérifié sous Lune uniquement. Rien n'a été testé dans Roblox Studio : rendu des salles, physique des couloirs, comportement de `TeleportService` (réservation et téléportation vers serveurs privés) restent à valider.
- Résolution des énigmes (leviers, plaques, torches, runes) : hors lot. Le plan ne donne que la mécanique de chaque salle.
- Les niveaux, effectifs, bonus, paliers de classement et récompenses sont des valeurs de départ à équilibrer, pas des valeurs validées par le design.
- Le planning des boss mondiaux est proposé dans la documentation mais n'est pas encore un fichier de données : il faudra un fichier de configuration dédié si le design le valide.
- `WorldBossSchedule` suppose une période commune à tous les boss pour détecter les recouvrements ; des périodes différentes ne sont pas comparées (documenté).
- Les identifiants de décor, de quête et de cosmétique des événements ne sont pas encore reliés aux systèmes existants.
- Les fichiers ont été reformatés par `stylua` pendant la session (formatage seulement, pas de changement de logique) ; les tests ont été relancés après formatage et tous passent.
