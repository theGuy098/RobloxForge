--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Repair = Loader.load("logic", "Repair")
local Melt = Loader.load("logic", "Melt")
local Upgrade = Loader.load("logic", "Upgrade")
local AtelierData = Loader.load("data", "AtelierData")
local MaterialData = Loader.load("data", "MaterialData")
local DataSchema = Loader.load("logic", "DataSchema")
local PlayerDefaults = Loader.load("data", "PlayerDefaults")

local schema = DataSchema.new(PlayerDefaults)
local NPC = { kind = "npc" }
local SMITH = { kind = "artisan", forgeLevel = 100, name = "Kaïn" }

local function seeded(seed)
	local state = seed
	return function()
		state = (state * 48271) % 2147483647
		return state / 2147483647
	end
end

local function item(extra)
	local it = { defId = "epee", itemLevel = 30, rarity = "commun", power = 30, damaged = false }
	for key, value in extra or {} do
		it[key] = value
	end
	return it
end

local function profile(extra)
	local data = schema.default(1000)
	data.ecus = 1000000
	data.forgeLevel = 40
	data.items = { a = item(extra) }
	for _, list in AtelierData.materials do
		for _, material in list do
			data.materials[material] = 1000
		end
	end
	return data
end

return function()
	describe("réparation", function()
		it("un marchand rend tout à un commun, 70 au plus à un rare", function()
			expect(Repair.quote(item({ durability = 10 }), NPC).to).to.equal(100)
			local rare = item({ durability = 10, rarity = "rare" })
			expect(Repair.quote(rare, NPC).to).to.equal(70)
			expect(Repair.quote(rare, SMITH).to).to.equal(100)
			rare.durability = 80
			expect(select(2, Repair.quote(rare, NPC))).to.equal("nothing_to_repair")
		end)

		it("une mort coûte à peu près dix minutes de revenu à réparer", function()
			for _, level in { 10, 30, 60, 100, 150, 200 } do
				local total = 4
					* Repair.quote(item({ itemLevel = level, durability = 90 }), NPC).price
				local tenMinutes = Repair.hourlyIncome(level) / 6
				expect(total >= tenMinutes and total <= tenMinutes * 1.1 + 4).to.equal(true)
			end
		end)

		it("répare un objet brisé, paie une seule fois et laisse le fil de l'artisan", function()
			local data = profile({ durability = 0, damaged = true })
			local before = data.ecus
			local quote = Repair.apply(data, "a", SMITH, 100)
			expect(data.items.a.durability).to.equal(100)
			expect(data.items.a.damaged).to.equal(false)
			expect(data.ecus).to.equal(before - quote.price)
			expect(#data.items.a.history).to.equal(1)
			expect(select(2, Repair.apply(data, "a", SMITH, 100))).to.equal("nothing_to_repair")
			expect(schema.validate(data)).to.equal(true)
		end)

		it("refuse sans rien écrire : pauvre, artisan trop faible, objet inconnu", function()
			local data = profile({ durability = 10 })
			data.ecus = 0
			expect(select(2, Repair.apply(data, "a", NPC, 1))).to.equal("not_enough_ecus")
			expect(select(2, Repair.apply(data, "a", { kind = "artisan", forgeLevel = 10 }, 1))).to.equal(
				"forge_too_low"
			)
			expect(select(2, Repair.apply(data, "zz", NPC, 1))).to.equal("unknown_item")
			expect(data.items.a.durability).to.equal(10)
		end)
	end)

	describe("réparation par un autre joueur", function()
		it("le propriétaire paie, l'artisan reçoit sa part, l'objet revient neuf", function()
			local owner, artisan = profile({ durability = 40 }), profile()
			local price = Repair.quote(owner.items.a, SMITH).price
			local quote, share = Repair.applyFor(owner, artisan, "a", "Kaïn", 1)
			expect(quote.price).to.equal(price)
			expect(owner.ecus).to.equal(1000000 - price)
			expect(artisan.ecus).to.equal(1000000 + share)
			expect(share > 0 and share < price).to.equal(true)
			expect(owner.items.a.durability).to.equal(100)
		end)

		it("un refus ne change ni l'un ni l'autre", function()
			local owner, artisan = profile({ durability = 40 }), profile()
			owner.ecus = 0
			expect(select(2, Repair.applyFor(owner, artisan, "a", "Kaïn", 1))).to.equal(
				"not_enough_ecus"
			)
			artisan.forgeLevel = 1
			expect(select(2, Repair.applyFor(owner, artisan, "a", "Kaïn", 1))).to.equal(
				"forge_too_low"
			)
			expect(select(2, Repair.applyFor(owner, owner, "a", "Kaïn", 1))).to.equal(
				"unknown_smith"
			)
			expect(artisan.ecus).to.equal(1000000)
			expect(owner.items.a.durability).to.equal(40)
		end)
	end)

	describe("fonte", function()
		it("tous les matériaux de l'atelier existent", function()
			local known = {}
			for _, material in MaterialData.materials do
				known[material.id] = true
			end
			for _, list in AtelierData.materials do
				for _, material in list do
					expect(known[material]).to.equal(true)
				end
			end
		end)

		it("rend 30 à 50 % et fait disparaître l'objet", function()
			local rng = seeded(3)
			for _ = 1, 200 do
				local data = profile({ rarity = "epique", itemLevel = 60 })
				data.forgeLevel = 0
				local units = Melt.units(data.items.a)
				local gained = Melt.apply(data, "a", "arme", rng)
				local total = 0
				for _, count in gained do
					total += count
				end
				expect(total >= math.floor(units * 0.3) - 1 and total <= units * 0.5).to.equal(true)
				expect(data.items.a).to.equal(nil)
				expect(schema.validate(data)).to.equal(true)
			end
		end)

		it(
			"une arme des cinq gestes ne rend jamais plus que la moitié de ses six matières",
			function()
				for _, rarity in { "commun", "legendaire" } do
					local data = profile({ rarity = rarity, itemLevel = 200 })
					data.items.a.history = { "forge|1|Kaïn||signature" }
					local gained = Melt.apply(data, "a", "arme", function()
						return 0.999
					end)
					local total = 0
					for _, count in gained do
						total += count
					end
					expect(total <= 3).to.equal(true)
				end
				expect(Melt.units(item({ itemLevel = 200, history = { "forge|1|Kaïn|" } }))).to.equal(
					46
				)
			end
		)

		it("refuse un objet porté ou d'histoire", function()
			local data = profile({ storyItem = true })
			expect(select(2, Melt.apply(data, "a", "arme", seeded(1)))).to.equal("story_item")
			data.items.a.storyItem = nil
			data.equippedWeaponId = "a"
			expect(select(2, Melt.apply(data, "a", "arme", seeded(1)))).to.equal("equipped")
			expect(data.items.a ~= nil).to.equal(true)
		end)
	end)

	describe("amélioration", function()
		it("jusqu'à +5 toujours réussie, au-delà réservée aux objets fabriqués", function()
			local data = profile()
			for target = 1, 5 do
				expect(Upgrade.quote(data.items.a, "arme", NPC).chance).to.equal(1)
				expect(Upgrade.apply(data, "a", "arme", NPC, function()
					return 0.999
				end, 1)).to.equal(true)
				expect(data.items.a.upgrade).to.equal(target)
			end
			expect(select(2, Upgrade.apply(data, "a", "arme", SMITH, seeded(1), 1))).to.equal(
				"not_crafted"
			)
			data.items.a.smithName = "Kaïn"
			expect(select(2, Upgrade.apply(data, "a", "arme", NPC, seeded(1), 1))).to.equal(
				"artisan_only"
			)
			local quote = Upgrade.quote(data.items.a, "arme", SMITH)
			expect(quote.gamble).to.equal(true)
			expect(quote.chance).to.be.near(0.8, 1e-9)
		end)

		it("un pari perdu consomme et fêle, sans détruire", function()
			local data = profile({ upgrade = 5, smithName = "K" })
			local ecus, iron = data.ecus, data.materials.lingot_fer
			local ok, quote = Upgrade.apply(data, "a", "arme", SMITH, function()
				return 0.999
			end, 1)
			expect(ok).to.equal(false)
			expect(data.items.a.upgrade).to.equal(5)
			expect(data.items.a.damaged).to.equal(true)
			expect(data.ecus).to.equal(ecus - quote.price)
			expect(data.materials.lingot_fer).to.equal(iron - quote.materials.lingot_fer)
			expect(select(2, Upgrade.apply(data, "a", "arme", SMITH, seeded(1), 1))).to.equal(
				"cracked"
			)
		end)

		it(
			"simulation : 500 tentatives, rien de négatif, l'objet survit, le profil reste valide",
			function()
				local rng = seeded(42)
				local data = profile({ smithName = "K" })
				local wins, gambles = 0, 0
				for turn = 1, 500 do
					if data.items.a.upgrade == 10 then
						data.items.a.upgrade = 5
					end
					local ok, quote = Upgrade.apply(data, "a", "arme", SMITH, rng, turn)
					if ok == nil then
						Repair.apply(data, "a", SMITH, turn)
						for material, count in data.materials do
							data.materials[material] = math.max(count, 500)
						end
					elseif quote.gamble then
						gambles += 1
						if ok then
							wins += 1
						end
					end
					data.ecus = math.max(data.ecus, 100000)
					expect(data.items.a ~= nil).to.equal(true)
					local valid, reason = schema.validate(data)
					expect(reason).to.equal(nil)
					expect(valid).to.equal(true)
				end
				expect(gambles > 100 and wins > 0 and wins < gambles).to.equal(true)
			end
		)
	end)
end
