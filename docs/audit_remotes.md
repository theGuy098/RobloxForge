# Audit des remotes (W1_T3, lecture seule des fichiers existants)

Périmètre : les 60 déclarations de `src/shared/data/RemoteDefinitions.lua`, leurs gestionnaires serveur
(`RemoteService.on` dans `src/server`) et la garde `src/server/remotes/RemoteService.lua` +
`src/shared/logic/RemoteGuard.lua`. Aucun fichier existant n'a été modifié.

Légende :
- **OK** : la validation des arguments et les contrôles serveur couvrent le risque identifié.
- **À DURCIR** : pas de faille exploitable aujourd'hui, mais une protection manque ou dépend d'une hypothèse fragile.
- **DANGEREUX** : exploitable par un joueur ordinaire en production. Aucun remote n'est classé ainsi.

Colonnes : cadence = `capacité / recharge par seconde` (token bucket de `RateLimiter.lua`).
« Args » = validation déclarée dans `RemoteDefinitions.lua` (`oui` si un validateur contraint chaque argument).

## 1. Garde commune (RemoteService + RemoteGuard)

| Point | Constat | Verdict |
|---|---|---|
| Remote inconnu | Rejeté (`unknown_remote`), journalisé, compte comme violation | OK |
| Nombre d'arguments | `bad_arity` si différent de la définition | OK |
| Type et bornes | Chaque argument passe son validateur (`Validators.lua`) ; entiers vérifiés par `math.floor` | OK |
| Cadence | Seau à jetons par joueur et par remote, consommé avant validation | OK |
| Expulsion | 8 violations en 60 s, ou 300 excès de cadence en 10 s | OK |
| Remotes Debug* hors Studio | `RemoteService.start` ne crée pas les remotes dont le nom commence par `Debug` quand `enableDebug` est faux, et `enableDebug` vaut `RunService:IsStudio()` (init.server.lua) | OK (voir §3) |
| Liste `DEBUG_REMOTES` | Redondante : tous ses noms commencent déjà par `Debug`. Code mort à retirer | À DURCIR (mineur) |

## 2. Tableau des remotes

| # | Nom | Type | Args validés | Cadence | Gestionnaire serveur | Contrôles serveur | Verdict | Raison |
|---|---|---|---|---|---|---|---|---|
| 1 | GetServerInfo | function | aucun | 3 / 0,5 | init.server.lua | Lecture : nombre de joueurs, heure | OK | Aucune donnée sensible |
| 2 | GetPlayerState | function | aucun | 5 / 1 | ProgressionService | Lecture du profil du joueur | OK | Lecture propre |
| 3 | AllocatePoint | function | stat oui, entier 1..1000 | 10 / 5 | ProgressionService → `stats.allocate` | Entier ≥ 1, plafonné aux points non dépensés, stat connue | OK | |
| 4 | RespecAll | function | aucun | 2 / 0,2 | ProgressionService → `stats.respec` | Coût calculé côté serveur | OK | |
| 5 | RespecStat | function | stat oui | 3 / 0,5 | ProgressionService → `stats.respec` | Idem, pour une stat | OK | |
| 6 | IntroSeen | event | aucun | 2 / 1 | ProgressionService | Pose un drapeau sur le profil | OK | Sans effet économique |
| 7 | GetCraftingState | function | aucun | 5 / 1 | CraftingService | Lecture | OK | |
| 8 | CraftRecipe | function | recette oui (oneOf) | 8 / 4 | CraftingService → `crafting.craft` | Distance à la station (`isNear`), ressources dans la logique | OK | |
| 9 | UseConsumable | function | consommable oui | 5 / 2 | CraftingService | Humanoïde vivant, délai par joueur, stock (`crafting.consume`), soin plafonné au `MaxHealth` | OK | Table `lastUse` jamais purgée (mineur, fuite lente) |
| 10 | ShopOpen | function | chaîne 1..60 (PNJ) | 6 / 2 | ShopService | `NpcService.isNearNpc` | OK | |
| 11 | ShopBuy | function | PNJ 1..60, offre 1..80, quantité entier 1..99 | 10 / 4 | ShopService.buy | Distance au PNJ, offre du jour selon le niveau, prix recalculé, écus | OK | |
| 12 | SellMaterial | function | matériau oui (id ou id@rareté), entier 1..999 | 5 / 2 | CraftingService | Distance au comptoir (`SHOP_TAG`), stock et gain dans `crafting.sellMaterial` | OK | Logique de stock non relue en détail |
| 13 | ChestState | serverEvent | — | 1 / 1 | ChestService (push) | — | OK | Serveur vers client |
| 14 | GetDestinyState | function | aucun | 5 / 1 | DestinyService | Lecture | OK | |
| 15 | DestinyChanged | serverEvent | — | 1 / 1 | DestinyService (push) | — | OK | Serveur vers client |
| 16 | ChestOpened | serverEvent | — | 1 / 1 | ChestService (push) | — | OK | Serveur vers client |
| 17 | LootReceived | serverEvent | — | 1 / 1 | LootService (push) | — | OK | Serveur vers client |
| 18 | CraftingChanged | serverEvent | — | 1 / 1 | CraftingService (push) | — | OK | Serveur vers client |
| 19 | NpcTalk | function | PNJ oui, nœud 1..32 | 10 / 5 | NpcService.onTalk | Distance (`isNear`), nœud inconnu refusé | OK | |
| 20 | NpcQuest | function | PNJ, quête, action oui (accept/turnin/abandon) | 5 / 2 | NpcService.onQuest | Distance, logique des quêtes (`sideQuests`) | OK | |
| 21 | NpcTravel | function | PNJ oui, lieu oui | 2 / 0,2 | NpcService.onTravel | Rôle « passeur », distance, verrou `travelling`, lieu connu, paiement calculé sur une copie avant débit | OK | |
| 22 | MapTeleport | function | lieu oui | 3 / 1 | MapTeleportService.onTeleport | Administrateur **par nom** (`MapAdmin.isAdmin`), lieu connu, personnage vivant, verrou `busy` | À DURCIR | Admin identifié par nom, dans un module répliqué au client. Remplacer par `AdminPolicy` (UserId) |
| 23 | NpcOpen | serverEvent | — | 1 / 1 | NpcService (push) | — | OK | Serveur vers client |
| 24 | NpcNotice | serverEvent | — | 1 / 1 | NpcService (push) | — | OK | Serveur vers client |
| 25 | GetForgeState | function | aucun | 5 / 1 | ForgeService | Lecture | OK | |
| 26 | Craft | function | recette oui, échec oui (salvage/lose) | 5 / 2 | ForgeService | Distance (`isNearForge`), inventaire plein, recette connue | OK | |
| 27 | ForgeFree | function | catégorie 1..300, texte 1..300, niveau optionnel entier 1..100000 | 5 / 2 | ForgeService.forgeFree | Distance, catégorie contre la liste, matériaux parsés puis **agrégés par identifiant** (`Smithing.parseMaterials`), stock par entrée, niveau borné | OK | Le défaut « matériaux en double » de l'audit du 13/12 est corrigé |
| 28 | BuyWeapon | function | chaîne 1..60 | 5 / 2 | ForgeService | Distance (`isNearForge`), offre en vente, prix, inventaire | OK | Le défaut « pas de distance » de l'audit du 13/12 est corrigé |
| 29 | EquipWeapon | function | chaîne 1..60 | 5 / 2 | ForgeService | Objet possédé (`data.items`), arme, niveau (`canEquip`) | OK | |
| 30 | EquipArmor | function | chaîne 1..60 | 8 / 4 | ForgeService | Objet possédé, pièce d'armure, niveau | OK | |
| 31 | UnequipArmor | function | slot 1..20 | 8 / 4 | ForgeService | Slot présent dans `ArmorData.slots` | OK | |
| 32 | DebugGrantArmor | function (Debug) | aucun | 3 / 1 | ForgeService | `LoadoutService.canUseDebug` (Studio ou créateur) | OK | Non créé hors Studio |
| 33 | ForgeChanged | serverEvent | — | 1 / 1 | ForgeService (push) | — | OK | Serveur vers client |
| 34 | DebugGrantMaterials | function (Debug) | aucun | 5 / 1 | ForgeService | **Aucun contrôle de droit dans le gestionnaire** | À DURCIR | Seul le gate de création protège ce remote |
| 35 | GetClassState | function | aucun | 5 / 1 | ClassService | Lecture | OK | |
| 36 | BuyClassBook | function | classe oui | 4 / 1 | ClassService | Distance (`isNearShop`), `books.buy` (prix, doublons) | OK | |
| 37 | UseBook | function | guid | 4 / 1 | ClassService | Livre existant (`unknown_book`), délai de changement de classe | OK | |
| 38 | ClassChanged | serverEvent | — | 1 / 1 | ClassService (push) | — | OK | Serveur vers client |
| 39 | CombatIntent | event | action oui (7 valeurs), yaw -7..7, visée x/y/z ±200000, esquive oui | 24 / 12 | CombatActionService.onIntent | Étourdissement, arme, recharge par emplacement (`state.ready`), visée recalée (`Hitbox.clampAim`, hauteur bornée) | OK | `watchMovement` ne fait que journaliser (voir §4) |
| 40 | CombatEvent | serverEvent | — | 1 / 1 | CombatActionService (push) | — | OK | Serveur vers client |
| 41 | UseSkill | function | compétence oui | 6 / 3 | SkillService.use | Compétence de la classe, recharge par lanceur, personnage vivant | OK | |
| 42 | UseArmorSkill | function | slot oui | 6 / 3 | SkillService | Pièce réellement portée à l'emplacement, cohérence de l'identifiant | OK | |
| 43 | PlayVfx | serverEvent | — | 1 / 1 | VfxService (push) | — | OK | Serveur vers client |
| 44 | SetFinisher | function | chaîne 1..32 | 6 / 2 | FinisherService | Existence de la finition seulement (`rules.get`) | À DURCIR | Pas de contrôle de déblocage ou de propriété. Sans effet économique aujourd'hui, mais à vérifier dès que des finitions seront payantes |
| 45 | PlayFinisher | serverEvent | — | 1 / 1 | FinisherService (push) | — | OK | Serveur vers client |
| 46 | ArsenalEquip | function | arme 1..40 | 10 / 5 | LoadoutService | `canUseArsenal` (créateur, groupe, Studio), arme connue, vérifié à chaque appel | OK | Remote créé aussi en production : l'accès repose sur `canUseArsenal` |
| 47 | DebugEquipClass | function (Debug) | classe oui | 10 / 5 | ClassService | **Aucun contrôle de droit** | À DURCIR | Seul le gate de création protège ce remote |
| 48 | StateChanged | serverEvent | — | 1 / 1 | ProgressionService (push) | — | OK | Serveur vers client |
| 49 | DebugGrantXp | function (Debug) | entier 1..1000000 | 5 / 1 | ProgressionService | **Aucun contrôle de droit** | À DURCIR | Seul le gate de création protège ce remote |
| 50 | DebugSetVar | function (Debug) | variable oui, entier 0..1e9 | 10 / 5 | ProgressionService | **Aucun contrôle de droit** (écrit niveau, XP, écus) | À DURCIR | Seul le gate de création protège ce remote |
| 51 | DebugRollBook | function (Debug) | entier 1..100000 | 5 / 1 | ClassService | **Aucun contrôle de droit** ; boucle serveur de jusqu'à 100 000 tirages | À DURCIR | Coût CPU si exposé ; droit manquant |
| 52 | DebugGrantClass | function (Debug) | classe oui | 10 / 5 | ClassService.grantBook | **Aucun contrôle de droit** | À DURCIR | Seul le gate de création protège ce remote |
| 53 | DebugGrantNonCommon | function (Debug) | aucun | 5 / 1 | ClassService | **Aucun contrôle de droit** | À DURCIR | Seul le gate de création protège ce remote |
| 54 | GetMarketState | function | aucun | 5 / 1 | MarketService | Présence en ville et chargement du joueur | OK | |
| 55 | MarketTrade | function | action oui (4), clé 3..64, quantité 1..9999, prix 1..1e8 | 5 / 2 | MarketService.trade | Ville (rayon de la cité), stock, écus (grand livre) | OK | |
| 56 | MarketCancel | function | ordre 1..64 | 8 / 2 | MarketService.cancel | Ordre appartenant au joueur (`market.cancel`) | OK | |
| 57 | MarketClaimEcus | function | aucun | 4 / 1 | MarketService.claimEcus | Réclamation propre au joueur, ville | OK | |
| 58 | MarketClaimGoods | function | clé 3..64, quantité 1..1000000 | 10 / 4 | MarketService.claimGoods | Réclamation propre, capacité de transport (`too_heavy`) | OK | |
| 59 | MarketChanged | serverEvent | — | 1 / 1 | MarketService (push) | — | OK | Serveur vers client |
| 60 | DebugEcho | function (Debug) | chaîne 1..64, entier 0..1000 | 5 / 1 | init.server.lua | Renvoie l'entrée, aucun effet | OK | Non créé hors Studio ; sans effet |

Bilan : 51 OK, 9 À DURCIR (dont 7 Debug*, `MapTeleport` et `SetFinisher`), 0 DANGEREUX.

## 3. Remotes Debug* : sont-ils accessibles en production ?

Réponse : **non, aujourd'hui**. `RemoteService.start` ne crée aucun remote dont le nom commence par `Debug`
quand `enableDebug` est faux, et `init.server.lua` passe `enableDebug = RunService:IsStudio()`. Un client
ne peut donc pas envoyer d'appel à ces remotes sur le serveur publié. Ce n'est donc pas une faille critique.

Mais la protection ne tient qu'à une seule condition : la création du remote. Sept gestionnaires Debug*
(lignes 34, 47, 49 à 53) n'ont aucun contrôle de droit propre ; `DebugEcho` (ligne 60) ne fait que renvoyer son entrée. Si `enableDebug` devenait vrai en
production, n'importe quel joueur pourrait s'accorder des XP, des matériaux, des classes ou fixer son niveau.

**Correction exacte à appliquer dans `src/server/remotes/RemoteService.lua`** (fichier non possédé par ce lot) :

1. Ajouter, avec les autres `require` / en tête du fichier :
   ```lua
   local RunService = game:GetService("RunService")
   local AdminPolicy = require(Shared.logic.AdminPolicy)
   ```
   et une configuration d'administration fondée sur les UserId, par exemple
   `local ADMIN_CONFIG = AdminPolicy.fromLegacy(nil, { --[[ UserId à renseigner ]] }).config`.
2. Dans `process`, juste après le test `if handler == nil then ... end` et avant `pcall(handler, ...)`, insérer :
   ```lua
   -- Défense en profondeur : un remote de test ne s'exécute qu'à Studio ou pour un administrateur.
   if string.sub(name, 1, 5) == "Debug" and not AdminPolicy.canUseDebug(player.UserId, ADMIN_CONFIG, RunService:IsStudio()) then
       AuditLog.record("debug_denied", { userId = player.UserId, remote = name }, "warn")
       return false, nil
   end
   ```
3. Supprimer la table `DEBUG_REMOTES` (redondante avec le préfixe).

## 4. Autres constats

- `CombatActionService.watchMovement` (ligne ~317) compare le déplacement après une action mais ne fait que journaliser. Il est remplacé par le détecteur `AntiCheat` (service `AntiCheatService`), à brancher dans `init.server.lua`.
- `MapAdmin.lua` identifie l'administrateur par un nom, dans un module répliqué au client (`Shared`). Le détecteur et la politique admin par UserId (`AdminPolicy.lua`) remplacent cette logique ; `MapTeleportService` doit appeler `AdminPolicy.isAdmin(player.UserId, config)` au lieu de `MapAdmin.isAdmin`.
- Téléportations légitimes (voyage entre villes, réapparition) : elles doivent être couvertes par `AntiCheatService.grantGrace(player, seconds)` avant le déplacement, sinon le détecteur les renverrait en arrière.
- Les remotes `Debug*` restent présents dans le code serveur (`init.server.lua`, `ForgeService`, `ClassService`, `ProgressionService`, `LoadoutService`) : à retirer ou à isoler avant publication.

## 5. Limites

- Audit par lecture : les effets réels (stock, prix, cadence sous charge) ne sont pas exécutés. Rien n'est testé en Studio.
- Les gestionnaires `crafting.sellMaterial`, `stats.respec` et la logique du marché sont lus au niveau de leurs contrôles, pas ligne à ligne.
