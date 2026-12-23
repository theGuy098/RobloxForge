# Chantier profil_objets

Tout est testé sous Lune seulement. Rien n'a tourné dans Roblox Studio.

## Livré : profil version 11 (envoyable)
- `DataSchema` : champs du PD §24.2, champs facultatifs d'objet, bornes strictes, migration 10 -> 11
  (ancien `storage` vers `townStorage.val_daube`, `storage` reste présent et vide, `house` gardé).
- `DataHealth` : réparation des nouveaux champs sans rien offrir.
- API : `DataSchema.Item`, `.isItem`, `.isName`, `.isHistoryLine`, `.emptyVault()`, `.worldDefaults()`,
  `.HOME_TOWN`, `.CRIME_STATES`, `.LIMITS`. Détail des champs : `docs/profil_joueur.md`.
- `settings.options` (carte bornée) : pour les réglages nouveaux des interfaces et animations.
- Tests : `tests/ProfilV11.spec.lua` ; specs `Data*` passées à 11.

## Livré : la mort, PD §14.1 (envoyable)
- `DeathPenalty.compute(level, {cause, killerLevel?, previousKills?})`, `.rollDrops` (objets protégés).
- `DeathFlow.apply(data, context, rules)` atomique, `.carried`, `.setLastSafe`, `.respawnPoint`.
- `Progression.removeXp`, `.fitStatPoints` ; `Durability.itemPct / itemEfficiency / wearItem`.
- `DeathService.start()` sans argument suffit. `rest(player, position, place)`,
  `reportPlayerKill(victim, killerUserId, killerLevel)` (personne ne l'appelle encore).
- Règle changée, donc tests réécrits : `DeathPenalty`, `DeathFlow`, deux cas d'`IntegrationCombat`.
  Disparus : perte d'écus, tombe, dette d'XP.

## Branchement pour la session principale
- `ServerConfig.features.death = true` (l'entrée `startFeature("death", "DeathService", ...)` n'existe pas
  encore dans `init.server.lua`) :

```lua
startFeature("death", "DeathService", function()
	return require(script.services.DeathService)
end)
```
- `DeathController` (client) lit encore `ecusLost` et `xpDebt` : le serveur les envoie à 0. Le nouveau
  résumé est `cause, xpLost, levelsLost, durabilityLossPct, damagedItems, brokenItems, droppedItems`.
- `PatchNotesData` et le commentaire de `ServerConfig.death` annoncent l'ancienne règle.

## Livré : atelier et mémoire des objets, PD §15.5 et §15.6 (envoyable)
- `Repair.quote/apply`, `Melt.quote/apply`, `Upgrade.quote/apply` (atomiques), réglages `AtelierData`.
- `ItemHistory.add/sign/setGivenName/decode/heirloom` ; `ForgeService` signe les objets fabriqués.
- `ItemStats.itemBonus(item)` (artisan +10 %, +4 % par amélioration) ; piles distinctes si signé ou nommé.
- Défaut corrigé (montré d'abord par le test) : un objet porté ou d'histoire ne se vend plus, et le marché
  ne peut plus l'effacer (`MarketLedger`, `tests/MarketLedgerEquipe.spec.lua`).
- `RepairService.start()` + `remotes/Atelier.lua` + `textes/Atelier.lua`. Aucun écran client.

Branchement :
```lua
-- RemoteDefinitionsExtra.lua (sinon WiringStatic reste rouge)
require("./remotes/Atelier") :: any,
-- init.server.lua, avec un drapeau ServerConfig.features.atelier
startFeature("atelier", "RepairService", function()
	return require(script.services.RepairService)
end)
```
```lua
-- StringsExtra.lua, dans la liste des modules
Atelier = require("./textes/Atelier"),
```

## Livré : le butin, PD §15.1 (envoyable)
- `Loot.rollRarity("monster"|"boss"|"chest", rng)` : la forge du joueur ne compte plus (boss et coffres).
- `Loot.monsterEquipment` : 0,16 % par monstre ordinaire, jamais au-dessus du niveau du monstre ni du joueur.
- Objet fabriqué : `ItemStats.itemBonus` (+10 %), visible dans la puissance envoyée par la forge.
- Simulation `tests/Butin.spec.lua` (400 h par niveau) : part des monstres 46 à 53 %, revenu par heure
  1,3 à 3 % au-dessus du §16.2. Ne compte PAS la vente des matériaux de monstres, qui existait déjà.
- Aucun branchement : `LootService` et `ChestService` sont déjà démarrés.

## Non vérifié ou pas fait
- La durabilité n'affecte pas encore les dégâts : `ProgressionService.weaponFactor` doit multiplier par
  `Durability.itemEfficiency(item) * ItemStats.itemBonus(item)` (fichier hors de ce chantier).
- `TradeService` propose encore les objets portés (`MarketLedger.goods`) : filtrer avec `MarketLedger.count`.
- « Tout pour le Tout » (pari à deux) et l'acier de mémoire comme matériau : pas faits.
- Aucun feu de repos n'appelle `DeathService.rest` : on revient au `SpawnLocation`.
- Déconnexion pendant un combat (corps 20 s) et protection d'arrivée : pas faites (PvP inexistant).

- Le commentaire de `Bestiary.lua` (« les monstres ordinaires ne lâchent pas d'équipement ») est périmé.
- La vente de matériaux de monstres peut dépasser à elle seule le revenu du §16.2 : à simuler à part.
