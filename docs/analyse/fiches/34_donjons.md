# Fiche lot 34 : donjons et monde vivant

Date : 29 décembre 2026. Périmètre : les 13 fichiers que `docs/analyse/REGISTRE.csv` range dans le lot 34 (lignes 956 à 968, filtre `^"?34 `). **Les 13 sont des tests** sous `tests/`. Tous ont été lus en entier. Aucun système de donjon n'est dans ce lot.

Légende : **vu** = lu dans le fichier (fichier:ligne) ; **supposé** = non prouvé. Aucune commande, aucun test exécuté : « le test passe » n'est **pas prouvé**. Les comptes de tests sont des comptes manuels de `it(`.

## 1. Une ligne par fichier

| Fichier | Ce qu'il vérifie (vu) | Module testé (chargé par `Loader.load`) | Tests (compte manuel) |
|---|---|---|---|
| `tests/Glider.spec.lua` | Planeur : conditions de déploiement (l.41-117), chute et vitesse (l.117-191), plafond +30 studs (l.193-208), atterrissage (l.210-260), déterminisme (l.262-318). Valeurs figées : `maxFallSpeed` 18 (l.314), `minHeight` 12 (l.316), `minAirSeconds` 0,4 (l.317). | `logic/Glider` | 33 |
| `tests/Hazard.spec.lua` | Marées `Tides` (l.99-130), vent `Wind` (l.132-171), dangers par région `Hazard` (l.173-290) : jauge 0-100, vase (l.237-245), traversée de 22 000 studs simulée (`walk`, l.36-96). | `data/HazardData`, `data/RegionMap`, `logic/Hazard`, `logic/Tides`, `logic/Wind`, `logic/Seeded`, `textes/Monde` | 14 |
| `tests/MountFlow.spec.lua` | Flux monture + planeur : invocation 2 s (l.59-75), annulation si coup ou combat (l.77-95), cadence (l.134-144), descente, mort, téléportation (l.154-192), endurance, planeur (l.229-314). | `logic/MountFlow`, `data/MountData`, `logic/Glider` | 34 |
| `tests/Mounts.spec.lua` | Montures : données, au moins 8 montures, multiplicateur 1,5 à 2,4 (l.26-69), possession et refus (l.71-155), vitesse selon le terrain (l.157-213), endurance du galop (l.215-276), invocation (l.278-320), plafond anti-triche (l.322-342). | `logic/Mounts`, `data/MountData` | 40 |
| `tests/PoiExtra.spec.lua` | Points d'intérêt supplémentaires : données (l.23-53), placement déterministe avec espacement (l.55-138), détection d'incohérences `PoiExtra.problems` (l.141-154). | `logic/PoiExtra`, `data/PoiExtraData`, `data/PoiData`, `data/ContinentData`, `data/MaterialData` | 18 |
| `tests/PoiPlan.spec.lua` | Répartition des lieux par type (grotte, bosquet, forteresse, ruines), plus de 300 lieux (l.21-26), déterminisme (l.28-31), hors villes à 100 studs et routes à 140 (l.33-38). | `logic/ChestPlan`, `logic/PoiPlan`, `data/ChestData`, `data/ContinentData`, `data/PoiData` | 3 |
| `tests/Prison.spec.lua` | Prison : 34 cellules (l.30-39), peine bornée 180 à 900 (l.40-47), enfermement (l.48-59), libération au temps de jeu (l.60-74), travaux (l.75-93), cellules (l.94-102), évasion à deux (l.103-123), reprise (l.124-133), évadé (l.134-143), état de crime (l.144-148). | `logic/Prison`, `logic/Crime`, `data/PrisonData` | 11 |
| `tests/Pvp.spec.lua` | Qui peut frapper qui : zones `sure`, `gardee`, `sauvage` (l.37-49), refus (l.52-141) : lieu sûr, niveau 5 (l.72-78), groupe et guilde (l.79-89), 60 s d'arrivée (l.90-97), légitime défense (l.101-120), duel (l.121-129). | `logic/Pvp`, `data/PvpData` | 13 |
| `tests/RelicFlow.spec.lua` | Reliques : 24 reliques, six par emplacement sur quatre emplacements (l.29-37, l.145-157), identifiants, effets bornés (l.74-89), équiper et retirer (l.103-189), cycles « new game plus » et multiplicateurs (l.191-250), effets cumulés (l.252-268), sauvegarde texte `c<cycle>:<ids>` (l.270-323). | `logic/RelicFlow`, `data/RelicData` | 44 |
| `tests/RespawnPoint.spec.lua` | Réapparition : Anse-aux-Mouettes par défaut (l.20-23), dernière ville visitée (l.26-64), champ `lastPlace` du profil (l.68-107). | `logic/RespawnPoint`, `logic/WorldPlaces`, `logic/DataSchema`, `logic/DataHealth`, `data/PlayerDefaults` | 10 |
| `tests/SeasonEvents.spec.lua` | Calendrier des saisons : validation (l.32-33), dates et bissextiles (l.64-93), événements actifs (l.96-137), prochains (l.146-184), bonus plafonnés à +40 % cumulés (l.186-232), validation d'un événement (l.234-280). | `logic/SeasonEvents`, `data/SeasonEventData` | 35 |
| `tests/WorldEventFlow.spec.lua` | Boss mondial : pré-alerte 10 min (l.49-54), alerte 1 min (l.61-65), apparition 15 min (l.73-84), mort de boss (l.86-100, l.259-295), saisons (l.156-206), horloge UTC et empreinte (l.208-319). | `logic/WorldEventFlow`, `logic/WorldBossSchedule`, `logic/SeasonEvents` | 35 |
| `tests/WorldState.spec.lua` | État commun : lot appliqué une fois (l.63-80), ajouts abîmés (l.82-97), panne et envoi différé (l.99-119), réponse perdue (l.121-138), lot trop vieux (l.140-157), simulation 50 serveurs et 1 800 pas (l.159-238), budgets DataStore et MemoryStore (l.240-261). | `logic/WorldState`, `logic/Seeded` | 7 |

Total manuel : **297 tests** dans le lot (33 + 14 + 34 + 40 + 18 + 3 + 11 + 13 + 44 + 10 + 35 + 35 + 7).

## 2. Comment ça marche ensemble (vu dans les tests, supposé pour le reste)

- Aucun test ne touche à un Remote, à un service, ni à la sauvegarde réelle. Seul `Hazard.spec.lua:13` appelle `GetService`, pour `textes/Monde`.
- Monture : `MountFlow.spec.lua:5-7` charge `MountData` et `Glider` ; il relit `Glider.CONFIG` (l.267-268). Le lien entre `MountFlow` et `Mounts` est **supposé**.
- Dangers : `Hazard.spec.lua` vérifie que chaque message existe en français et en anglais (l.88), et que chaque région a sa règle sauf le Val d'Aube (l.174-191).
- Prison : `Prison.spec.lua` enchaîne `jail` → `tick` → `escapeStep` → `escaped`, et `Crime.read` pour l'état (l.145).
- Sauvegarde : `RelicFlow.spec.lua:270-323` relit et refuse les textes corrompus ; `RespawnPoint.spec.lua:86-96` valide le champ `lastPlace` de `DataSchema`.
- État commun : `WorldState.spec.lua:159-238` simule 50 serveurs avec pannes et messages perdus, et vérifie le total exact.

## 3. État (vu : `init.server.lua` et `init.client.lua`, par grep)

Le grep porte sur les noms des modules. Il ne dit pas si le drapeau de démarrage est actif : les lignes utilisent `startFeature` ou `startOptional` (drapeaux non vérifiés).

| Système (module testé) | Démarrage vu | État |
|---|---|---|
| Montures `Mounts`, `MountFlow` | `init.server.lua:127-128` (`MountService`) ; `init.client.lua:248-249` (`MountController`) | EN LIGNE côté serveur. Le planeur n'est pas vérifié côté client. |
| Dangers `Hazard`, `Tides`, `Wind` | `init.server.lua:181-182` (`HazardService`) ; `init.client.lua:269-270` (`HazardController`) | EN LIGNE (drapeau `hazards` non vérifié) |
| Boss mondial, saisons `WorldEventFlow`, `SeasonEvents` | `init.server.lua:169-170` (`WorldEventService`) ; `init.client.lua:301-305` | EN LIGNE (drapeau `worldEvents` non vérifié) |
| État commun `WorldState` | `init.server.lua:184-185` (`WorldStateService`) | EN LIGNE |
| Réapparition `RespawnPoint` | `init.server.lua:288-289` (`RespawnService`) | EN LIGNE |
| Points d'intérêt `PoiPlan`, `PoiExtra` | `init.server.lua:248-249` (`PoiService`) | EN LIGNE pour `PoiService`. `PoiPlan` et `PoiExtra` ne sont pas vus dans ce service (supposé). |
| Prison `Prison`, `Crime` | aucun nom trouvé dans `init.server.lua` ni `init.client.lua` | PRÊT À BRANCHER (supposé : pas démarré par `init`) |
| Duel et PvP `Pvp` | aucun service `Pvp` trouvé ; `src/shared/data/remotes/Pvp.lua` existe | PRÊT À BRANCHER (supposé) |
| Reliques `RelicFlow` | aucun nom trouvé dans `init` | PRÊT À BRANCHER (supposé) |

Glob (vu) : tous les modules testés existent dans `src/shared/logic/` (`Prison.lua`, `Pvp.lua`, `RelicFlow.lua`, `WorldState.lua`, `WorldEventFlow.lua`, `SeasonEvents.lua`, `RespawnPoint.lua`, `PoiPlan.lua`, `PoiExtra.lua`, `Mounts.lua`, `MountFlow.lua`, `Glider.lua`, `Hazard.lua`, `Tides.lua`, `Wind.lua`).

**Manque dans le lot** : `src/shared/logic/` contient aussi `DungeonGen.lua`, `DungeonRun.lua`, `DungeonBoss.lua`, `DungeonRooms.lua`, `DungeonRewards.lua`, `DungeonLedger.lua`, `DungeonProgress.lua`, `DungeonPuzzle.lua`, `DungeonBreath.lua` (vu, Glob). **Aucun test `Dungeon*.spec.lua` n'est dans le lot 34.** Le registre ne les relie pas à ce lot : à demander au pilote (probablement lots 32 ou 33).

## 4. Pour brancher

- **Prison** : un service serveur à créer ou à trouver (aucun vu). Le module est prêt côté logique. Données : `PrisonData` (34 cellules, l.30-39 du test).
- **Pvp** : pas de service serveur trouvé. Remotes déclarés dans `src/shared/data/remotes/Pvp.lua` (vu, non lu).
- **Reliques** : pas de service ni de contrôleur trouvé. Champ de sauvegarde implicite : texte `c<cycle>:<ids>` (`RelicFlow.spec.lua:271-275`), à confirmer dans le service.
- **Champ `lastPlace`** : validé par `DataSchema` (test l.86-96). Pas de drapeau.
- Aucune ligne de démarrage à ajouter pour les systèmes de la section 3 marqués EN LIGNE.

## 5. Pièges et bugs vus (fichier:ligne)

1. **Titre et assertion divergents** : `Prison.spec.lua:30` dit « au moins quinze cellules » ; `Prison.spec.lua:38` exige exactement `34`. Une cellule ajoutée casse le test sans raison de jeu.
2. **Clé inconnue plante la boucle** : `PoiPlan.spec.lua:14-17` initialise quatre types ; `counts[poi.kind] += 1` (l.16) plante sur un type inconnu (`nil + 1`). Risque réel si `PoiPlan` produit un nouveau type.
3. **Mutation globale sans protection** : `SeasonEvents.spec.lua:227` remplace `SeasonEventData.events` pendant le test, et `:229` le restaure. Pas de `pcall` : une erreur entre les deux laisse des données faussées pour les tests suivants.
4. **Faux magasin trop indulgent** : `WorldState.spec.lua:23-24` appelle `transform` deux fois (un essai « jeté », puis le bon). Si `WorldState` modifie l'argument de `transform`, ce faux peut masquer un double compte. **Supposé** : à vérifier dans `WorldState.lua`, non lu ici.
5. **Valeurs figées** : `Glider.spec.lua:314-317` (18, 12, 0,4) ; `Hazard.spec.lua:201-202` (200, 100) ; `RelicFlow.spec.lua:223-225` (1,6 et 1,45) ; `RelicFlow.spec.lua:255` (0,17) ; `WorldState.spec.lua:253-260` (30, 10, 20, 1120) ; `Prison.spec.lua:96` (« Isolement O1 »). Un réglage casse ces tests sans bug de jeu.
6. **Coordonnées en dur** : `Pvp.spec.lua:10-13` (Hautépine, rayon 1700 écrit dans le test). Si la carte bouge, le test ment.
7. **Dates fixes** : `SeasonEvents.spec.lua:98-184` et `WorldEventFlow.spec.lua:157-206` dépendent de dates 2026-2027 écrites en dur. Ces tests échoueront ou changeront de sens l'année suivante.
8. **Coût de simulation** : `Hazard.spec.lua:263-288` (20 traversées par règle, deux fois, plus une sans halte) et `WorldState.spec.lua:159-238` (1 800 pas × 50 serveurs). Coût CPU élevé, non mesuré.
9. **Risque de nil** : `RespawnPoint.spec.lua:15` prend `MAREVAL` par `WorldPlaces.byId`. Si l'identifiant n'existe pas, `MAREVAL.x` (l.41, l.46-54) plante. **Supposé** : l'identifiant existe.
10. **Recherche de collision à un seul résultat** : `PoiExtra.spec.lua:146-147` regarde `found[1]` seul. Si une autre règle sort en premier, le test échoue à tort. **Supposé**.

## 6. Écarts

- `docs/refonte/PLAN_DIRECTEUR.md` et `GUIDE_INTERFACES_ET_JEU.md` non ouverts (hors lot). Aucun écart prouvé.
- Les tests ne prouvent rien sur les donjons : le lot ne contient aucun test de donjon. Les modules `Dungeon*` existent dans `src/shared/logic/` (Glob) sans test dans ce lot.

## 7. Non lu ou non vérifié

- **Lus en entier** : les 13 fichiers du lot 34.
- **Non lus** (hors lot) : `logic/Glider`, `Hazard`, `Tides`, `Wind`, `Seeded`, `MountFlow`, `Mounts`, `PoiExtra`, `PoiPlan`, `ChestPlan`, `Prison`, `Crime`, `Pvp`, `RelicFlow`, `RespawnPoint`, `WorldPlaces`, `DataSchema`, `DataHealth`, `WorldEventFlow`, `WorldBossSchedule`, `SeasonEvents`, `WorldState` ; `data/HazardData`, `RegionMap`, `MountData`, `PoiExtraData`, `PoiData`, `ContinentData`, `MaterialData`, `ChestData`, `PrisonData`, `PvpData`, `RelicData`, `PlayerDefaults`, `SeasonEventData`.
- **Non lus** : `src/server/services/` (`WorldStateService`, `WorldEventService`, `HazardService`, `MountService`, `RespawnService`, `PoiService`, `ChantierService`), contrôleurs client (`MountController`, `HazardController`, `WorldEventController`), `ServerConfig` (drapeaux `hazards`, `worldEvents`, `mounts`).
- **Non prouvé** : que les 297 tests passent ; que les systèmes marqués « PRÊT À BRANCHER » ne sont démarrés par aucun autre module ; le lien `MountFlow` ↔ `Mounts`.
