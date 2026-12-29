# Branchement : sauvegarde (version 12)

**Attention avant publication** : la version 12 n'a pas de drapeau. Un serveur à l'ancien code refuse un profil v12.
La conversion (`arbreMarque`) est définitive ; les anciennes stats restent dans `arbre.anciennesStats`.

**Drapeaux** (`ServerConfig.features` + `FeatureFlags.spec`) : `arbreMarque` (commun avec `arbre`), `butinEnAttente`.

**`ForgeService.lua`** (les coffres de ville comptent dans les 2000, sinon sauvegarde forcée refusée) :
- `isInventoryFull` : `return DataSchema.bagCount(data) >= DataSchema.MAX_ITEMS` (idem `ForgeGestes.lua:492`).
- `addMaterial` et ligne 683 : `math.min(DataSchema.LIMITS.counter, total)`. Même chose : `ShopService.lua:151`,
  `Crafting.lua:162,164,211`.

**Stats d'un profil converti** (sinon ces fichiers lisent 10) : remplacer `data.stats` par `StatsAuto.stats(data)` dans
`ForgeService.lua:159-160` (et `cap` = `StatsAuto.maximum(data.level)` si converti), `CoffresService.lua:44`,
`PasseursService.lua:71`, `MarketService.lua:145`, `TradeService.lua:564`. `DeathFlow` : rien à changer (testé).

**Pour l'agent `arbre`** : `ArbreMarque.gagnes` rend `niveau - 1`. Le guide veut 1 point par niveau, niveau 1 compris :
`math.floor(niveau)`. Sinon le joueur équilibré perd 0,25 par stat.

**Client** : `LootReceived.waiting` = nombre d'objets de `items` gardés de côté ; prévoir « gardé en attente ».

**`simulations/params.json`**, dans `stats` : `"points_auto_par_niveau": 1.5`, `"points_competence_par_niveau": 1`,
`"points_stat_par_competence": 1.5` (= `ProgressionData.stats.autoPointsPerLevel`, `skillPointsPerLevel`,
`statPointsPerSkillPoint` ; à ajouter à `Consistency.spec`).

**Tests** : StatsAuto, ProfilV12, ProfilV11, DataSchema, DataHealth, DataExtension*, DeathFlow, MortServeur, Stats.

**Studio** : un ancien profil se charge sans perte ; flag `arbreMarque` : mêmes dégâts avant et après pour un joueur
équilibré ; sac plein avec `butinEnAttente` : l'objet revient après avoir fait de la place et ramassé un butin ou
s'être reconnecté.

**Non testé** : `LootService` et `ProgressionService` avec les drapeaux allumés (pas de test de service), Studio.
Pas fait : puissance du joueur « tout techniques » (80 %, à simuler).
