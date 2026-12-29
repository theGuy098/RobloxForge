# Fiche lot 10 : monstres et boss

Lecteur : agent lot 10. Date : 29 décembre 2026. Périmètre : 21 fichiers listés dans `docs/analyse/REGISTRE.csv` (lignes 227 à 247, lot « 10 monstres et boss »). La consigne parlait de « 10 » en tête de ligne : le registre écrit `10 monstres et boss`, donc la recherche a été faite sur `^10 `. Aucun test lancé, aucune commande. Liste lue dans le registre, pas recalculée par `registre.py`.

Légende : **vu** = lu dans le code (fichier:ligne). **supposé** = déduit, à vérifier en Studio.

## 1. Une ligne par fichier

### Client (6)
| Fichier | Ce qu'il fait (vu) | Appelé par (vu) | État |
|---|---|---|---|
| `src/client/controllers/BossTelegraphController.lua` | Dessine les zones d'annonce de boss (disques, anneaux, cônes, lignes) en Parts neutres au sol. Écoute les remotes `BossTelegraph` et `BossPhaseChanged` (l.330-331). Protégé par pcall. | `init.client.lua:233` via `startOptional("bossTelegraph")` | PRÊT, flag éteint (`bossTelegraph = false`, `ServerConfig.lua:70`) |
| `src/client/controllers/FauneAmbianceController.lua` | Faune d'ambiance du Val d'Aube, purement visuelle : cerfs, lapins, renards, poissons. Peuple autour du joueur (l.316-352), fuite, envol. Aucun appel serveur. | Aucun appel trouvé dans `init.client.lua` (grep). | DORMANT : aucun démarrage trouvé |
| `src/client/controllers/MonsterVisuals.lua` | Habille les Parts monstres du dossier `Greybox` avec un modèle clone, pose les animations (`RenderStepped`, l.581). Cache le Part pour le joueur (l.240). | `init.client.lua:154`, dans `PLAYER_CONTROLLERS` (`ServerConfig.lua:182`) | PRÊT, mais sans producteur, voir §3 |
| `src/client/controllers/monstres/Lecteur.lua` | Lit les attributs du Part (`AnimState`, `AttackKind`, `HitCount`, `Frozen`, `SpeedFactor`...) et choisit la pose en fondant d'une animation à l'autre. Ne touche aucune pièce. | `MonsterVisuals.lua:28` | PRÊT (module de logique) |
| `src/client/controllers/monstres/MonsterBuilder.lua` | Construit un monstre en Parts (8 silhouettes : bete, slime, carapace, golem, humanoide, serpent, spectre, volant) quand aucun modèle n'est importé. | `MonsterVisuals.lua:193` | PRÊT. Sert de repli |
| `src/client/ui/BossBar.lua` | Barre de vie du boss en haut de l'écran. Lit les attributs `Boss`, `Health`, `MaxHealth`, `DisplayName`, `Level` sur les Parts de `Greybox`. Pose `BossBarVisible` sur le joueur. | `init.client.lua:133` (`controller "BossBar"`), `ServerConfig.lua:176` | PRÊT. Dépend de `Greybox` peuplé, voir §3 |
| `src/client/ui/LootToast.lua` | Bandeau de butin. File de lignes (`LootReceived`, l.167), annonces via `LootToast.announce` (l.48). Utilisé aussi par le dialogue. | `init.client.lua:124`, `DialoguePanel.lua:14,424`, `ServerConfig.lua:173` | EN LIGNE (val_daube, balade non) |

### Serveur (4)
| Fichier | Ce qu'il fait (vu) | Appelé par (vu) | État |
|---|---|---|---|
| `src/server/services/BossPhaseService.lua` | Annonces de boss : changements de phase et télégraphes, sans dégât (l.3). Lit les boss de `Greybox` (l.134). | `init.server.lua:166`, flag `bossTelegraph` | PRÊT, flag éteint, absent de `val_daube` (`ServerConfig.lua:238-260`) |
| `src/server/services/LootService.lua` | Distribue écus, matériaux, équipements pour boss et coffres (`apply`, `monsterDrop`). | `ChestService.lua:22,111`, `GatherRegionService.lua:25`, `DungeonLocalHost.lua:1016` | ANCIEN JEU : `ChestService` n'est que dans un profil `ancien` (`ServerConfig.lua:275`) |
| `src/server/services/MonsterModelService.lua` | Charge à la demande les GLB de zone ou les fichiers découpés de quadrupèdes. | `init.server.lua:148`, flag `monsterModels` | PRÊT dans `val_daube` (`ServerConfig.lua:251`) |
| `src/server/services/MonsterService.lua` | Anime les monstres : boucle serveur unique, près des joueurs. 1217 lignes. | `DungeonLocalHost.lua:24, 161, 178, 185, 916, 1024, 1026` seulement | ANCIEN JEU : absent de `init.server.lua` et de `PLAYER_SERVICES` |
| `src/server/services/ReperesMonstresService.lua` | Pose les monstres d'une région d'après leurs repaires (graine). | aucun appel dans `init.server.lua` (grep) | DORMANT |

### Données (11)
| Fichier | Contenu (vu) | Consommateurs (vu) | État |
|---|---|---|---|
| `src/shared/data/Bestiary.lua` | Bestiaire de Valdrenne : zones, espèces, boss. 4352 lignes, lu en structure (en-tête et premières lignes seulement). | `MonsterVisuals.lua:16,38`, `MonsterBuilder` | EN LIGNE (lu par MonsterVisuals) |
| `src/shared/data/BossPhaseData.lua` | Phases des 12 boss : télégraphies, signatures. Données pures. | `BossPhaseService` (supposé) | PRÊT, inerte (flag éteint) |
| `src/shared/data/FauneModelIds.lua` | Liste d'identifiants de faune, généré par `tools/gen/gen_wildlife.py`. Ne pas éditer. | `FauneAmbianceController` (supposé) | DORMANT |
| `src/shared/data/FauneRegionData.lua` | Faune par région (Val d'Aube) : espèces, config (`maxAlive`, `radius`, `despawn`). | `FauneAmbianceController.lua:19,52` | DORMANT |
| `src/shared/data/LootTuning.lua` | Réglage du butin, généré par `tools/lune/gen_loot_tuning`. Ne pas éditer. | non lu (supposé : `LootService`) | ANCIEN JEU |
| `src/shared/data/MonsterAIData.lua` | Distances (studs) et durées (secondes) du comportement monstre. | non lu | PRÊT (val_daube) |
| `src/shared/data/MonsterModelIds.lua` | Table d'identifiants de modèles, générée par `tools/monstres/gen_model_ids.py`. 789 lignes. | non lu | PRÊT (val_daube) |
| `src/shared/data/MonsterModelIdsV2.lua` | Identifiants des gabarits V2, générés par `art/blender/monstres_v2/generer_donnees.py`. 862 lignes. | non lu | DORMANT |
| `src/shared/data/ReperesMonstresData.lua` | Repaires par région. | `ReperesMonstresService` (supposé) | ANCIEN JEU |

Fichiers restants à lire : voir §7.

## 2. Comment ça marche ensemble (vu)
1. Le serveur pose des Parts dans `Workspace.Greybox`, avec les attributs `Species`, `Boss`, `Health`, `MaxHealth` (WorldService l.201, 246-252, 369, 386 ; `DungeonLocalHost.lua` l.805 renvoie vers BossPhaseService).
2. Le client `MonsterVisuals.step` (l.493) cherche ces Parts toutes les `Performance.recherche` secondes (`scan`, l.275), crée un clone (`create`, l.159) et met à jour la pose (`animer`, l.355).
3. `BossBar` (Heartbeat, l.92) cherche le boss proche ou blessé, affiche sa vie.
4. Les annonces de boss passent par `BossPhaseService` → remote `BossTelegraph` → `BossTelegraphController.onTelegraph` (l.285) : zones posées au sol, retirées à la fin du préavis.
5. Le butin : `LootService.apply` → remote `LootReceived` → `LootToast` (l.167-188).

**Point clé, vu :** dans le profil `val_daube`, aucun service ne figure dans `PLAYER_SERVICES` pour poser `Species` / `Boss` sur `Greybox` (`WorldService`, `MonsterService`, `BossPhaseService`, `LootService` absents de `ServerConfig.lua:154-168`). Le client attend donc des Parts qui ne sont pas créés par le profil. Supposé : la place contient peut-être des Parts `Greybox` posés à la main ; à vérifier en Studio.

## 3. État de chaque système (un mot)
- Visuels de monstre (`MonsterVisuals` + `monstres/`) : **PRÊT À BRANCHER**. Dans `val_daube` mais aucun producteur d'attributs `AnimState`/`Species` vu dans le profil.
- Barre de boss (`BossBar`) : **PRÊT À BRANCHER**. Dépend des Parts boss dans `Greybox`.
- Annonces et télégraphes (`BossPhaseService` + `BossTelegraphController`) : **PRÊT À BRANCHER**, flag `bossTelegraph` éteint, absent de `val_daube`.
- Butin (`LootService`, `LootToast`) : `LootToast` **EN LIGNE** ; `LootService` **ANCIEN JEU** (seulement via `ChestService` dans le profil `ancien`).
- Animation serveur des monstres (`MonsterService`) : **DÉPASSÉ / ANCIEN JEU**. Non démarré par `init.server.lua`. Utilisé seulement par `DungeonLocalHost` (donjons, flag `dungeons` éteint, `ServerConfig.lua:118`).
- Faune d'ambiance (`FauneAmbianceController`) : **DORMANT**. Aucun démarrage trouvé. Données OK.
- Repaires (`ReperesMonstresService`) : **DORMANT**.
- Modèles à la demande (`MonsterModelService`) : **PRÊT À BRANCHER**, flag `monsterModels` allumé dans `val_daube` (`ServerConfig.lua:251`).

## 4. Pour brancher
- Drapeaux : `bossTelegraph` (`ServerConfig.lua:70`), `monsterModels` (`:77`, déjà dans `val_daube`), `dungeons` (`:118`).
- Ajouter `WorldService` ou équivalent et `BossPhaseService` dans `PLAYER_SERVICES` si on veut des boss en jeu (décision à prendre, pas faite).
- Remotes attendus : `BossTelegraph`, `BossPhaseChanged`, `LootReceived`.
- Attributs Part attendus : `Species`, `Boss`, `Health`, `MaxHealth`, `AnimState`, `AttackKind`, `AttackCount`, `AttackStart`, `AttackPrepare`, `AttackDuration`, `AttackCancel`, `HitCount`, `Frozen`, `SpeedFactor`, `DisplayName`, `Level`, `EchelleBoss`, `Alerte`, `VariantOf`, `VariantScale`.
- Dossier client attendu : `ReplicatedStorage.MonsterVisuals` (modèles par identifiant d'espèce). Dossier `Workspace.Greybox`.
- Objets dans la place : `Greybox` (monstres posés par le serveur), `BossTelegraphs` (créé par le code), `MonsterVisuals` (créé par le code, `MonsterVisuals.lua:574-578`).

## 5. Pièges et bugs vus (fichier:ligne)
1. **Templates figés au chargement** : `MonsterVisuals.lua:33-34` capture `ReplicatedStorage.MonsterVisuals` (ou un dossier vide) à l'exécution du module. Si le dossier est créé après, `Templates` reste vide et tous les monstres passent en repli `MonsterBuilder`. Supposé : sans effet si le dossier existe avant le `require`. À vérifier.
2. **Même souci dans la faune** : `FauneAmbianceController.lua:102` cherche le dossier à chaque appel (correct), mais le commentaire d'en-tête (l.6) dit « rigs déjà refaits » : rien ne le prouve dans le lot.
3. **Commentaire mal placé** : `MonsterVisuals.lua:339-340` documente `animer` ; le commentaire est collé à `sousLEau` (l.341). Lisibilité seulement.
4. **Boucle de barre de boss coûteuse** : `BossBar.lua:92-108` parcourt tout `Greybox` à chaque image (`findBoss`, l.19-45). Connexion Heartbeat jamais déconnectée (l.92). Coût à mesurer sur téléphone.
5. **`MonsterVisuals` cache le Part pour le joueur** (l.240-245) mais garde les étiquettes : OK. Si le Part disparaît sans `anchor.Parent == nil`, le visuel reste jusqu'à `retirer` (l.519-521). Supposé : pas de fuite grave.
6. **Télégraphes sans annulation client** : `BossTelegraphController.lua:279-281` retire le dossier après un délai fixe. Le changement de phase (l.305-319) les retire bien. Pas de bug vu.
7. **Ordre de démarrage de faune** : `FauneAmbianceController.start` (l.316) n'est jamais appelé dans `init.client.lua` (grep). Module mort ou démarrage ailleurs : non vérifié hors lot.
8. **Ligne 252 de `FauneAmbianceController`** : `h :: number` peut être nil si la branche n'est pas poisson et que `h` est nil. La garde (l.250) l'exclut. Pas de bug.

## 6. Écarts avec le plan directeur et avec `GUIDE_INTERFACES_ET_JEU.md`
- Non lu dans ce lot : `GUIDE_INTERFACES_ET_JEU.md`, plan directeur. Pas de comparaison faite.
- `.claude/reprise/10_SEUIL_DE_QUALITE.md` §5 : 127 nouveaux monstres d'Atelier « ne pas retoucher » ; la fiche n'a pas vérifié ce point dans le code.

## 6 bis. Ajouts après lecture complète (vu)
- **MonsterService.lua (1217 l., lu en entier)** : `hourNow` est mis à jour à chaque pas (l.1045, `currentHour()`), donc pas de bug d'heure. Le démarrage parcourt `Workspace:GetDescendants()` une fois (l.1207). `part:GetAttribute("Flying")` (l.928) renvoie aux oiseaux de WorldService, qui n'est dans aucun profil (`ServerConfig.lua` ne le cite pas). `CombatService.skills.speedMultiplier` (l.952) : non vérifié dans CombatService (hors lot).
- **MonsterModelService.lua** : `definirActivite` (l.324) n'a **aucun appelant** dans `src/` (grep). Le service est donc démarré par le flag `monsterModels` (allumé dans `val_daube`, `ServerConfig.lua:251`), mais ne charge rien : il attend une activité qui n'arrive jamais. **DORMANT dans les faits.**
- **ReperesMonstresService.lua:443-519** : `start` ajoute les monstres à `monsters` (l.494) et à `MonsterService.register` ; `stop` (l.517-519) ne vide ni `monsters`, ni le dossier `MonstresVal`, ni les listes de MonsterService. Un second `start` après `stop` doublerait les monstres. Pas démarré par `init.server.lua` (grep) : sans effet aujourd'hui.
- **BossPhaseData.lua et seuil de qualité** : cinq boss de `BossPhaseData.lua` sont des espèces que `.claude/reprise/10_SEUIL_DE_QUALITE.md:61` liste comme **sans remplaçant** : `contremaitre_de_fer` (l.256), `statue_veilleuse` (l.385), `wyrm_de_la_faille` (l.337), `cendrier_premier` (l.322), `souvenir_du_premier_forgeron` (l.407). L'add `cerf_spectre` (l.212) est dans la même liste. Conflit à signaler au pilote, pas une erreur de code.
- **MonsterAIData.lua:62-66** : `campDamageFactor` utilise les clés `monster_gelatin`, `monster_crab`, `monster_wolf`, alors que le bestiaire utilise `gelatin` (Bestiary.lua:32) et `crabe_de_roche`. Supposé : clé morte, à vérifier dans `MonsterAI.lua` (hors lot).
- **LootTuning.lua:8-17** : tous les `tierMultipliers` valent 1.00, donc la correction ne change rien. La porte `LootTuningGate` (LootService.lua:203) est lue au tirage (l.38-43).
- **LootService.lua:57** : appel `ProgressionService.grant(player, 0, reward.ecus)`. La signature de `grant` n'a pas été vérifiée dans le lot 03 (`ProgressionService.lua:123`) : à confirmer.
- **ReperesMonstresData.lua (346 l., lu en entier)** : 8 espèces pour `val_d_aube` (l.110-342), toutes dans `regions.val_d_aube.especes` (l.95-104). Aucune espèce absente de la liste. Les données sont dans l'état attendu ; le consommateur `MonsterService.lua:216` les lit, mais `MonsterService` n'est démarré par aucun profil.
- **MonsterModelIds.lua (789 l.)** : généré (en-tête l.2-ish). Lu par grep seulement : une table `zones` d'`assetId` et de liste `monsters` (l.11-15), chargée par `MonsterModelLoader.lua`. Pas de lecture ligne à ligne.
- **MonsterModelIdsV2.lua (862 l.)** : généré. Lu par grep seulement : des `lots` contenant des `especes` (l.28-167). Pas de lecture ligne à ligne.
- **Bestiary.lua (4352 l.)** : lu en structure (l.1-60 et comptage). Les zones (`zone_rives` l.24) et les espèces (`gelatin` l.32) sont confirmées. Le reste est à lire ou à vérifier avec `Spawning.lua`.
- **Client, rappel** : `MonsterVisuals.lua:33-34` capture `Templates` au chargement du module (confirmé). `FauneAmbianceController.start` n'est appelé par aucun fichier de `src/` (grep `FauneAmbianceController` : seulement le module lui-même).

## 7. Non lu en entier ou non lu
- **Lus en entier (vus)** : BossTelegraphController, FauneAmbianceController, MonsterVisuals, monstres/Lecteur, monstres/MonsterBuilder, BossBar, LootToast.
- **Lus en entier (ajout, vus)** : BossPhaseService (360 l.), LootService (254 l.), MonsterModelService (373 l.), ReperesMonstresService (522 l.), BossPhaseData (458 l.), FauneRegionData (152 l.), FauneModelIds (59 l.), LootTuning (33 l.), MonsterAIData (70 l.).
- **Lus en entier (fin)** : MonsterService (1217 l.), ReperesMonstresData (346 l.).
- **Non lus ligne à ligne** : Bestiary (structure, l.1-60 seulement), MonsterModelIds (789 l., généré, grep seulement), MonsterModelIdsV2 (862 l., généré, grep seulement). Les 18 autres fichiers du lot sont lus en entier.
- Hors lot, cités : `ServerConfig.lua` (lu par zones), `init.client.lua` et `init.server.lua` (grep seulement), `WorldService.lua` (grep seulement), `DungeonLocalHost.lua` (grep seulement).
