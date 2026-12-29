# Analyse du domaine joueur (sauvegarde, progression, inventaire, commerce)

Agent : analyse_joueur. Date : 2026-12-29. Lecture seule : aucun code modifié.
« Jamais appelé » : vérifié par grep dans `src/` et `tests/`. Les numéros de ligne peuvent décaler
(d'autres agents modifient `PlayerService.lua` et `ChestService.lua` pendant l'analyse).

## 0. Ce qui tourne vraiment

Le profil de démarrage (`src/shared/data/ServerConfig.lua`) décide. Trois profils :

- **balade** (ServerConfig.lua:208) : seulement `AntiCheatService` et `ErrorTelemetryService`. Sans
  `ProgressionService`, `PlayerService` ne démarre pas (init.server.lua:303-320) : aucune sauvegarde.
- **val_daube** (ServerConfig.lua:238) : `PLAYER_SERVICES` (ServerConfig.lua:154-168) = ServerCategory,
  Progression, Class, Forge, Crafting, Destiny, Loadout, ArmorModel, CombatAction, Skill, Finisher, Npc, Shop.
  Drapeaux utiles : quests, dialogue, story, guide, death, monsterModels, interfaceGestures, emotes.
  Absents : rewards, monetisation, house, mounts, trade, atelier, worldState.
- **ancien** (ServerConfig.lua:262) : ajoute ChestService, GatherService, PoiService, MarketService,
  MapTeleportService, RespawnService. Refusé dans la place, mais atteignable par l'attribut `Profil`.

**En val_daube ne tournent pas :** ChestService, MarketService, RespawnService, PurchaseService,
RewardService, HouseService, TradeService (jamais appelé), ForgeGestesService (jamais appelé),
RepairService (atelier coupé), tout le commerce entre joueurs.

## 1. Sauvegarde

- **Fichiers** : `src/server/persistence/DataService.lua`, `src/shared/logic/DataSchema.lua` (version 11,
  ligne 188), `DataHealth.lua`, `FlushPolicy.lua`, `SessionRegistry.lua`, `src/shared/data/PlayerDefaults.lua`.
- **Démarrage** : `PlayerService` lancé en dernier (init.server.lua:303-320). `DataService.loadAsync`
  (DataService.lua:82), puis `assess` et `pushInitial`. Au départ : `forget`, `playerLeft`, `release`.
- **Chargement** : verrou ProfileStore, migration, réparation sur copie (`DataHealth.repair`), validation.
  Profil refusé : expulsion sans écriture (DataService.lua:116-129).
- **Écriture** : `DataService.flush` (213) valide avant d'écrire (240-245) et attend l'accusé (177-199).
  En Studio, un store simulé est utilisé (29-33).
- **Remotes** (val_daube) : GetPlayerState, IntroSeen, AllocatePoint, RespecAll, RespecStat.
  Les `Debug*` ne sont créés qu'en Studio (RemoteService.lua:173-175).
- **Champs écrits en val_daube** : level, xp, unspentPoints, stats, ecus, classId, books, classChangedAt,
  forgeLevel, forgeXp, materials, items, equippedWeaponId, equipment, matchmaking, skills, consumables,
  destiny, shopBuys, introSeen, mainQuest, tutorial, quests, discovered, questJournal, dialogueRewarded,
  reputation, storyFlags, crime, lastSafe, schemaVersion, createdAt, lastSeen.
- **Jamais écrits** : settings, mark, pages, specialization, guildId, season, lootPity, mastery, loreJournal.
  **Écrits seulement par un service coupé** : achievements, dailyReward, market, chests, house, storage,
  monetisation, collection, mentor. Par des modules jamais requis : factions, friendship.
- **Tests** : DataExtension*, ProfilV11, DataSchema, DataHealth, SessionRegistry, FlushPolicy, DemarrageEssai.
  `DataService` n'a pas de test (il dépend de Roblox).
- **Défauts** :
  - Aucun plafond sur `ecus`, `materials` et `consumables` : seul « entier positif » est vérifié
    (DataSchema.lua:1141-1143, 1193-1197, 1223-1227). `LIMITS.counter` (212) n'est pas appliqué.
  - `crime.fallen` (lots de mort contenant des objets) : non validé (`crime` ne contrôle que `state`,
    `bounty`, `sentence` : DataSchema.lua:748-755), non compté dans `MAX_ITEMS` (1205), non documenté
    dans `docs/profil_joueur.md`.
  - Si un flush est refusé au runtime (DataService.lua:240-245), la progression depuis la dernière
    sauvegarde réussie est perdue. Le profil stocké reste valide, donc pas de blocage à la reconnexion.
  - `docs/profil_joueur.md` dit « à brancher » pour LootPity, Mastery, Accessibility, SeasonPass : ils ne sont pas écrits.
- **Remarque** : `PlayerService.lua` a changé pendant l'analyse (`setHolder`, `setReclaimer` : libération
  différée pour le PvP). Non analysé en détail.

## 2. Progression (niveau, XP, points, Écus de combat)

- **Fichiers** : `src/server/services/ProgressionService.lua`, `src/shared/logic/Progression.lua`, `Stats.lua`,
  `src/shared/data/ProgressionData.lua`.
- **Démarrage** : `PLAYER_SERVICES`. Abonné à `onKill` par DestinyService.
- **Rôle** : `grant` (ProgressionService.lua:123) ajoute XP et Écus et gère les montées de niveau.
  `rewardKill` (164) calcule le butin d'un monstre avec le bonus du destin. `Stats.lua:143` retire les Écus de la réattribution.
- **Remotes** : GetPlayerState, IntroSeen, AllocatePoint, RespecAll, RespecStat ; StateChanged (serveur vers client).
  Debug, Studio seulement : DebugSetVar (258), DebugGrantXp (284).
- **Liens** : Destiny (bonus), Classes (bonus de stats), GameEvents (`levelGained`).
- **Tests** : Progression, Stats, IntegrationProgression, ProgressionService via FauxServeur.
- **Défaut** : `grant` accepte n'importe quel montant d'Écus (ProgressionService.lua:131). Côté serveur seulement.

## 3. Classes et livres

- **Fichiers** : `src/server/services/ClassService.lua`, `src/shared/logic/Classes.lua`, `Books.lua`, `ClassData.lua`.
- **Achat** : `BuyClassBook` (112) exige un PNJ au tag `ClassShop` à proximité (36-51). Seules les classes
  « commune » s'achètent (Classes.lua:155-158). **Équipement** : `UseBook` (128), avec délai.
- **Remotes** : GetClassState, BuyClassBook, UseBook ; ClassChanged. Debug, Studio seulement : DebugRollBook (149),
  DebugGrantClass, DebugEquipClass, DebugGrantNonCommon.
- **Jamais appelé** : `ClassService.grantBook` (ClassService.lua:90). Aucun appelant dans `src/` hors du
  service lui-même, aucun dans `tests/`. Les quêtes, coffres et boss censés l'appeler ne le font pas.
  **Pour un joueur, seules les classes communes sont accessibles** (les rares passent par `rollNonCommonClass`, Studio seulement).
- **Tests** : Books, Classes. Aucun test de ClassService.

## 4. Destin (panneau du destin)

- **Fichiers** : `src/server/services/DestinyService.lua`, `src/shared/logic/Destiny.lua`, `DestinyBalance.lua`,
  `src/shared/data/DestinyData.lua`, `DestinyTuning.lua`.
- **Démarrage** : `PLAYER_SERVICES`. Chasse : `onKill` (DestinyService.lua:105) donne 3 points à la chasse,
  à l'arme et aux pièces portées.
- **Appels** : `action` par ForgeService (forge), CraftingService (craft), NpcService (quest, discover).
  ChestService (chest) et GatherService (`award`) tournent seulement en ancien.
- **Remotes** : GetDestinyState ; DestinyChanged.
- **Spécialisation** : lue en DestinyService.lua:49, mais personne ne l'écrit. Aucun remote ni écran
  (DestinyPage.lua ne fait qu'un commentaire). **Les bonus de spécialisation sont toujours inactifs.**
  ForgeService.lua:568 passe aussi `specialization = 0` en dur.
- **Doublon** : `Destiny.new` appelé deux fois (ProgressionService.lua:29, DestinyService.lua:22). Commenté, mais deux instances.
- **Tests** : Destiny, DestinyBalance, DataExtensionDestiny. Pas de test de DestinyService.

## 5. Inventaire (sac, équipement, arsenal, mort)

- **Sac** : `items` (objets uniques, plafond `MAX_ITEMS` = 2000, DataSchema.lua:193), `materials` (clés « id@rareté »),
  `consumables`. Entrées : `addMaterial` (ForgeService.lua:248) et `grantDrop` (280).
- **Équipement** : EquipWeapon (523), EquipArmor (612), UnequipArmor (635). Arsenal (LoadoutService.lua:802)
  réservé au créateur (`canUseArsenal`, 600). L'arme n'est pas vérifiée comme possédée : risque faible, à vérifier.
- **Butin** : `LootService.apply` (LootService.lua:79-82). **Sac plein : l'équipement est jeté**, avec
  `given.full = true`. Personne ne lit `full` (grep src). Le joueur n'est pas prévenu.
- **Mort** : DeathService + DeathFlow + DeathDrops. Les objets tombés vont dans `crime.fallen`
  (DeathDrops.lua:29-38 ; Crime.lua:35, 109). Lot valable 180 s (DeathDrops.lua:22), 5 lots au plus (24).
  Au départ du joueur, le lot va au tueur ou revient à la victime (DeathService.lua:238). Expiration : `step` (528-541).
  - `DeathDrops.put` (DeathDrops.lua:49) ne vérifie pas `MAX_ITEMS`. Un profil peut donc dépasser 2000 objets et
    ne plus pouvoir être sauvegardé (voir 1).
- **Atelier** (réparer, fondre, améliorer) : coupé (drapeau `atelier`, ServerConfig.lua:80). Melt.apply refuse bien un objet porté (Melt.lua:66).
- **Tests** : DeathFlow, DeathPenalty, Atelier, ItemStats, ForgeServeur.

## 6. Forge

- **Fichiers** : `src/server/services/ForgeService.lua` (679 lignes), `src/shared/logic/Forge.lua`, `Smithing.lua`,
  `ItemStats.lua`, `RecipeData.lua`. Écran : `src/client/ui/pages/ForgePage.lua`.
- **Actif en val_daube** : GetForgeState, ForgeFree (forge libre), BuyWeapon (469), Craft (538), EquipWeapon,
  EquipArmor, UnequipArmor.
- **Forge en cinq gestes : non démarrée.** `ForgeGestesService` n'est appelé ni par init ni par un profil.
  `ForgeController` et `ForgeAtelier` ne sont chargés par aucun contrôleur. Pas de drapeau `forge` dans ServerConfig.
  La feuille de route la marque « EN COURS » (`docs/refonte/FEUILLE_DE_ROUTE.md:44`). `docs/refonte/REPARTITION_DU_TRAVAIL.md:96`
  la prévoit dans les deux premières heures du Val d'Aube. Les remotes `Forge5*` n'ont aucun gestionnaire en production.
- **Défauts** :
  - `BuyWeapon` (469-508) n'a **pas de limite journalière**, contrairement à ShopService (138-141). Les marchands
    vendent aussi des armes (ShopData.lua:49, 54). Deux chemins de vente, deux règles. À vérifier : mêmes armes ?
  - `Craft` (538) et `CraftRecipe` (CraftingService.lua:150) sont deux recettes avec deux catalogues (RecipeData, CraftRecipeData).
  - `ForgeFree` consomme les matériaux même en cas d'échec. Voulu (commentaire de forgeFree), à garder.
- **Tests** : Forge, ForgePremiere, ForgeServeur (démarre ForgeGestesService à la main), ForgeGestes, ForgeAnim.

## 7. Artisanat (hors forge)

- **Fichiers** : `src/server/services/CraftingService.lua`, `src/shared/logic/Crafting.lua`, `CraftRecipeData.lua`,
  `CraftRecipeCatalog.lua` (utilisé seulement par CraftRecipeData), `CraftingData.lua`, `ConsumableData.lua`.
- **Remotes** : GetCraftingState, CraftRecipe (150, poste « Workstation »), UseConsumable (178, délai en mémoire
  `lastUse`), SellMaterial (poste « PotionShop »). CraftingChanged (serveur vers client).
- **Liens** : Destiny (craft), GameEvents (`itemCrafted`, `potionUsed`), ProgressionService.
- **Défaut faible** : `lastUse` est en mémoire, donc un redémarrage remet le délai à zéro.
- **Tests** : Crafting, CoherenceEvenements, QuetesLocales.

## 8. Marché

- **Boutiques PNJ (actives)** : ShopService (ShopOpen, ShopBuy). Stock du jour, limites par joueur (`data.shopBuys`),
  livraison avant paiement. Logique : `Shop.lua`, `ShopData.lua`. Quantité 1 à 99, `count = min(count, left)` (141).
  Tests : Shop seulement. Pas de test de ShopService.
- **Marché entre joueurs (ancien seulement)** : MarketService. Carnets en mémoire, propres à chaque serveur
  (en-tête du fichier). Tout ce qui est détenu va dans `data.market[ville]` (persist, 135). Chargement, nettoyage,
  départ : 119, 107, 534. Taxes arrondies (Market.lua:187-192). Remotes MarketTrade (quantité 9999 au plus, prix
  100 000 000 au plus), MarketCancel, MarketClaimEcus, MarketClaimGoods : aucun actif en val_daube.
  Tests : Market, MarketLedger, MarketLedgerEquipe, Auction. Aucun test de MarketService.
- **Dormant** :
  - `MarketOutbox.lua` et `MarketTown.lua` : jamais appelés (grep src et tests).
  - `MarketDepot.lua` : appelé seulement par MarketOutbox et EchangeInventaire. Pas de test.
  - Échanges entre joueurs (TradeService, TradeSession, TradeFlow, EchangeInventaire) : TradeService jamais démarré.
    Le drapeau `trade` (ServerConfig.lua:90) n'est lu nulle part. Remotes Trade* sans gestionnaire.
- **Défaut** : Écus du marché non bornés (voir 1).

## 9. Coffres

- **Coffres du monde** : ChestService (ancien seulement). `onTrigger` (ChestService.lua ~73) : distance vérifiée,
  `readyAt` dans `data.chests`, butin via LootService, `action("chest")`. Modèle : ChestBuilder (sans test),
  ChestPlan (testé), ChestController (ancien).
- **Coffre personnel** : HouseService (drapeau `house`, ServerConfig.lua:74, coupé). `storage` reste vide.
- **Coffre de ville** : `townStorage` n'est écrit que par MarketDepot (dormant).
- **Tests** : ChestPlan. Pas de test de ChestService.

## 10. Guilde

- **Fichier** : `src/shared/logic/Guild.lua` (748 lignes, logique pure : créer, inviter, renvoyer, promouvoir, dépôt, retrait, succession).
- **État** : pas de GuildService, pas de remote Guild*, pas d'écran. ChatService passe `guildId = nil` (ChatService.lua:59-60, 112).
  `guildId` n'est jamais écrit. Tests : Guild, IntegrationSocial. Pas un bug, mais la doc peut laisser croire le contraire.

## 11. Réputation et amitié

- **Actif** : DialogueFlow.shiftReputation (DialogueFlow.lua:477) appelle `Reputation.gain` ou `loss` (source « dialogue »,
  plafond journalier). DialogueTree lit `Reputation.rank` (216). Drapeau `dialogue` allumé en val_daube.
- **Dormant** :
  - `Reputation.terms`, `price`, `standing`, `fromEvent`, `opinion`, `weigh` : aucun appel hors du fichier.
  - `Reputation.discount` et `exclusiveOffers` : tests seulement. **Les remises de réputation ne s'appliquent jamais au commerce.**
  - `RewardService.addReputation` (RewardService.lua:200) : aucun appelant. Les quêtes ne donnent pas de réputation.
  - `Amitie.lua`, `Factions.lua` : jamais requis. Pas de test pour l'un ni pour l'autre.
  - `src/server/factions/FactionsOmbre.lua` : jamais requis. Il écrit `data.factions.shade`, `double` et `trial`,
    absents du schéma (DataSchema.lua:158-163). **L'activer ferait refuser les sauvegardes.**
- **Tests** : Reputation, RewardFlow (reputationGain), IntegrationProgression.

## 12. Récompenses (quotidienne, succès, notifications)

- **Fichiers** : `RewardService.lua` (drapeau `rewards`, coupé en val_daube), `DailyReward.lua`, `Achievements.lua`,
  `RewardFlow.lua` (en partie actif : QuestService.lua:333 appelle `creditConsumables`).
- **Défaut de routage** : GameEvents.lua:39-45 ne renvoie un service que si son drapeau est allumé. En val_daube,
  `notifyStat` (155) ne fait rien : **les succès ne progressent pas**.
- **Remotes** : DailyRewardClaim (sans gestionnaire en val_daube), DailyRewardState, AchievementProgress,
  AchievementUnlocked (jamais émis en val_daube).
- **Actif** : `dialogueRewarded` (DialogueFlow, schéma v9) : une récompense de dialogue n'est accordée qu'une fois.
- **Tests** : DailyReward, Achievements, RewardFlow, RemotesAudit.

## 13. Achats et monnaie réelle

- **Fichiers** : `PurchaseService.lua`, `src/shared/logic/Receipt.lua`, `PurchaseFlow.lua`, `Entitlements.lua`,
  `SeasonPass.lua`, `src/shared/data/MonetisationData.lua`.
- **Coupé** : drapeau `monetisation` (ServerConfig.lua:95), absent de val_daube et d'ancien. Le bloc init.server.lua:92-126
  ne s'exécute jamais. Tous les `productId` sont `nil` (MonetisationData.lua:62 et suivants) : rien à acheter.
- **À vérifier** : `Receipt.MAX_REMEMBERED = 200` (Receipt.lua:38). Au-delà, le reçu le plus ancien est oublié.
  Un reçu ancien rejoué serait-il accordé deux fois ? Vérifier avant d'activer.
- **Passe de saison** : `season` jamais écrit. SeasonPass lu seulement par PurchaseService.lua:71.
- **Tests** : Receipt, PurchaseFlow, SeasonPass, Entitlements.

## 14. Confiance dans le client

- Les arguments des remotes sont validés (RemoteDefinitions) puis recalculés par le serveur : prix, limites,
  distances, stocks.
- Les `Debug*` ne sont pas créés hors Studio (RemoteService.lua:173-175).
- Montants demandés par le client : MarketTrade (9999 × 100 000 000 au plus), SellMaterial (999), ShopBuy (99,
  borné par la limite), ForgeFree (texte de 300 caractères ; doublons fusionnés par `Smithing.parseMaterials`,
  Smithing.lua:83-113).
- Remotes déclarés sans gestionnaire en production (Forge5*, Trade*, Market*, Chest*, House*, DailyReward*) :
  le serveur répond rien et journalise `remote_unhandled` (RemoteService.lua:105-109). Un client qui attend une réponse peut rester bloqué.

## 15. Tests manquants

- Aucun test : MarketService, ChestService, ShopService, ClassService, RewardService, DestinyService,
  LootService (partiel), ProgressionService (sauf via FauxServeur).
- Aucun test : MarketDepot, MarketOutbox, MarketTown, Amitie, Factions, FactionsOmbre, ChestBuilder, CraftRecipeCatalog.
- À vérifier : le test de câblage `WiringStatic` ne signale ni `grantBook` jamais appelé ni `ForgeGestesService` non démarré.

## 16. Les 10 points à corriger, classés

1. **Plafonds du profil** : `ecus`, `materials`, `consumables` sans borne (DataSchema.lua:1141-1227) ; `crime.fallen`
   non validé et hors `MAX_ITEMS` (Crime.lua:109, DataSchema.lua:1205) ; `DeathDrops.put` sans contrôle (DeathDrops.lua:49).
   Risque : flush refusé, progression perdue. Correction : borner chaque champ dans le schéma, contrôler le sac dans `put`.
2. **Butin perdu, sac plein** (LootService.lua:79-82) : prévenir le joueur ou garder le butin à terre.
3. **Forgeron sans limite** (ForgeService.lua:469-508) : même limite journalière que ShopService (138-141), ou un seul chemin de vente.
4. **Réglages non sauvegardés** (SettingsScreen.lua:115-130, 229-269) : attributs locaux seulement. Accessibilité, volumes
   et qualité sont perdus à chaque connexion. À vérifier : existe-t-il un autre chemin ?
5. **Forge en cinq gestes absente** du Val d'Aube (ForgeGestesService non démarré, ForgeController non chargé, pas de drapeau
   `forge`). C'est l'étape « première arme » promise aux deux premières heures.
6. **Livres rares de classe inaccessibles** (ClassService.lua:90 jamais appelé). Brancher quêtes, coffres ou boss à
   `grantBook`, ou retirer les classes non communes du design.
7. **Spécialisation du destin jamais choisissable** (DestinyService.lua:49 ; ForgeService.lua:568 en dur). Ajouter le remote
   et l'écran, ou retirer les bonus.
8. **Doublons** : deux recettes (Craft, CraftRecipe), deux ventes d'armes (BuyWeapon, ShopBuy), `Destiny.new` deux fois
   (ProgressionService.lua:29, DestinyService.lua:22), `isInventoryFull` recopié (ForgeService.lua:118, MarketDepot.lua:37).
   Garder un seul chemin.
9. **Modules morts et champs hors schéma** : MarketOutbox, MarketTown, MarketDepot, Mastery, LoreJournal, Amitie, Factions,
   Guild (sans service), FactionsOmbre (écrit des champs hors schéma). Les retirer ou les marquer dormants. Ne pas
   activer FactionsOmbre sans étendre le schéma.
10. **Récompenses et réputation coupées en val_daube** : succès figés (GameEvents.lua:155), remises de réputation et
    `addReputation` jamais appelés (Reputation.lua, RewardService.lua:200), trade jamais démarré, drapeau `trade` jamais lu
    (ServerConfig.lua:90). Décider si ces systèmes sont prévus pour le Val d'Aube ; sinon les retirer de la doc.

Pistes à vérifier avant tout changement : `Receipt.MAX_REMEMBERED` (Receipt.lua:38) et le réglage sauvegardé (point 4). Hors domaine : `rifts` n'est lu nulle part.
