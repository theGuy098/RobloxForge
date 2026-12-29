# Fiche lot 16 : objets et artisanat

Lecteur : lecteur-16. Date : 29 décembre 2026. Périmètre : 39 fichiers (REGISTRE.csv, lignes 385 à 423, lot « 16 objets et artisanat »).
Méthode : Read, Grep seulement. Aucune commande, aucun test, aucun registre.py.
Note : le Grep `^"?16"?,` de la consigne ne donne rien, car la colonne lot vaut « 16 objets et artisanat ». La liste a été prise avec `^16 `.

## 0. Fichiers lus, et niveau de lecture

Lus en entier (25) : RepairService, RepasService, ArmorData, ArmorModelIds, ArmorTextures, ArmorVfx, AtelierData, ConsumableData, CraftingData, CraftRecipeData, CuisineData, CookingData, EnchantData, EquipmentData, ForgeAnimData, ForgeGestesData, GatherData, GatherRegions, ItemLore, MaterialData, PecheData, RecipeData, MaterialLore (wrapper), MaterialDrops (wrapper), MaterialStats (wrapper).

Lus en partie (structure, 14) :
- ArmorLooks : 80 lignes sur 26 051.
- ConsumableCatalog : 60 lignes sur 431.
- ConsumableIcons : 60 lignes sur 278.
- CraftRecipeCatalog : 25 lignes sur 4 529.
- MaterialCatalog : 30 lignes sur 7 533.
- MaterialDropRows : 25 lignes sur 984.
- MaterialDropTable : 25 lignes sur 305.
- MaterialLore1, MaterialLore2, MaterialLore3 : 25 lignes chacune.
- MaterialStats1, MaterialStats2 : 25 lignes chacune.
- MaterialRecipes : 25 lignes sur 984.
- MaterialIcons : lu en entier (13 lignes), classé ici car il ne se lit que vide.

Le reste des tables générées n'a pas été lu (voir §7). Ce sont des données, pas de la logique.

## 1. Une ligne par fichier

| Fichier | Ce qu'il fait (vu dans le code) | Appelé par / appelle | État |
|---|---|---|---|
| `src/server/services/RepairService.lua` | Réparer, fondre, améliorer, renommer un objet près d'une forge (`FORGE_RANGE` l.30). Remotes `Atelier*` (l.299-305). Demandes d'artisan, expiration 60 s (l.32, l.257). | Démarré par `init.server.lua:175-176` (`startFeature "atelier"`). Drapeau `ServerConfig.lua:80` `atelier = false`, commentaire « aucun écran pour l'instant ». Appelle `Repair`, `Melt`, `Upgrade`, `ItemHistory` (non lus), `ArmorData`. | DORMANT (drapeau éteint) |
| `src/server/services/RepasService.lua` | Repas partagé : tables, sièges, cuisson, service. Remotes `CuisineEtat/Commencer/Finir`, `RepasPoser/Asseoir/Lever/Servir` (l.669-699). Boucle `tick` toutes les 0,5 s (l.37, l.702-713). | Aucun démarrage trouvé : Grep `RepasService` dans `src` ne donne que le fichier lui-même. Absent de `PLAYER_SERVICES` (`ServerConfig.lua:154-168`) et des profils. Appelle `CuisineSession`, `Repas`, `ProgressionService`, `DataService`. | DORMANT (aucun appelant) |
| `src/server/services/PecheService.lua` | Pêche : lancer, touche, combat, plafonds (`GatherRules`). Lit `GatherRegions` (l.13) et `PecheData` (l.17). `PecheService.start` l.242. | Aucun appelant trouvé (Grep `PecheService` ne donne que le fichier). | DORMANT (aucun appelant) |
| `src/server/services/GatherRegionService.lua` | Récolte par région (`GatherRegions.get`, l.57). `start` l.387. | Aucun appelant trouvé. | DORMANT (aucun appelant) |
| `src/server/services/GatherService.lua` | Ancienne récolte (`GatherData`, l.14, l.27). Démarré par `init.server.lua:245-247`. | Profil `ancien` seulement (`ServerConfig.lua:276`). | DORMANT dans `val_daube` (non démarré par `PLAYER_SERVICES`) |
| `src/server/services/ForgeService.lua` | Forge des armes et armures : `RecipeData` (l.20), `ArmorData` (l.25), `WeaponCatalog` (l.38). Démarré par `init.server.lua:233`, et `ForgeService` est dans `PLAYER_SERVICES` (`ServerConfig.lua:158`). | `val_daube` | EN LIGNE |
| `src/server/services/CraftingService.lua` | Artisanat hors forge : `Crafting.new(CraftingData, MaterialData, ConsumableData, CraftRecipeData)` (l.22). Démarré par `init.server.lua:236`, dans `PLAYER_SERVICES` (`ServerConfig.lua:159`). | `val_daube` | EN LIGNE |
| `src/shared/data/ArmorData.lua` | 108 pièces = 3 matières x 3 emplacements x 12 thèmes (l.253-314). Capacités au format SkillData, classe `armure` (l.317-321). | Lu par `ForgeService.lua:25`, `CombatService.lua:10` (l.204), `LoadoutService.lua:16`, `RepairService.lua:12`, et plusieurs écrans client (`InventoryDoll`, `ItemIcon`, `ForgePage`, `ShopPage`, `CharacterSheetPage`). | EN LIGNE (via ForgeService, CombatService, LoadoutService) |
| `src/shared/data/ArmorModelIds.lua` | 108 identifiants de maillages (l.7-114). Généré par `tools/armor/gen_model_ids.py`. | Lu par le loader d'armure (`ArmorModelService` est dans `PLAYER_SERVICES`, `ServerConfig.lua:162`, non lu). | EN LIGNE (chemin) |
| `src/shared/data/ArmorLooks.lua` | Primitives de 108 armures par os R15 (généré par `tools/armor/spec.py`). Lu sur 80 lignes. | Non vérifié qui le lit. | DONNÉE GÉNÉRÉE, non vérifiée |
| `src/shared/data/ArmorTextures.lua` | Table `ids` VIDE (l.8). | Non vérifié. | INCOMPLET : 0 texture |
| `src/shared/data/ArmorVfx.lua` | Effets d'armure : auras, coups, parades, bris (l.8-435). 108 `skill_armure_*` générés (l.438-507). | Chargé par `src/client/controllers/VfxController.lua:46` (`armor = load("ArmorVfx")`). `VfxController` est dans `PLAYER_CONTROLLERS` (`ServerConfig.lua:181`). | EN LIGNE (corrige le registre, qui disait « charge par aucun profil ») |
| `src/shared/data/AtelierData.lua` | Revenu horaire (l.8-16), réparation (l.18-29), fonte (l.39-48), amélioration jusqu'à 10 (l.50-63), butin d'équipement (l.66-75). | `RepairService`. | DORMANT (suit RepairService) |
| `src/shared/data/ConsumableData.lua` | 9 consommables écrits à la main (l.6-14), plus `ConsumableCatalog` (l.20-29). | `CraftingService` (via `CraftingService.lua:22`), `RemoteService.lua` (non lu). | EN LIGNE |
| `src/shared/data/ConsumableCatalog.lua` | Catalogue GÉNÉRÉ de potions (id, nom, part de vie, délai, prix). Lu sur 60 lignes sur 431. | `ConsumableData.lua:20`. | EN LIGNE |
| `src/shared/data/ConsumableIcons.lua` | Index d'images, taille 256 (l.5-60 vus). `planches = {}` VIDE (l.7). | Interface (non lue). | INCOMPLET : 0 planche |
| `src/shared/data/CraftingData.lua` | Activités : fonderie, établi, tannerie, alchimie, cuisine (l.24). Plafonds horaires (l.32-33), prix PNJ 0,4 (l.35), monstre 0,065 (l.38). | `CraftingService`. | EN LIGNE |
| `src/shared/data/CraftRecipeData.lua` | 12 recettes écrites à la main (l.7-119), plus `CraftRecipeCatalog` (l.124) et `MaterialRecipes` (l.140, `hidden = true`). | `CraftingService` (l.85, l.129), `RemoteService.lua:129` (non lu), `ItemDetail.lua:65`. | EN LIGNE |
| `src/shared/data/CraftRecipeCatalog.lua` | Recettes générées (id, station, niveau, entrées, sortie). Lu sur 25 lignes sur 4 529. | `CraftRecipeData.lua:124`. | EN LIGNE |
| `src/shared/data/MaterialRecipes.lua` | Recettes des drops uniques (`r_drop_*`, `g_*`), 984 lignes. Lu sur 25 lignes. | `CraftRecipeData.lua:140`. | EN LIGNE (chemin) |
| `src/shared/data/CuisineData.lua` | Cuisine du Val d'Aube : 16 plats (l.165-179), table de repas 8 places, 4 plats (l.217-233), bonus plafonné (l.237-246), villageois (l.249-252), 6 lieux en dur (l.262-276), gestes (l.316-444). | `RepasService` (dormant), `CuisineController.lua`, `CuisinePage.lua` (client). | DONNÉES EN LIGNE côté client ; SERVICE DORMANT |
| `src/shared/data/CookingData.lua` | 2e système de cuisine et alchimie : 60 recettes `plat_`, `boi_`, `alc_` (l.26-486). | Aucun `require` trouvé dans `src` (Grep non exhaustif, §7). | DORMANT, DOUBLON DE CONCEPT avec CuisineData (§4 n°13) |
| `src/shared/data/EnchantData.lua` | Gemmes (l.38-183), runes (l.187-344), 5 tiers de qualité, somme des poids = 1,00 (l.17-23). Pitié 0,05, plafond 0,95 (l.34). | Aucun appelant trouvé (`Enchanting.lua`, non lu). | DORMANT |
| `src/shared/data/EquipmentData.lua` | Règles de forge : poids de rareté (l.36), multiplicateurs (l.40-41), paramètres de forge (l.47-59). Source annoncée : `simulations/params.json`. | Profil `val_daube`. | EN LIGNE |
| `src/shared/data/ForgeAnimData.lua` | Corps du forgeron : 5 gestes et `montrer` (l.29-283), 7 outils (l.287-460). | `ForgeController` (cité l.3, non lu). | EN LIGNE côté client (non vérifié) |
| `src/shared/data/ForgeGestesData.lua` | Forge en cinq gestes : 50 points sur 5 qualités, base 10, max 20 (l.16-19). Matières (l.42-74), natures (l.93-113), rubriques (l.116-166), modes (l.186-190), noms (l.223-230). | `ForgeService` (non vérifié). | EN LIGNE (chemin) |
| `src/shared/data/GatherData.lua` | Ancienne récolte : 5 sortes, repousse 150/120/90/90/100 s (l.26-72). | `GatherService` seul (profil `ancien`). | DOUBLON de `GatherRegions.lua` (§4 n°14) |
| `src/shared/data/GatherRegions.lua` | Récolte par région : règles communes (l.60-80), Val d'Aube complet, 7 sortes, 60 entrées de butin (l.89-252), `get` (l.256). | `GatherRegionService` (dormant), `PecheService` (dormant). | PRÊT À BRANCHER (aucun appelant actif) |
| `src/shared/data/PecheData.lua` | Pêche : règles du lancer, touche, combat (l.32-71). 10 poissons du Val d'Aube, dont l'esturgeon secret (l.189-200). | `PecheService` (dormant). | PRÊT À BRANCHER |
| `src/shared/data/RecipeData.lua` | Recettes de forge : 12 recettes, une par CATÉGORIE (`forge_*_001`), pas une par arme (l.7-125). | `ForgeService.lua:20`, `RemoteService.lua:124`. | EN LIGNE |
| `src/shared/data/ItemLore.lua` | Textes : 4 raretés (l.9-29), 13 catégories d'arme (l.31-77), 24 compétences (l.80-105), règles (l.107-111). | Profil `val_daube`. | EN LIGNE |
| `src/shared/data/MaterialData.lua` | 12 matériaux écrits à la main (l.9-21), puis `MaterialCatalog` (l.40-50), `MaterialDrops` (l.52-64), `MaterialStats` (l.67-92). Table `byId` (l.68-70). | Très largement lu. | EN LIGNE |
| `src/shared/data/MaterialCatalog.lua` | Matériaux GÉNÉRÉS : id, famille, niveau, nom, source, région, animal. Lu sur 30 lignes sur 7 533. | `MaterialData.lua:26`. | EN LIGNE |
| `src/shared/data/MaterialDrops.lua` | Wrapper : `rows` et `bySpecies`. | `MaterialData.lua:52`. | EN LIGNE |
| `src/shared/data/MaterialDropRows.lua` | Drops uniques des créatures : id, famille, niveau, nom, région, espèce, boss. Lu sur 25 lignes sur 984. | `MaterialDrops.lua`. | EN LIGNE |
| `src/shared/data/MaterialDropTable.lua` | Par espèce : `{ matériau, chance, min, max }`. Lu sur 25 lignes sur 305. | `MaterialDrops.lua`. | EN LIGNE (non vérifié) |
| `src/shared/data/MaterialStats.lua` | Wrapper de `MaterialStats1` et `MaterialStats2`. | `MaterialData.lua:67`. | EN LIGNE |
| `src/shared/data/MaterialStats1.lua` | Fiches : rareté, élément, dureté, tranchant, souplesse, conduction, vitalité, poids, valeur, usages, provenance. Lu sur 25 lignes. | `MaterialStats.lua`. | EN LIGNE |
| `src/shared/data/MaterialStats2.lua` | Idem, deuxième moitié. Lu sur 25 lignes. | `MaterialStats.lua`. | EN LIGNE |
| `src/shared/data/MaterialLore.lua` | Wrapper de `MaterialLore1..3`. | Non vérifié qui le lit. | DONNÉE |
| `src/shared/data/MaterialLore1.lua`, `MaterialLore2.lua`, `MaterialLore3.lua` | Descriptions de matériaux (une ligne par matériau). Lu sur 25 lignes chacun. | `MaterialLore.lua`. | DONNÉE GÉNÉRÉE |
| `src/shared/data/MaterialIcons.lua` | `planches = {}` et `index = {}` VIDES (l.8-9). | Interface (non lue). | INCOMPLET : 0 image |

## 2. Comment ça marche ensemble

- Forge (armes et armures) : le joueur → `ForgeService` (`RecipeData`, `ArmorData`, `WeaponCatalog`, `EquipmentData`, `ForgeGestesData`) → inventaire. Démarré avec `val_daube` (`ServerConfig.lua:158`).
- Artisanat hors forge : `CraftingService` (l.22) lit `CraftingData` (activités, plafonds), `CraftRecipeData` (recettes), `MaterialData` (matériaux), `ConsumableData` (consommables). Démarré avec `val_daube` (`ServerConfig.lua:159`).
- Armure en combat : `CombatService.lua:204` appelle `ArmorDefense.reduction(..., ArmorData.piece)`. Les effets visuels sont joués par `VfxController.lua:46`.
- Atelier de réparation (`RepairService`) : démarré seulement si `atelier` est allumé. Le drapeau est éteint (`ServerConfig.lua:80`). Le joueur ne peut donc pas réparer, fondre ni améliorer.
- Cuisine (`RepasService`) : aucun démarrage. Les données et les écrans client (`CuisineController`, `CuisinePage`) existent.
- Récolte : `GatherService` (ancien) ou `GatherRegionService` (nouveau) : les deux ont des appelants dormants ou ne sont démarrés que dans `ancien`.

## 3. État (un mot par système)
- Forge d'armes et d'armures (ForgeService, RecipeData, ArmorData) : EN LIGNE.
- Artisanat hors forge (CraftingService, CraftRecipeData, ConsumableData) : EN LIGNE.
- Armures en combat : EN LIGNE. Effets d'armure : EN LIGNE (VfxController). Textures d'armure : INCOMPLET (0/108).
- Atelier de réparation : DORMANT (drapeau `atelier = false`).
- Cuisine (service) : DORMANT. Cuisine (données et écrans) : prêt côté client.
- Enchantement : DORMANT (aucun appelant).
- Récolte par région, pêche : DORMANT (aucun appelant, données prêtes).
- Icônes matériaux et consommables : INCOMPLET (planches vides).

## 4. Pour brancher
- Atelier : passer `atelier` à `true` dans `ServerConfig.lua:80` et l'ajouter au profil voulu. Il faut un écran (le commentaire dit « aucun écran pour l'instant »).
- Cuisine : aucune ligne de démarrage trouvée. Il faut décider du drapeau, puis ajouter `RepasService.start` (non trouvé dans `init.server.lua`), et vérifier les tags `TableRepas` et `FeuCuisine` dans la place.
- Récolte régionale et pêche : aucun appelant. Il faut une ligne de démarrage pour `GatherRegionService` et `PecheService`.
- Objets attendus dans la place : tags `Forge` (`RepairService.lua:50`), `TableRepas`, `FeuCuisine` (`CuisineData.lua:260-261`).
- Textures et icônes : aucune donnée. Les pièces gardent leur matière Roblox.

## 5. Pièges et bugs vus
1. **Registre à corriger** : le registre dit « charge par aucun profil » pour ArmorVfx, ForgeAnimData, GatherRegions, PecheData, CraftRecipeData. C'est faux pour ArmorVfx (`VfxController.lua:46`) et pour CraftRecipeData (`CraftingService.lua:22`). Les autres sont à vérifier chacun.
2. `RepairService.lua:242, :257` : `os.clock()` sert à mesurer l'expiration de 60 s. `os.clock()` est le temps CPU, pas le temps réel. Une demande pourrait durer plus longtemps que prévu. À confirmer.
3. `RepasService.lua:4` dit « drapeau cuisine », mais aucun drapeau n'est trouvé dans `ServerConfig.lua`. Le commentaire est périmé.
4. `RepasService.lua:47` : `VILLAGER_ORDER = CuisineData.villagers.ids` est lu à l'import. Il existe (`CuisineData.lua:249-252`). Pas de bug.
5. `ArmorData.lua:24` dit niveaux « 1 à 26 ». Le code (l.274, l.257) donne `level = index * 2` : 2 à 24. Écart de commentaire.
6. `ConsumableData.lua:6-14` (9 consommables à la main) et `CraftRecipeData.lua:36-117` (`potion_soin`, `pain_cuit`, `ragout`, `festin`, `banquet`) : mêmes identifiants, définis dans deux fichiers. Vérifié pour ces 5 ids.
7. `RecipeData.lua:2` dit « une par arme du catalogue ». Il n'y a que 12 recettes (une par catégorie, `_001`). Le commentaire ne correspond pas aux données.
8. Deux systèmes de cuisine : `CookingData.lua:26-486` (60 recettes `plat_`) et `CuisineData.lua:165-179` (16 plats). `CookingData` n'a pas d'appelant trouvé. Doublon de concept.
9. Deux systèmes de récolte : `GatherData.lua:26-72` et `GatherRegions.lua:103-250`. Repousse différente pour la même sorte (`minerai` : 150 contre 300 s). Confirme le doublon `GatherService` / `GatherRegionService` du plan.
10. Deux plafonds de butin : `EquipmentData.lua:36` (`commun` 0,99) contre `AtelierData.lua:71` (monstre `commun` 0,96). Valeurs différentes, même sens.
11. `CuisineData.lua:262-276` : 6 positions en dur. Si la place n'a pas les tags, ces coordonnées servent.
12. `ItemLore.lua:34-104` : textes de jeu écrits en dur dans le code, sans clés de texte (`Strings.lua`, hors lot). Écart mineur avec la règle des textes.
13. `EnchantData.lua:38-183` : 19 gemmes, la plupart au même coût (`lingot_lingot_d_acier`). Données seulement, pas un bug.

## 6. Écarts avec le plan directeur et le guide
Non vérifié : `PLAN_DIRECTEUR.md` et `GUIDE_INTERFACES_ET_JEU.md` n'ont pas été lus dans ce lot. Les écarts ci-dessus viennent du code seul.

## 7. Non lu en entier, ou non vérifié
- Lus en partie : ArmorLooks (80/26 051), ConsumableCatalog (60/431), ConsumableIcons (60/278), CraftRecipeCatalog (25/4 529), MaterialCatalog (30/7 533), MaterialDropRows (25/984), MaterialDropTable (25/305), MaterialLore1-3 (25 chacun), MaterialStats1-2 (25 chacun), MaterialRecipes (25/984).
- Hors lot, cités seulement : `Repair`, `Melt`, `Upgrade`, `ItemHistory`, `CuisineSession`, `Repas`, `Enchanting`, `ForgeController`, `ArmorModelService`, `ArmorDefense`, `Vfx`, `WeaponCatalog`, `DataService`, `simulations/params.json`, `Strings.lua`.
- Les recherches de « qui appelle » sont des Grep. Le Grep sur `src` a été interrompu par la limite de temps : une absence d'appelant est « non trouvé », pas « prouvé absent ».
- Les tests liés à ce lot n'ont pas été lus (`tests/ForgeGestes.spec.lua`, `tests/Consistency.spec.lua`, etc.).
