--!nocheck
-- Chefs-d'œuvre sans pari (drapeau `chefsOeuvre`) : conditions, coût certain, aucun changement de force.
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)

return function()
	local Chef = Loader.load("logic", "ChefOeuvre")
	local Data = Loader.load("data", "ChefOeuvreData")
	local ItemStats = Loader.load("logic", "ItemStats")
	local DataSchema = Loader.load("logic", "DataSchema")
	local PlayerDefaults = Loader.load("data", "PlayerDefaults")
	local schema = DataSchema.new(PlayerDefaults)

	local FREE = {
		ecus = 0,
		item = function()
			return 0
		end,
		material = function()
			return 0
		end,
	}
	local function rarity(id)
		return ({ a = "epique", b = "legendaire", c = "commune" })[id]
	end

	local function profile()
		local data = schema.default(1800000000)
		data.ecus = 5000
		data.materials = { a = 3, b = 4, c = 99 }
		data.items.x = {
			defId = "epees_001",
			itemLevel = 10,
			rarity = "rare",
			power = 10,
			damaged = false,
			smithName = "Ana",
			quality = 95,
		}
		return data
	end

	describe("chefs-d'œuvre", function()
		it("coût certain : les épiques d'abord, la force ne change pas", function()
			local data = profile()
			local before = ItemStats.itemBonus(data.items.x)
			expect(Chef.make(data, "x", "Ana", rarity, FREE)).to.equal(nil)
			expect(data.items.x.chef).to.equal(1)
			expect(data.chefsOeuvre).to.equal(1)
			expect(data.ecus).to.equal(5000 - Data.ecus)
			expect(data.materials.a).to.equal(nil)
			expect(data.materials.b).to.equal(2)
			expect(data.materials.c).to.equal(99)
			expect(ItemStats.itemBonus(data.items.x)).to.equal(before)
			expect(schema.validate(data)).to.equal(true)
			expect(Chef.make(data, "x", "Ana", rarity, FREE)).to.equal("deja_fait")
		end)

		it("refus : rien n'est pris", function()
			local data = profile()
			expect(Chef.make(data, "x", "Bob", rarity, FREE)).to.equal("pas_digne")
			data.items.x.quality = Data.quality - 1
			expect(Chef.make(data, "x", "Ana", rarity, FREE)).to.equal("pas_digne")
			data.items.x.quality = 95
			expect(Chef.make(data, "x", "Ana", rarity, {
				ecus = 4000,
				item = FREE.item,
				material = FREE.material,
			})).to.equal("ecus")
			data.materials.b = 1
			expect(Chef.make(data, "x", "Ana", rarity, FREE)).to.equal("materiaux")
			expect(data.ecus).to.equal(5000)
			expect(data.materials.a).to.equal(3)
			data.items.x.chef = 0
			expect(schema.validate(data)).to.equal(false)
		end)
	end)

	if game ~= nil then
		return
	end

	describe("chefs-d'œuvre : le service", function()
		local Faux = (require :: any)("./support/FauxServeur")
		local ServerConfig = Loader.load("data", "ServerConfig")

		local function monde(flag)
			local m = Faux.monde({
				doubles = {
					ForgeService = { pushInitial = function() end },
					GestureService = { show = function() end },
				},
			})
			local before = ServerConfig.features.chefsOeuvre
			ServerConfig.features.chefsOeuvre = flag
			m.service("ChefOeuvreService").start()
			ServerConfig.features.chefsOeuvre = before
			return m
		end

		it("éteint : aucun remote", function()
			local m = monde(false)
			local player = m.joueur(1, profile())
			expect(pcall(m.appelle, player, "ChefOeuvreEtat")).to.equal(false)
		end)

		it("allumé : la pièce du joueur est proposée, puis faite une seule fois", function()
			local m = monde(true)
			local data = profile()
			local player = m.joueur(1, data)
			data.items.x.smithName = player.DisplayName
			local state = m.appelle(player, "ChefOeuvreEtat")
			expect(#state.vue.pieces).to.equal(1)
			-- Les matériaux du faux profil ne sont pas des matériaux connus : refus sans rien prendre.
			local reply = m.appelle(player, "ChefOeuvreFaire", "x")
			expect(reply.reason).to.equal("materiaux")
			expect(data.ecus).to.equal(5000)
		end)
	end)
end
