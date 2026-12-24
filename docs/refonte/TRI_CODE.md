# Tri du code : ce qui part dans la place, ce qui reste

Écrit par `python tools/demarrage/tri.py` : à relancer, pas à modifier à la main. **Rien n'est supprimé du dépôt.**
Un module part seulement si un des deux init en a besoin pour le profil choisi (`ServerConfig.profiles`) ; le reste
n'est jamais envoyé. Le nouveau monde allume une fonction en ajoutant son drapeau ou son service au profil.

- Part dans la place : **507** modules (173 pour `balade`, 506 pour `val_daube`).
- En réserve : **270**. Remplacés : **18**.
- L'ancien monde démarre uniquement par `src/server/AncienMonde.lua` (profil `ancien`), qui refuse la place Orrevane.
- Ancien profil gardé pour la version 251 : 526 modules.

## Part dans la place

### Balade et val_daube

| Dossier | Modules |
|---|---|
| `client` | init.client |
| `client/controllers` | AtmosphereController, AudioMixController, BridgeAnimator, DiagnosticController, EauController, ExplorationController, ForestGlowsController, LanguageController, LightQualityController, LightShaftsController, MapAnimController, MovementController, NightLightsController, PerfMonitor, QualityController, QualitySafe, RemoteClient, VegetationController, VentController, VfxPool |
| `client/ui` | DiagnosticOverlay, Fissure, GlyphView, Glyphs, LivingGold, MarkMenu, PageManager, Palette, PressFeedback, RadialMenuView, SettingsScreen, Texte, Theme, TouchMode |
| `server` | init.server |
| `server/remotes` | RemoteService |
| `server/services` | AntiCheatService, AuditLog, ErrorTelemetryService |
| `shared/data` | AccessibilityData, AdminConfig, AmbientParticlesData, Bestiary, BuildingKit, CinematicData, ClassData, ConsumableCatalog, ConsumableData, ContinentData, CraftRecipeCatalog, CraftRecipeData, DialogueTrees, EauData, ForestGlowsData, LightShaftsData, LightingData, LightingMoodsData, LocalWorldData, MarketStringsEn, MaterialCatalog, MaterialData, MaterialDropRows, MaterialDropTable, MaterialDrops, MaterialRecipes, MaterialStats, MaterialStats1, MaterialStats2, MountData, MusicData, NightLightsData, NpcData, NpcHabitantsLocaux, NpcLines, PlateauData, PlayerDefaults, ProgressionData, QualityPresets, RecipeData, RemoteDefinitions, RemoteDefinitionsExtra, ReputationData, ServerConfig, SideQuestData, SkillData, SocialConfig, Strings, StringsEn, StringsExtra, VegetationData, VfxTextures, WeaponCatalog, WeatherData |
| `shared/data/combat` | Rig, Themes |
| `shared/data/remotes` | Admin, Atelier, BossPhases, Chantier, Cinematics, Crime, Death, Dialogue, Donjon, Gestes, Hazard, House, Leaderboards, LiveOps, Monde, Mounts, Pvp, Quests, Rewards, Skins, Social, Story, Trade, Training, WorldEvents |
| `shared/data/textes` | Atelier, Commun, Interfaces, Monde |
| `shared/logic` | Accessibility, AdminPolicy, AntiCheat, AudioMix, BridgeGeometry, Buildings, CityPlan, DayNight, Demarrage, DiagnosticFormat, DialogueTree, Eau, ErrorLog, Feedback, ForestGlows, GestureTimeline, HudLayout, Leaderboard, LeaderboardFlow, LightShafts, LightingMoods, LightingRig, LiveOpsFlow, Locale, MusicDirector, NightLights, NpcRoster, PatchNotes, PlateauDensity, QualityProfile, RadialMenu, RateLimiter, RemoteGuard, Reputation, Seeded, SettingsModel, Spawning, TouchLayout, Validators, VentVegetation, VfxRules, VfxTexture, Weather, Wind, WorldPlaces |
| `shared/logic/combat` | AnimDef, Ik, Vec |

### Val_daube

| Dossier | Modules |
|---|---|
| `client/controllers` | AmbientParticlesController, DeathController, DialogueController, EmoteController, FinisherEffects, FinisherPlayer, InterfaceGestures, ModelAnimator, MonsterVisuals, MouseLockController, MusicController, NpcBubbles, NpcDetailController, NpcMarcheController, NpcVoiceController, PlayerMomentsController, QuestController, RewardController, SfxController, State, VfxController, VfxIndicator, VfxMotifs, VfxPlayer |
| `client/controllers/combat` | AnimPlayer, CombatController, CombatFx, FxDirector, FxKit, FxParticles, Performer |
| `client/controllers/monstres` | Lecteur, MonsterBuilder |
| `client/ui` | ArmorSkillBar, BossBar, Cinematic, CombatHud, CombatPulse, DailyRewardPopup, DialoguePanel, GuideHud, HeldObjects, Hud, HudCurtain, HudFade, InventoryDoll, ItemDetail, ItemIcon, LocalTerrainSampler, LootToast, MainMenu, MapRender, MenuCharacter, MenuLighting, MenuScene, MenuView, Minimap, Morph, QuestMarker, RarityFrame, SkillBar, StatusBar, VfxPreview, WeaponPreview, WorldMode, ZoneTitle |
| `client/ui/pages` | AchievementsPage, ArsenalPage, CharacterPage, CharacterSheetPage, ClassesPage, DestinyPage, ForgePage, InventoryPage, MarketPage, QuestJournalPage, ShopPage, TestPage, WorkshopPage |
| `server/histoire` | RecitComplet, Suite |
| `server/persistence` | DataService |
| `server/services` | ArmorModelService, ClassService, CombatActionService, CombatService, CraftingService, DeathService, DestinyService, DialogueService, FinisherService, ForgeService, GameEvents, GestureService, LoadoutService, MonsterModelService, NpcAssembler, NpcOutfit, NpcService, PlayerService, ProgressionService, QuestService, SafeTeleport, ServerCategoryService, ShopService, SkillService, StoryService, TutorialService, VfxService |
| `shared/data` | AchievementData, ArmorData, ArmorLooks, ArmorModelIds, ArmorTextures, AtelierData, CaveAmbienceData, CombatConfig, CraftingData, DestinyData, DestinyTuning, EmoteData, EquipmentData, FinisherData, GestureData, IntroScript, ItemLore, MainQuestData, MapLayout, MarketData, MarketStrings, MaterialIcons, MaterialLore, MaterialLore1, MaterialLore2, MaterialLore3, MonsterAIData, MonsterModelIds, NpcConversations, NpcMarcheData, NpcModules, NpcScheduleData, NpcVoices, PlayerMomentsData, ReliefStyle, SeasonEventData, SfxCustom, SfxData, ShopData, StatusData, TutorialData, WeaponSkins, WildlifeData, WorldData |
| `shared/data/combat` | Balance, Bricks, Categories, FxData, FxDsl, FxSpec, Keys |
| `shared/data/combat/fx` | arbaletes, arcs, batons_damnes, batons_feu, batons_givre, batons_lumiere, dagues, epees, fleaux, haches, lances, masses |
| `shared/data/combat/fx/classes` | groupe1, groupe2, groupe3, groupe4, groupe5, init |
| `shared/data/combat/fx/slots` | arbaletes, arcs, batons_damnes, batons_feu, batons_givre, batons_lumiere, dagues, epees, fleaux, haches, lances, masses |
| `shared/data/combat/moves` | arbaletes, arcs, batons, common, dagues, epees, fleaux, haches, lances, masses |
| `shared/data/histoire` | Chapitre1, Ecriture, Gens, Lieux, Prologue, Recit |
| `shared/data/monstres` | camps_supplementaires, catalogue, catalogue_faune, catalogue_rares, creatures_rares, gestes_animaux, performance, rigs_fiches, types |
| `shared/data/monstres/styles` | antique_couronne, brume_noire, cendres_vives, champs_de_sel, col_noir, couronne_blanche, init, rives, sablerune, sylve_grise |
| `shared/data/textes` | Histoire |
| `shared/logic` | AmbientParticles, ArmorBuilder, ArmorMeshPlan, ArmorModelLoader, Books, Catalog, CaveAmbience, CavePlan, CharacterSheet, Classes, Crafting, DailyReward, DataHealth, DataSchema, DeathFlow, DeathPenalty, Destiny, DestinyBalance, Dialogue, DialogueFlow, Durability, Finisher, FlushPolicy, Forge, GameClock, GameEventMap, Guide, HudVisibility, ItemCompare, ItemHistory, ItemStats, LocalMapBake, LocalMapGrid, LocalZones, Loot, MainQuest, MapMath, Market, MaterialInfo, MenuEntries, ModelLoadPlan, MonsterModelLoader, NpcComposer, NpcDetail, NpcGrid, NpcLook, NpcPresence, NpcSchedule, NpcVoice, PlayerMoments, Progression, QuestFlow, QuestGuide, QuestJournal, QuestViewModel, RarityMark, Relief, RewardFlow, SafeGround, SafeInsets, SeasonEvents, ServerAssignment, SessionRegistry, SheetViewModel, Shop, SideQuests, SkillTargeting, Skills, SkinChoice, Smithing, Stats, StatusEffects, StoryFlow, Travel, TutorialPlan, VfxZone, WeaponAccess, WeaponSkin, WorldBossSchedule, WorldEventFlow |
| `shared/logic/combat` | ArmorPoses, Choreo, ComboMachine, Hitbox, Moveset, Profiles |
| `shared/logic/monstres` | Attaques, Cadence, ChoixGabarit, Gestes, Pivots, Poses, SlimeIntroModel, Styles, Teinte, VieStatique |
| `shared/logic/monstres/poses` | Amorphe, Arthropode, Bipede, Flottant, Generique, Quadrupede, Serpentiforme, Volant |
| `shared/logic/npc` | Conversations, Gestures, Marche, Reactions |

## En réserve

### Chargé par rien dans ces profils

| Dossier | Modules |
|---|---|
| `client/controllers` | ArbresLodController, CaveAmbienceController, HitFeelController, MusicDuck, NpcIdleController, TouchController, VilleLodController |
| `client/ui` | GoldWindow, ItemCompareBadge, TouchButtons |
| `client/ui/pages` | SettingsPage |
| `server/histoire` | Drapeaux |
| `server/services` | LootService, MonsterService |
| `shared/data` | ArenaConfig, ArmorVfx, BalanceTuning, BridgeData, CielFenduData, CielFenduTrace, HitFeelData, LootTuning, MonetisationData, MonsterModelIdsV2, MonsterVfx, PalettesArbres, PnjModelIds, ProjectStatus, RegionMap, ShopfrontData, SinkTuning, SkillVfx, SolsData, SystemLinks, TerrainContinentData, WeaponVfx |
| `shared/data/monde` | biomes, teintes |
| `shared/data/monstres` | apparence, correctifs_couleurs, equilibrage, squelettes |
| `shared/data/monstres/apparences` | antique_couronne, brume_noire, cendres_vives, champs_de_sel, col_noir, couronne_blanche, rives, sablerune, sylve_grise |
| `shared/logic` | ArbresLod, BalanceTuningApply, BiomeTint, CameraPath, CielFendu, ColorationArbres, ContextHelp, CreatureLoot, DamageNumbers, DuckLogic, Entitlements, HitFeel, LockOn, LootPity, LootShare, LootTuningApply, LootTuningGate, MarketLedger, ModelPoses, MonsterAI, Region, SinkCosts, StatusReport, Storage, Telegraph, TerrainContinentFile, TerrainContinentMorceau, Tides, Transaction, Transport, Vfx, WeaponColor |
| `shared/logic/monstres` | Apparence, InstallateurRigsFiches |
| `shared/types` | init |

### Crime et combat entre joueurs (4.3)

| Dossier | Modules |
|---|---|
| `shared/data` | CrimeData, PrisonData, PvpData |
| `shared/data/textes` | Crime |
| `shared/logic` | Bounty, CombatLogout, Crime, DangerZones, DuelRules, Prison, Pvp |

### Donjons : attend le dépôt de l'agent `donjons`

| Dossier | Modules |
|---|---|
| `server/donjons` | DungeonChoix, DungeonFiches |
| `server/services` | DungeonLocalHost, DungeonService |
| `shared/data` | DungeonData |
| `shared/data/donjons` | CaveQuiRespire, Reapparition, Reglages |
| `shared/data/textes` | Donjon |
| `shared/logic` | DungeonBoss, DungeonBreath, DungeonGen, DungeonLedger, DungeonProgress, DungeonPuzzle, DungeonRewards, DungeonRooms, DungeonRun |

### Fonction à drapeau éteint, d'un jalon suivant

| Dossier | Modules |
|---|---|
| `client/controllers` | BossTelegraphController, CinematicController, CinematicPlayer, FootstepController, HazardController, HouseController, KeyBindController, LeaderboardController, LiveOpsController, MountController, PreloadController, SocialController, TradeController, TrainingController, WorldEventController |
| `client/ui` | LoadingScreen, LoadingScreenView, PatchNotesPopup, TutorialHint, WorldEventBanner |
| `server/services` | AdminService, BossPhaseService, ChantierService, ChatService, CinematicService, CityAttackService, HazardService, HouseService, LeaderboardService, LiveOpsService, MountService, PartyService, PurchaseService, RepairService, RewardService, RiftService, SpectateService, TradeService, TrainingDummyService, WorldEventService, WorldStateService |
| `shared/data` | BossPhaseData, ChantierData, CityAttackData, CookingData, EnchantData, HazardData, HouseData, KeyBindingData, LoadingTips, PatchNotesData, RelicData, RiftData |
| `shared/logic` | Achievements, AdminCommands, AdminFlow, AssetPreload, Auction, BossPhases, BossScaling, BossTelegraphPlan, Chantier, CharacterCreation, ChatChannels, CinematicFlow, CinematicPlan, CityAttack, Cooking, Enchanting, FootstepPlan, Footsteps, Glider, Guild, Hazard, HouseFlow, HousePlan, KeyBindings, LoadingTips, LoreJournal, MapAdmin, Mastery, Melt, MountFlow, Mounts, Party, PurchaseFlow, Receipt, RelicFlow, Repair, Rift, SeasonPass, SocialFlow, Spectate, TradeFlow, TradeSession, TrainingDummy, TrainingFlow, TutorialHintModel, Upgrade, WorldState |

### Outil de contrôle ou de génération, lancé hors jeu

| Dossier | Modules |
|---|---|
| `server/tools` | SequenceGenerator |
| `shared/data` | VilleCatalogue, VillePlanData |
| `shared/data/monstres` | rigs, rigs_fiches_assets, rigs_fiches_attribution, rigs_fiches_couleurs |
| `shared/logic` | BalanceSim, EconomySim, Funnel, LootAudit, PerfBudget, PlanArbres, PlanVegetation, StreamingAudit, VilleControle, VilleGeo, VillePlan |

### Pose ses objets d'après l'ancien monde : attend l'agent du domaine

| Dossier | Modules |
|---|---|
| `client/controllers` | ChestController |
| `server/services` | ChestService, GatherService, MarketService, PoiService |
| `shared/data` | ChestData, FauneModelIds, GatherData, PoiData, PoiExtraData |
| `shared/logic` | ChestBuilder, ChestPlan, Faune, GatherBuilder, GatherPlan, PoiBuilder, PoiExtra, PoiPlan |

### Positions de l'ancien monde : attend les lieux réels dans WorldPlaces

| Dossier | Modules |
|---|---|
| `server/services` | MapTeleportService, RespawnService |
| `shared/logic` | RespawnPoint |

### Relief et sols : outils de génération, pas lus en jeu

| Dossier | Modules |
|---|---|
| `shared/data` | CarteCouleurs, CarteModelIds, TerrainStyle |
| `shared/data/carte` | Biomes, Eaux, Hauteur1, Hauteur2, Hauteur3, Hauteur4, Hauteur5, ModelesCarte, Routes, init |
| `shared/logic` | CarteRelief, CarteSols, ReliefLocal |

## Remplacé

### Ancien monde de 3 072 studs ou ancien continent

| Dossier | Modules |
|---|---|
| `server` | AncienMonde |
| `server/services` | BootstrapService, BridgeService, CaveService, CityDecor, CityService, CliffWallService, GreyboxService, HighVillageService, PlateauService, SceneryStyle, TerrainService, WorldService |
| `shared/logic` | CliffLedges, CliffWall, PlateauPlan |

### Ancienne histoire, remplacée par data/histoire et StoryFlow

| Dossier | Modules |
|---|---|
| `shared/data` | StoryChapters |
| `shared/logic` | StoryProgress |
