# Branchement : échanges et maison

**Drapeaux** : `trade` et `house`, inchangés, éteints. Rien de neuf à déclarer. `trade` éteint : `TradeGel` vaut zéro partout. Maison : nouveau format `niveau;identifiant,x,z,rot`, ancien format `numéro` toujours relu (table `LEGACY_ORDER`).

## Fichiers réservés
- `StringsExtra.lua`, table `packs` : `EchangeGel = require("./textes/EchangeGel"),` (sans elle, clés affichées brutes).
- `DataSchema.lua` (`sauvegarde`) : commentaires seuls, l.142 et l.227 : `niveau;identifiant,x,z,rot;...`. Borne 2048 suffisante (testée).

## Lignes à écrire (ForgeService, CraftingService, ClassService : non modifiés)
En tête de chacun : `local TradeGel = require(script.Parent.TradeGel)`. Refus : `return { ok = false, reason = "in_trade", state = snapshot(data) }` (CraftingService : `return reply(player, data, false, "in_trade")`). Textes `forge_err_in_trade`, `craft_err_in_trade` à ajouter.
- ForgeService `ForgeFree`, l.~340 : `if (data.materials[entry.id] or 0) - TradeGel.frozenQuantity(player, "material:" .. entry.id) < entry.count then`
- `BuyWeapon`, avant `data.ecus -= offer.price` : `if data.ecus - TradeGel.frozenEcus(player) < offer.price then` refus `end`
- `EquipWeapon`, avant `data.equippedWeaponId = itemId`, et `EquipArmor`, avant `equipment[piece.slot] = itemId` : `if TradeGel.frozenQuantity(player, "item:" .. itemId) > 0 then` refus `end`
- `Craft`, avant `forge.craft` : `for _, input in recipe.inputs do local gel = TradeGel.frozenQuantity(player, "material:" .. input.material); if gel > 0 and (data.materials[input.material] or 0) - gel < input.count then` refus `end end`
- CraftingService `CraftRecipe` (les recettes prennent aussi les variantes de rareté), avant `crafting.craft` :
  `for _, input in (recette de CraftRecipeData).inputs do local libre = 0; for id, n in data.materials do if ItemStats.parseMaterialKey(id) == input.material then libre += n - TradeGel.frozenQuantity(player, "material:" .. id) end end; if libre < input.count then` refus `end end`
- `UseConsumable`, avant `crafting.consume` : `local gel = TradeGel.frozenQuantity(player, "consumable:" .. consumableId); if gel > 0 and (data.consumables[consumableId] or 0) - gel < 1 then` refus `end`
- `SellMaterial` : `local gel = TradeGel.frozenQuantity(player, "material:" .. materialId); if gel > 0 and (data.materials[materialId] or 0) - gel < count then` refus `end`
- ClassService `BuyClassBook` : refus si `data.ecus - TradeGel.frozenEcus(player) < prix du livre` ; `UseBook` : refus si `TradeGel.frozenQuantity(player, "book:" .. bookId) > 0`.
- ForgeGestesService `Forge5Finir` : refus si un matériau de `data.materials` a `frozenQuantity > 0`.
- LoadoutService : rien (il affiche seulement).

## Tous les chemins qui retirent un objet ou des écus
- **Gardés** : Market (vente, ordre d'achat, frais), ShopBuy, CoffreDeposer, Atelier (réparer, fondre, améliorer, nommer, artisan), HousePlace, StorageDeposit.
- **Lignes ci-dessus** : ForgeService, ForgeGestes, CraftingService, ClassService.
- **Non gardés** : livraisons (Quest, Story, DialogueFlow), cadeau (ReputationService ~475), dons et lots (`take` dans init.server), préparation de donjon, voyage (NpcService, Passeurs), RespecAll/RespecStat, Crime (amende, réparation, prime), FactionsOmbre, pertes à la mort. Pas de copie possible : la conclusion revérifie tout et échoue sans rien donner.

## Tests
`lune run tools/lune/run_tests --seulement GelEchange HousePlan HouseFlow RepairService TradeFlow TradeSession DemarrageEssai`
`tests/support/FauxServeur.lua` : une ligne ajoutée (`workspace`).

## Avant d'allumer `trade`
`InventoryTransfer.lua:21` charge ses voisins par `sibling(...)`, que `tools/demarrage/manifeste.luau` ne suit pas : l'envoi oubliera `MarketLedger`. Remplacer par des `require` suivis, ou apprendre `sibling` au manifeste.

## Studio, non testé
À deux joueurs : proposer puis vendre, déposer, fondre ; lire le message. Maison : poser, quitter, revenir. Non testé : écrans, sauvegarde réelle, coupure de serveur entre les deux sauvegardes d'un échange. Changer les dimensions ou limites d'un meuble peut encore rendre une maison illisible (rien n'est effacé).
