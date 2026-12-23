# Cohérence des systèmes, des évènements et des textes (agent coherence_systemes, 22 décembre 2026)

Périmètre : la place locale (Anse-aux-Mouettes, Port-de-Mareval, Brèchemoulin, 10 camps, niveaux 1 à 30). Fichiers lus, Studio non utilisé. Ce qui n'est pas vérifié en jeu est marqué « non vérifié ».

## 0. Les trois constats les plus graves pour le joueur

1. **Récolte du monde local : matériaux de fin de jeu.** `GatherService` démarre sans condition. Son plan de points est tiré d'après les coordonnées du continent ; à celles de la place, la région est « antique_couronne » (niveaux 180+) pour les 311 points tirés dans le carré de 3072 studs. Un joueur de niveau 3 pouvait donc récolter du « bois de chêne ancestral ». **Corrigé** (voir §2).
2. **Tutoriel bloqué à l'étape « Ramasser un butin ».** Seuls les coffres émettaient `lootPicked`, et le monde local n'a aucun coffre (`ChestService` et `PoiService` placent les coffres d'après `ContinentData`). L'étape n'est pas facultative. **Corrigé** (voir §2).
3. **Les succès ne sont pas actifs.** `ServerConfig.features.rewards = false` : ni succès, ni réputation, ni récompense quotidienne ne tournent. Même activés, 31 des 38 métriques simples n'avaient aucun émetteur (28 après ce lot, voir §2), ainsi que 11 des 12 familles par boss et 11 des 12 familles par zone.
4. **Progression : aucun contenu entre les niveaux 10 et 20, ni après 24.** Voir §4.

## 1. Systèmes en double ou débranchés

Légende : actif = chargé par `init.server.lua` / `init.client.lua` avec drapeau allumé.

| Système | Ce que voit le joueur | État réel | Recommandation |
|---|---|---|---|
| Récolte : `WorldService.setupHarvest` (dossier `World.Ressources`, 3 sortes fixes : fer_brut, bois_cendre, herbe_pale, 2 par point) et `GatherService` (points procéduraux, matériau selon la région) | Deux sortes de points de récolte sur la même carte, avec invites différentes | Les deux actifs et émettent `resourceGathered`. Les quêtes locales (fer_brut x6, bois cendré, herbe pâle) dépendent de `WorldService`. `GatherService` donnait des matériaux d'une autre région | Garder les deux ; `GatherService` est maintenant ramené à la région de la ville voisine (fait). À terme : poser des points de récolte à la main dans la place et couper le plan continent |
| Fabrication : `CraftingService` (13 recettes `CraftRecipeData`, tag `Workstation`) et `ForgeService` (armes, forge libre, `RecipeData` : 12 recettes de niveau 1) ; `CookingData`/`Cooking`, `EnchantData`/`Enchanting`, `CraftRecipeCatalog`, `CraftingData` | Un établi (lingots, planches, potions) et une forge (armes, armures) : deux écrans distincts | Établi et forge actifs. Cuisine et enchantement : modules sans service, aucun appel | Cuisine/enchantement : retirer plus tard ou relier. Établi/forge : garder, ce sont deux métiers |
| Dialogues : `NpcService` + `NpcData.dialogue` + `NpcConversations` (bulles) et `DialogueService` + `DialogueTrees` | Le joueur voit les nœuds de `NpcData` ; les arbres de `DialogueTrees` (Halvard, Dagur, Lisk avec effets et conditions) ne s'affichent pas | `features.dialogue = false` : les 10 arbres sont inertes. Sept sur dix concernent des PNJ du continent absents de la place | Relier pour Halvard, Dagur, Lisk (les trois sont dans la place) ; retirer plus tard les sept autres de la place locale |
| Coffres : `ChestService`, `PoiService` | Aucun coffre dans la place (coordonnées du continent) ; succès « coffres » et tutoriel dépendaient d'eux | Actifs mais sans effet local | Relier : poser 6 à 10 coffres à la main près des camps, ou adapter `ChestPlan` à `WorldPlaces` |
| Montures : `MountService`, `MountData`, `Glider` ; PNJ palefrenier Rémy | Le palefrenier existe, aucune monture ne s'obtient | `features.mounts = false` | Garder éteint, ne pas promettre. Texte du palefrenier à surveiller |
| Mort : `DeathService`, `DeathFlow`, `DeathPenalty`, `Durability` | Mort sans pénalité ni durabilité | `features.death = false` (agent coherence_monde) | Hors périmètre |
| Échange : `TradeService`, `TradeController`, `TradeSession` | Aucun écran d'échange | Éteint, fonctions atomiques non écrites | Retirer plus tard ou finir |
| Succès et réputation : `RewardService`, `AchievementData` (294 succès), `ReputationData` | Aucun | Éteint ; personne n'appelle `addReputation` | Allumer `rewards` après contrôle Studio, puis relier la réputation |
| `shared/logic/Mastery`, `StoryChapters`, `StoryProgress` (chapitres 1 à 8, Brume-Noire à Antique Couronne) | Aucun | Aucun service, zones absentes de la place | Garder (continent), ne pas relier à la place |
| Modules sans aucun appelant (analyse des `require`, approximative) : `Auction`, `Guild`, `DuelRules`, `ArenaConfig`, `LockOn`, `LootShare`, `RelicFlow`/`RelicData`, `SinkCosts`/`SinkTuning`, `DungeonGen`/`DungeonData`, `SeasonEventData`, `LoreJournal`, `Funnel`, `ContextHelp`, `Vfx`, etc. (119 fichiers non atteints depuis les points d'entrée, dont beaucoup de données d'apparence chargées de façon dynamique) | Rien | Hors jeu | Ne rien supprimer ; lister dans le registre des modules en attente |

## 2. Évènements perdus

Méthode : pour chaque type d'objectif, étape de tutoriel et métrique de succès, recherche de l'émetteur serveur ou client. Le test `tests/CoherenceEvenements.spec.lua` (12 tests) garde l'ensemble. Avant correction : 1 passé, 8 échoués (voir journal) ; ensuite 12 sur 12.

Objectifs de l'intrigue : `talk` (NpcService), `reach` (QuestService.watchPlayer, réparé par « technique »), `kill` (WorldService vers GameEvents, zone par camp), `gather` (WorldService et GatherService), `craft` (CraftingService), `deliver` (QuestService.deliverIfDue), `level` (QuestService.watchPlayer) : tous émis.

Tutoriel : 13 déclencheurs fixes + `zoneEntered:brechemoulin`. Tous ont un émetteur ; un seul manquait.

| Trou | Correction |
|---|---|
| `lootPicked` n'existait que par les coffres, absents du monde local | Nouveau fait `lootCollected` (GameEventMap), émis par `LootService.apply` pour les sources monstre, gibier et boss. Les coffres et la récolte gardent leurs propres faits |
| Succès « Ascension » (`level_reached`) sans émetteur | `ProgressionService.grant` émet `levelGained` |
| « Client fidèle » (`shop_purchases`) | `ShopService` émet `shopPurchase` après un achat réussi |
| « Cuisine de route » (`consumables_crafted`) | `itemCrafted` porte `kind`, le plan ajoute la métrique pour les potions et plats |
| Succès de zone `zone_monsters_killed:zone_rives` et `zone_champs_de_sel` | Ajoutés au plan `monsterKilled` quand la zone est connue |
| Matériau de région incohérente (GatherService) | `LocalZones.regionAt`, utilisé par `GatherService` hors continent |

Encore sans émetteur (registre dans le test) : `deaths` (DeathService), `quests_done` et `main_quests_done` (QuestService, fichier du pilote), `damage_dealt`, `damage_taken`, `gold_earned`, `distance_walked`, `market_sales`, `class_chosen`, `weapons_owned`, `legendary_items`, `books_obtained`, `armor_pieces_worn`, `cities_allied`, `guild_joined`, `party_joined`, `intro_seen`, `parries`, `perfect_dodges`, `combo_hits`, `destiny_xp`, `species_seen`, `towns_visited`, `places_discovered`, `zones_discovered`, `poi_reached`, `skill_level_reached`, `forge_level_reached` ; toutes les familles `boss_*` sauf `boss_killed` et `zone_*` sauf `zone_monsters_killed`. Les plus faciles à relier ensuite : `class_chosen`, `market_sales`, `towns_visited` (watchPlayer, fichier du pilote), `forge_level_reached`.

Risque noté : `TutorialSignal` accepte un nom d'évènement quelconque du client (QuestService.onTutorialSignal). Les noms de l'intrigue sont refusés faute de charge utile, mais un client peut valider d'avance les étapes `attacked`, `dodged`, `potionUsed`... pour leur XP (525 XP au total). À restreindre à `cameraMoved`, `inventoryOpened`, `mapOpened` (fichier du pilote). Non vérifié en jeu : les noms de l'interface de la carte et de l'inventaire écoutés par `QuestController`.

## 3. Histoire et textes

Corrigés (français et anglais quand le texte existe en anglais) :

| Fichier | Avant | Après |
|---|---|---|
| `DialogueTrees.lua` (Dagur) | « cherche le sergent Ulric » (Ulric est un PNJ du continent, absent de la place) | « cherche le veilleur Hadrien » |
| `Strings.lua`/`StringsEn.lua` `npc_hello_brech_garde_a`, `conv_brech_forge_2_1`, `NpcHabitantsLocaux.lua` | Sergent Ulric / Sergeant Ulric | veilleur Hadrien / Watchman Hadrien |
| `MainQuestData.lua`, variante locale de `prologue_aureval` | Étiquette « archiviste de la guilde » alors que le PNJ est le greffier Osmer, et titre « La capitale des guildes » pour un port | Étiquette « Parler au greffier Osmer, aux Halles », titre « Les registres de la guilde » |
| `MainQuestData.lua`, variante locale de `prologue_lac` | « jusqu'aux ruines. Le rapport t'attend » (rien dans la place) ; « la capitale des guildes y tient ses registres » | « Les pêcheurs du port ont vu ce que tu as fait sur les Rives. La guilde attend ton compte rendu. » ; « la guilde y tient ses registres » |
| `TutorialData.lua` (étape carte) | « la carte de Valdrenne » | « la carte » (la carte affichée est « Rives de Mareval ») |

Directions vérifiées : Port-de-Mareval est à l'ouest-sud-ouest d'Anse, Brèchemoulin au nord (nord-nord-est, 24 degrés) : le texte d'introduction (« à l'ouest », « au nord-est ») et les consignes « vers le nord » sont acceptables.

À décider (non modifié, choix de nom) :
- **Grèves de Mareval / Rives de Mareval** : le bestiaire, les quêtes et 100 succès disent « Grèves de Mareval » ; la carte, la bible et la variante locale de `prologue_sylve` disent « Rives ». **Sillons de sel / Champs de Sel** : même écart (bestiaire et quêtes contre bible).
- **Textes de l'intrigue principale en français seulement** : `MainQuestData`, `DialogueTrees`, `TutorialData` n'ont pas de version anglaise. Un joueur anglophone voit des quêtes en français.
- Le capitaine Orsa Venn dit « Les autres continents attendront ton niveau » : promesse que le jeu ne peut pas tenir pour l'instant. À reformuler quand l'utilisateur décide.
- Les succès parlent du « continent » et de « Valdrenne » (ex. « Vaincre des monstres sur tout le continent ») : vrai pour le continent, faux dans la place ; 7 zones de succès visent des régions absentes.
- « Avant l'Éclat » / « jusqu'à l'Éclat » (quêtes de Brèchemoulin et d'Anse) : « Éclat » désigne un serveur dans la bible, pas une date.
- Fil conducteur local : les huit quêtes finissent au niveau 24 sur « Va voir le forgeron Dagur ». Rien ne suit. Voir §4.

## 4. Progression, niveaux 1 à 30

Formules réelles : `Progression` et `ProgressionData` (xpRequired, monsterXp avec l'écart de niveau), `CampsSupplementaires` (niveaux de camp 1, 3, 5, 8, 12, 14, 21, 23, 25, 30), récompenses de `MainQuestData`, `SideQuestData`, `TutorialData`. Hypothèses : 6 morts par minute (valeur de conception `monstersPerMinute`), le joueur chasse le plus haut camp de niveau au plus joueur + 4. Le temps de combat réel n'est pas mesuré (non vérifié).

XP à gagner : niveau 1 à 10 = 6 493 ; 10 à 20 = 16 224 ; 20 à 30 = 29 930 ; total 1 à 30 = 52 647 (environ 486 minutes à la cadence de conception).

| Palier entre deux quêtes principales | XP requise | XP de la quête précédente | Morts nécessaires | Temps (6 morts/min) |
|---|---|---|---|---|
| Niveau 1 vers 2 | 440 | 100 | 29 à 37 | 5 à 6 min |
| 2 vers 4 | 1 067 | 180 | 79 à 94 | 13 à 16 min |
| 4 vers 7 | 2 129 | 260 | 138 à 157 | 23 à 26 min |
| 7 vers 10 | 2 857 | 400 | 150 à 181 | 25 à 30 min |
| **10 vers 20** | **16 224** | 600 | **811 à 843** | **environ 2 h 15** |
| 20 vers 22 | 4 743 | 1 200 | 132 à 180 | 22 à 30 min |
| 22 vers 24 | 5 327 | 1 600 | 142 à 202 | 24 à 34 min |
| 24 vers 30 (aucune quête principale) | 20 569 | 2 400 | environ 950 | environ 2 h 40 |

Autres chiffres : les quêtes principales donnent 6 740 XP (13 % du total), les 12 quêtes secondaires locales 2 760 XP, le tutoriel 525 XP.

Où le joueur n'a « pas de quoi monter » :
1. **Niveaux 10 à 20** : plus de quête principale, plus de quête secondaire (la plus haute est de niveau 3), un seul camp (niveau 14, camp 12 ensuite). Deux heures de chasse sans objectif ni récompense narrative.
2. **Camps** : l'écart 14 vers 21 : aucun camp de niveau 15 à 20. L'écart de niveau (10 niveaux sans pénalité) garde l'XP acceptable, mais la difficulté saute de 7 niveaux d'un coup.
3. **Après le niveau 24** : l'histoire locale s'arrête ; seuls les camps 25 et 30 (Vieux Crabe-Roi) restent.
4. **Équipement forgeable** : 12 recettes, toutes de niveau 1 avec matériau de niveau 10 : niveau d'objet 7 (forge niveau 1), 10 (forge 10), 13 (forge 20), 16 (forge 30). Au niveau 30 un joueur forge au mieux des armes de niveau 16 ; l'écart avec le niveau du joueur se creuse dès le niveau 17. Les matériaux de la place (monstres jusqu'au niveau 25 : paliers de matériau 1 à 2, au-delà 1 à 4) ne permettent pas mieux avec la forge libre.

Propositions (aucun équilibrage modifié) :
- Ajouter trois camps de niveaux 16, 18 et 20 et quatre quêtes secondaires de niveaux 10 à 20 (une par ville plus une de relais) ; 2 000 XP au total couvrent 12 % de l'écart.
- Ajouter une quête principale locale entre les niveaux 12 et 16 (entre `prologue_sylve` niveau 10 et `prologue_sillons` niveau 20) pour casser les deux heures sans objectif ; donner à `prologue_sylve` environ 1 500 XP.
- Après `prologue_aureval` (niveau 24), une quête finale locale au niveau 28 qui mène au Vieux Crabe-Roi (camp 30) : le boss devient le but de l'histoire.
- Faire monter le `materialLevel` des recettes avec le niveau (10, 15, 20, 25) ou ajouter des recettes de niveau 10 et 20, ou laisser les boutiques (`dropLevel`) et le butin du boss porter l'équipement après le niveau 17.

## 5. Contrôles

- `stylua --check` : aucun fichier modifié ne diffère.
- `selene` : 0 erreur ; 1 avertissement déjà présent (`ForgeService` inutilisé dans `GatherService`).
- Tests Lune ciblés : CoherenceEvenements 12/12, GameEventMap 32/32, QuetesLocales 37/37, MainQuest, Dialogue (110), NpcLocal, Tutor (71), Consistency, Locale, Quest (190), Achiev, Progression, Shop, Loot (148), Gather : tous au vert.
- Types : `bash tools/types_fichiers.sh` sur les fichiers `src/` modifiés : aucune erreur nouvelle (seul l'import inutilisé déjà présent).
- Non vérifié : rien n'a été lancé en jeu ; l'effet de `regionAt` sur la place réelle (placement des 311 points), l'émission de `lootCollected` par un monstre réel, et `features.rewards` éteint donc aucun succès visible.


## 6. Phase 2 : fil conducteur du niveau 1 au niveau 30 (place locale)

Intrigue principale locale (13 quetes, niveaux 1, 2, 4, 7, 10, 13, 16, 20, 22, 24, 26, 28, 30, jamais plus de 4 niveaux d'ecart) :
- `MainQuestData.localInsertions` : `rives_marcheurs` (13) et `rives_cloche` (16) apres `prologue_sylve` ; `rives_commande` (26),
  `rives_conseil` (28) et `rives_crabe_roi` (30, abattre le Vieux Crabe-Roi puis rendre compte a Halvard) apres `prologue_aureval`.
  Le continent n'est pas touche (`forWorld(true)` renvoie les 8 quetes d'origine). Ids, ordre et recompenses d'origine inchanges ;
  seul `prev` de `prologue_sillons` change dans la place. Fin d'acte : la cloche du premier ferry, portee en couronne par le Crabe-Roi,
  rappelle les noyes ; sa marque de forge renvoie vers Auréval (suite sur le continent).
- Migration : `MainQuest.reconcile` (appele par `QuestFlow.mainFromSaved`). Un joueur a l'entree d'une quete dont une precedente
  manque revient a la premiere manquante ; un joueur qui avait fini toute la chaine reprend a la suite de sa derniere quete faite ;
  un joueur en cours de quete n'est jamais deplace ; `done` n'est jamais modifie. Tests : MainQuest.spec et QuetesLocales.spec.
- `MainQuest.validate` accepte un boss comme cible `kill` (catalogue `bosses`) ; `QuestGuide.lairOf` et `mainTarget` repèrent son repaire.
- Recit : le donneur de la quete principale en cours la raconte dans la fenetre de dialogue (`NpcService.setStoryProvider`,
  `DialoguePanel`). Jusque-la les repliques des quetes principales n'etaient affichees nulle part.

Quetes secondaires : 13 nouvelles (niveaux 5 a 27, 5 chasses, 5 recoltes, 2 messages, 3 lieux) et 9 "avis de recherche" donnes par
Maitre Halvard (un par creature rare : martre des dunes, ptero, corbeau de jade, golem d'azurite, loup de cristal, ours de lune,
smilodon, rhinoceros corne-d'or, cerf celeste), proposes un a la fois (`after`). Champs `hunt` et `after` dans SideQuestData.
Comptage par espece : `SideQuests.recordKill(state, niveau, espece)`, espece transmise par `ProgressionService.rewardKill(..., species)`
depuis `WorldService.kill` (`monster.vfxId`) jusqu'a `NpcService.onKill`. Recompenses calquees sur les quetes existantes
(chasse ~10 XP x nombre x niveau, recolte nombre x (20 + 4 x niveau), avis 70 x niveau + 150).

Succes lies : `questCompleted` (kind side -> `quests_done` et `zone_quests_done`, kind main -> `main_quests_done`) emis par NpcService
au rendu et par QuestService a chaque etape passee a "faite" ; `townVisited` -> `towns_visited` emis a la premiere decouverte d'un lieu.

Textes : 22 quetes x 3 textes et 13 quetes principales (titre, repliques, libelles) en FR et EN, plus `quest_label_hunt`,
`quest_objective_hunt`, `npc_err_requires_previous`. Les titres de l'intrigue passent par `titleKey` (journal) ; libelles d'objectif,
messages de QuestFlow et repliques du tracker restent en francais cote serveur (voir manques).

### Avant d'activer `features.rewards`
- Metriques toujours sans emetteur (registre `NOT_WIRED` de CoherenceEvenements) : deaths, damage_dealt, damage_taken, gold_earned,
  distance_walked, market_sales, class_chosen, weapons_owned, legendary_items, books_obtained, armor_pieces_worn, cities_allied,
  guild_joined, party_joined, intro_seen, parries, perfect_dodges, combo_hits, destiny_xp, species_seen, places_discovered,
  zones_discovered, poi_reached, skill_level_reached, forge_level_reached.
- `towns_visited` n'est pas retroactif (un joueur deja arrive partout part de zero) ; la place n'a que 3 villes, les paliers 6 et 14 sont
  inatteignables ; les succes de zones du continent aussi.
- Mastery, StoryChapters et StoryProgress n'ont toujours aucun service.
- Rien n'a ete teste en Studio : repaires des rares (script 21_creatures_rares a executer dans la place), dialogue du recit, ecrans de succes.
- Libelles d'objectif et messages d'intrigue : labelKey a ajouter dans QuestFlow, QuestJournal et QuestViewModel (hors perimetre).
- Journal : 13 quetes principales + 34 secondaires locales = 47 lignes sur 50 au maximum ; peu de marge si on ajoute des quetes.
