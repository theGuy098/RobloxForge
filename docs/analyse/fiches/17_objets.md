# Fiche lot 17 : objets et artisanat

Lecteur : lecteur-17. Date : 29 décembre 2026. Périmètre : 34 fichiers du registre, lignes 424 à 457 de `docs/analyse/REGISTRE.csv` (préfixe `17 objets et artisanat`). Le motif donné (`^"?17"?,`) ne trouve rien : le lot est repéré par `^17 `. Lecture à la main (Read, Grep, Glob). Aucune commande, aucun test.

Lus en entier : 32 fichiers. Lus partiellement : `WeaponSkins.lua` (l.1-80 sur 1695) et `WeaponVfx.lua` (l.1-120 sur 1571), faute de temps de lecture ; leur reste est généré ou répétitif et n'a pas été vérifié.

Notation : « vu » = lu dans le code (fichier:ligne). « Supposé » = déduit du nom, du registre ou d'une autre fiche, non vérifié.

## 1. Une ligne par fichier

### Données
| Fichier | Ce qu'il fait | Appelé par | État |
|---|---|---|---|
| `src/shared/data/WeaponCatalog.lua` (89 l.) | 12 armes de départ (l.37-54) + 312 variantes en une chaîne (l.58), 26 par catégorie, 4 raretés. Matière : `lingot_fer` pour les métaux, `planche_cendre` sinon (l.31-34). | Armes ; `ItemCompare.lua:8` | EN LIGNE (registre : tests 15) |
| `src/shared/data/WeaponSkins.lua` (1695 l., lu l.1-80) | Généré par `tools/gen_weapon_skins.py` (l.2 : ne pas éditer). 23 codes de matière (l.9-32), teintes et reflets par rareté (l.42-65), 3 skins par arme (l.67+). | `remotes/Skins.lua` | PRÊT À BRANCHER (registre : prépare val_daube). Non vérifié en entier |
| `src/shared/data/WeaponVfx.lua` (1571 l., lu l.1-120) | Effets d'arme : clés `attack_<cat>`, `critical_<cat>`, `aura_<cat>_<rareté>` (l.3). Couches sweep, trail, burst, flash, aura. | `src/client/controllers/VfxController.lua:45` (`load("WeaponVfx")`) | Chargé par le client (vu). Format de `shared/logic/Vfx.lua` non lu. Registre : « charge par aucun profil » |
| `src/shared/data/textes/Atelier.lua` (51 l.) | Textes FR et EN de l'atelier et de l'histoire d'un objet (`atelier_*`). Placeholders `{1}`, `{2}`. | `ItemHistory` (lot 17), écrans atelier | EN LIGNE (registre) |
| `src/shared/data/textes/Cuisine.lua` (272 l.) | 16 plats (l.7-104) avec nom et phrase, libellés `cuisine_*` FR (l.106-183) et EN (l.185-262). Placeholders `%s`. | Cuisine (lot 15) | CHARGÉ PAR AUCUN PROFIL (registre) |
| `src/shared/data/textes/Forge.lua` (204 l.) | Textes de la forge en cinq gestes FR et EN (`forge5_*`), phrases de Haldren (l.14-18), noms de lames (l.80-90). | Forge (lot 15) | CHARGÉ PAR AUCUN PROFIL (registre) |
| `src/shared/data/textes/Recolte.lua` (124 l.) | Textes récolte et pêche FR et EN (`recolte_*`, `peche_*`), noms de poissons (l.53-62). | Récolte (lot 15) | CHARGÉ PAR AUCUN PROFIL (registre) |

### Remotes
| Fichier | Ce qu'il fait | Appelé par | État |
|---|---|---|---|
| `src/shared/data/remotes/Atelier.lua` (53 l.) | `AtelierQuote`, `AtelierRepair`, `AtelierMelt`, `AtelierUpgrade`, `AtelierName`, `AtelierAsk`, `AtelierAccept`, événement `AtelierAsked` (l.36-50). Le prix est décidé par `RepairService` (l.3-4). | `RemoteDefinitionsExtra` | EN LIGNE (registre). `RepairService.lua:301` enregistre `AtelierMelt` (vu) |
| `src/shared/data/remotes/Cuisine.lua` (107 l.) | `CuisineEtat`, `CuisineCommencer`, `CuisineFinir`, `RepasPoser`, `RepasAsseoir`, `RepasLever`, `RepasServir`, événements `CuisineChanged`, `RepasTable`, `RepasMeal`, `CuisineSon`. Choix lus dans `CuisineData.choices` (l.15-21). | `RepasService.lua` (vu) | EN LIGNE (registre) |
| `src/shared/data/remotes/Forge.lua` (55 l.) | `Forge5Ouvrir`, `Forge5Choisir`, `Forge5Valider`, `Forge5Finir` (l.22-52). | `ForgeGestesService.lua` (supposé d'après le commentaire l.2-3) | EN LIGNE (registre) |
| `src/shared/data/remotes/Recolte.lua` (67 l.) | `RecolteCommencer`, `RecolteTerminer`, `PecheLancer`, `PecheFerrer`, `PecheTirer`, `PecheAnnuler`, `PecheEtat`. | `GatherRegionService.lua`, `PecheService.lua` (supposé) | EN LIGNE (registre) |
| `src/shared/data/remotes/Skins.lua` (31 l.) | Une remote, `WeaponSkinSelect`, entier de 1 à 3 (l.26). Vérifie `WeaponSkin.COUNT` (l.16). | `LoadoutService.setSkin` (commentaire l.5-6) | EN LIGNE (registre) |

### Logique : armure
| Fichier | Ce qu'il fait | Appelé par | État |
|---|---|---|---|
| `src/shared/logic/ArmorBuilder.lua` (403 l.) | Habille un R15 : maillage importé (`attachMaillages` l.246) ou primitives (`partFor` l.146). `recolor` l.289, `mannequin` l.369. | `InventoryDoll.lua:11,138`, `ItemIcon.lua:10,174`, `ArmorModelService.lua:10`, `LoadoutService.lua:15,651-653` (vu) | EN LIGNE |
| `src/shared/logic/ArmorDefense.lua` (54 l.) | Réduction des dégâts d'une tenue : poids par pièce (l.15-16), plafond `MAX = 0.4` (l.13). | `CombatService.lua:12,204` (vu) | EN LIGNE |
| `src/shared/logic/ArmorMeshPlan.lua` (211 l.) | Planification pure : nom `<id>__<Os>__<rôle>` (l.4-5), 15 os (l.27-43), 7 rôles (l.46), matière par rôle (l.130-150), plaque par thème (l.108-121), tons (l.170), détails (l.177-180), facteur Fabric (l.194-200). | `ArmorBuilder`, `ArmorModelLoader` | EN LIGNE |
| `src/shared/logic/ArmorModelLoader.lua` (62 l.) | Quels patrons charger (`plan` l.40), URL `rbxassetid://%d` (l.30-37), validation d'un patron (l.51). | `ArmorModelService.lua:11,84-123` (vu) | EN LIGNE |

### Logique : artisanat, cuisine, forge
| Fichier | Ce qu'il fait | Appelé par | État |
|---|---|---|---|
| `src/shared/logic/Crafting.lua` (277 l.) | Artisanat hors forge : XP par activité (l.85-87), facteur trivial (l.89-95), plafond horaire (l.96-98), `craft` (l.144), consommables, achat, vente, `validate` (l.233). | `CraftingService.lua:12,22` (vu) | EN LIGNE |
| `src/shared/logic/Cooking.lua` (198 l.) | Ancienne cuisine et alchimie : recettes `CookingData`, qualité, péremption, un plat actif par catégorie (`activeBuffs` l.178). | Aucun `require` dans `src` (Grep vu) | DOUBLON et DORMANT (voir piège 5) |
| `src/shared/logic/Cuisine.lua` (292 l.) | Cuisine au doigt : 4 choix, 16 plats (l.36-39), `range` (l.193), `gainXp` (l.244). Requiert `../data/CuisineData`. | Consommé par `CuisineSession.lua:6` | PRÊT À BRANCHER ; doublon partiel de `Crafting` (piège 4) |
| `src/shared/logic/CuisineSession.lua` (252 l.) | Déroulé d'un plat : `begin` (l.91), `finish` (l.138), `take`/`putBack`, `eat` (l.220), `bonus`, `readyList`. Requiert `./Cuisine`, `./Repas`. | `RepasService.lua:14,54-637` (vu) | EN LIGNE si `RepasService` tourne ; registre : « charge par aucun profil » |
| `src/shared/logic/Durability.lua` (206 l.) | Usure (`wear` l.129, `wearItem` l.76), alerte (`alert` l.149), réparation (`repair` l.165, `repairCost` l.178). Deux efficacités : `itemEfficiency` (l.66, plancher 0,3) et `efficiency` (l.141, plancher 0,6). | `ProgressionService.lua:16,60` (`itemEfficiency`, vu) ; `ArmorDefense.lua:46` | EN LIGNE ; comment incohérent (piège 2) |
| `src/shared/logic/Enchanting.lua` (284 l.) | Gemmes et runes : `socket` (l.134), `unsocket` (l.178), `apply` (l.218) avec pitié (l.198-201), `statBonus` (l.261). Requiert `EnchantData`. | Aucun appelant trouvé dans `src` (Grep vu) | DORMANT |
| `src/shared/logic/Forge.lua` (235 l.) | Moteur de forge : rareté (l.89-115), niveau d'objet (l.117), XP (l.138), échec (l.151), `craft` atomique (l.166). Requiert `./DataSchema`. | `ForgeGestes.lua:9` (vu) | EN LIGNE (via ForgeGestes) |
| `src/shared/logic/ForgeGestes.lua` (562 l.) | Règles de la forge en cinq gestes : matières par place (l.85), empreinte FNV-1a sur 5 lettres (l.108-122), signature 14 octets (l.368, lire l.382), fiche (l.421), `forger` (l.468), transaction. | `ForgeFeux.lua:7,70`, `ForgeSeance.lua:10` (vu) | PRÊT À BRANCHER |
| `src/shared/logic/ForgeSeance.lua` (505 l.) | Déroulé serveur : brouillon dans `settings.options` (`BROUILLON` l.45, `garder` l.134), `valider` (l.322), `finir` (l.396), `nommer` (l.358), `abandonner` (l.483), `oublier` (l.496). | `ForgeGestesService.lua:11,57` (vu) | PRÊT À BRANCHER |

### Logique : récolte
| Fichier | Ce qu'il fait | Appelé par | État |
|---|---|---|---|
| `src/shared/logic/GatherBuilder.lua` (284 l.) | Modèles en Parts des points de récolte (`build` l.31), outils tenus (`buildTool` l.210). | `GatherRegionService.lua:13`, `GatherService.lua:13`, `PecheService.lua:12` (vu) | EN LIGNE |
| `src/shared/logic/GatherPlan.lua` (121 l.) | Ancien placement des points : deux tentatives par case, relief et région par nom (`sylve`, `brume`, l.52-53). `pick` (l.84), `FAMILIES` (l.108-114). | `GatherService.lua:15,27,95` (vu) | DOUBLON de `GatherSpots` ; registre : « ancien jeu seulement » |
| `src/shared/logic/GatherSpots.lua` (201 l.) | Nouveau placement : `cell` (l.76), filtre par biome, pente, rive (l.54-63), niveau par distance (l.47), `pool` (l.147), `stock` (l.193). | `GatherRegionService.lua:17,157,202-331` (vu) | EN LIGNE |
| `src/shared/logic/GatherRules.lua` (182 l.) | Règles serveur : `begin` (l.60), `finish` (l.99), `take` (l.137), `capUnits` (l.146), `xp` (l.157). | `GatherRegionService.lua:255-355`, `GatherShared.lua:14`, `PecheService.lua:14,168,184` (vu) | EN LIGNE |

### Logique : objets
| Fichier | Ce qu'il fait | Appelé par | État |
|---|---|---|---|
| `src/shared/logic/ItemCompare.lua` (320 l.) | Écart de stats entre objet porté et candidat : `resolve` (l.74), `diff` (l.153), `format` (l.303), `formatNumber` (l.256). Requiert `WeaponCatalog`, `ArmorData`, `EquipmentData`. | `CharacterSheetPage.lua:18,93,109` (vu) | EN LIGNE (page fiche, flag éteint, voir lot 03) |
| `src/shared/logic/ItemHistory.lua` (158 l.) | Histoire d'un objet : au plus 12 lignes codées, `WEIGHTS` (l.12-23), `add` (l.84), `sign` (l.147), `setGivenName` (l.129). | `ForgeService.lua:30,84`, `RepairService.lua:13,204` (vu) | EN LIGNE |
| `src/shared/logic/ItemStats.lua` (274 l.) | Puissance par niveau et rareté (`power` l.100), facteur de dégâts (l.118), `variantBonus` (l.95), piles (`groupItems` l.231), amélioration `itemBonus` (l.183). | Presque tout le lot. `ProgressionService.lua` (supposé) | EN LIGNE |
| `src/shared/logic/MaterialInfo.lua` (78 l.) | Textes de la fiche matériau : `STATS`, `ELEMENTS`, `USAGES`, `source` (l.63). | `ItemDetail.lua:17,199-221` (vu) | EN LIGNE |
| `src/shared/logic/Melt.lua` (82 l.) | Fonte d'un objet : `units` (l.12), `quote` (l.22), `apply` (l.53) : l'objet disparaît, rend des matériaux. | `RepairService.lua:14,119,150` (vu) | EN LIGNE |

## 2. Comment ça marche ensemble
1. Forge en cinq gestes : le client envoie un choix (`Forge5Choisir`) → `ForgeGestesService` → `ForgeSeance.choisir` (l.298) : le brouillon part dans `settings.options` (`garder`, l.134). Chaque geste passe par `valider` (l.322) avec une durée (`dureeGeste`). `Forge5Finir` → `ForgeSeance.finir` (l.396) → `nommer` (filtre de nom) → `ForgeGestes.forger` (l.468) : signe l'objet (`ItemHistory.sign`), retire les matières, ajoute l'objet et l'XP de forge (`Forge.addForgeXp`).
2. Armure : le serveur appelle `ArmorBuilder.attach` (`LoadoutService.lua:651`). Un patron `ArmorVisuals.<id>` est prioritaire sinon des primitives. `ArmorDefense.reduction` (`CombatService.lua:204`) donne la réduction des dégâts.
3. Réparation et fonte (atelier) : `RepairService` vérifie droits, distance et filtre, puis `Melt.apply` (`RepairService.lua:150`) et `ItemHistory.setGivenName` (l.204).
4. Cuisine : `RepasService` → `CuisineSession.begin` / `finish` (l.462, l.485) → `Cuisine.result` pour la fourchette.
5. Récolte : `GatherRegionService` place les nœuds (`GatherSpots.cell`, l.203), `GatherRules.begin` / `finish` (l.255, l.301) contrôlent distance et délai, `GatherRules.take` et `capUnits` plafonnent, `GatherSpots.pool` et `choose` tirent le matériau.

## 3. État de chaque système (un mot)
- Armure (affichage, réduction, planification) : **EN LIGNE**.
- Artisanat hors forge (`Crafting`) : **EN LIGNE**.
- Forge en cinq gestes (`ForgeGestes`, `ForgeSeance`) : **PRÊT À BRANCHER** (registre : prépare val_daube pour les règles, `ForgeGestesService` présent).
- Forge ancienne (`ForgeService`, lot 15) : **DOUBLON** de la forge en cinq gestes ; les deux coexistent (voir §5).
- Cuisine au doigt (`Cuisine`, `CuisineSession`) : **PRÊT À BRANCHER**, mais le registre dit « charge par aucun profil ».
- Cuisine et alchimie ancienne (`Cooking`) : **DORMANT / DOUBLON** de `Cuisine`.
- Gemmes et runes (`Enchanting`) : **DORMANT**.
- Récolte : **EN LIGNE** pour `GatherSpots` / `GatherRules` ; `GatherPlan` **DÉPASSÉ** (« ancien jeu seulement »).
- Fonte (`Melt`) : **EN LIGNE** (atelier).
- Textes de forge, cuisine et récolte : **CHARGÉS PAR AUCUN PROFIL** (registre).
- Effets d'arme (`WeaponVfx`) : chargé par le client (`VfxController.lua:45`), format non lu.

## 4. Pour brancher
- Forge en cinq gestes : `ForgeGestesService` et ses remotes `Forge5*` ; textes `textes/Forge.lua` ; profil : champ `settings.options` (clé `forge_brouillon`, `ForgeSeance.lua:45`).
- Cuisine : `RepasService`, remotes `remotes/Cuisine.lua`, `textes/Cuisine.lua`, `CuisineData` ; aucun profil ne le charge (registre).
- Récolte : `GatherRegionService`, `PecheService`, `GatherRegions` (non lu ici).
- Atelier : `RepairService`, remotes `remotes/Atelier.lua`, `textes/Atelier.lua`.
- Armures : patrons `ReplicatedStorage.ArmorVisuals.<id>` (remplis par `ArmorModelService`), ids dans `ArmorModelIds.lua`.
- Objets attendus dans la place : non vérifié dans ce lot.

## 5. Pièges et bugs vus
1. **Mauvais nom de catégorie** (lot 03, pour mémoire) : `ClassData.lua:133-154` écrit `baton_*`, le reste écrit `batons_*`. Hors de ce lot.
2. **Durabilité : deux planchers contradictoires.** `Durability.lua:3` dit « à 0 % il garde 60 % de ses stats ». `itemEfficiency` (l.66-73) renvoie 0,3 à 0 % (`BROKEN_EFFICIENCY`, l.50). `efficiency` (l.141-145) renvoie 0,6 à 0 %. `ProgressionService.lua:60` et `ArmorDefense.lua:46` utilisent `itemEfficiency`. À trancher.
3. **Commentaire périmé dans ArmorMeshPlan** : `ArmorMeshPlan.lua:194` dit « 1,8 pour la palette sombre, 1,3 pour la claire », mais la constante vaut 1,3 partout (l.194-195).
4. **Doublon Crafting / Cuisine.** `Cuisine.lua:98-104` (`owned`) = `Crafting.lua:43-49` (`ownedWithRarities`). `Cuisine.lua:118-130` (`take`) = `Crafting.lua:51-62`. `Cuisine.lua:244-274` (`gainXp`) reprend la fenêtre horaire et le facteur trivial de `Crafting.lua:85-98` et `168-185`.
5. **`Cooking.lua` n'est appelé par aucun `require`** (Grep vu sur `src`). Dormant. `CookingData.lua` existe. À supprimer ou garder comme référence : le créateur décide.
6. **`Crafting.lua` déclare deux fois `hasInputs`** : type (l.28 et l.35), table retournée (l.265 et l.271). Même fonction : sans effet, mais le type est ambigu.
7. **Forge : zéro conservé dans les matières.** `Forge.lua:168-187` retire sans supprimer la clé à zéro. `ForgeGestes.lua:549-552` le fait (`reste > 0 else nil`). Incohérence de nettoyage, sans perte.
8. **`ForgeGestes.lua:526-531`** : boucle de troncature sans sortie si la place restante devient négative. Le préfixe pèse environ 45 octets sur 64 : risque théorique seulement.
9. **`GatherRules.begin` (l.60-95)** n'interdit pas une deuxième ouverture pendant `ledger.open` : la session précédente est écrasée sans être refusée. Le jeton ancien ne peut plus finir (`finish`, l.104 : « jeton »). Pas une faille de gain, mais un geste perdu.
10. **Doublon de placement de la récolte.** `GatherPlan.lua:21-80` et `GatherSpots.lua:76-132` : même schéma (deux tentatives, tirage seedé, terrain, route). `GatherService` (ancien) et `GatherRegionService` (nouveau) coexistent. `GatherPlan` ne doit pas être touché.
11. **Doublon de forge.** `ForgeService.lua:84` signe avec `ItemHistory.sign` (ancienne forge) pendant que `ForgeGestes` fait la même chose (`ForgeGestes.lua:520`). Deux chemins de création d'arme.
12. **Textes de cuisine à deux conventions** : `%s` dans `textes/Cuisine.lua` et `textes/Forge.lua`, `{1}` dans `textes/Atelier.lua`. Le format n'est pas le même selon le module ; à noter avant de brancher.
13. **Requires relatifs** : `Cuisine.lua:7`, `CuisineSession.lua:6-8`, `ItemCompare.lua:7-10`, `ForgeGestes.lua:6-12` utilisent `require("../data/...")`. Même risque que le piège 10 du lot 03 : non vérifié dans Studio.

## 6. Écarts avec le plan et avec `GUIDE_INTERFACES_ET_JEU.md`
- Le plan §15.4 parle de la forge en cinq gestes : `ForgeGestes` la respecte. La forge ancienne (`ForgeService`) reste en place et crée aussi des armes (piège 11). Le plan ne dit pas lequel garder.
- `PLAN_DIRECTEUR.md` et `GUIDE_INTERFACES_ET_JEU.md` : non lus dans ce lot. Les commentaires citent PD §13.1, §15.4, §15.5, §15.6, §20.7.
- Le registre classe `textes/Cuisine.lua`, `textes/Forge.lua` et `textes/Recolte.lua` comme non chargés : le guide n'a pas été relu ici pour dire si la cuisine doit être en balade.

## 7. Non lu ou non vérifié
- `WeaponSkins.lua` : l.1-80 seulement (sur 1695).
- `WeaponVfx.lua` : l.1-120 seulement (sur 1571). `shared/logic/Vfx.lua` non lu.
- Hors lot, cités seulement : `Repas.lua`, `Smithing.lua`, `Seeded.lua`, `DataSchema.lua`, `CuisineData.lua`, `CookingData.lua`, `EnchantData.lua`, `ForgeGestesData.lua`, `MaterialData.lua`, `AtelierData.lua`, `EquipmentData.lua`, `ArmorData.lua`, `ArmorLooks.lua`, `ArmorTextures.lua`, `ArmorModelIds.lua`, `CraftingData.lua`, `GatherRegions.lua`, `GatherData.lua`, `RepairService.lua` (corps), `ForgeService.lua` (corps), `ForgeGestesService.lua`, `GatherRegionService.lua`, `GatherService.lua` (corps), `PecheService.lua` (corps), `LoadoutService.lua` (corps), `CombatService.lua` (corps), `ArmorModelService.lua` (corps).
- Les états « prépare » et « ancien jeu » du registre n'ont pas été recoupés avec les services ; seuls les appels cités ci-dessus l'ont été.
- Tests : non lus (le registre en compte 0 à 8 par fichier).
