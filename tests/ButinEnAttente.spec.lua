--!nocheck
-- Le vrai LootService, sac plein. Ne tourne que sous Lune.
return function()
	if game ~= nil then
		return
	end
	local Faux = (require :: any)("./support/FauxServeur")
	local WeaponCatalog = (require :: any)("../src/shared/data/WeaponCatalog")
	local ArmorData = (require :: any)("../src/shared/data/ArmorData")

	local function monde(features)
		local world = Faux.monde({
			partages = { ServerConfig = { features = features } },
			doubles = {
				-- Comme ForgeService avec un sac plein.
				ForgeService = {
					grantDrop = function()
						return false
					end,
					pushInitial = function() end,
					addMaterial = function()
						return true
					end,
				},
			},
		})
		return world, world.service("LootService")
	end

	local function gagne(features, defId)
		local world, Loot = monde(features)
		local data = Faux.profil(10)
		local player = world.joueur(1, data)
		local given = Loot.apply(player, "monstre", {
			ecus = 0,
			materials = {},
			equipment = { { defId = defId, itemLevel = 5, rarity = "commun" } },
		})
		return data, given
	end

	describe("butin en attente", function()
		it("garde de côté armes et armures, avec ou sans la forge en cinq gestes", function()
			for _, gestes in { true, false } do
				for _, defId in { WeaponCatalog.weapons[1].id, ArmorData.pieces[1].id } do
					local data, given =
						gagne({ butinEnAttente = true, forgeGestes = gestes }, defId)
					expect(given.waiting).to.equal(1)
					local _, item = next(data.attente.items)
					-- La qualité d'un objet trouvé n'existe qu'avec la forge en cinq gestes.
					if gestes then
						assert(item.quality >= 20 and item.quality <= 60, tostring(item.quality))
					else
						expect(item.quality).to.equal(nil)
					end
				end
			end
		end)
	end)
end
