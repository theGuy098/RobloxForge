--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Shop = Loader.load("logic", "Shop")
local ShopData = Loader.load("data", "ShopData")
local ArmorData = Loader.load("data", "ArmorData")
local WeaponCatalog = Loader.load("data", "WeaponCatalog")
local MaterialData = Loader.load("data", "MaterialData")
local ConsumableData = Loader.load("data", "ConsumableData")
local EquipmentData = Loader.load("data", "EquipmentData")
local NpcData = Loader.load("data", "NpcData")

local materials = {}
for _, m in MaterialData.materials do
	table.insert(materials, { id = m.id, level = m.level, family = m.family })
end
local ctx = {
	data = ShopData,
	consumables = ConsumableData.consumables,
	materials = materials,
	weapons = WeaponCatalog.weapons,
	categories = WeaponCatalog.categories,
	armor = ArmorData.pieces,
	priceMultiplier = EquipmentData.priceMultiplier,
	materialValue = function(_id)
		return 6
	end,
}

local function ids(offers, rotating)
	local list = {}
	for _, o in offers do
		if rotating == nil or o.rotating == rotating then
			table.insert(list, o.id)
		end
	end
	return table.concat(list, ",")
end

return function()
	describe("Shop", function()
		it("compose un stock d'au moins 5 offres valides", function()
			local count = 0
			for _, npc in NpcData.npcs do
				if npc.role == "marchand" then
					count += 1
					local offers = Shop.offers(ctx, npc.id, npc.name, 30, 20000)
					expect(#offers >= 5).to.equal(true)
					for _, o in offers do
						expect(o.price >= 1 and o.limit >= 1).to.equal(true)
						if o.kind == "armor" then
							expect(ArmorData.byId[o.ref] ~= nil).to.equal(true)
						end
					end
				end
			end
			expect(count > 50).to.equal(true)
		end)

		it("est le même partout pour un même marchand et un même jour", function()
			local a = Shop.offers(ctx, "aureval_marchand", "Maître des Halles", 40, 20001)
			local b = Shop.offers(ctx, "aureval_marchand", "Maître des Halles", 40, 20001)
			expect(ids(a)).to.equal(ids(b))
		end)

		it("garde les offres fixes d'un jour à l'autre et change les tournantes", function()
			local d1 = Shop.offers(ctx, "hautepine_marchand", "Fourreur Osvin", 30, 20010)
			local d2 = Shop.offers(ctx, "hautepine_marchand", "Fourreur Osvin", 30, 20011)
			expect(ids(d1, false)).to.equal(ids(d2, false))
			local changed = 0
			for day = 20011, 20030 do
				local other = Shop.offers(ctx, "hautepine_marchand", "Fourreur Osvin", 30, day)
				if ids(other, true) ~= ids(d1, true) then
					changed += 1
				end
			end
			expect(changed >= 12).to.equal(true)
		end)

		it("donne des stocks différents aux marchands", function()
			local seen, total = {}, 0
			for _, npc in NpcData.npcs do
				if npc.role == "marchand" then
					total += 1
					seen[ids(Shop.offers(ctx, npc.id, npc.name, 30, 20000))] = true
				end
			end
			local distinct = 0
			for _ in seen do
				distinct += 1
			end
			expect(distinct >= total * 0.9).to.equal(true)
		end)

		it("choisit le profil d'après le nom puis l'identifiant", function()
			expect(Shop.profile(ShopData, "x", "Cantinier Ruben")).to.equal("cantine")
			expect(Shop.profile(ShopData, "x", "Fourreur Osvin")).to.equal("maroquinier")
			expect(Shop.profile(ShopData, "abc", "Quelqu'un")).to.equal(
				Shop.profile(ShopData, "abc", "Autre")
			)
		end)

		it("limite les achats par joueur et renouvelle chaque jour", function()
			local buys = {}
			local key = Shop.key("npc", "c:potion_soin")
			expect(Shop.bought(buys, key, 100)).to.equal(0)
			Shop.record(buys, key, 100, 3)
			expect(Shop.record(buys, key, 100, 2)).to.equal(5)
			expect(Shop.bought(buys, key, 100)).to.equal(5)
			expect(Shop.bought(buys, key, 101)).to.equal(0)
			Shop.record(buys, "autre", 101, 1)
			expect(buys[key]).to.equal(nil) -- entrée périmée purgée
			expect(Shop.secondsToRestock(86400 * 7 + 100)).to.equal(86300)
		end)

		it(
			"vend des équipements au niveau du joueur (dizaines, 14 niveaux sous lui au plus)",
			function()
				local count = 0
				for day = 20000, 20040 do
					for _, o in Shop.offers(ctx, "aureval_marchand", "Armurier", 60, day, 260) do
						if o.kind == "armor" or o.kind == "weapon" then
							expect(o.itemLevel % 10 == 0).to.equal(true)
							expect(o.itemLevel >= 240 and o.itemLevel <= 260).to.equal(true)
							expect(o.variant >= 1 and o.variant <= 26).to.equal(true)
							expect(o.rarity == "commun" or o.rarity == "rare").to.equal(true)
							count += 1
						end
					end
				end
				expect(count > 20).to.equal(true)
			end
		)
	end)
end
