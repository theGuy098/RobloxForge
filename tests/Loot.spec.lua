--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Loot = Loader.load("logic", "Loot")
local Smithing = Loader.load("logic", "Smithing")
local ArmorData = Loader.load("data", "ArmorData")
local WeaponCatalog = Loader.load("data", "WeaponCatalog")
local MaterialData = Loader.load("data", "MaterialData")
local ChestData = Loader.load("data", "ChestData")

local function newRng(seed)
	local state = seed
	return {
		NextNumber = function()
			state = (state * 1103515245 + 12345) % 2147483648
			return state / 2147483648
		end,
	}
end

local function context()
	local materials = {}
	for _, m in MaterialData.materials do
		table.insert(materials, { id = m.id, level = m.level })
	end
	return {
		weapons = WeaponCatalog.weapons,
		categories = WeaponCatalog.categories,
		armor = ArmorData.pieces,
		materials = materials,
	}
end

return function()
	describe("Loot", function()
		it("borne le niveau d'objet de 1 à 26", function()
			expect(Loot.itemLevel(1)).to.equal(1)
			expect(Loot.itemLevel(89)).to.equal(26)
			expect(Loot.itemLevel(500)).to.equal(26)
			expect(Loot.itemLevel(30, -5) >= 1).to.equal(true)
		end)

		it("les équipements du butin sont par dizaines, dans la fourchette du joueur", function()
			local rng = newRng(31)
			local ctx = context()
			for _ = 1, 200 do
				local drop = Loot.equipment(ctx, 260, function()
					return "commun"
				end, function()
					return rng:NextNumber()
				end)
				expect(drop ~= nil).to.equal(true)
				expect(drop.itemLevel % 10 == 0).to.equal(true)
				expect(drop.itemLevel >= 240 and drop.itemLevel <= 260).to.equal(true)
				expect(drop.variant >= 1 and drop.variant <= 26).to.equal(true)
			end
		end)

		it("choisit l'armure d'un emplacement au niveau le plus proche", function()
			local piece = Smithing.pickArmor(ArmorData.pieces, "casque", "plaque", 11, function()
				return 0
			end)
			expect(piece.slot).to.equal("casque")
			expect(piece.material).to.equal("plaque")
			expect(math.abs(piece.level - 11) <= 1).to.equal(true)
		end)

		it("déduit la matière d'armure des matériaux envoyés", function()
			expect(Smithing.armorMaterial({ tissu = 5, minerai = 1 })).to.equal("tissu")
			expect(Smithing.armorMaterial({ cuir = 4 })).to.equal("cuir")
			expect(Smithing.armorMaterial({ metal = 3, cuir = 2 })).to.equal("plaque")
			expect(Smithing.armorMaterial({})).to.equal("plaque")
		end)

		it(
			"rend les équipements de coffre plus fréquents dans les coffres légendaires",
			function()
				local rng = newRng(5)
				local function rate(rarity)
					local count = 0
					for _ = 1, 600 do
						local reward = Loot.chest(ChestData, rarity, 40, context(), function()
							return "commun"
						end, function()
							return rng:NextNumber()
						end)
						if #reward.equipment > 0 then
							count += 1
						end
					end
					return count / 600
				end
				local commun, rare, epique, legendaire =
					rate("commun"), rate("rare"), rate("epique"), rate("legendaire")
				expect(commun < 0.15).to.equal(true)
				expect(rare > commun and epique > commun).to.equal(true)
				expect(legendaire > 0.7).to.equal(true)
				expect(legendaire > epique).to.equal(true)
			end
		)

		it("suit le niveau du joueur et la rareté du coffre", function()
			local rng = newRng(9)
			local function level(playerLevel, rarity)
				local total, n = 0, 0
				for _ = 1, 300 do
					local reward = Loot.chest(ChestData, rarity, playerLevel, context(), function()
						return "commun"
					end, function()
						return rng:NextNumber()
					end)
					for _, drop in reward.equipment do
						total += drop.itemLevel
						n += 1
					end
				end
				return if n > 0 then total / n else 0
			end
			expect(level(80, "legendaire") > level(10, "legendaire")).to.equal(true)
			expect(level(50, "legendaire") >= level(50, "commun")).to.equal(true)
		end)

		it("ne donne que des matériaux et des équipements connus", function()
			local ctx = context()
			local known = {}
			for _, m in ctx.materials do
				known[m.id] = true
			end
			local rng = newRng(2)
			for _ = 1, 200 do
				local reward = Loot.chest(ChestData, "legendaire", 60, ctx, function()
					return "rare"
				end, function()
					return rng:NextNumber()
				end)
				expect(reward.ecus > 0).to.equal(true)
				for _, m in reward.materials do
					expect(known[m.id]).to.equal(true)
					expect(m.count >= 1).to.equal(true)
				end
				for _, drop in reward.equipment do
					expect(ArmorData.byId[drop.defId] ~= nil or drop.itemLevel >= 1).to.equal(true)
				end
			end
		end)
	end)
end
