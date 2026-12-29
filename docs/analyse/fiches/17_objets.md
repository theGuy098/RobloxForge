# Fiche lot 17 : objets et artisanat (partie 1, en cours)

Lecteur : lecteur-17. Périmètre : 34 fichiers listés par `docs/analyse/REGISTRE.csv` (lignes 424 à 457, préfixe `17 objets et artisanat`). Lecture faite à la main (Read, Grep). Aucun test, aucun script. Fiche écrite par étapes ; ce qui n'est pas marqué « lu en entier » est partiel.

Note : `07_ANALYSE.md` range les objets et artisanat dans les lots 15 à 18. Le registre donne le lot 15 (fichiers de forge, cuisine, UI) et le lot 17 (données d'armes, remotes, logique d'armure, cuisine pure, artisanat). Les deux sont lus dans cette fiche ou ailleurs ; le 17 seul est couvert ici.

## 1. Une ligne par fichier

### Données (4 + 2 remotes/textes partiels)
| Fichier | Ce qu'il fait vraiment | Appelé par / appelle | État |
|---|---|---|---|
| `src/shared/data/WeaponCatalog.lua` (lu en entier, 89 l.) | Catalogue : 12 armes de départ (l.37-54) + 312 variantes encodées en chaîne (l.58, 26 par catégorie, 4 raretés). Ajoute `itemLevel` et `material` (l.31-34 : métal = `lingot_fer`, sinon `planche_cendre`). Le code de variante devient l'id (l.76). | Consommé par les armes ; `.categories` l.16-29 | EN LIGNE (registre : tests 15) |
| `src/shared/data/WeaponSkins.lua` (lu l.1-80 sur 1695 ; le reste non lu) | Généré par `tools/gen_weapon_skins.py` (l.2 : ne pas éditer). Matériaux codés l.9-32 (23 codes). Rareté → teinte, reflets, rôles Néon l.42-65. Trois skins par arme (l.67+). | Clé = nom du modèle dans `ReplicatedStorage.WeaponVisuals` (l.5). `RemoteDefinitionsExtra` pour le choix (remote `Skins`) | PRÊT À BRANCHER (registre : prepare val_daube). Non vérifié en entier |
| `src/shared/data/WeaponVfx.lua` (lu l.1-120 sur 1571 ; le reste non lu) | Effets des armes : clés `attack_<cat>`, `critical_<cat>`, `aura_<cat>_<rare|epique|legendaire>` (l.3). Couches `sweep`, `trail`, `burst`, `flash`, `aura`. Format décrit par `shared/logic/Vfx.lua` (non lu, hors lot). | Aucun profil ne le charge (registre) | DORMANT (registre : « charge par aucun profil ») |
| `src/shared/data/remotes/Atelier.lua` (lu en entier, 53 l.) | Définit les remotes de l'atelier : `AtelierQuote`, `AtelierRepair`, `AtelierMelt`, `AtelierUpgrade`, `AtelierName`, `AtelierAsk`, `AtelierAccept`, plus l'événement serveur `AtelierAsked` (l.36-50). Le commentaire l.3-4 dit que le prix est décidé par `RepairService` (non présent dans ce lot). | `RemoteDefinitionsExtra` (module « builder », l.3). | EN LIGNE (registre) mais `RepairService` non vu |
| `src/shared/data/remotes/Cuisine.lua` (lu en entier, 107 l.) | Remotes cuisine : `CuisineEtat`, `CuisineCommencer`, `CuisineFinir`, `RepasPoser`, `RepasAsseoir`, `RepasLever`, `RepasServir`, et événements `CuisineChanged`, `RepasTable`, `RepasMeal`, `CuisineSon`. Les choix viennent de `CuisineData.choices` (l.15-21), `require("../CuisineData")` (l.5). | Registre : EN LIGNE | EN LIGNE. Voir piège 3 (§5) |

### Remotes et textes (lus en entier)
| Fichier | Ce qu'il fait vraiment | Appelé par / appelle | État |
|---|---|---|---|
| `src/shared/data/remotes/Forge.lua` (55 l.) | Remotes forge : `Forge5Ouvrir`, `Forge5Choisir`, `Forge5Valider`, `Forge5Finir` (l.22-52). Le serveur décide matières, chances, rareté (commentaire l.2-3, renvoie à `ForgeGestesService`). | `RemoteDefinitionsExtra` | EN LIGNE (registre) |
| `src/shared/data/remotes/Recolte.lua` (67 l.) | Remotes récolte et pêche : `RecolteCommencer`, `RecolteTerminer`, `PecheLancer`, `PecheFerrer`, `PecheTirer` (event), `PecheAnnuler`, et `PecheEtat` (serverEvent, l.58-64). | Registre : EN LIGNE | EN LIGNE |
| `src/shared/data/remotes/Skins.lua` (31 l.) | Une seule remote : `WeaponSkinSelect`, un entier de 1 à 3 (l.26). Le commentaire l.5-6 dit que `LoadoutService.setSkin` vérifie l'arme et le droit. `tests/WeaponSkin.spec.lua` cité l.16 : non lu. | `LoadoutService` (hors lot) | EN LIGNE (registre) |
| `src/shared/data/textes/Atelier.lua` (51 l.) | Textes FR et EN de l'atelier et de l'histoire d'un objet (`atelier_*`, `atelier_histoire_*`). Placeholders `{1}`, `{2}`. | `ItemHistory` (lot 15 ou 17, voir §2) | EN LIGNE (registre). Textes présents |
| `src/shared/data/textes/Cuisine.lua` (272 l.) | Textes cuisine FR et EN : 16 plats (`dishes`, l.7-104) avec nom et phrase, plus les libellés `cuisine_*` (FR l.106-183, EN l.185-262). Assemblés l.264-271. Placeholders `%s`. Odile, Haldren, Nils, Bastien, Mahaut y apparaissent. | `CuisinePage`, `CuisineController` (lot 15) | CHARGÉ PAR AUCUN PROFIL (registre). Voir piège 5 |

### Textes forge et récolte (lus en entier)
| Fichier | Ce qu'il fait vraiment | Appelé par / appelle | État |
|---|---|---|---|
| `src/shared/data/textes/Forge.lua` (204 l.) | Textes FR et EN de la forge en cinq gestes (`forge5_*`), dont les phrases de Haldren (l.14-18) et les noms de lames (l.80-90). `forge5_chance` (l.76) = `%s %s %%`. | Registre : « charge par aucun profil » | CHARGÉ PAR AUCUN PROFIL (registre) |
| `src/shared/data/textes/Recolte.lua` (124 l.) | Textes FR et EN de la récolte et de la pêche (`recolte_*`, `peche_*`), noms de poissons l.53-62. | Registre : « charge par aucun profil » | CHARGÉ PAR AUCUN PROFIL (registre) |

### Logique d'armure (lus en entier)
| Fichier | Ce qu'il fait vraiment | Appelé par / appelle | État |
|---|---|---|---|
| `src/shared/logic/ArmorBuilder.lua` (403 l.) | Habille un R15 avec une pièce : deux chemins, maillage importé (`attachMaillages` l.246) si `ReplicatedStorage.ArmorVisuals.<id>` existe, sinon primitives (`partFor` l.146, données `ArmorLooks`). Colore les maillages (`recolor` l.289). `mannequin()` l.369 pour l'aperçu. | Requiert `../data/ArmorData`, `ArmorLooks`, `ArmorTextures` (l.9-11, hors lot) et `./ArmorMeshPlan` (l.12). Registre : prépare val_daube | PRÊT À BRANCHER (aperçu, serveur) |
| `src/shared/logic/ArmorDefense.lua` (54 l.) | Réduction de dégâts d'une tenue : trois pièces, poids (l.15-16), plafond `MAX = 0.4` (l.13). Lit `ItemStats` et `Durability` (l.5-6). | Registre : prépare val_daube. Dépendances `ItemStats`, `Durability` (lot 17 aussi) | EN LIGNE (registre) |
| `src/shared/logic/ArmorMeshPlan.lua` (211 l.) | Planification pure : convention de nom `<id>__<Os>__<rôle>` (l.4-5), 15 os (l.27-43), 7 rôles (l.46), matière par rôle (l.130-150), plaque par thème (l.108-121), tons (l.170), détails (l.177-180), facteur Fabric (l.194-200). | Appelé par `ArmorBuilder` ; tests Lune annoncés (l.3) | EN LIGNE (chaîne d'armure) |

### Logique artisanat et cuisine (lus en entier)
| Fichier | Ce qu'il fait vraiment | Appelé par / appelle | État |
|---|---|---|---|
| `src/shared/logic/ArmorModelLoader.lua` (62 l.) | Choisit quels patrons d'armure charger (`plan` l.40), donne l'URL `rbxassetid://%d` (l.30-37), valide un patron (`isValidTemplate` l.51). Aucun appel Roblox. | Appelé par `src/server/services/ArmorModelService.lua:11`. Requiert `../data/ArmorModelIds` (existe) | EN LIGNE si `ArmorModelService` tourne (registre : prépare val_daube) |
| `src/shared/logic/Cooking.lua` (198 l.) | Ancienne cuisine et alchimie : recettes `CookingData` (l.8-15), qualité, péremption (`shelfLife`), un plat actif par catégorie (`activeBuffs` l.178). | Aucun `require` de `Cooking` trouvé dans `src` (grep). Requiert `CookingData.lua` (existe) | DOUBLON / DORMANT (voir piège 6) |
| `src/shared/logic/Crafting.lua` (277 l.) | Artisanat hors forge : XP par activité, plafond horaire (`hourlyCap` l.96), facteur trivial (l.89), craft, consommables, achat, vente de matériaux, `validate`. Fenêtre glissante d'une heure (l.168-175). | `src/server/services/CraftingService.lua:12`. Requiert `./ItemStats` | EN LIGNE (registre : prépare val_daube) |
| `src/shared/logic/Cuisine.lua` (292 l.) | Cuisine au doigt (4 choix, 16 plats, l.36-39), inputs, quality, fourchette (`range` l.193, appels récursifs), XP (`gainXp` l.244). Requiert `../data/CuisineData` (existe). | Registre : « charge par aucun profil » ; consommé par `CuisineSession` | PRÊT À BRANCHER (si profil) ; DOUBLON partiel de `Crafting` (voir piège 7) |
| `src/shared/logic/CuisineSession.lua` (252 l.) | Déroulé d'un plat : `begin` (l.91), `finish` (l.138), `take` / `putBack` (poser), `eat` (l.220), `bonus`, `readyList`. Requiert `./Cuisine`, `./Repas` (existe dans `logic`, non lu ici). | `src/server/services/RepasService.lua:14-16`. Registre : « charge par aucun profil » | PRÊT À BRANCHER (flag à vérifier) |

### Durabilité, enchantements, forge (lus en entier)
| Fichier | Ce qu'il fait vraiment | Appelé par / appelle | État |
|---|---|---|---|
| `src/shared/logic/Durability.lua` (206 l.) | Usure (`wear` l.129, `wearItem` l.76), alerte (`alert` l.149), réparation (`repair` l.165, `repairCost` l.178). Deux efficacités : `itemEfficiency` (l.66, plancher 0,3 à 0 %) et `efficiency` (l.141, plancher 0,6). Requiert `ItemStats` (l.6-13). | `ArmorDefense.lua:46` (`itemEfficiency`). Registre : prépare val_daube | EN LIGNE (chaîne d'armure) ; DOUBLON partiel (voir piège 8) |
| `src/shared/logic/Enchanting.lua` (284 l.) | Gemmes et runes : `socket` l.134, `unsocket` l.178, `apply` l.218 (chance avec pitié l.198-201), `statBonus` l.261 (plafond `maxStatBonus`). Requiert `EnchantData` (l.10-17). | Registre : charge par aucun profil, 1 test | DORMANT (aucun appelant hors lot n'a été trouvé : à vérifier) |
| `src/shared/logic/Forge.lua` (235 l.) | Moteur de la forge (ancienne) : rareté (`rarityWeights` l.89, `rollRarity` l.104), niveau d'objet (`itemLevel` l.117), XP (`addForgeXp` l.138), échec (`failureChance` l.151), `craft` atomique l.166. Requiert `./DataSchema` (l.7). | Registre : prépare val_daube. Appelé par `ForgeGestes.lua:9` et `ForgeSeance.lua:9` | EN LIGNE (à travers ForgeGestes) |
| `src/shared/logic/ForgeGestes.lua` (562 l.) | Règles de la forge en cinq gestes : matières par place (`nature` l.85), empreinte FNV-1a sur 5 lettres (l.108-122), signature 14 octets (`signature` l.368, `lire` l.382), fiche d'objet (`fiche` l.421), `forger` l.468 : transaction qui pose l'histoire puis retire les matières. | `ForgeSeance.lua:10`. Requiert `../data/ForgeGestesData`, `../data/MaterialData`, `./DataSchema`, `./Forge`, `./ItemHistory`, `./ItemStats`, `./Smithing` (les deux derniers pas lus dans ce lot) | PRÊT À BRANCHER (registre : prépare val_daube) |
| `src/shared/logic/ForgeSeance.lua` (505 l.) | Déroulé serveur : brouillon dans `settings.options` (`BROUILLON` l.45, `garder` l.134), étapes `valider` l.322, `finir` l.396 avec filtre de nom (`nommer` l.358), `abandonner` l.483, `oublier` l.496. | Registre : charge par aucun profil. Requiert `ForgeGestes`, `Forge`, `ItemStats`, `DataSchema` | PRÊT À BRANCHER ; service `ForgeGestesService` non lu (hors lot 17, voir §6) |

## 5. Pièges et bugs vus (partie 1)
1. `WeaponCatalog.lua:58` : les 312 variantes sont une seule chaîne longue. Une ligne mal formée est ignorée sans erreur (`string.match` l.73, `if code and ...` l.74). Aucun compte n'est vérifié au chargement.
2. `WeaponCatalog.lua:76` : l'id est `string.lower(gsub(code, "-", "_"))`. Les codes `EPE-01` deviennent `epe_01`, les starters `epees_001` : deux formats d'id coexistent. `WeaponSkins.lua:5` cite les deux (« EPE-04 », « epees_001 »), donc la clé de skin doit suivre le bon format. Non vérifié à l'exécution.
3. `remotes/Cuisine.lua:31` et `:50` : pas de bug, mais `CuisineFinir` et `CuisineEtat` ont la même file de limite. Rien de grave.
4. `remotes/Cuisine.lua:5` : `require("../CuisineData")` : même forme relative que dans le lot 03 (piège 10). Le fichier `CuisineData` est hors lot : à vérifier.
