# Fiche lot 15 : objets et artisanat

Date : 29 décembre 2026. Périmètre : 24 fichiers du lot 15 (source : `docs/analyse/REGISTRE.csv`, lignes `15 objets et artisanat,...`). Les 24 fichiers ont été lus en entier. Le registre se filtre par `^15 ` (la colonne « lot » contient « 15 objets et artisanat », pas « 15 »). Aucun test, aucune commande. Les fichiers hors lot cités ici n'ont été lus que pour vérifier un appel ou un drapeau (grep).

Légende : **vu** = ligne lue dans le code ; **supposé** = non prouvé, à vérifier.

## 1. Une ligne par fichier

### Client (5 contrôleurs et écrans de récolte, cuisine, forge)
| Fichier | Ce qu'il fait vraiment | Appelé par | État |
|---|---|---|---|
| `src/client/controllers/CuisineController.lua` | Cuisine partagée : état serveur, intentions (`CuisineCommencer`, `CuisineFinir`, `RepasPoser`…), invites sur tables et feux (tags `CuisineData.tableTag`, `fireTag`). `start` l.255. | personne : absent de `init.client.lua` et de tous les profils (`ServerConfig.lua:170-196`) | INCOMPLET (ne démarre jamais) |
| `src/client/controllers/ForgeController.lua` | Forge en cinq gestes côté joueur : ouverture (`Forge5Ouvrir`), choix, valider, nommer (`Forge5Finir`), équipement (`EquipWeapon` l.373), voisins (`GesturePlayed` l.595). `start` l.584. | personne (même constat) | INCOMPLET |
| `src/client/controllers/ForgeScene.lua` | Corps du forgeron : clips (`GestureTimeline`), outils tenus, chaleur du métal, particules. Module sans démarrage. | `ForgeController.lua` seul | INCOMPLET (chaîne forge 5 gestes) |
| `src/client/controllers/RecolteController.lua` | Gisement (jauge, `RecolteCommencer`/`RecolteTerminer`) et pêche (touche F l.25, `PecheLancer`, `PecheFerrer`, `PecheTirer`, `PecheEtat`). `start` l.358. | personne (absent de `init.client.lua`) | INCOMPLET |
| `src/client/ui/ArmorSkillBar.lua` | Trois boutons d'armure Z, X, Y (`UseArmorSkill`), recharge lue en `RenderStepped` l.173, pièces lues dans `State.forge`. | `init.client.lua:160` ; profil `val_daube` (`ServerConfig.lua:184`) | EN LIGNE |

### Écrans et composants UI (9)
| Fichier | Ce qu'il fait vraiment | Appelé par | État |
|---|---|---|---|
| `src/client/ui/ForgeAtelier.lua` | Écran de la forge en cinq gestes : qualités, chances (`pourcent` l.108), cartes de choix, nom, résultat (l.476). Ne décide rien. | `ForgeController.lua` (l.18) | INCOMPLET (dépend de la chaîne forge 5) |
| `src/client/ui/ItemCompareBadge.lua` | Pastille « +x / −x ». Dit lui-même (l.7) « ce fichier ne le branche à rien ». | personne (grep : aucun `require` hors du fichier) | INCOMPLET (non branché) |
| `src/client/ui/ItemDetail.lua` | Fiche d'objet : arme (compétences, maintien 0,3 s l.39), armure, matériau (provenance, recettes l.225-232), consommable. | `InventoryDoll.lua:17`, `InventoryPage.lua:14`, `ShopPage.lua:15`, `ForgePage.lua:11` | EN LIGNE (textes en français en dur, voir §5) |
| `src/client/ui/ItemIcon.lua` | Icône : arme (`WeaponPreview`), armure (mannequin l.155-196), matériau et consommable (planche d'images, sinon glyphe). Niveau et quantité. | `ItemDetail`, `ForgeAtelier` (l.15), `ForgePage`, `ArsenalPage` via `WeaponPreview` | EN LIGNE |
| `src/client/ui/RarityFrame.lua` | Contour de rareté (simple, double, gemmes, or vivant) ; bande de rang `band` l.165 ; `textColor` l.145 pour texte sur papier. | `ItemIcon.lua:18`, `ItemDetail.lua:21`, `ShopPage.lua:147` (band), `ClassesPage.lua:72,87` et `ArsenalPage.lua:226,257` (textColor) | EN LIGNE |
| `src/client/ui/WeaponPreview.lua` | Aperçu 3D d'une arme dans un `ViewportFrame`, clone du modèle `ReplicatedStorage.WeaponVisuals` (l.52). | `ItemIcon.lua:224-225`, `ArsenalPage.lua:253` | EN LIGNE |
| `src/client/ui/pages/ArsenalPage.lua` | Page Arsenal (créateur et Studio), équipement via `ArsenalEquip` l.70, skins via `WeaponSkinSelect` l.91. Gate `ArsenalAccess` l.320. | `Hud.lua:25, 90-93, 253` | EN LIGNE |
| `src/client/ui/pages/CuisinePage.lua` | Page Cuisine. Son en-tête (l.6-7) demande `PageManager.register` dans Hud et `CuisinePage.hook()`. Aucun des deux n'existe. | personne (grep : pas de référence dans Hud) | INCOMPLET (page non enregistrée) |
| `src/client/ui/pages/ForgePage.lua` | Page Forge : forge libre (`ForgeFree` l.180), boutique forgeron (`BuyWeapon` l.274), objets fabriqués, détail. | `Hud.lua:21, 64` | EN LIGNE |

### Serveur (10)
| Fichier | Ce qu'il fait vraiment | Appelé par | État |
|---|---|---|---|
| `src/server/services/ArmorModelService.lua` | Charge les maillages d'armure (`InsertService:LoadAsset`, 4 en parallèle, 3 essais) dans `ReplicatedStorage.ArmorVisuals`. Échec : Parts d'origine (l.4). | `init.server.lua:260-262` ; `PLAYER_SERVICES` (`ServerConfig.lua:162`) | EN LIGNE |
| `src/server/services/CraftingService.lua` | Recettes hors forge (`CraftRecipe` l.150, `Workstation`), consommables (`UseConsumable`, cooldown l.191), vente de matériaux (`SellMaterial`, `PotionShop`). | `init.server.lua:236-238` ; `ServerConfig.lua:159` | EN LIGNE (doublon partiel de `ForgeService.Craft`, §5) |
| `src/server/services/ForgeFeux.lua` | Les huit « feux » de trempe (l.16-67, secret serveur). `regles` l.70 ; `fiche` utilisé par `ForgeService` l.208. | `ForgeService.lua:27`, `ForgeGestesService.lua:16` | EN LIGNE (pour la fiche) ; liste des feux : seule la forge 5 gestes s'en sert, elle est dormante |
| `src/server/services/ForgeGestesService.lua` | Relie `ForgeSeance` au profil et aux remotes `Forge5Ouvrir` (l.114), `Forge5Choisir`, `Forge5Valider`, `Forge5Finir`. Filtre de texte (l.72-78). `start` l.52. | personne : absent de `init.server.lua` et de tous les profils | INCOMPLET (ne démarre jamais) |
| `src/server/services/ForgeService.lua` | Cœur de la forge : forge libre `forgeFree` (l.303-448), `BuyWeapon` l.469, `EquipWeapon` l.510, `Craft` l.538, `EquipArmor` l.599, `DebugGrant*` l.637-676. `addMaterial`, `grantDrop` pour le butin. | `init.server.lua:233` ; `PLAYER_SERVICES` ; appelé par `LootService`, `ShopService`, `QuestService`, `WorldService`, `NpcService`, `RewardService`, `ChestService` | EN LIGNE |
| `src/server/services/GatherRegionService.lua` | Récolte par région (`RecolteCommencer` l.402, `RecolteTerminer` l.403), gisements posés autour des joueurs, plafonds via `GatherRules`. Démarre seulement si `ServerConfig.features.recolte` (l.388). | personne : absent de `init.server.lua` et des profils | INCOMPLET (drapeau absent, voir §5) |
| `src/server/services/GatherService.lua` | Ancienne récolte : points posés (`GatherBuilder`), prompt `Triggered` l.140, pas de `GatherRules`. | `init.server.lua:245-247` ; profil `ancien` seulement (`ServerConfig.lua:276`) | DÉPASSÉ (doublon de `GatherRegionService`, profil refusé à Orrevane `ServerConfig.lua:261`) |
| `src/server/services/GatherShared.lua` | Outils communs récolte et pêche : lecteur de relief (l.23), registre des plafonds par joueur (`ledgers` l.20, en mémoire), heure de jeu (l.34), `enabled(flag)` l.30. | `GatherRegionService.lua:16`, `PecheService.lua:23` | INCOMPLET (ne sert qu'aux deux services dormants) |
| `src/server/services/LoadoutService.lua` | Arme tenue (modèle Blender ou Parts de secours), rangement dans le dos (`carry` l.393), skins (`setSkin` l.721), arsenal (`ArsenalEquip` l.802), rafraîchissement toutes les 2 s (l.814-821). | `init.server.lua:254-256` ; `PLAYER_SERVICES` ; `CombatActionService`, `DestinyService`, `ForgeService` | EN LIGNE |
| `src/server/services/PecheService.lua` | Pêche : lancer (`PecheLancer`, eau dans l'axe l.97-115), ferrer, tirer, prise plafonnée (l.162-204), tick 0,1 s. Démarre seulement si `features.peche` (l.243). | personne : absent de `init.server.lua` et des profils | INCOMPLET (drapeau absent) |

## 2. Comment ça marche ensemble

**Forge libre (en ligne)** : le joueur ouvre la page Forge (`ForgePage.lua`). Il envoie `ForgeFree` (catégorie, texte de matériaux, niveau). `ForgeService.forgeFree` (l.303) vérifie l'enclume (`nearestForge` l.88, tags `Forge` et `PointCarte`/`enclume`), la catégorie, le sac, les matériaux (`Smithing.parseMaterials`), puis consomme les matériaux, tire l'échec puis la rareté, crée l'objet dans `data.items`, signe l'artisan (`sign` l.83), ajoute de l'XP de forge, pousse `ForgeChanged`.

**Arme équipée et apparence (en ligne)** : `LoadoutService.refresh` (l.627) lit l'arme équipée (`data.equippedWeaponId`) ou l'arsenal, appelle `dress` (l.514) qui pose le modèle `ReplicatedStorage.WeaponVisuals` ou la forme de secours, puis `carry` ; les armures passent par `ArmorBuilder.attach`. `ArmorSkillBar` (client) lit `State.forge` et appelle `UseArmorSkill`.

**Artisanat hors forge (en ligne)** : `CraftRecipe` (station `Workstation`), `UseConsumable` (soin, cooldown), `SellMaterial` (`PotionShop`), `CraftingService.lua:150-222`.

**Forge en cinq gestes (dormante)** : la chaîne complète existe (`ForgeController` → `ForgeAtelier` / `ForgeScene` → remotes `Forge5*` → `ForgeGestesService` → `ForgeSeance` hors lot). Aucun maillon ne démarre : pas de `controller("ForgeController")` dans `init.client.lua`, pas de `service("ForgeGestesService")` dans `init.server.lua`, pas dans les profils.

**Récolte et pêche (dormantes)** : client `RecolteController` (non démarré), serveur `GatherRegionService` et `PecheService` (non démarrés, et leurs drapeaux `recolte` et `peche` n'existent pas dans `ServerConfig.lua`). Seule la récolte de l'ancien profile (`GatherService`) est lancée, et elle est refusée à Orrevane.

**Cuisine (dormante)** : `CuisineController` et `CuisinePage` existent, mais le contrôleur n'est jamais démarré et la page n'est pas enregistrée. Le service serveur de la cuisine n'est pas dans ce lot : à chercher (supposé : hors lot).

## 3. État, un seul mot par système
- Équipement visible, armes et armures portées (`LoadoutService`, `ArmorModelService`) : **EN LIGNE** (`init.server.lua:254-262`).
- Forge libre, boutique forgeron, objets fabriqués (`ForgeService`, `ForgePage`) : **EN LIGNE**.
- Artisanat et consommables (`CraftingService`) : **EN LIGNE**.
- Icônes, fiches, rareté, aperçus (`ItemIcon`, `ItemDetail`, `RarityFrame`, `WeaponPreview`) : **EN LIGNE**.
- Arsenal (page réservée au créateur) : **EN LIGNE**.
- Compétences d'armure (`ArmorSkillBar`) : **EN LIGNE**.
- Forge en cinq gestes : **INCOMPLET** (chaîne non démarrée ; logique `ForgeSeance` non lue).
- Cuisine : **INCOMPLET** (non démarrée, page non enregistrée).
- Récolte par région, pêche : **INCOMPLET** (drapeaux absents, non démarrées côté client).
- Ancienne récolte `GatherService` : **DÉPASSÉE** (doublon, profil refusé).
- Pastille de comparaison `ItemCompareBadge` : **INCOMPLET** (jamais utilisée).

## 4. Pour brancher (sans rien faire ici)
- **Forge en cinq gestes** : ajouter `service("ForgeGestesService")` dans `init.server.lua` ; ajouter `"ForgeGestesService"` au profil `val_daube` (`ServerConfig.lua:154-168` ou `PLAYER_SERVICES`) ; ajouter `controller("ForgeController", ...)` dans `init.client.lua` ; vérifier que `ForgeGestesData.gestes` a une entrée par étape (voir §5, point 7). Remotes : `Forge5Ouvrir`, `Forge5Choisir`, `Forge5Valider`, `Forge5Finir`, `GesturePlayed` (la déclaration est dans `src/shared/data/remotes/Forge.lua`, hors lot). Textes : clés `forge5_*` (`textes/Forge`, hors lot). Pas de drapeau.
- **Cuisine** : `CuisineController.start()` dans le démarrage client ; enregistrer `CuisinePage` dans Hud (`PageManager.register`) et appeler `CuisinePage.hook()` (supposé : `.claude/branchement/cuisine.md` le décrit, non lu). Service serveur à identifier (hors lot).
- **Récolte et pêche** : ajouter `recolte = true` et `peche = true` (ou équivalent) dans `ServerConfig.features` (absents aujourd'hui) ; ajouter `GatherRegionService` et `PecheService` aux services ; ajouter `RecolteController` aux contrôleurs client (touche F). Attention : `GatherRegionService` et `PecheService` n'ont pas non plus de `require` dans `init.server.lua`.
- **Objets attendus dans la place** : tag `Forge` (pièce ou attache) : `ForgeService.lua:45`, posé par `GreyboxService.lua:161` ; attache `PointCarte` nommée `enclume` : `ForgeService.lua:47-48`, `ForgeController.lua:93-95` ; tag `Workstation` (`CraftingService.lua:24`) et `PotionShop` (`CraftingService.lua:25`), posés par `GreyboxService.lua:212-219` et `NpcService.lua:951-960` ; dossier `ReplicatedStorage.WeaponVisuals` pour les armes en Blender (`LoadoutService.lua:539`, `WeaponPreview.lua:122`), sinon formes de secours ; dossier `ReplicatedStorage.ArmorVisuals` créé par `ArmorModelService` ; `Workspace.Gathering` et `Workspace.GatheringRegion` créés par le code.
- **Attribut de lieu** : `Lieu` sur l'enclume ou un parent (`ForgeGestesService.lua:26-27`).
- **Champs de sauvegarde** : `items`, `equipment`, `equippedWeaponId`, `materials`, `forgeLevel`, `forgeXp`, `ecus`, `classId`, `matchmaking.equipmentScore` (`ForgeService.lua:147`), `consumables`, skills par activité (`CraftingService.lua:52-61`). Non sauvegardés : `ledgers` (GatherShared l.20), états de pêche (PecheService l.40), `arsenal` (LoadoutService l.588, reconstruit à la session), `lastUse` (CraftingService l.29). Le champ `mentor.techniques` cité par `ForgeFeux.lua:15` n'est pas lu ici.
- **Textes** : `weapon_<id>`, `category_<cat>`, `arsenal_*`, `forge_*`, `forge5_*`, `cuisine_*`, `recolte_*`, `peche_*`, `item_rarity_*`, `material_*`, `consumable_*`, `station_*`, `interfaces_niveau`, `interfaces_fermer`. Présence non vérifiée (modules hors lot).

## 5. Pièges et bugs vus (fichier:ligne)
1. **Drapeaux absents** : `GatherRegionService.lua:388` et `PecheService.lua:243` testent `features.recolte` et `features.peche` ; `GatherShared.lua:30-31` lit `features[flag]`. Aucune de ces deux clés n'apparaît dans `ServerConfig.lua` (recherche sans résultat). Ces services ne peuvent donc jamais démarrer, même branchés.
2. **Textes en français en dur** : `ItemDetail.lua` l.159 (« maintenir pour lire »), l.199, 208, 218, 223 (« Rareté propre », « Poids », « Provenance », « Usages »), l.297, 301-302, 309-312, 319, 324, 336, 351-353, 359, 373-374, 381-383, 397 ; `ForgePage.lua` l.22-43 (noms de catégories) et l.139 (« Niveau de l'objet »). En anglais, ces textes restent français.
3. **Contraste du nom de rareté** : `ItemDetail.lua:287` colore le nom de rareté avec `RarityFrame.color`. `RarityFrame.lua:140-145` dit que la couleur « pour un texte sur papier » est `RarityFrame.textColor` (le légendaire tombe à 2,6 : 1). `ArsenalPage.lua:226, 257` et `ClassesPage.lua:72,87` l'utilisent. À vérifier sur le fond réel de `ItemDetail`.
4. **Glyphes en double** : `ItemIcon.lua:39` (`poudre = "Po"`), `ItemIcon.lua:59` (`poisson = "Po"`) et `ItemIcon.lua:258` (consommable `"Po"`). Deux familles et les consommables partagent les deux mêmes lettres. Visible seulement sans image de planche.
5. **Garde absente dans la boucle des voisins** : `ForgeController.lua:573` lit `ForgeGestesData.gestes[etape]` sans garde, alors que `ForgeController.lua:552` garde `ForgeAnimData.gestes[etape]`. Si `ForgeGestesData.gestes` n'a pas la clé, l'erreur tombe dans la boucle. Supposé : clé présente ; à vérifier dans `ForgeGestesData` (hors lot). `ForgeController.lua:357` utilise `ForgeGestesData.gestes.finir`, donc la table existe.
6. **Butin non signé** : `ForgeService.lua:283-290` (`grantDrop`) ne fait pas `sign(...)`, alors que la forge libre et `Craft` le font (l.399, 430, 574). Un objet de butin n'a pas de nom d'artisan. Peut être voulu ; à décider.
7. **Entrées du client non bornées côté service** : `ForgeService.lua:329` passe le texte de matériaux du client à `Smithing.parseMaterials` sans longueur maximale ; `ForgeService.lua:340` compare `entry.count` sans vérifier qu'il est positif ; `ForgeService.lua:562-572` transmet `onFailure` (chaîne du client) à `forge.craft` sans contrôle visible. Tout peut être sûr dans les modules hors lot : à vérifier.
8. **Mode simple accepté du client** : `GatherRegionService.lua:238` (`begin`) reçoit `easy` du client (`RecolteController.lua:123` l'envoie depuis `RecolteSimple`). Le serveur ne revérifie pas ce choix ici. Vérifier dans `GatherRules.begin` (hors lot).
9. **Deux chemins de fabrication** : `ForgeService.lua:538` (`Craft`, appelle `forge.craft`) et `CraftingService.lua:150` (`CraftRecipe`, appelle `crafting.craft`). Même idée, deux logiques, deux remotes. DOUBLON à trancher.
10. **Deux chemins d'équipement** : `ForgeService.lua:510` (`EquipWeapon`, utilisé par `ForgeController.lua:373`) et `LoadoutService.lua:802` (`ArsenalEquip`, utilisé par `ArsenalPage.lua:70`). Ils se coordonnent (`ForgeService.lua:529` vide l'arsenal). Ce n'est pas un bug, mais deux entrées pour une même action.
11. **Ancienne récolte sans plafond** : `GatherService.lua:79-122` (`onTrigger`) ne passe ni par `GatherRules` ni par le registre des plafonds : pas de `require` de `GatherRules` dans le fichier (l.5-24). Sans gravité tant que le profil `ancien` est refusé.
12. **Pushes incohérents** : `CraftingService.lua:111-114` (`push`) appelle aussi `ProgressionService.pushInitial`, mais `CraftingService.lua:137-141` (`pushInitial`) ne le fait pas. Mineur.
13. **Oubli au départ** : `CraftingService.lua:225` (`forget`) efface `lastUse`. Aucun appelant trouvé dans `src` par grep sur `CraftingService.forget` (résultat non exhaustif, supposé : appelé depuis un autre service ; à vérifier).
14. **Coût d'aperçus** : `ItemIcon.lua:224-225` crée un `ViewportFrame` avec un clone du modèle (`WeaponPreview.lua:52`) pour chaque icône d'arme ; `ItemIcon.lua:168` construit un mannequin par icône d'armure. Les grilles de `ForgePage.lua:290-319` et des inventaires en font beaucoup. Risque de fluidité sur téléphone : à mesurer, non mesuré ici.
15. **Repli d'identifiant** : `LoadoutService.lua:680` remplace un arme introuvable par `category .. "_001"`, identifiant non vérifié contre le catalogue. Repli de secours sans erreur. Mineur.

## 6. Écarts avec le plan et le guide
- Non vérifiés ici : `PLAN_DIRECTEUR.md` et `GUIDE_INTERFACES_ET_JEU.md` ne font pas partie du lot. Les en-têtes citent « plan directeur §15.4 », « §5.1 », « §15.5 » (`ForgeAtelier.lua:2`, `ForgeFeux.lua:2`, `ForgeService.lua:82`). Écart non prouvé.
- Plan (`08_PLAN.md`, `FEUILLE_DE_ROUTE`) : la forge en cinq gestes est décrite comme acquise dans les en-têtes des fichiers mais n'est pas branchée. Écart réel entre la documentation de code et l'état jeu.
- La règle « tout objet fabriqué porte le nom de son artisan » (`ForgeService.lua:82`) n'est pas tenue pour le butin (point 6).
- `ItemCompareBadge.lua:7` annonce une infobulle d'équipement qui n'existe pas dans ce lot.

## 7. Non lu ou non vérifié
- Tous les fichiers du lot sont lus en entier. Restent hors lot et seulement cités : `Strings`, `textes/Forge`, `textes/Recolte`, `CuisineData`, `Cuisine`, `ForgeSeance`, `ForgeGestes`, `ForgeAnimData`, `ForgeGestesData`, `GatherRules`, `GatherSpots`, `GatherRegions`, `Peche`, `PecheData`, `WeaponSkin`, `WeaponAccess`, `ItemStats`, `Smithing`, `Forge`, `LootService`, `DataService`, `ServerConfig` (lu seulement les profils et les listes, l.140-287), `init.server.lua` (lu 228-267 et grep), `init.client.lua` (grep seul), `Hud.lua` (grep seul), `CuisineService` (introuvable dans ce lot).
- Non prouvé : qu'aucun autre fichier n'appelle `GatherService.lua` ou `PecheService.lua` sous un autre nom ; qu'aucun autre service démarre `ForgeGestesService` (la recherche n'a porté que sur `init.server.lua` et `ServerConfig.lua`).
