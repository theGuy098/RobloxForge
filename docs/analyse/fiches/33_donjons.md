# Fiche lot 33 : donjons et monde vivant

Date : 29 décembre 2026. Périmètre : 38 fichiers du lot 33 (source : `docs/analyse/REGISTRE.csv`, lignes `33 donjons et monde vivant,...`, filtre `^"?33 `). 26 modules `src/shared/logic/` et 12 tests `tests/`. Lecture faite par Read (fichier entier, sauf mention). Aucune commande lancée (PC faible). Les fichiers hors lot cités ici ne sont vus que par Grep ciblé.

Légende : **vu** = ligne lue dans le fichier ; **supposé** = non prouvé, à vérifier.

## 1. Une ligne par fichier

### Logique pure (`src/shared/logic/`)
| Fichier | Ce qu'il fait vraiment (vu) | Appelé par | État |
|---|---|---|---|
| `DangerZones.lua` | Bande de danger d'une zone selon le niveau du joueur : seuils `OVERLEVEL_MARGIN`=5, `TOLERANCE`=2, `RISKY_GAP`=6 (l.30-32), `bandOf` l.75, `assess` l.96 (couleur, texte, icône). | voir §3 | DORMANT (registre : aucun profil) |
| `DuelRules.lua` | Règles du duel PvP : `eligibility` l.130, `propose` l.198 (anti-abus : cooldown, revanche), `accept` l.245, `start` l.282, `resolve` l.324 (issues : PV, arène, déconnexion, temps, nul). Dégâts `pvpFactor` l.169 borné à 1. Duel = aucune XP ni butin (`pveRewards` l.186). Lit `data/ArenaConfig` l.9-11. | voir §3 | DORMANT |
| `DungeonBreath.lua` | Cycle « inspire / retient / expire / repos » d'un lieu, phase calculée depuis un instant (`at` l.29) ; `sheltered` l.51 (renfoncements). | voir §3 | DORMANT |
| `DungeonGen.lua` | Génère un plan de donjon déterministe à partir d'une graine (`Seeded`, l.410) : chemin principal de 5 à 8 salles, branches finissant par un trésor, boucles. `validateDefinition` l.154 ; `generate` l.397 ; `validate` l.578 (chevauchements, couloirs, connexité, culs-de-sac, niveaux). Lit `Bestiary`, `DungeonData`, `Seeded` (l.15-38). | voir §3 | DORMANT (le test `DungeonGen.spec.lua` le couvre) |
| `DungeonLedger.lua` | Registre de participation par donjon : `damage` l.37, `support` l.44, `eligible` l.53 (seuils via `LootShare`), `close` l.80, `reset` l.89. Lit `LootShare` (l.5-12). | voir §3 | DORMANT |

| `DungeonProgress.lua` | Progrès d'un joueur dans les donjons, rangé dans `storyFlags["donjon_<id>"]` : `read` l.39, `recordWin` l.102, `bossReady` l.75 (délai du butin de boss), `atPayment` l.83 (re-vérifie le délai au versement), `canEnter` l.120, `choose` l.147 (choix d'histoire, figé une fois fait). Lit `DataSchema.LIMITS.storyFlags` l.65 et `data/donjons/Reglages`. | voir §3 | DORMANT |
| `DungeonPuzzle.lua` | Trois énigmes : `rythme` (agir pendant « retient »), `ordre` (suite, erreur = recommence), `maintien` (tenir à plusieurs). `new` l.27, `act` l.57, `release` l.115, `tick` l.124 (indice une fois, puis « secours » qui résout). | `DungeonRun.lua` (l.403, 442, 484-ish) | DORMANT |
| `DungeonRewards.lua` | Récompenses déterministes par graine : `final` l.41 (butin de boss seulement si `bossReady`), `chest` l.62 (coffre ou voie). Deux tirages par ligne, toujours (l.29-30). Lit `Seeded`. | `DungeonRun.lua` (l.519, 566) | DORMANT |
| `DungeonRooms.lua` | Plan d'une partie : `waves` l.58 (effectif par difficulté et joueurs), `build` l.105 (fiche nommée, chemin +Z, branches sur les côtés), `fromGenerated` l.166 (plan de `DungeonGen`, dernier trésor devient « voie »), `problems` l.234. Lit `Seeded`. | `DungeonRun.lua` (l.390) | DORMANT |
| `DungeonRun.lua` | Moteur d'une partie, sans Roblox : `new` l.108, `join` l.173, `leave` l.268, `enterRoom` l.361, `usePuzzle` l.422, `foeDown` l.455, `openChest` l.498, `died` l.532, `hitBoss` l.602, `choose` l.625, `tick` l.665 (vagues, réveil du boss, sorties, fermeture), `view` l.738. Émet des évènements que `DungeonService` applique. Lit `DungeonBoss` (absent du lot : voir §7), `DungeonBreath`, `DungeonLedger`, `DungeonPuzzle`, `DungeonRewards`, `DungeonRooms`, `Seeded`, `data/donjons/Reglages`. 769 lignes lues. | voir §3 | DORMANT |

| `Glider.lua` | Planeur : constantes en tête l.13-40 (chute max 18, avance 24 à 40, endurance 100, déploiement à 12 studs et après 0,4 s). `canDeploy` l.90, `step` l.167 (pas de 1/30 s), `landing` l.187 (sans dégât jusqu'à 18, plein à 180), `new` l.200. Pur, sans appel Roblox. | `MountFlow.lua` (l.14, 234, 265, 285) | DORMANT (aucun profil) |
| `Hazard.lua` | Jauge de « région » par joueur (brume, marées, vase, vent, chaleur, froid, hauteur, air brûlant, fractures) : `reduction` l.76, `fillRate` l.133, `step` l.166 (messages de seuil, flags). Lit `data/HazardData` l.5-6, `Tides` l.8, `Wind` l.9 (absent du lot : voir §7). | voir §3 | DORMANT |
| `MountFlow.lua` | Flux monture + planeur côté serveur : `requestSummon` l.150 (refus : mort, planeur, cadence 3 s l.93), `stepSummon` l.181 (2 s, annulable par un coup), `dismount` l.214, `toggleGlide` l.250, `stepGlide` l.281, `restGlider` l.298 (10 s), `onDeath` l.331, `onTeleport` l.349. Lit `Mounts`, `Glider`, `data/MountData` l.15-17. | voir §3 | DORMANT |
| `Mounts.lua` | Montures : `canMount` l.93 (refus : possession, déjà monté, combat, grotte, intérieur), `mountUp` l.120, `speed` l.148, `trotSpeed` l.156, `stepEndurance` l.190, `startSummon` l.207, `stepSummon` l.217, `speedCap` l.232 (plafond AntiCheat), `maxSpeedCeiling` l.241. **Ligne 12 : `require("../data/MountData")`, sans le test `game ~= nil` que suivent les autres modules.** | `MountFlow.lua` (l.13) | DORMANT |
| `PoiBuilder.lua` | Construit en Parts quatre lieux (`grotte` l.138, `bosquet` l.210, `forteresse` l.338, `ruines` l.521) ; `build` l.601 renvoie le modèle et les points (coffres, gardes, boss). **Ligne 6 : `require("./Seeded")` sans le test `game ~= nil`.** Ligne 613 : type inconnu = erreur, pas de garde. | registre : « ancien jeu seulement » | DÉPASSÉ (ancien jeu) |

| `Prison.lua` | Prison (PD §14.3) : `sentenceFor` l.18, `jail` l.34 (capture ou reddition), `tick` l.61 (temps de jeu), `startWork`/`finishWork` l.86/97 (activités, une fois par ouvrage), `assignCell` l.125 (isolement si grosse prime), évasion `escapeStep` l.167 (à plusieurs, étapes, capture), `caught` l.222, `escaped` l.233. **Ligne 5 : `require("./Crime")`, sans le test `game ~= nil`.** Lit `data/CrimeData`, `data/PrisonData`. `Crime` n'est pas dans le lot 33 (voir §7). | voir §3 | DORMANT |
| `PoiExtra.lua` | Points d'intérêt supplémentaires : `place` l.53 (graine, espacement, `isBlocked` fourni par l'appelant, plafond `MAX_COUNT` 50 l.23), `problems` l.89 (contrôle des données : doublons, collisions, région, niveau, récompense). **Ligne 7 : `require("./Seeded")` sans le test `game ~= nil`.** | voir §3 | DORMANT |
| `PoiPlan.lua` | Placement déterministe d'un lieu par case de `cellSize` (`decide` l.16, cache l.14, type tiré dans `config.order`). `all` l.60 parcourt une zone de ±60 000 studs (l.61), soit des dizaines de milliers de cases. **Ligne 5 : `require("./Seeded")`.** | registre : « ancien jeu seulement » | DÉPASSÉ (ancien jeu) |
| `Pvp.lua` | Porte unique des coups entre joueurs : `zoneAt` l.53 (sûre, gardée, sauvage), `canHit` l.128 (refus : duel, zone sûre, niveau bas, groupe, guilde, arrivée, pacifique), `isSelfDefense` l.94, `record` l.105, `prune` l.114. Crime si victime non criminelle sur route gardée (l.185). **Ligne 5 : `require("./Region")`, sans garde `game ~= nil`.** `Region` n'est pas dans le lot 33. | voir §3 | DORMANT |
| `RelicFlow.lua` | Reliques et paliers « new game plus » : `new` l.68 renvoie un jeu de fonctions (`equip` l.112, `unequip` l.139, `setCycle` l.154 sans recul, `multipliers` l.169 plafonnés, `totalEffect` l.182, `serialize` l.197 « c<cycle>:<ids> », `deserialize` l.206 qui repasse chaque relique par `equip`). Données injectées. | voir §3 | DORMANT |

| `RespawnPoint.lua` | Point de réapparition : `placeAt` l.19 (lieu dont le rayon contient le joueur, le plus proche gagne), `resolve` l.37 (`lastPlace` sinon `anse_aux_mouettes` l.11, sinon premier lieu), `remember` l.52. Pur, sans require. | voir §3 | ANCIEN JEU SEUL (registre) |
| `SeasonEvents.lua` | Calendrier saisonnier en UTC sans `os.date` : `civilFromDays` l.44 et `daysFromCivil` l.69 (algorithme des jours civils), `validateEvent` l.110, `validate` l.146 (au moins 6 événements), `active` l.166, `upcoming` l.179, `combinedBonus` l.215 (plafonné). Lit `data/SeasonEventData` l.10-17. Bug mineur l.88 : `DAYS_IN_MONTH[month]` vaut nil pour un mois non entier (ex. 1,5), donc erreur de comparaison ; données seulement. | prépare (`val_daube`) | PRÊT À BRANCHER (non démarré) |
| `Tides.lua` | Marée de 40 min (`PERIOD` l.7) : `level` l.20, `isOpen` l.28 (passages sous 0,3), `isCovering` l.32 (eau au-dessus de 0,55), `secondsUntilClose` l.42, `secondsUntilOpen` l.52, `bellRings` l.59 (cloche 240 s avant fermeture). Vérifié à la main : `halfOpen` l.38 correspond à `acos(0,4)` ; formules cohérentes. Pur. | `Hazard.lua` (l.8) | DORMANT (sert à `Hazard` et au monde) |
| `Travel.lua` | Voyage : `new` l.20 (rangs gratuits entre premiers lieux, `rates.free`), `cost` l.38 (base + km × tarif), `discover` l.50 (mute la table des lieux découverts), `destinations` l.64 (triées par distance, lieux découverts seulement), `pay` l.86 (refus : lieu inconnu, même lieu, non découvert, écus insuffisants). Données injectées. | prépare (`val_daube`) | PRÊT À BRANCHER |
| `WorldEventFlow.lua` | Annonce des évènements mondiaux : planning en dur `bosses` l.55-64 (trois boss, décalages 0, 3600, 7200 s, « pas encore validé par le design », l.52-53). `bossEventAt` l.78 (préparation, alerte, apparition, mort), `pickBoss` l.121, `snapshot` l.146 (un instant invalide donne un état vide), `keyOf` l.173 (empreinte pour n'envoyer qu'au changement). `load` l.9-14 utilise `script.Parent.Parent[group][name]`. Lit `WorldBossSchedule` (absent du lot, voir §7) et `SeasonEvents`. | prépare (`val_daube`) | PRÊT À BRANCHER (planning à valider) |

| `WorldState.lua` | Compteurs partagés entre serveurs, « on ne fait qu'ajouter » : `apply` l.108 (rejeu sans double comptage via `seen`, l.102-105), `shardOf` l.94, `newNode` l.176 (nœud : `add` l.284, `setOnce` l.293, `total` l.303, `entries` l.318, `refresh` l.212, `flush` l.239, `tick` l.372, `flushAll` l.394). Réglages des domaines l.52-57 (`chantiers`, `plaque`, `evenements`, `verdicts`). **Contradiction vue** : l'en-tête (l.7) dit « rien n'est perdu », or `flush` l.244-249 abandonne le lot en attente après 80 % de la rétention, avec un simple compteur `droppedBatches`. **Risque vu** : `flush` l.268-271 pose `busy = true` puis appelle `store.update` sans `pcall` ; une erreur laisse `busy` à vrai et tous les envois suivants sont refusés (l.241). Pas de test lu ici. | `val_daube` (profil prépare, registre) | PRÊT À BRANCHER (non démarré) |
| `tests/Chantier.spec.lua` | Teste `Chantier` (hors lot : voir §7) : quatre chantiers, paliers, dons refusés sans rien toucher (l.45-85), transport à la distance, plaque (l.93), simulation de 4 000 dons (l.104). Lu en entier. | lanceur de tests | SANS OBJET (test) |
| `tests/ChestPlan.spec.lua` | Teste `ChestPlan` (hors lot) : plus de 2 500 coffres (l.15), déterminisme, identifiants uniques et dans le rayon (l.30-37), quatre raretés, légendaires plus loin des routes (l.55-68), quatre types de lieux. Lu en entier. | lanceur de tests | SANS OBJET (test) |
| `tests/CityAttack.spec.lua` | Teste `CityAttack` et `Region` (hors lot) : une attaque par semaine (l.44), signes 24 h avant (l.59), tenue à 60 % (l.74), gestes refusés (l.87), simulations à 30 parties (l.99-116). Lu en entier. | lanceur de tests | SANS OBJET (test) |
| `tests/Crime.spec.lua` | Teste `Crime` (hors lot) : lecture d'un profil abîmé (l.20), prime et témoins (l.49-87), amende atomique (l.88), réparation (l.103), dépôt (l.119), témoins (l.132), validation du profil (l.161), et deux tests de texte et de remotes : `textes/Crime` (l.173) et remotes `Crime` et `Pvp` (l.195). Lu en entier. | lanceur de tests | SANS OBJET (test) |

| `tests/CrimeSimulation.spec.lua` | Simulation à graine fixe de 300 h de jeu, 16 joueurs (paisibles, bandits, chasseurs), contrôle « argent non créé », peines bornées, pas de riposte comptée comme crime, paisibles jamais fichés, reproductibilité (l.27-240). Teste `Crime`, `Prison`, `Bounty` (hors lot). Lu en entier. | lanceur de tests | SANS OBJET (test) |
| `tests/DangerZones.spec.lua` | Teste `DangerZones` en entier : bornes des bandes (l.36-47), monotonie (l.49), inversion min/max (l.60), NaN ramené au niveau 1 (l.70), couleurs, icônes, libellés distincts. Concorde avec `DangerZones.lua`. | lanceur de tests | SANS OBJET (test) |
| `tests/DuelRules.spec.lua` | Teste `DuelRules` (l.1-519) : refus de proposition (quête, donjon, duel, mort, déconnexion, cooldown, revanche), consentement, échéance, démarrage, issues (PV, arène, déconnexion, nul, temps à part de PV), plafond `pvpFactor`, `pairKey`. Lit `data/ArenaConfig` (l.6, hors lot). Concorde avec `DuelRules.lua`. | lanceur de tests | SANS OBJET (test) |
| `tests/DungeonAbus.spec.lua` | Trois tests de **régression** d'abus signalés le 24 décembre : aucun coffre dans une partie rouverte pour le seul choix (l.39-55, contrôle `onlyChoice` de `DungeonRun.lua` l.505), relecture de la fiche au retour (l.57-63), butin de boss payé une fois par délai (l.65-79, `DungeonProgress.atPayment`). Lit `data/donjons/CaveQuiRespire` (l.7-11, hors lot). | lanceur de tests | SANS OBJET (test) |
| `tests/DungeonGen.spec.lua` | Teste `DungeonGen` et `DungeonData` (l.1-558) : cinq donjons valides et rattachés à une zone et un boss réels, niveaux, groupe 1-5, butins vers `MaterialData`, énigmes connues, plans en normal et héroïque, déterminisme, 7 à 14 salles, boss unique, repos avant boss, couloirs rectilignes, pas de cul-de-sac, connexité, 200 graines validées. Certaines assertions dépendent de `DungeonData` (hors lot) : l'entrée sans monstre (l.230-235), pas d'élite sur le donjon 3 (l.321-327). Concorde avec `DungeonGen.lua` ; la validation du champ `playersMax` manquant n'est pas testée. | lanceur de tests | SANS OBJET (test) |

| `tests/DungeonRegles.spec.lua` | Règles pures des donjons (l.1-397) : 200 graines sans chevauchement, entrée « escalier », boss « chambre » (l.42-57), souffle (l.86), énigmes (l.98-131), participation (l.135-146), phases du boss et réveil (l.152-227), progrès (l.242-261), choix figé (l.263-270), faits émis (l.272-284), cohérence de la Cave avec bestiaire et matériaux (l.298-325), délais de réapparition (l.327-334), dix fiches (l.336-357, côté serveur seulement), textes fr/en (l.359-394). Lit `BossPhases`, `DungeonBoss`, `GameEventMap`, `Reapparition`, `ConsumableData` (hors lot). | lanceur de tests | SANS OBJET (test) |
| `tests/DungeonService.spec.lua` | Teste le vrai `src/server/services/DungeonService.lua` sous Lune avec un hôte factice (l.1-447) : première visite jusqu'au choix écrit une fois, retour devant le choix, choix déjà fait par l'histoire non rejoué, préparation Héroïque consommée, une seule construction par demande, part d'un joueur coupé versée une fois au retour, deux parts de suite avec un seul butin de boss, mort comptée une fois, libération hors des lieux. Ne tourne pas dans Studio (l.4, l.231). `DungeonService.lua` est hors lot (voir §7). | lanceur de tests | SANS OBJET (test) |
| `tests/DungeonSimulation.spec.lua` | Simulation de la Cave qui respire avec des joueurs simulés, 1 à 5, niveaux novice, moyen, bon (l.44-48). Assertions : rien en double (l.520-532), chaque partie rendue une fois (l.538), 300 parties agitées dont 240 gagnées au moins (l.552), durées dans `Reglages.targetMinutes` (l.457-458), Normale et Héroïque (l.476-498), donjon généré joué par le même moteur (l.555-575). Lit `Telegraph`, `CombatConfig`, `MonsterAIData`, `Bestiary` (hors lot). Affiche des durées en Lune (l.429-443). | lanceur de tests | SANS OBJET (test) |

## 2. Comment ça marche ensemble (vu, dans les modules du lot)

- **Donjon, du geste à la récompense** : le serveur appelle `DungeonRooms.build` (plan) puis `DungeonRun.new` (l.108). Chaque joueur entre (`join` l.173), passe une porte (`enterRoom` l.361) ; une salle de combat lance une vague (`startWave` l.304), les ennemis tombent par `foeDown` (l.455, qui crédite `DungeonLedger`). Une énigme passe par `usePuzzle` (l.422) puis `DungeonPuzzle.act`. La salle du boss appelle `startBoss` (l.337) puis `hitBoss` (l.602). `DungeonRun.tick` (l.665) gère vagues, réveil du boss, retours, absences et fermeture.
- **Victoire** : `victory` (l.554) ferme le registre (`DungeonLedger.close`, l.80), répartit le butin via `DungeonRewards.final` (l.41, seulement si `bossReady`), puis passe en phase `choix`. Le choix (`choose` l.625) est écrit par `DungeonProgress.choose` (l.147). Le butin payé passe par `DungeonProgress.atPayment` (l.83), qui relit le délai du boss au moment de verser.
- **Monstres et monture** : `MountFlow.requestSummon` (l.150) → `stepSummon` (l.181, 2 s) → `Mounts.mountUp` (l.120). Le planeur : `toggleGlide` (l.250) → `stepGlide` (l.281) → `Glider.step` (l.167) et `Glider.landing` (l.187).
- **Monde vivant** : `WorldEventFlow.snapshot` (l.146) annonce les boss et les saisons (`SeasonEvents.active` l.166) ; `WorldState.newNode` (l.176) regroupe les ajouts par serveur et les envoie par `flush` (l.239).
- Les serveurs `DungeonService`, `MountService`, `HazardService`, `WorldStateService`, `WorldEventService`, `RespawnService`, `PoiService` ne sont **pas** lus ici (hors lot). Seule la mention de leur nom dans le code du lot a été vue (grep).

## 3. État, un mot par système

Tous les drapeaux de ces services sont **éteints** dans `src/shared/data/ServerConfig.lua` : `mounts` l.73, `hazards` l.81, `worldState` l.82, `chantiers` l.83, `cityAttacks` l.84, `worldEvents` l.109, `dungeons` l.118 (commentaire : « jamais vue dans Studio »). Par défaut tout est faux (l.297-298). Le profil `val_daube` (l.238-260) n'allume que `death` (l.250) parmi les systèmes proches. `death` est donc en ligne, et `DeathService` appelle `DungeonService` par son nom (`DeathService.lua:52, 106`).

- DangerZones : **PRÊT À BRANCHER** (aucun appelant trouvé par grep hors du lot : supposé à vérifier).
- DuelRules : **PRÊT À BRANCHER** (aucun appelant trouvé par grep : supposé dormant).
- DungeonBreath, DungeonLedger, DungeonPuzzle, DungeonRewards, DungeonRooms, DungeonRun, DungeonProgress : **PRÊT À BRANCHER**. Utilisés par `DungeonRun`, appelé par `DungeonService` (hors lot). Derrière le drapeau `dungeons` éteint.
- DungeonGen : **PRÊT À BRANCHER** (utilisé par `DungeonRooms.fromGenerated`, non relu).
- Glider, Mounts, MountFlow : **PRÊT À BRANCHER** derrière `mounts` (champ de profil `mounts` à créer, l.73). `Mounts.lua` a le défaut de chargement en l.12.
- Hazard, Tides : **PRÊT À BRANCHER** derrière `hazards` ; `HazardController` (client) existe.
- Prison, Pvp : **PRÊT À BRANCHER** (appelants serveur non lus ; Pvp a le défaut l.5).
- RelicFlow : **PRÊT À BRANCHER** (aucun appelant trouvé par grep).
- RespawnPoint : **ANCIEN JEU SEUL** (registre), mais `RespawnService` est un `service()` lancé sans drapeau (`init.server.lua:288`) : **supposé à vérifier**.
- PoiPlan, PoiBuilder : **DÉPASSÉ** (ancien jeu). `PoiService` est lancé sans drapeau (`init.server.lua:248`) ; s'il dépend de ces modules, ce n'est pas prouvé ici.
- PoiExtra : **PRÊT À BRANCHER** (données `PoiExtraData` hors lot).
- SeasonEvents, Travel, WorldEventFlow : **PRÊT À BRANCHER** derrière `worldEvents`, `voyageLibre` (balade l.218 : allumé) pour Travel.
- WorldState : **PRÊT À BRANCHER** derrière `worldState` ; `chantiers` et `cityAttacks` en dépendent (l.82-84).
- Tests (12) : **SANS OBJET**.

## 4. Pour brancher (sans rien faire ici)

- Donjons : allumer `dungeons` (l.118) dans un profil, après avoir relu `DungeonService` (hors lot). Textes `Donjon` (`textes/Donjon`, hors lot). Fiches : `src/server/donjons/DungeonFiches.lua` (hors lot).
- Monture et planeur : champ de profil `mounts` à définir (l.73), puis allumer `mounts`. Données `data/MountData` (hors lot).
- Régions (chaleur, vent, marée, brume) : allumer `hazards` (l.81). `Wind` (hors lot) est requis par `Hazard.lua` l.9.
- Monde partagé : allumer `worldState` (l.82) avant `chantiers` (l.83) et `cityAttacks` (l.84). Les DataStores sont à confirmer (commentaire l.82).
- Évènements mondiaux : `worldEvents` (l.109). Le planning des boss est en dur dans `WorldEventFlow.lua:55-64`, « pas encore validé par le design » (l.52-53).
- Objets attendus dans la place : non vérifié, hors de la lecture de ces modules (les services le disent, non lus).

## 5. Pièges et bugs vus (fichier:ligne)

1. **`require` à chaîne sans garde Roblox** : `Mounts.lua:12` (`require("../data/MountData")`), `PoiBuilder.lua:6` (`require("./Seeded")`), `PoiExtra.lua:7`, `PoiPlan.lua:5`, `Prison.lua:5` (`require("./Crime")`), `Pvp.lua:5` (`require("./Region")`). Les autres modules écrivent `if game ~= nil then ... else ...`. Supposé : erreur à l'exécution dans Roblox ; à vérifier, car `Mounts` est appelé derrière un drapeau éteint.
2. **Contradiction de promesse** : `WorldState.lua:7` dit « un lot qui n'est pas passé est renvoyé tel quel : rien n'est perdu ». Or `flush` l.244-249 abandonne le lot en attente après 80 % de la rétention (compteur `droppedBatches`).
3. **Envoi bloqué si l'écriture échoue** : `WorldState.lua:268-271` pose `busy = true` puis appelle `store.update` sans `pcall`. Une erreur laisse `busy` vrai, et `flush` le refuse ensuite (l.241).
4. **Champ `playersMax` manquant** : `DungeonGen.lua:212-216` compare `def.playersMax > 5` après une garde sur `playersMin` seulement. Si `playersMax` est nil, erreur de comparaison au lieu d'un message (non testé, `tests/DungeonGen.spec.lua`).
5. **Départage sans les soutiens** : `DungeonLedger.lua:56-64` ne classe le « meilleur » que par dégâts. Si personne n'a frappé, le plus petit identifiant gagne l.61, même s'il n'a que soigné. Le commentaire l.51-52 parle du meilleur contributeur.
6. **Champ `owed` surchargé** : `Prison.lua:42` et `:51` (bounty gardée pour l'évasion), `:238` et `:247` (reste de peine). Le même champ a deux sens selon l'étape. À vérifier avec `Crime`.
7. **Salles d'énigme non remises** : `DungeonRun.lua:234` ne remet pas à zéro une salle à énigme après une défaite (`state.puzzle == nil` est exigé pour fermer). Intentionnel ? Non vérifié.
8. **Plan vide ou branche mal placée** : `DungeonRun.lua:122` (`rooms[first].status`) plante si `plan.path` est vide. `DungeonRooms.lua:142` (`path[math.min(branch.on, #path - 2)]`) donne nil si `branch.on < 1`.
9. **Balayage trop large** : `PoiPlan.lua:61-64` parcourt ±60 000 studs case par case, soit des dizaines de milliers de cases (`all`). Coût non mesuré.
10. **Date de mois non entier** : `SeasonEvents.lua:88` (`DAYS_IN_MONTH[month]` vaut nil pour 1,5). Données seulement.
11. **Boss en dur** : `WorldEventFlow.lua:55-64` (planning dans le code, pas dans un fichier de données, l.52-53).

## 6. Écarts avec le plan et le guide

- `PLAN_DIRECTEUR.md`, `08_PLAN.md` et `GUIDE_INTERFACES_ET_JEU.md` n'ont pas été lus (hors lot). Les commentaires citent « PD §14.2, §14.3, §13.4, §19, §24 » (`Pvp.lua:2`, `Prison.lua:2`, `DungeonRegles` l.336, `WorldState.lua:2`). Écart non prouvé.
- `WorldEventFlow.lua:52-53` : planning des boss non validé par le design. Écart avec le plan à trancher.
- `DeathService` et `death` sont allumés dans `val_daube` (`ServerConfig.lua:250`), alors que la mort des donjons dépend de `DungeonService` (drapeau éteint). À vérifier.

## 7. Non lu ou non vérifié

- Lu en entier : les 26 modules `src/shared/logic/` du lot et les 12 tests. Lecture par Read, pas de commande.
- Hors lot, cités mais non lus : `WorldBossSchedule`, `Crime`, `Bounty`, `Region`, `Wind`, `DungeonBoss`, `BossPhases`, `Telegraph`, `GameEventMap`, `Transaction`, `Chantier`, `CityAttack`, `ChestPlan`, `Seeded`, `DataSchema`, `DataHealth`, `Validators`, `LootShare`, `Reglages`, `Reapparition`, `CaveQuiRespire`, `DungeonData`, `SeasonEventData`, `MountData`, `HazardData`, `ArenaConfig`, `PoiExtraData`, `ConsumableData`, `MaterialData`, `Bestiary`, `CombatConfig`, `MonsterAIData`, `textes/Donjon`.
- Services serveur non lus : `DungeonService`, `DungeonLocalHost`, `DungeonFiches`, `MountService`, `HazardService`, `WorldStateService`, `WorldEventService`, `RespawnService`, `PoiService`, `DeathService`, `ChantierService`.
- `ServerConfig.lua` lu partiellement : l.9-29, 64-118, 205-260, 297-302 (grep sur les drapeaux et lecture du profil `balade` et `val_daube`). Profils `ancien` et les autres non lus.
- Non prouvé : qu'aucun autre fichier n'appelle `DangerZones` ou `DuelRules` (grep limité à `src/`, sans lecture des appelants).

SANS COMMANDE : aucune commande lancée. Journal non écrit (consigne).

<!-- FIN -->

