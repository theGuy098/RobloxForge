# Rapport D5_economie : puits réparations et frais de craft proportionnels à la rareté

## 1) Fichiers créés ou modifiés

Créés (aucun fichier existant modifié) :
- `src/shared/logic/SinkCosts.lua` (pur)
- `src/shared/data/SinkTuning.lua` (données)
- `tests/SinkCosts.spec.lua` (20 tests)
- `tests/SinkEconomy.spec.lua` (6 tests)
- `docs/puits_argent.md`
- `docs/rapports_agents/D5_economie.md` (ce fichier)

## 2) Comportement

- Coût final = coût normal × multiplicateur de rareté (commun 1, rare 2, épique 4, légendaire 8), arrondi au supérieur.
- `SinkCosts.repairCost(baseCost, rarity)` et `SinkCosts.craftFee(baseFee, rarity)` renvoient `(montant, nil)` ou `(nil, raison)`.
- Refus : `invalid_base` (négatif, NaN, infini, non numérique, au-delà de `maxBaseCost` = 1 000 000) et `unknown_rarity`.
- Un coût nul reste nul. Un coût non nul ne tombe jamais à zéro par arrondi.
- Le test `SinkEconomy` lit `docs/simulation_economie.md` (Lune uniquement ; ignoré sous Studio) et vérifie la cohérence du rapport et l'effet du levier rareté (voir section 5).
- Le module ne fait aucun appel Roblox, aucun hasard, aucune horloge.

## 3) Lignes de branchement pour l'orchestrateur

Aucune ligne n'a été écrite dans les fichiers interdits. Ces branchements sont à faire, dans l'ordre :

**A. `src/shared/logic/Durability.lua`** (réparation : répercute la rareté x2/x4/x8)
- Ligne 54, ancienne : `	rarityMultiplier = ItemStats.rarityMultiplier,` (rare 1,15 ; épique 1,35 ; légendaire 1,7)
- Ligne 54, nouvelle : `	rarityMultiplier = SinkTuning.rarityMultiplier,` (rare 2 ; épique 4 ; légendaire 8)
- Ajouter après la ligne 14 (parenthèse fermante du bloc `local ItemStats = ...`, lignes 6 à 14), même style :
```lua
local SinkTuning = (require :: any)(
	if game ~= nil
		then game:GetService("ReplicatedStorage")
			:WaitForChild("Shared")
			:WaitForChild("data")
			:WaitForChild("SinkTuning")
		else "../data/SinkTuning"
)
```
- `ItemStats.rarityMultiplier` reste utilisé ailleurs (puissance des objets) : ne pas le modifier.

**B. `src/server/services/ForgeService.lua`** (frais de craft)
- Après la ligne 28 (`local ItemStats = require(Shared.logic.ItemStats)`), ajouter :
```lua
local SinkCosts = require(Shared.logic.SinkCosts)
local SinkTuning = require(Shared.data.SinkTuning)
```
- Dans `RemoteService.on("Craft", ...)`, ligne 499 (`local _effective, score, affinity = context(data)`), insérer AVANT cette ligne le pré-contrôle :
```lua
		if data.ecus < SinkTuning.craftBaseFee then
			return { ok = false, reason = "not_enough_ecus", state = snapshot(data) }
		end
```
- Dans le même handler, ligne 519 (`if result.ok then`), insérer juste après cette ligne, avant `DestinyService.action(player, "forge")` :
```lua
			-- Frais proportionnels à la rareté de l'objet produit ; partiels si le portefeuille ne suffit pas.
			local rarity = if result.item then result.item.rarity else "commun"
			local fee = SinkCosts.craftFee(SinkTuning.craftBaseFee, rarity) or 0
			data.ecus -= math.min(data.ecus, fee)
```
- Ancienne formule : aucun frais de craft (aucune ligne ne débite `data.ecus` dans ce handler).
- Nouvelle formule : `craftBaseFee × multiplicateur de la rareté produite`, payé après succès.

**C. Réparations** : aucun service de réparation n'existe. Le branchement est à créer (hors de ma liste), en appelant `Durability.repairCost` (qui prendra la rareté via la ligne A) puis en débitant `data.ecus` avec le même plafond `math.min(data.ecus, cost)`.

**D. `src/server/services/ShopService.lua`** : aucun changement. Les prix d'équipement sont déjà multipliés par `EquipmentData.priceMultiplier`.

## 4) Résultats des commandes

- `lune run tools/lune/run_tests SinkCosts` : 20 passés, 0 échoué.
- `lune run tools/lune/run_tests SinkEconomy` : 6 passés, 0 échoué.
- `lune run tools/lune/run_tests Economy` : 36 passés, 0 échoué (EconomySim 30 + SinkEconomy 6).
- `lune run tools/lune/run_tests Sink` : 26 passés, 0 échoué.
- `lune run tools/lune/run_tests Durability` : 27 passés, 0 échoué (fichier non modifié).
- `lune run tools/lune/run_tests Integration` : 122 passés, 0 échoué (6 fichiers).
- `stylua` : formaté. `selene` : 0 erreur, 0 avertissement. `luau-lsp analyze` : 0 erreur sur les deux modules.
- Sourcemap Rojo généré dans `/tmp/claude-0/s/968063736133/scratchpad/sourcemap.json`, pas dans le dépôt.

## 5) Limites, points fragiles, à valider

- **Cible non atteinte.** Avec la distribution de rareté du jeu, le multiplicateur moyen sur les réparations vaut ≈ 1,014. Le ratio passe de 30,8 % à ≈ 30,9 %, loin de la cible 60 à 70 %. Le test `SinkEconomy` vérifie que le ratio monte sans atteindre 60 %. C'est une constatation, pas une validation de la cible. Il faut un puits hors marché (≈ 604 écus par joueur et par jour, selon le rapport).
- **Distribution de rareté** : la pondération utilise `EquipmentData.baseWeights` comme proxy de la rareté des objets réparés. Hypothèse, à remplacer par des données réelles.
- **Frais de craft sur la rareté produite** : la rareté n'est connue qu'après le tirage. Le choix retenu est un pré-contrôle sur le coût de base, puis un prélèvement partiel après succès. **Décision à confirmer** : frais aussi sur un échec, ou refus si l'écu manque pour une rareté élevée.
- **Doublon** : `Durability.repairCost` (via la config) et `SinkCosts.repairCost` appliquent la même règle. Une seule source de vérité serait préférable, à trancher par l'orchestrateur.
- **Branchement A non testé.** Je n'ai pas modifié `Durability.lua`. Les tests Durability (27) passent sur la version actuelle ; ils n'ont pas été relancés avec la nouvelle table de multiplicateurs.
- **Raretés** : le jeu n'a pas de rareté « peu commun » (ItemStats.rarityOrder = commun, rare, épique, légendaire). Je n'en ai pas ajouté.
- **Valeurs `[HYPOTHESE]`** : `craftBaseFee = 10` et `maxBaseCost = 1 000 000` sont à valider.
- Tout est vérifié sous Lune uniquement. Aucun test en Studio.
