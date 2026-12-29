# Fiche lot 16 : objets et artisanat

Lecteur : lecteur-16. Date : 29 décembre 2026. Périmètre : 39 fichiers du lot « 16 objets et artisanat » (REGISTRE.csv, lignes 385 à 423).
Méthode : Read, Grep, Glob seulement. Aucune commande, aucun test, aucun registre.py.
Note sur la consigne : le Grep `^"?16"?,` ne donne rien, car la colonne `lot` vaut « 16 objets et artisanat » (texte, pas un numéro seul). La liste a été prise avec `^16 `.
Lu en entier : RepairService, RepasService, ArmorData, ArmorModelIds, ArmorTextures, ArmorVfx, AtelierData, ConsumableData, CraftingData, CraftRecipeData.
Lu en partie : ArmorLooks (80 lignes sur 26 051). Le reste est en cours (voir §7).

## 1. Une ligne par fichier (partie 1, 11 fichiers lus)

| Fichier | Ce qu'il fait (vu dans le code) | Appelé par / appelle | État |
|---|---|---|---|
| `src/server/services/RepairService.lua` | Réparer, fondre, améliorer, renommer un objet près d'une forge (`FORGE_RANGE` 18, l.30). Remotes `AtelierQuote/Repair/Melt/Upgrade/Name/Ask/Accept` (l.299-305). Demandes d'artisan en attente, expiration 60 s (l.32, l.257). | Appelle `Repair`, `Melt`, `Upgrade`, `ItemHistory`, `AuditLog`, `DataService`, `ForgeService`. Appelé par : aucun profil (`start` jamais appelé ailleurs, à confirmer par Grep). | DORMANT |
| `src/server/services/RepasService.lua` | Repas partagé : tables, sièges, cuisson, service. Remotes `CuisineEtat/Commencer/Finir`, `RepasPoser/Asseoir/Lever/Servir` (l.669-699). Boucle `tick` toutes les 0,5 s (l.37, l.702-713). | Appelle `CuisineSession`, `Repas`, `ProgressionService`, `DataService`, `GameEvents`. Son entête (l.4) dit : « drapeau cuisine ». | DORMANT (aucun profil ne le charge) |
| `src/shared/data/ArmorData.lua` | Catalogue : 108 pièces = 3 matières x 3 emplacements x 12 thèmes (l.253-314). Capacité par pièce, forme selon emplacement et matière (l.76-191). Format SkillData, classe `armure` (l.317-321). | Lu par `RepairService` (l.12), `ArmorModelIds`, `ArmorVfx`. Profil `val_daube`. | PRÊT À BRANCHER (données complètes) |
| `src/shared/data/ArmorLooks.lua` | Primitives de 108 armures par os R15 (généré par `tools/armor/spec.py`). Lu sur 80 lignes seulement. | Non vérifié qui le lit. | PRÊT (donnée générée, 26 051 lignes) |
| `src/shared/data/ArmorModelIds.lua` | 108 identifiants de maillages uploadés (l.7-114). Généré par `tools/armor/gen_model_ids.py`. Commentaire l.4 cite `ArmorModelLoader` / `ArmorModelService` : fichiers non lus, pas trouvés dans ce lot. | Lu par le loader (non vérifié). Profil `val_daube` | PRÊT (identifiants présents) |
| `src/shared/data/ArmorTextures.lua` | Table `ids` VIDE (l.8). Aucune texture d'armure envoyée sur Roblox à ce jour. | Profil `val_daube` | INCOMPLET : 0 texture |
| `src/shared/data/ArmorVfx.lua` | Effets visuels : auras rare/épique/légendaire, coups, parades, bris (l.8-435). Effets `skill_armure_*` générés pour 108 pièces (l.438-507). Données seules. | Commentaire l.2 : joué par le client (`shared/logic/Vfx.lua`, non lu). Aucun profil ne charge ArmorVfx | DORMANT (« charge par aucun profil ») |
| `src/shared/data/AtelierData.lua` | Réglages de l'atelier : revenu horaire (l.8-16), réparation (l.18-29), fonte (l.39-48), amélioration jusqu'à 10 (l.50-63), butin d'équipement (l.66-75). | `RepairService` (via `Repair`, `Melt`, `Upgrade`, non lus). Profil `val_daube` | PRÊT À BRANCHER |
| `src/shared/data/ConsumableData.lua` | 9 consommables écrits à la main (l.6-14) + tous ceux de `ConsumableCatalog` (l.20-29, `require("./ConsumableCatalog")`). Ajoute `ConsumableData.names`. | Profil en ligne | EN LIGNE |
| `src/shared/data/CraftingData.lua` | Activités : fonderie, établi, tannerie, alchimie, cuisine (l.24). XP d'artisanat, plafonds horaires, prix de vente PNJ 0,4 (l.35), monstre 0,065 (l.38). Chiffres « source : simulations/params.json » (non lu). | Profil `val_daube` | PRÊT À BRANCHER |
| `src/shared/data/CraftRecipeData.lua` | Recettes hors forge : 12 écrites à la main (l.7-119), plus `CraftRecipeCatalog` (l.124) et `MaterialRecipes` (l.140, marquées `hidden = true`). | Profil en ligne | EN LIGNE |

## 2. Comment ça marche ensemble (partie 1)

- Forge : `RepairService.open` (l.89) refuse si le joueur est loin d'un tag `Forge` (l.50, portée 18), si le profil est absent, ou si l'objet n'existe pas. Chaque action passe par `open`, puis par `Repair` / `Melt` / `Upgrade` (non lus), puis `AuditLog.record` et `changed` (l.78-82, `ForgeService.pushInitial` par défaut, l.293-297).
- Artisan : `ask` (l.219) fixe le prix via `Repair.quote`, réserve une demande 60 s, envoie `AtelierAsked`. `accept` (l.254) applique `Repair.applyFor`, verse la part de l'artisan (`artisanShare` 0,6, `AtelierData.lua:28`).
- Cuisine : `RepasService.start` (l.663) branche les remotes, puis `tick` (l.621). Les tables sont liées au tag ou aux données `CuisineData.places` (l.102-141). Un convive est assis par `seatCharacter` (l.295), levé si dérive de plus de 10 studs (`SEAT_DRIFT`, l.43).
- Consommables et recettes : `ConsumableData` et `CraftRecipeData` sont des données pures. Le serveur les lit par `DataService` (non lu).

## 3. État (un mot par système, partie 1)
- Forge (réparer, fondre, améliorer, nommer) : DORMANT. Le code existe ; aucun profil ne l'allume.
- Cuisine et repas : DORMANT. Les données (`CuisineData`) sont en ligne ; le service ne l'est pas.
- Armures (données) : PRÊT À BRANCHER. Textures : INCOMPLET (0 sur 108).
- Effets d'armure : DORMANT.
- Consommables et recettes d'artisanat hors forge : EN LIGNE (chemin de données).
- Artisanat hors forge (CraftingData) : PRÊT À BRANCHER.

## 4. Pièges et bugs vus (partie 1)
1. `RepairService.lua:235` : `Repair.quote(...)` peut renvoyer `nil`, `why` (l.236). Le test est correct, mais `price.price` (l.237, l.249) suppose `price` non nil. Rien de faux aujourd'hui, car le `if price == nil ... elseif` (l.235-239) évite l'erreur.
2. `RepairService.lua:242` : `os.clock()` sert à mesurer l'expiration (l.257). `os.clock()` est le temps CPU, pas l'horloge murale, pour une durée de 60 s. À vérifier : `os.clock` compte le CPU du serveur, pas le temps réel. Sans le lot `Repair`, on ne peut pas conclure.
3. `RepasService.lua:4` : son entête dit « drapeau cuisine » ; le registre dit « charge par aucun profil ». Vérifié : `ServerConfig` non lu dans ce lot.
4. `RepasService.lua:55-58` : `tables`, `seatedAt`, `station` gardés en mémoire ; `forget` (l.650) les vide au départ du joueur. Pas de fuite visible.
5. `RepasService.lua:47` : `VILLAGER_ORDER = CuisineData.villagers.ids`, lu à l'import. Si `CuisineData.villagers` est nil, le module casse au chargement. Non vérifié, car `CuisineData.lua` est dans ce lot (§7).
6. `ArmorData.lua:24` : le commentaire dit niveaux « 1 à 26 ». Le code (l.274) donne `level = index * 2` : 2 à 24. Écart de commentaire seulement.
7. `ArmorData.lua:37` : `ArmorData.armorTypes` est typé `{ [string]: string }` puis `piece.armorType` (l.272). Pas de bug.
8. `ArmorTextures.lua:8` : `ids` vide. Le commentaire l.3-4 dit « sans identifiant, la pièce garde sa matière Roblox ». Cohérent, mais aucune pièce n'a de texture.
9. `ArmorVfx.lua:2` : le commentaire dit « le client les joue ». Aucun profil ne charge `ArmorVfx` (registre). Si la donnée est appelée depuis le client, il faut le vérifier dans `Vfx.lua` (non lu).
10. `ConsumableData.lua:4-16` : 9 consommables écrits à la main ont les mêmes identifiants que des recettes de `CraftRecipeData.lua:36-117` (`potion_soin`, `pain_cuit`, `ragout`, `festin`, `banquet`...). Ce sont des doublons de définition (données dans deux fichiers). Vérifié : mêmes ids dans les deux fichiers. Risque : un changement d'un côté seulement.
11. `CraftRecipeData.lua:140-152` : les recettes de `MaterialRecipes` ont `hidden = true`, celles des autres pas. Aucun doublon d'identifiant vérifié à ce stade.
12. `CraftingData.lua:24` : l'activité « cuisine » figure ici alors que la cuisine a son propre système (`CuisineData`, `RepasService`). Possible doublon de sens : à vérifier avec `CuisineData` (§7).

## 1 bis. Partie 2 (lus : CuisineData, CookingData, EnchantData, EquipmentData, ForgeAnimData, ForgeGestesData, GatherData, GatherRegions, ItemLore, MaterialData ; ConsumableCatalog et ConsumableIcons sur 60 lignes)

| Fichier | Ce qu'il fait (vu dans le code) | Appelé par / appelle | État |
|---|---|---|---|
| `src/shared/data/CuisineData.lua` | Cuisine du Val d'Aube : 4 choix (base, garniture, cuisson, touche) donnent 16 plats (l.165-179). Table de repas : 8 places, 4 plats (l.217-233). Bonus de repas plafonné (l.237-246). Villageois `odile`, `haldren`, `nils` (l.249-252). Gestes d'animation (l.316-444). Lieux en dur : 6 positions (l.262-276). | `RepasService` (lourd), `CuisineSession`, `Repas`, `ArmorData` non. Profil `en ligne` (données) | DONNÉES EN LIGNE, SERVICE DORMANT |
| `src/shared/data/CookingData.lua` | 2e système de cuisine/alchimie : 60 recettes (`plat_`, `boi_`, `alc_`, l.26-486). Effets stat ou statut. Champs `categories`, `shelfLife` (l.11-13). | Déclaré « charge par aucun profil » (registre) | DORMANT, DOUBLON DE CONCEPT avec CuisineData (§4 n°13) |
| `src/shared/data/ConsumableCatalog.lua` | Catalogue GÉNÉRÉ de potions (`id, nom, part de vie, délai, prix`), l.8 et suite. Lu sur 60 lignes. | `ConsumableData.lua:20` | EN LIGNE |
| `src/shared/data/ConsumableIcons.lua` | Index d'images : planches 1 à 4, position en pixels, taille 256 (l.5-60 vus). Planches `planches = {}` VIDE (l.7). | Interface (non lue) | INCOMPLET : 0 planche envoyée |
| `src/shared/data/EnchantData.lua` | Gemmes (19 lignes l.38-183), runes (13 lignes l.187-344), 5 tiers de qualité dont la somme des poids vaut 1,00 (l.17-23). Désertissage à 50 % (l.29). Pitié 0,05 plafond 0,95 (l.34). | « charge par aucun profil » (registre). `Enchanting.lua` (non lu) | DORMANT |
| `src/shared/data/EquipmentData.lua` | Règles de forge : poids de rareté, multiplicateur de stat et de prix, paramètres de forge (l.34-60). Commentaire l.2-3 : source `simulations/params.json` et `tests/Consistency.spec.lua`. | `ArmorData`, `RepairService` (non vérifié). Profil `val_daube` | PRÊT À BRANCHER |
| `src/shared/data/ForgeAnimData.lua` | Corps du forgeron : 5 gestes (choisir, chauffer, frapper, tremper, finir) + montrer (l.29-283). Huit outils (`lingot`, `pince`, `marteau`, `pierre`, `seau`, `lame_plongee`, `arme`, l.287-460). Données de pose. | Commentaire l.3 : `GestureTimeline.compile` et `ForgeController`. Profil `charge par aucun profil` | DORMANT |
| `src/shared/data/ForgeGestesData.lua` | Forge en cinq gestes : 50 points répartis sur 5 qualités, base 10, max 20 (l.16-19). Matières, natures, choix par rubrique (l.116-166), modes apprenti, compagnon, maître (l.186-190), noms (l.223-230). | Commentaire l.5 : `services/ForgeFeux`, `tests/ForgeGestes.spec.lua`. Profil `val_daube` | PRÊT À BRANCHER |
| `src/shared/data/GatherData.lua` | Ancienne récolte : 5 sortes (minerai, arbre, herbe, champignon, champ) avec délai de repousse (l.26-72). | Profil « ancien jeu seulement » (registre) | DOUBLON de `GatherRegions.lua` (voir §4 n°14) |
| `src/shared/data/GatherRegions.lua` | Récolte par région : règles communes (l.60-80), table complète du Val d'Aube avec 7 sortes et 60 entrées de butin (l.89-252). `GatherRegions.get` (l.256). Une région = une entrée. | Profil « charge par aucun profil » (registre) | PRÊT À BRANCHER (région Val d'Aube complète) |
| `src/shared/data/ItemLore.lua` | Textes : 4 raretés (l.9-29), 13 catégories d'arme (l.31-77), 24 compétences d'arme (l.80-105), règles (l.107-111). | Profil `val_daube` | EN LIGNE |
| `src/shared/data/MaterialData.lua` | Matériaux : 12 écrits à la main (l.9-21), puis `MaterialCatalog` (l.40-50), `MaterialDrops` (l.52-64), `MaterialStats` (l.67-92). Fabrique `MaterialData.byId` (l.68-70). | Profil « en ligne » (registre) | EN LIGNE |

## 2 bis. Ce que j'ai vu sur la chaîne des matériaux
- `MaterialData.lua:9-21` écrit 12 matériaux à la main (`fer_brut`, `lingot_fer`, `bois_cendre`, `planche_cendre`, `cuir_gris`, `fil_lin`, `braise_pure`, `cristal_givre`, `herbe_pale`, `farine_cendre`, `tissu_lin`, `cuir_tanne`). `CraftRecipeData.lua:8-119` et `ConsumableData` s'en servent. Ces 12 ids sont aussi listés dans `AtelierData.lua:32-37` et `CraftRecipeData`. Les 12 ids ne se répètent pas dans `MaterialCatalog` : à confirmer par Grep (§7).
- `EnchantData.lua:45, 77, 109` : `lingot_lingot_d_acier` coûte 1 à chaque gemme. `CookingData.lua:35` utilise `viande_viande_de_sanglier`, `CuisineData.lua:59` utilise `viande_viande_de_lapin` : des identifiants de matériaux de type `<famille>_<nom>` qui doivent exister dans `MaterialCatalog`. Non vérifié dans ce lot.

## 4 bis. Pièges et bugs vus (partie 2)
13. **Deux systèmes de cuisine** : `CookingData.lua:26-486` (60 recettes, `plat_`) et `CuisineData.lua:165-179` (16 plats, `base_garniture`). Même concept (plats), deux catalogues, aucun ne cite l'autre. `RepasService` lit `CuisineData` seul. Vérifié : aucun `require` de `CookingData` dans les 10 fichiers lus de la partie 1 ; `CraftingData.lua:24` garde « cuisine » comme activité. Doublon de concept, à trancher.
14. **Deux systèmes de récolte** : `GatherData.lua:26-72` (5 sortes, repousse 150/120/90/90/100 s) et `GatherRegions.lua:103-250` (7 sortes, repousse 300/240/150/180/200 s, `minerai` aussi). Valeurs différentes pour la même sorte (`minerai` : 150 contre 300). Registre : `GatherData` = « ancien jeu seulement ». Confirme le doublon `GatherService` / `GatherRegionService` cité dans le plan (`JEU.md` §4).
15. **Lieux en dur** : `CuisineData.lua:262-276` garde 6 positions (`x = -258, z = 7114`...). Commentaire l.258 les appelle « positions de repli ». Si la place n'a pas les tags `TableRepas` / `FeuCuisine`, ces coordonnées servent : à vérifier dans la place.
16. **Mot d'emplacement non unique** : `CuisineData.lua:24` et `GatherRegions.lua:94` utilisent `levels` et `minLevel` ; rien de faux, mais `EnchantData.lua:10-14` `slots.max = 3` contre `EquipmentData` non lié. Pas de bug vu.
17. **Gemmes en trop** : `EnchantData.lua:38-183` ont 19 gemmes à 1 coût chacune, dont 13 à `lingot_lingot_d_acier` / `lingot_lingot_de_or`. Données seulement, pas de bug. Le seuil « un détail qu'on ne voit pas » (`10_SEUIL_DE_QUALITE.md` §2) s'applique.
18. **Poids de rareté en deux endroits** : `EquipmentData.lua:36` (commun 0,99) contre `AtelierData.lua:71` (monstre commun 0,96). Valeurs différentes pour deux butins de même sens. À trancher.
19. **Pitié non bornée au départ** : `EnchantData.lua:34` `pity.step = 0.05`, `cap = 0.95`. Une rune à chance 0,6 atteint 0,95 après 7 échecs. Pas un bug.
20. **Texte en dur** : `ItemLore.lua:34-104` contient du français de jeu (textes) directement dans le code. Le guide du créateur demande des clés de texte (`Strings.lua`, hors lot). Écart mineur.

## 5. Partie 3 : fichiers restants
(À écrire au fur et à mesure.)

## 6. Écarts avec le plan directeur et le guide
(À compléter après lecture de `CuisineData`, `CookingData`, `MaterialData` (hors lot), `Repair`, `Melt`, `Upgrade` (hors lot).)

## 7. Non lu en entier ou non vérifié
- `ArmorLooks.lua` : 80 lignes sur 26 051 (structure seulement).
- Modules cités mais hors lot : `Repair`, `Melt`, `Upgrade`, `ItemHistory`, `CuisineSession`, `Repas`, `ForgeService`, `AuditLog`, `DataService`, `Vfx`, `ArmorModelLoader`, `ServerConfig`, `simulations/params.json`.
