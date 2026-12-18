# Rapport W4_T2_metiers_enchant : enchantements, cuisine et alchimie, maîtrise

Suggestions traitées : #65 (gemmes et enchantements), #68 (cuisine et alchimie), #67 (maîtrise de forge et de métier).
Détail, formules et tableaux : `docs/metiers_enchantements.md`.

## 1. Fichiers créés (aucun fichier existant modifié)

- `src/shared/data/EnchantData.lua` (données : 18 gemmes, 12 runes)
- `src/shared/logic/Enchanting.lua` (pur)
- `tests/Enchanting.spec.lua` (48 tests)
- `src/shared/data/CookingData.lua` (données : 35 recettes)
- `src/shared/logic/Cooking.lua` (pur)
- `tests/Cooking.spec.lua` (37 tests)
- `src/shared/logic/Mastery.lua` (pur)
- `tests/Mastery.spec.lua` (29 tests)
- `docs/metiers_enchantements.md`
- `docs/rapports_agents/W4_T2_metiers_enchant.md` (ce fichier)

`sourcemap.json` a été régénéré par `rojo sourcemap` comme demandé par les commandes de vérification.

## 2. Comportement

**Enchanting (pur)**
- `slotsFor(item)` : 1 à 3 emplacements selon la rareté, +1 à partir du niveau 40. Objet abîmé refusé.
- `socket(item, gem, inventory)` : gemme taillée réelle, une par type et par objet, consomme la gemme et le coût.
- `unsocket(item, slot, inventory)` : la gemme est perdue, 50 % du coût rendu (au moins 1 par matériau).
- `apply(item, enchantId, rngRoll, inventory)` : une rune par objet, remplacement à coût x1,5, chance de base
  plus 5 points par échec (plafond 95 %). Échec sans destruction, coût payé, pitié incrémentée.
  Le même jet donne la réussite puis le tier (5 tiers, poids 40/30/17/9/4 %).
- `statBonus(item)` : somme des gemmes et de la rune par stat, plafonnée à +30 % de la valeur de base.
- Les stats utilisent exactement les noms de `ProgressionData.stats.names`.

**Cooking (pur)**
- `craft(recipe, inventory, skillLevel, roll, now?)` : refus propre (`skill_too_low`, `missing_ingredients` avec liste,
  `unknown_recipe`, `invalid_input`) sans rien débiter. Qualité 1 à 5 selon le niveau, date de péremption si `now` fourni.
- `consume(list, dish, now)` : un seul plat actif par catégorie (remplacement), refuse un plat périmé.
- `activeBuffs(list, now)` : plats actifs les plus récents par catégorie, dans l'ordre des catégories.
- `canEat`, `missing`, `quality`, `findRecipe`.

**Mastery (pur)**
- `xpFor(level)` : même courbe que la forge (xpBase 40, exposant 1,2), testée contre `Forge.new(EquipmentData).xpToNext`.
- `gain(level, baseXp, action, itemTier)` : palier de pièce (+10 % par palier), XP divisée par 10 si l'action est de plus de 10 niveaux sous le joueur.
- `advance(level, xp, amount)` : progression jusqu'au niveau 100.
- `bonuses(level)` : qualité +20 points max, économie de matériaux 25 % max, durée x0,6 au maximum.
- `materialCount(count, level)` : jamais moins de 1 exemplaire.

Écart par rapport au texte de la tâche : `Mastery.gain` ne gère pas la progression. Celle-ci est dans
`Mastery.advance`, pour que `gain` garde la liste d'arguments demandée et reste pure.

## 3. Lignes de branchement pour l'orchestrateur

Aucune ligne n'est requise pour les tests : les trois modules sont purs et se chargent seuls.

Pour le branchement serveur (non fait, à décider) :
- Déclarer dans `src/shared/data/RemoteDefinitions.lua` les remotes proposés : `EnchantSocket`, `EnchantUnsocket`,
  `EnchantApply`, `CookAt`, `CookEat`, `MasteryInfo`.
- Créer un service serveur qui tient l'inventaire, la maîtrise et les plats actifs, et qui valide les entrées par `RemoteGuard`.
- Le service doit fournir l'horloge serveur à `Cooking.craft` et `Cooking.consume`, et un générateur aléatoire serveur pour les jets.

## 4. Résultats des commandes

- `lune run tools/lune/run_tests Enchanting` : 48 passés, 0 échoué.
- `lune run tools/lune/run_tests Cooking` : 37 passés, 0 échoué.
- `lune run tools/lune/run_tests Mastery` : 29 passés, 0 échoué.
- `lune run tools/lune/run_tests Forge` (non-régression) : 21 passés, 0 échoué.
- `stylua` : formatage appliqué, `stylua --check` OK sur mes 8 fichiers.
- `selene` : 0 erreur, 0 avertissement sur mes fichiers source et tests.
- `luau-lsp analyze` sur mes fichiers source : 0 erreur. Les erreurs `UnknownGlobal` sur les specs viennent des
  globales TestEZ (`describe`, `it`, `expect`), comme dans les specs existants.

Tests par exigence : Enchanting 48 (≥ 30), Cooking 37 (≥ 25, dont validité des ingrédients réels et des statuts),
Mastery 29 (≥ 20).

## 5. Limites, points fragiles, à valider en Studio

- Rien n'a été testé dans Roblox Studio. Seuls Lune, luau-lsp, stylua et selene ont été utilisés.
- Les valeurs (poids des tiers, chances, multiplicateurs, prix en matériaux, durées) sont des départs. À équilibrer avec `simulations/`.
- Le désertissage rend au moins 1 exemplaire par matériau : peu coûteux pour les gemmes à coût unique.
- `statBonus` plafonne chaque stat mais ne compte pas les emplacements : la limite est appliquée par `socket`.
- Le `unsocket` et le `socket` attendent un inventaire `{ identifiant -> quantité }` : la gemme n'a pas de tier stocké
  dans l'inventaire, le tier est porté par l'objet ; un service doit donc conserver le tier de la gemme à part.
- Les effets de statut (`protection`, `regeneration`) sont seulement référencés : leur application passe par `StatusEffects` côté combat.
- Aucune modification de `Forge.lua`. La maîtrise peut alimenter la spécialisation de forge (0 à 100) plus tard.
