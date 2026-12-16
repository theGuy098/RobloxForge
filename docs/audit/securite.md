# Audit sécurité et performance (2026-12-13, lecture seule)

Source : relecteur `roblox-dev:roblox-reviewer`. Non lus : ProfileStore, Forge.craft, Crafting, Stats.allocate, Market, CombatService.

## Critique
1. `ForgeService.lua:188-205` + `Smithing.lua:22-41` + `DataSchema.lua:300-304` : ForgeFree accepte des matériaux en double (`"fer:5,fer:5"`), stock négatif, profil invalide, joueur expulsé à chaque connexion. Correctif : agréger par id avant le test de stock.

## Important
2. `MapAdmin.lua:10`, `MapTeleportService.lua:124` : admin identifié par nom, module répliqué. Correctif : UserId, module serveur.
3. `ForgeService.lua:264-296` : `BuyWeapon` sans contrôle de proximité.
4. `CombatActionService.lua:316-333` : position et vitesse crues, seulement journalisées.
5. `MarketService.lua:120-131, 417-422` : duplication possible entre deux profils après un crash.
6. `DataSchema.lua:244-292` + `DataService.lua:90-96` : validation stricte sans migration ni quarantaine.
7. `ForgeService.lua:224, 283` : `data.items` sans plafond (limite DataStore 4 Mo).
8. `MapAnimController.lua:317-378`, `VegetationController.lua:463-480` : allocations à chaque image.
9. `MonsterVisuals.lua:146-201` : tous les monstres repositionnés à chaque Heartbeat.

## Mineur
10. `RemoteService.lua:27-36` : remotes Debug exclus par liste de noms (préférer le préfixe).
11. `CombatActionService.lua:497` : `aim` brut diffusé (envoyer la valeur recalée).
12. `CombatActionService.lua:535-562` : `guard` diffusé à chaque changement d'état.
13. `LoadoutService.lua:481-596` : sondage global et `require` répétés.
14. `MarketService.lua:349-369` : travail global à chaque requête.
15. `NpcService.lua:457-459` : paiement avant téléportation (vérifier `places[placeId]`).
16. `NpcService.lua:764-769` : monkey-patch de `rewardKill`.
17. `DataService.lua:27, 99-103` : profil vide à confirmer dans ProfileStore.
18. `FinisherPlayer.lua:82-88, 145-147` : `GetDescendants` à chaque image.
19. `VfxController.lua:340`, `SfxController.lua:463-466` : `DescendantAdded` permanents.
20. `VfxPlayer.lua:124-133, 892-902` : connexions résiduelles.
21. `RemoteClient.lua:10-16` : attente de 30 s par appel si remote absent.

## Vérifié sans défaut
RemoteGuard (types, bornes, débit), autorité serveur du combat, aucun `InvokeClient`, remotes Debug non créés en production, Arsenal contrôlé côté serveur, ProfileStore avec verrou de session.
