--!nocheck
-- Le vrai LootService, sac plein ou arme refusée par la forge en cinq gestes. Ne tourne que sous Lune.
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
				-- Comme ForgeService : refuse (sac plein, ou arme avec la forge en cinq gestes).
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
		it("ne garde pas de côté une arme quand seule la forge en crée", function()
			local weapon = WeaponCatalog.weapons[1].id
			local data, given = gagne({ butinEnAttente = true, forgeGestes = true }, weapon)
			expect(data.attente).to.equal(nil)
			expect(given.full).to.equal(true)
			expect(#given.items).to.equal(0)
		end)

		it("garde de côté une armure, et une arme sans la forge en cinq gestes", function()
			local armor = ArmorData.pieces[1].id
			local _, given = gagne({ butinEnAttente = true, forgeGestes = true }, armor)
			expect(given.waiting).to.equal(1)
			local weapon = WeaponCatalog.weapons[1].id
			_, given = gagne({ butinEnAttente = true }, weapon)
			expect(given.waiting).to.equal(1)
		end)
	end)
end
