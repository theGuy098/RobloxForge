# Branchement : forge en cinq gestes (`forgeGestes`)

**Lignes à ajouter**
- `ServerConfig.lua`, `features` : `forgeGestes = false, -- forge en cinq gestes : seule façon de faire une arme` (puis `"forgeGestes"` dans le profil `tranche`).
- `init.server.lua`, juste après `service("ForgeService", …)` (donc avant `PlayerService`) :
```lua
if wanted.ForgeService then
	startFeature("forgeGestes", "ForgeGestesService", function()
		return require(script.services.ForgeGestesService)
	end)
end
```
- `init.client.lua`, section 4 (fonctions à drapeau) :
```lua
	startOptional("forgeGestes", "ForgeController", function()
		return require(script.controllers.ForgeController)
	end)
```
- `StringsExtra.lua` : `Forge = optional("Forge", "forgeGestes"),` dans `packs`. Les remotes `Forge5*` sont déjà chargés.

**Drapeau allumé, refusent de créer une arme** (tout dans `ForgeService`) : `ForgeFree` (catégories d'armes), `BuyWeapon`, `Craft` (recettes d'arme), `grantDrop` (butin des monstres, coffres, boss, marchands). Les armures ne changent pas. `CraftingService` ne crée pas d'arme. Sans drapeau : rien ne change.

**À décider avec le créateur** : le butin d'arme disparaît aussi (le plan §15.1 en prévoit), et arcs, arbalètes, bâtons ne s'obtiennent plus. Côté hors territoire : `LootService.lua:110` ignore l'arme sans message ; `ShopService.lua:161` répond « sac plein » pour une arme de marchand (aucun écu pris).

**Qualité 0 à 100** (guide §7.2) : n'existe pas (`ForgeGestes` a cinq qualités en points, pas une note de main). Besoin : champ d'objet facultatif `quality` (entier 0 à 100) dans `DataSchema.isItem` et `DataHealth`, puis le calcul et l'effet `0,90 + 0,20 × q / 100`.

**Prix du forgeron** (`Smithing.lua:229`) : pas un bug. `weapon.itemLevel` du catalogue EST le numéro de modèle (1 à 26) et 10 est le niveau de l'arme vendue (`ItemStats.MIN_LEVEL`).

**Tests** : `ForgeGestesCoupures ForgeGestes ForgePremiere Forge` ; `lune run tools/forge/controler <taille> tout`.

**Dans Studio** (téléphone) : enclume → page Forge → « Forger à la main » → cinq gestes → nom → « La prendre en main » ; corps, caméra, marteau ; filtre de nom réel.

**Non testé** : Studio ; corps 3D (le contrôle d'écran le remplace par un double) ; bouton de la page Forge sur un écran ; coupure d'un vrai ProfileStore.
