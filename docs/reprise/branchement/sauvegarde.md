# Branchement : sauvegarde (version 12)

**Attention avant publication** : la version 12 n'a pas de drapeau. Un serveur à l'ancien code refuse un profil v12.
La conversion (`arbreMarque`) est définitive ; les anciennes stats restent dans `arbre.anciennesStats`.

**Drapeaux** : `arbreMarque` (commun avec `arbre`), `butinEnAttente`.

## Reste à faire (hors des fichiers de `sauvegarde`)

- **`forge`, `ForgeGestes.lua:492`** : le test « sac plein » ne compte que `data.items`. Mettre
  `DataSchema.bagCount(data) >= DataSchema.MAX_ITEMS`, sinon un joueur avec des coffres de ville peut dépasser 2000.
  Champ prêt : `item.quality` (entier 0 à 100, facultatif).
- **`CharacterSheet.lua:103`** : lit `profile.stats` (10 partout si converti). Utiliser `StatsAuto.stats(profile)`.
- **Client** : `LootReceived.waiting` = nombre d'objets de `items` gardés de côté ; afficher « gardé en attente ».
- **Écus sans plafond** (seulement atteignable vers 1 milliard) : `Crime.lua:318`, `Bounty.lua:184`,
  `Repair.lua:114`, `InventoryTransfer.lua:319`, `MarketDepot.lua:139,167`, `Market.lua:644` ; `Melt.lua:98`
  (matériaux). La réparation les ramène au plafond au chargement suivant.

**Tests** : ButinEnAttente, MortServeur, StatsAuto, ProfilV12, ProfilV11, DataSchema, DataHealth, DataExtension*,
DeathFlow, Consistency.

**Studio** : un ancien profil se charge sans perte ; flag `arbreMarque` : mêmes dégâts avant et après pour un joueur
équilibré ; sac plein avec `butinEnAttente` : l'objet revient après avoir fait de la place et ramassé un butin ou
s'être reconnecté.

**Non testé** : `ForgeService`, `ShopService` (pas de test de service), `ProgressionService` avec les drapeaux, Studio.
Pas fait : puissance du joueur « tout techniques » (80 %, à simuler).
