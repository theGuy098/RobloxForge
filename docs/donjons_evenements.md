# Donjons instanciés, boss mondiaux planifiés, événements saisonniers

Suggestions #75, #76 et #77. Trois systèmes de logique pure, testés sous Lune, sans Roblox Studio.
Les fichiers de service et les remotes ne sont pas encore écrits : voir « Intégration ».

## 1. Donjons instanciés

Fichiers : `src/shared/data/DungeonData.lua` (données), `src/shared/logic/DungeonGen.lua` (génération).

| Donjon | Zone (Bestiaire) | Niveaux | Thème | Énigme | Boss final | Groupe | Durée cible |
|---|---|---|---|---|---|---|---|
| Galeries du Phare | `zone_rives` | 10 à 20 | cave | leviers (3, dans l'ordre) | Vieux Crabe-Roi | 3 à 5 | 20 à 35 min |
| Moulins de la Digue | `zone_champs_de_sel` | 25 à 40 | forteresse | plaques de pression (4) | Meunier Fendu | 3 à 5 | 22 à 34 min |
| Souterrains de la Sylve | `zone_sylve_grise` | 45 à 60 | ruine | runes à reproduire (4) | Cerf Blanc des Brumes | 3 à 5 | 25 à 35 min |
| Marais des Noyés | `zone_brume_noire` | 62 à 80 | marais | torches à allumer (3) | Mère des Noyés | 3 à 5 | 25 à 35 min |
| Col Gelé | `zone_couronne_blanche` | 130 à 150 | glace | leviers (3, dans l'ordre) | Gardien du Col Glacé | 3 à 5 | 28 à 35 min |

Tous les boss finaux sont de vrais boss du Bestiaire, placés dans leur zone. Aucun placeholder.
Les Souterrains de la Sylve n'ont pas de salle d'élite (liste `roomTypes` réduite) : c'est le cas de test du repli.

### Génération

- Entrée : `DungeonGen.generate(def, seed, difficulty)` renvoie `plan` ou `nil, raison`.
- Difficultés : `normal` (×1, référence) et `heroique` (×1,6 de récompense, +1 monstre dans les salles de combat, d'élite et d'énigme, +2 niveaux). Une graine différente par donjon et par difficulté.
- Taille du plan : 7 à 14 salles. Chemin principal de 5 à 8 salles : entrée, combats, une salle d'énigme, une salle de repos juste avant le boss, le boss.
- Branches : chaînes de 1 à 3 salles qui finissent toujours par un trésor (seul cul-de-sac autorisé avec le boss). Deux boucles au plus relient des salles du chemin principal.
- Disposition : grille de pas 60 studs, salles de 12 à 36 studs de côté, couloirs rectilignes de 6 studs entre salles voisines. Aucun chevauchement par construction, vérifié aussi par `DungeonGen.validate`.
- Difficulté : croissante le long du chemin principal (niveaux des monstres et « danger »).
- Déterminisme : même définition, même graine, même difficulté, même plan. Une graine numérique est convertie en texte.

### Effectifs par salle (`DungeonData.roomRules`)

| Type | Monstres | Fonction |
|---|---|---|
| entree | 0 | point de départ (`depart`) |
| combat | 2 à 3 | — |
| elite | 3 à 4 (le premier est élite, +2 niveaux) | — |
| enigme | 1 à 2 | mécanique du donjon |
| tresor | 0 à 1 | coffre (`coffre`) |
| repos | 0 | point de repos (`repos`) |
| boss | 1 (le boss) | boss final |

## 2. Boss mondiaux planifiés

Fichier : `src/shared/logic/WorldBossSchedule.lua` (pur, tout en secondes UTC depuis l'époque).

- Chaque boss a un décalage `offset` dans une période de 3 h (10 800 s) et une fenêtre d'apparition de 25 min (1 500 s).
- `active(now, def)` : créneau en cours ou `nil`. `next(now, def)` : prochain créneau commençant strictement après `now`.
- `activeOne(now, defs)` : un seul boss actif. Si deux fenêtres se recouvrent, la plus ancienne l'emporte, à égalité la première de la liste.
- `overlaps` et `conflicts(defs)` : détection des fenêtres qui se recouvrent (périodes identiques seulement).
- `announce(now, def, killedAt?)` : prochaine étape à annoncer : `prealerte` (T−10 min), `alerte` (T−1 min), `apparition`, `eclipse` (fin de fenêtre) ou `mort` (si tué pendant la fenêtre). Renvoie aussi `leadSeconds` et un message en français.
- `rank(damageTable, n)` : classement des dégâts. Plancher de 100 dégâts et part minimale de 2 % des dégâts totaux pour être classé. Paliers : rang 1 légendaire, rangs 2 à 3 épique, rangs 4 à 10 rare, au-delà commun. Égalité : ordre alphabétique de l'identifiant (déterministe).
- Pas d'heure locale : aucun décalage au changement d'heure.

### Planning proposé (à valider en design, non encore dans le code)

Les trois boss ci-dessous ne sont pas encore déclarés dans un fichier de données : le calendrier est proposé ici pour validation.

| Boss | Décalage | Créneaux UTC (début) | Fenêtre |
|---|---|---|---|
| Vieux Crabe-Roi | 0 s | 00:00, 03:00, 06:00, … | 25 min |
| Meunier Fendu | 3 600 s | 01:00, 04:00, 07:00, … | 25 min |
| Cerf Blanc des Brumes | 7 200 s | 02:00, 05:00, 08:00, … | 25 min |

Une apparition de boss mondial toutes les heures, aucun recouvrement (`conflicts` vide).

## 3. Événements saisonniers

Fichiers : `src/shared/data/SeasonEventData.lua` (calendrier), `src/shared/logic/SeasonEvents.lua` (dates et bonus).

| Événement | Dates (UTC, incluses) | Bonus XP / butin / prix | Remarque |
|---|---|---|---|
| Fête de la moisson d'Aureval | 25 août → 5 septembre | +10 % / +10 % / 0 | chevauche le marché des brumes |
| Marché des brumes | 30 août → 15 septembre | 0 / +5 % / +10 % | |
| Grande chasse | 1er → 15 octobre | +20 % / +10 % / 0 | |
| Nuit des cendres | 25 octobre → 2 novembre | +15 % / +5 % / 0 | |
| Invasion gobeline | 10 → 20 mars | +10 % / +10 % / 0 | |
| Solstice de glace | 20 décembre → 5 janvier | +5 % / +10 % / +5 % | à cheval sur le nouvel an |

- `SeasonEvents.active(now)` : événements couverts par la date UTC. Les fins incluses, le passage du nouvel an est géré.
- `SeasonEvents.upcoming(now, n)` : prochains débuts, du plus proche au plus lointain. Un événement en cours est annoncé pour l'année suivante.
- `SeasonEvents.combinedBonus(now)` : somme des bonus actifs par type, plafonnée à +40 % par type (`maxCombinedBonus`).
- Chaque bonus par événement est au plus +25 % (`maxEventBonus`). `SeasonEvents.validate()` vérifie le calendrier.
- Dates : algorithme des jours civils, sans `os.date`, valable pour toute année grégorienne.

## 4. Intégration (à faire, hors de ce lot)

- Service serveur `DungeonService` (à créer) : appelle `DungeonGen.generate`, construit le plan (salles, couloirs, monstres via le moteur de combat existant), gère l'entrée d'un groupe de 3 à 5 joueurs.
- Instances : réservation de serveurs privés par `TeleportService` (`ReserveServer` puis `TeleportToPrivateServer`), à valider en Studio. Chaque instance reçoit la graine et la difficulté.
- Énigmes : la résolution (leviers, plaques, torches, runes) n'est pas dans ce lot ; le plan indique seulement la mécanique de chaque salle.
- Boss mondiaux : un service serveur appelle `activeOne(os.time(), defs)` (l'horloge est lue dans le service, jamais dans la logique) et diffuse `announce`. Une remote serveur-client d'annonce est nécessaire, à déclarer dans `src/shared/data/RemoteDefinitions.lua`.
- Événements saisonniers : `combinedBonus` alimente l'XP, le butin et les prix côté serveur ; la liste `active` pilote le décor et les quêtes côté client.
- Aucune ligne n'a été ajoutée aux fichiers `init.*.lua`, `default.project.json`, `RemoteDefinitions.lua` ni `journal.md`.

## 5. Limites

- Tout est vérifié sous Lune uniquement. Aucun test en Roblox Studio : le rendu 3D des salles, la physique des couloirs et le comportement de `TeleportService` restent à valider.
- Les niveaux et effectifs sont des choix de départ à équilibrer (`docs/equilibrage.md`).
- Le planning des boss mondiaux n'est pas encore un fichier de données : il faudra un `WorldBossData` (ou équivalent) pour le rendre configurable.
- Les identifiants de décor, de quête et de cosmétique des événements ne sont pas encore résolus par les systèmes concernés.
- La mécanique d'énigme est une étiquette : sa résolution reste à écrire.
