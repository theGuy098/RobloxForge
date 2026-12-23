# Chantier monde_vivant

Rien n'a tourné dans Roblox Studio. Logique vérifiée en Lune ; les `*Service.lua` et le contrôleur ne sont vérifiés que par les types.

## Livraisons (toutes terminées)
RegionMap généré + `Region` (14 villes, 42 lieux) ; règles des régions (`HazardData`, `Hazard`, `Tides`, `Wind`,
service, affichage) ; état du monde (`WorldState`, simulation 50 serveurs) ; grands chantiers ; événements
(`CityAttack`, `Rift`) ; `SystemLinks` + `tests/Liens.spec.lua` (contrôles partiels).

## API en bref
- `Region.regionAt/townAt/placeNear/fromOld` ; régénérer : `python3 tools/gen/gen_regions.py`.
- `Hazard.step(state, regionId, ctx, items, dt)` : jauge, alerte, vitesse, drapeaux ; jamais de dégât.
- `Tides`, `Wind` : fonctions pures de l'heure, identiques sur tous les serveurs.
- `WorldState.newNode{...}` : `add`, `setOnce`, `total`, `entries`, `once`, `flush`, `tick`.
- `Chantier.progress/planGift/planEffort/plaque` ; `CityAttack.current/phase/tick/act/verdict` ; `Rift.current/claim/isHot`.

## Branchement (session principale)
**À envoyer avec ces fichiers** : sans les `RemoteDefinitionsExtra` ci-dessous, `WiringStatic.spec` est rouge.
- `ServerConfig.features`, tous faux : `hazards, worldState, chantiers, cityAttacks, rifts`.
- `StringsExtra.lua`, dans `packs` : `Monde = require("./textes/Monde"),`
- `RemoteDefinitionsExtra.lua`, dans `builders` : `require("./remotes/Hazard") :: any,`, de même `Chantier` et `Monde`.
- `init.client.lua` : `require(script.controllers.HazardController).start()`.
- `init.server.lua`, après `startFeature` :
```lua
startFeature("hazards", "HazardService", function() return require(script.services.HazardService) end)
startFeature("worldState", "WorldStateService", function() return require(script.services.WorldStateService) end)
if ServerConfig.features.chantiers and ServerConfig.features.worldState then
	local DataService = require(script.persistence.DataService)
	local Transaction = require(Shared.logic.Transaction)
	require(script.services.ChantierService).start({
		world = require(script.services.WorldStateService),
		bag = function(player, source) -- "materials" ou "consumables"
			local data: any = DataService.get(player)
			return data and data[source]
		end,
		take = function(player, source, ops)
			local data: any = DataService.get(player)
			if data == nil then return false end
			local ok, result = Transaction.apply(data[source], ops)
			if ok then data[source] = result end
			return ok
		end,
	})
end
if ServerConfig.features.cityAttacks and ServerConfig.features.worldState then
	require(script.services.CityAttackService).start({ world = require(script.services.WorldStateService) })
end
-- rifts : RiftService.start({ shardPosition = ?, grant = ? }) reste à écrire (places des éclats, ajout au sac).
```
Autres raccords : `MovementController` lit les attributs `HazardMoveSpeed`/`HazardStaminaRegen` ; `HazardService`
reçoit `zoneAt` (onPath, onPontoon, inTidalZone, nearLava, inFracture, aloft, nearFire), `itemsOf`, `weatherOf`
(sans eux la brume monte partout hors des villes) ; le combat appelle `CityAttackService.recordHit` ; forge, coffre,
marché testent `CityAttackService.isClosed` ; les forges testent `RiftService.hasHotShard`.

## Limites de Roblox
- Vérifié (creator-docs) : DataStore 60 + 40×joueurs par serveur et par minute, 300 + 40×CCU lecture et
  300 + 20×CCU écriture pour le jeu, clé 50 caractères, 4 Mo, 4 Mo/min écrits par clé ; MemoryStore
  1000 + 120×CCU unités/min, `UpdateAsync` de table = 2, valeur 32 Ko.
- **Non vérifié** : MessagingService (absent des docs clonées, create.roblox.com bloqué) ; un message par minute au plus.
- Perte possible : arrêt brutal = ajouts des dernières 60 s ; panne > 19 h (4,8 h en mémoire) = lot abandonné.
- À grande échelle : augmenter le nombre de morceaux de `WorldState.DOMAINS`.

## Choix faits, non vérifiés
- Objets de protection (`lanterne_de_brume`, `gourde`...), `eclat_de_felure` : identifiants à créer dans les catalogues.
- Abris : villes + quatre haltes. Quantités des chantiers provisoires ; canal placé en (-3200, 19000) ; cloche fermée.
- Équilibrage des assauts réglé sur simulation seulement. Arrivée en cours d'assaut : porte intacte.
  Sans serveur participant, la ville tient. Verdict calculé entre 5 min et 1 h après l'assaut.
- Manquent : écrans des chantiers et de `WorldNews`, sites et portes en 3D, monstres d'assaut.

## `tests/Liens.spec.lua`
Actifs : règles 7, 8 (textes d'interface), 6 (quêtes), parties de 1, 2, 3. En attente : fiche des 14 villes, recette et
acheteur par matière, repaire et matière utile par espèce, 40 grands rôles, choix d'histoire relus, textes de données en anglais.

## Défauts vus ailleurs
- Les 12 matières de base de `MaterialData` (`fer_brut`, `bois_cendre`...) n'ont ni source ni nom : liste tolérée dans Liens.
- `col_gele` : Couronne Blanche dans le JSON, Marches Sylvestres dans la grille (sans effet sur villes et lieux).
