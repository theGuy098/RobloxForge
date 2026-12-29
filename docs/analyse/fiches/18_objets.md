# Fiche lot 18 : objets et artisanat

Lecteur : sous-agent lecteur, lot 18. Date : 29 décembre 2026. Périmètre : 40 fichiers du registre (`docs/analyse/REGISTRE.csv`, lignes 458 à 497, lot `18 objets et artisanat`). Lus en entier : 11 sources (`src/shared/logic/`, dont `combat/ArmorPoses.lua`). Lus par leurs titres et leur appel seulement : 29 tests (`lecture = structure`). Aucune commande, aucun test lancé. Les chiffres de §5 viennent de la lecture ; les « supposé » sont marqués.

## 1. Une ligne par fichier

### Sources (11, lues en entier)
| Fichier | Ce qu'il fait (vu dans le code) | Appelé par | État |
|---|---|---|---|
| `src/shared/logic/RarityMark.lua` (40 l.) | Rang de rareté 1 à 4 (l.13-18), teinte daltonienne `paletteColor` (l.32-37), nil si mode `none`. | `src/client/ui/RarityFrame.lua:10` | EN LIGNE (client) |
| `src/shared/logic/Repair.lua` (119 l.) | `quote` (l.32) et `apply` (l.69) de réparation ; `applyFor` (l.94) verse `artisanShare` à l'artisan (l.113-114). | `src/server/services/RepairService.lua:15` ; `Upgrade.lua:9` | DORMANT (voir §3) |
| `src/shared/logic/Upgrade.lua` (113 l.) | Amélioration +1 à +10 : `quote` (l.22), pari au-delà de `safeMax` réservé aux objets fabriqués et aux artisans (l.34-49), `apply` (l.70) : écus, matériaux, succès ou fêlure (l.98-108). | `RepairService.lua:16` | DORMANT |
| `src/shared/logic/Smithing.lua` (237 l.) | Forge libre : niveau et qualité des matériaux (`analyse` l.62, `statsBonus` l.35), `parseMaterials` (l.83), choix d'arme et de pièce (`pickWeapon` l.117, `pickVariant` l.140, `pickArmor` l.174), prix (`price` l.200, `priceFor` l.205), offres du forgeron (`shopOffers` l.210). | `src/server/services/ForgeService.lua:22`, `shared/logic/ForgeGestes.lua:12`, `Loot.lua:6`, `Shop.lua:8` | EN LIGNE (`ForgeService` est dans `PLAYER_SERVICES`, `ServerConfig.lua:158`, donc dans `val_daube`) |
| `src/shared/logic/SkinChoice.lua` (47 l.) | État d'un skin : active / locked / available (l.16-24). Mémoire des refus `locked` (l.28-44). Skin 1 libre (l.12). | `src/client/ui/pages/ArsenalPage.lua:10` | EN LIGNE (client) |
| `src/shared/logic/WeaponSkin.lua` (248 l.) | Skins d'armes : lecture des données `shared/data/WeaponSkins` (l.9, l.41-66), rôle des pièces (`roleOf` l.70, `tagRoles` l.83), `validate` (l.120, raisons `unknown_weapon`, `bad_index`, `locked`), couleur par rareté (`look` l.168), Neon (`neonInput` l.145), `apply` et `repaint` (l.215, l.238). | `LoadoutService.lua:19`, `src/client/ui/WeaponPreview.lua:12`, `ArsenalPage.lua:11` | EN LIGNE |
| `src/shared/logic/WeaponAccess.lua` (331 l.) | Droit d'équiper (`isAllowed` l.54-66 : studio, créateur, propriétaire du groupe), nom de modèle (`modelName` l.69 : `epe_14` vers `EPE-14`), pièces (`pieces` l.97), repère d'import (`reference` l.204), tenue par catégorie (`hold` l.251), rangement dans le dos (`backShift` l.309). | `LoadoutService.lua:18`, `WeaponPreview.lua:10` | EN LIGNE |
| `src/shared/logic/WeaponColor.lua` (64 l.) | Couleur moyenne d'une arme sur le cercle des teintes (`average` l.12-61). | aucun `require` dans `src/` (grep) | DORMANT |
| `src/shared/logic/Peche.lua` (344 l.) | Pêche : `habitat` (l.68), `weights` et `pick` (l.92, l.115), `cast` (l.157), `update` (l.198), `strike` (l.220), `step` (l.248, simulation de tension), `landed` (l.316), `pace` (l.332). | `src/server/services/PecheService.lua` (aucun appel de démarrage, voir §3) | DORMANT |
| `src/shared/logic/Repas.lua` (350 l.) | Table partagée de huit places : `sit` (l.160), `leave` (l.179), `place` (l.196), `step` (l.274), `hurry` (l.317), `finishMeal` (l.238), bonus (`bonusFor` l.121), `apply` (l.333). | `src/shared/logic/CuisineSession.lua:7`, `src/server/services/RepasService.lua:16` | DORMANT (voir §3) |
| `src/shared/logic/combat/ArmorPoses.lua` (160 l.) | Cinq postures d'armure (`cast`, `raise`, `slam`, `guard`, `thrust`, l.31-126), `build` (l.131) fabrique l'animation. | `src/client/controllers/VfxController.lua:12` | EN LIGNE (client) |

### Tests (29, lus par titres ; registre seulement pour la plupart)
- Testent des modules du lot : `Atelier.spec.lua` (16 titres) teste `Repair` et `Upgrade` (lignes 5, 7, 49 à 193). `Peche.spec.lua` (20), `Cuisine.spec.lua` (47) et `Cooking.spec.lua` (44) sont liés au lot par leur nom ou leurs appels, à confirmer. `Forge.spec.lua` (27), `ForgeGestes.spec.lua` (24), `ForgePremiere.spec.lua` (11), `ForgeAnim.spec.lua` (8) testent `Smithing` et la forge.
- Tests des armures : `ArmorData` (5), `ArmorEquip` (4), `ArmorMaterial` (15), `ArmorMesh` (8), `ArmorModelLoader` (9), `ArmorPoses` (4).
- Autres : `Crafting` (20), `Durability` (34), `Enchanting` (55), `GatherPlan` (4), `ItemCompare` (40), `ItemHistory` (8), `ItemStats` (12), `Materials` (19), `MarketLedgerEquipe` (4), `Recolte` (le nombre de titres est au-dessus de 15), `SfxArmor`, `SkinChoice`, `RarityMark`, `WeaponAccess` (le titre du registre, `WeaponAccess.spec.lua`), `WeaponSkin` (le titre du registre).
- Pas de test pour `WeaponColor` (aucun `WeaponColor.spec.lua` dans le lot).
- Tous ces tests se chargent par `Loader.load` (ligne 1 de chaque fichier, registre). Non lus : le contenu détaillé de chaque test.

## 2. Comment ça marche ensemble (ce qui est lu)
1. **Réparer** : le joueur demande, `RepairService` (serveur) appelle `Repair.quote` puis `Repair.apply` (ou `applyFor` pour un artisan). `apply` vérifie le prix, débite les écus, remet la durabilité, ajoute l'historique (`ItemHistory.add`, `Repair.lua:87`).
2. **Améliorer** : `RepairService` appelle `Upgrade.quote` puis `Upgrade.apply(data, id, kind, smith, rng, day)`. Matériaux et écus débités d'abord, puis `rng() < chance` (`Upgrade.lua:98`) : succès = niveau +1, échec = objet fêlé (`damaged = true`, l.106). Les paliers `safeMax` et plus entrent dans l'historique (l.102-103).
3. **Forger** : `ForgeService` (serveur) appelle `Smithing.parseMaterials`, puis `analyse`, puis `pickWeapon` ou `pickArmor`, et `price`/`priceFor`. Les offres du forgeron viennent de `shopOffers`.
4. **Équiper une arme** : `LoadoutService` appelle `WeaponAccess.isAllowed`, `WeaponAccess.hold` et `WeaponSkin.validate`, puis `WeaponSkin.apply` peint le modèle. Le client (`ArsenalPage`) montre les skins avec `SkinChoice.state`/`remember`.
5. **Pêche et repas** : la logique est prête, mais aucun service ne la démarre (§3).

## 3. État de chaque système (un mot)
- Signes de rareté (`RarityMark`) : **EN LIGNE**.
- Skins d'armes et Arsenal (`WeaponSkin`, `SkinChoice`, `WeaponAccess`) : **EN LIGNE** (via `LoadoutService`, `ArsenalPage`).
- Forge libre (`Smithing`) : **EN LIGNE** (`ForgeService` dans `val_daube`).
- Animations d'armure (`ArmorPoses`) : **EN LIGNE** (client).
- Réparation et amélioration (`Repair`, `Upgrade`) : **DORMANT**. Leur seul consommateur est `RepairService`, lancé par `src/server/init.server.lua:175` (`startFeature("atelier", ...)`). Le drapeau `atelier` est éteint (`src/shared/data/ServerConfig.lua:80`, commentaire : « aucun écran pour l'instant »), et aucun profil ne l'allume (`ServerConfig.lua:208-260`).
- Pêche (`Peche`) : **DORMANT**. `PecheService` existe (`src/server/services/PecheService.lua:242` `start`), mais aucun appel de démarrage n'a été trouvé dans `src/` (recherche sur `PecheService` : seul le fichier lui-même). Vérifié hors `init` seulement par recherche texte.
- Repas (`Repas`) : **DORMANT**. `RepasService.start` (`RepasService.lua:663`) n'est appelé nulle part dans `src/` (recherche textuelle).
- Couleur d'arme (`WeaponColor`) : **DORMANT** (aucun `require` dans `src/`).
- Aucun de ces DORMANT n'a de drapeau dans `ServerConfig.lua` (non vérifié ligne à ligne : la recherche `atelier|peche|repas|forge` n'a donné que la ligne 80).

## 4. Pour brancher (supposé, non vérifié en Studio)
- Réparation/amélioration : allumer `atelier` (`ServerConfig.lua:80`) et l'ajouter à un profil. Le service attend l'écran de l'atelier (Remote `Atelier`, `src/shared/data/remotes/Atelier.lua:4`).
- Pêche : `PecheService` a besoin d'un démarrage (rien dans `init.server.lua` ni dans les profils). Pas de drapeau trouvé.
- Repas : `RepasService` non démarré ; `CuisineSession.lua` le lie à `Repas`.
- Objets attendus dans la place : non lus (les tags d'eau et de tables ne sont pas dans ce lot).

## 5. Pièges et bugs vus
1. **Arguments inversés dans `shopOffers`** : `src/shared/logic/Smithing.lua:229` appelle `Smithing.priceFor(10, weapon.itemLevel)`. La signature est `priceFor(itemLevel, variant)` (l.205). Le niveau fixé à 10 et le niveau de l'arme passé comme numéro de modèle donnent un prix sans rapport avec le commentaire l.204. Supposé : bug. À confirmer avec les tests `Forge*`.
2. **Mélange de deux échelles dans `pickVariant`** : `Smithing.lua:139` documente un numéro de modèle de 1 à 26. `pickVariant` (l.140-151) compare ce numéro à `weapon.itemLevel`. Sens à confirmer.
3. **Consigne de convives incohérente** : `Repas.lua:5-6` dit « les convives sont figés » pendant le repas. Pourtant `Repas.leave` (l.179-193) n'a aucune garde de phase : un convive peut se lever en `eating`, et `finishMeal` (l.258-263) ne lui sert alors rien. Écart entre commentaire et code.
4. **Pas de garde sur `cfg.hours[target]`** : `Upgrade.lua:62` (`cfg.hours[target]`). Si `AtelierData.upgrade.hours` n'a pas une entrée par palier de 1 à 10, `price` vaut nil et `math.ceil` plante. Non vérifié (`AtelierData` hors lot).
5. **Division par zéro possible dans `Peche.pace`** : `Peche.lua:339` divise par `totalWeight` (l.335) ; une région sans poisson donne NaN. Supposé : rare, à vérifier si `pace` est appelé.
6. **Division par `fish.fatigue`** : `Peche.lua:286`, `1 / fish.fatigue`. Une donnée à 0 donne l'infini. Dépend des données (non lues).
7. **Arrêt sans garde de phase dans `Repas.leave`** : voir 3.

## 6. Écarts avec le plan et le guide
- `PD §15.1`, `§15.6` (Repair, Upgrade), `§16.2` (horaire des écus), `§14`... : cités dans les commentaires (`Repair.lua:2`, `Upgrade.lua:2`, `Repair.lua:16`). Le plan directeur n'a pas été lu (hors lot). Les chiffres des commentaires ne sont pas vérifiés.
- L'atelier est éteint par choix explicite (`ServerConfig.lua:80`, « aucun écran pour l'instant ») : c'est un écart à décider, pas un bug.

## 7. Non lu ou non vérifié
- Les 29 tests : titres et portée seulement, pas le corps.
- Hors lot, cités seulement : `AtelierData`, `Durability`, `ItemHistory`, `Melt`, `Accessibility`, `CuisineData`, `Seeded`, `data/WeaponSkins`, `ForgeService`, `RepairService`, `PecheService`, `RepasService`, `LoadoutService`, `ArsenalPage`.
- Les noms de tests `Recolte`, `SfxArmor`, `SkinChoice`, `RarityMark` ont été relevés dans le registre sans compter leurs titres.
- `WeaponAccess.lua:17,28,39` cite `weapons.py` (script Blender, hors lot) : non lu.
