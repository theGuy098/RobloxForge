--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Bestiary = Loader.load("data", "Bestiary")
local ChestData = Loader.load("data", "ChestData")
local ConsumableData = Loader.load("data", "ConsumableData")
local CraftRecipeData = Loader.load("data", "CraftRecipeData")
local CraftingData = Loader.load("data", "CraftingData")
local GatherData = Loader.load("data", "GatherData")
local MaterialData = Loader.load("data", "MaterialData")
local MaterialDrops = Loader.load("data", "MaterialDrops")
local MaterialIcons = Loader.load("data", "MaterialIcons")
local MaterialLore = Loader.load("data", "MaterialLore")
local ShopData = Loader.load("data", "ShopData")
local WildlifeData = Loader.load("data", "WildlifeData")
local Crafting = Loader.load("logic", "Crafting")
local CreatureLoot = Loader.load("logic", "CreatureLoot")
local GatherPlan = Loader.load("logic", "GatherPlan")
local ItemStats = Loader.load("logic", "ItemStats")
local Loot = Loader.load("logic", "Loot")
local MaterialInfo = Loader.load("logic", "MaterialInfo")
local Shop = Loader.load("logic", "Shop")
local Smithing = Loader.load("logic", "Smithing")

local RARITY = { commun = true, rare = true, epique = true, legendaire = true }
local byId = MaterialData.byId

local species, bosses = {}, {}
for _, zone in Bestiary.zones do
	for _, entry in zone.species do
		species[entry.id] = entry
	end
	for _, entry in zone.bosses do
		bosses[entry.id] = entry
	end
end

local function sequence(seed)
	local state = seed
	return function()
		state = (state * 1103515245 + 12345) % 2147483648
		return state / 2147483648
	end
end

return function()
	describe("Matériaux : contenu", function()
		it("au moins 2 000 matériaux aux identifiants uniques", function()
			local count, seen = 0, {}
			for _, material in MaterialData.materials do
				expect(seen[material.id]).to.equal(nil)
				seen[material.id] = true
				count += 1
			end
			expect(count >= 2000).to.equal(true)
		end)

		it("3 drops au moins par espèce, 7 par boss, 5 par animal", function()
			for id in species do
				expect(#(MaterialDrops.bySpecies[id] or {}) >= 3).to.equal(true)
			end
			for id in bosses do
				expect(#(MaterialDrops.bySpecies[id] or {}) >= 7).to.equal(true)
			end
			for _, animal in WildlifeData.species do
				local n = 0
				for _, material in MaterialData.materials do
					-- Le cuir tanné vient de l'atelier : les cinq dépouilles sont celles de la chasse.
					if material.source == "chasse" and material.animal == animal.animal then
						n += 1
					end
				end
				expect(n >= 5).to.equal(true)
			end
		end)

		it("fiche complète : rareté, stats, poids, valeur, usage, provenance, texte", function()
			local names = {}
			for _, m in MaterialData.materials do
				expect(RARITY[m.rarity]).to.equal(true)
				expect(m.element == nil or MaterialInfo.ELEMENTS[m.element] ~= nil).to.equal(true)
				for _, stat in MaterialInfo.STATS do
					local value = m.stats[stat[1]]
					expect(value >= 0 and value <= 100).to.equal(true)
				end
				expect(m.weight >= 0).to.equal(true)
				expect(m.value >= 1 and m.value % 1 == 0).to.equal(true)
				expect(#m.usages >= 1).to.equal(true)
				for _, usage in m.usages do
					expect(MaterialInfo.USAGES[usage]).to.be.ok()
				end
				expect(#m.provenance >= 1).to.equal(true)
				expect(type(MaterialLore[m.id])).to.equal("string")
				local name = MaterialData.names[m.id]
				if name then
					expect(names[name]).to.equal(nil)
					names[name] = true
				end
			end
		end)

		it("probabilités et quantités valides", function()
			for id, drops in MaterialDrops.bySpecies do
				expect(species[id] ~= nil or bosses[id] ~= nil).to.equal(true)
				for _, drop in drops do
					expect(byId[drop[1]].species).to.equal(id)
					expect(drop[2] > 0 and drop[2] <= 1).to.equal(true)
					expect(drop[3] >= 1 and drop[4] >= drop[3] and drop[4] <= 5).to.equal(true)
				end
			end
		end)

		it("la rareté des drops de monstres suit leur chance", function()
			local bands = {
				commun = { 0.08, 1 },
				rare = { 0.04, 0.3 },
				epique = { 0.01, 0.15 },
				legendaire = { 0, 0.05 },
			}
			for id, drops in MaterialDrops.bySpecies do
				if species[id] then
					for _, drop in drops do
						local band = bands[byId[drop[1]].rarity]
						expect(drop[2] >= band[1] and drop[2] <= band[2]).to.equal(true)
					end
				end
			end
		end)

		it("chaque source annoncée existe vraiment en jeu", function()
			local made = {}
			for _, recipe in CraftRecipeData.recipes do
				if recipe.output.kind == "material" then
					made[recipe.output.id] = true
				end
			end
			-- Sortes de points de récolte par source.
			local gathered = {}
			for name, kind in GatherData.kinds do
				gathered[kind.source] = gathered[kind.source] or {}
				table.insert(gathered[kind.source], name)
			end
			local animals = {}
			for _, animal in WildlifeData.species do
				animals[animal.animal] = true
			end
			local hunted = {
				viande = true,
				cuir = true,
				fourrure = true,
				os = true,
				griffe = true,
				plume = true,
				trophee = true,
			}
			-- Silhouettes et tranches où un monstre ordinaire existe.
			local tiers = {}
			for _, zone in Bestiary.zones do
				for level = zone.minLevel, zone.maxLevel do
					local tier = math.clamp(math.ceil(level / 25), 1, 8)
					for _, entry in zone.species do
						tiers[entry.silhouette] = tiers[entry.silhouette] or {}
						tiers[entry.silhouette][tier] = true
					end
				end
			end
			local bossMaterials = {}
			for id, boss in bosses do
				for _, drop in boss.loot do
					bossMaterials[id .. "|" .. drop.material] = true
				end
			end
			local chestLevel = 0
			for _, rarity in ChestData.order do
				chestLevel = math.max(
					chestLevel,
					math.clamp(9 + ChestData.rarities[rarity].materialBonus, 1, 8)
				)
			end
			local bad = {}
			for _, m in MaterialData.materials do
				for _, code in m.provenance do
					local kind, target = string.match(code, "^(%a+):(.+)$")
					local ok = false
					if kind == "creature" or kind == "boss" then
						local list = if kind == "boss" then bosses else species
						ok = list[target] ~= nil
							and (
								m.species == target
								or bossMaterials[target .. "|" .. m.id] == true
							)
					elseif kind == "chasse" then
						ok = animals[target] == true
							and m.animal == target
							and hunted[m.family] == true
					elseif kind == "silhouette" then
						for tier in tiers[target] or {} do
							ok = ok or CreatureLoot.genericFits(m.level, tier)
						end
					elseif code == "essence" then
						ok = m.source == "monstre" and m.family == "essence"
					elseif code == "coffre" then
						ok = not m.boss and m.level <= chestLevel
					elseif code == "felure" then
						-- Ramassé pendant une ouverture de la Fêlure (RiftData.MATERIAL).
						ok = m.id == "eclat_de_felure"
					elseif code == "boutique" then
						ok = m.source ~= "creature"
					elseif code == "atelier" then
						ok = made[m.id] == true
					elseif gathered[code] then
						for _, name in gathered[code] do
							ok = ok or GatherPlan.matches(name, m.family)
						end
						ok = ok and m.source == code
					end
					if not ok then
						table.insert(bad, m.id .. " " .. code)
					end
				end
			end
			expect(table.concat(bad, ", ", 1, math.min(#bad, 10))).to.equal("")
		end)

		it("tout nouveau matériau entre dans une recette", function()
			local used = {}
			for _, recipe in CraftRecipeData.recipes do
				for _, input in recipe.inputs do
					used[input.material] = true
				end
			end
			for _, row in MaterialDrops.rows do
				expect(used[row[1]]).to.equal(true)
			end
		end)

		it("aucune recette ne crée de valeur", function()
			local prices = {}
			for _, consumable in ConsumableData.consumables do
				prices[consumable.id] = consumable.price
			end
			local bad = {}
			for _, recipe in CraftRecipeData.recipes do
				local cost = 0
				for _, input in recipe.inputs do
					cost += byId[input.material].value * input.count
				end
				local output = recipe.output
				-- Les consommables ne se revendent pas : seules les recettes de drops sont tenues à leur prix.
				local worth = if output.kind == "material"
					then byId[output.id].value * output.count
					elseif recipe.hidden then prices[output.id] * output.count
					else 0
				if worth > cost then
					table.insert(bad, recipe.id)
				end
			end
			expect(table.concat(bad, ", ", 1, math.min(#bad, 10))).to.equal("")
		end)

		it("le module d'icônes a le format attendu", function()
			expect(MaterialIcons.taille).to.equal(256)
			expect(type(MaterialIcons.planches)).to.equal("table")
			for id, entry in MaterialIcons.index do
				expect(byId[id]).to.be.ok()
				expect(MaterialIcons.planches[entry.planche or entry[1]]).to.be.ok()
			end
		end)
	end)

	describe("Matériaux : tirages", function()
		it("CreatureLoot respecte les chances et les quantités", function()
			local table_ = { a = { { "x", 1, 2, 3 }, { "y", 0.2, 1, 1 } } }
			local rng = sequence(4)
			local seen = { x = 0, y = 0 }
			for _ = 1, 2000 do
				for _, drop in CreatureLoot.roll(table_, "a", rng) do
					seen[drop.id] += 1
					expect(drop.count >= 1 and drop.count <= 3).to.equal(true)
				end
			end
			expect(seen.x).to.equal(2000)
			expect(seen.y > 300 and seen.y < 500).to.equal(true)
			expect(#CreatureLoot.roll(table_, "inconnu", rng)).to.equal(0)
			expect(math.abs(CreatureLoot.expectedUnits(table_, "a") - 2.7) < 1e-9).to.equal(true)
		end)

		it("la quantité moyenne par monstre reste à 25 % près de l'ancienne", function()
			local total, n = 0, 0
			for id in species do
				total += CreatureLoot.expectedUnits(MaterialDrops.bySpecies, id)
				n += 1
			end
			local mean = total / n + CreatureLoot.GENERIC_CHANCE * 1.5 + CreatureLoot.ESSENCE_CHANCE
			-- Ancienne règle, niveaux 1 à 125 : 0,45 x 1,5 + 0,05 = 0,725.
			expect(math.abs(mean - 0.725) <= 0.25 * 0.725).to.equal(true)
		end)

		it("un légendaire sort bien moins qu'un commun", function()
			local list = { { id = "c" }, { id = "l", rarity = "legendaire" } }
			local rng = sequence(8)
			local legendary = 0
			for _ = 1, 5000 do
				if ItemStats.pickByRarity(list, rng).id == "l" then
					legendary += 1
				end
			end
			expect(legendary > 0 and legendary < 150).to.equal(true)
		end)

		it("les coffres ne donnent jamais de drop de boss", function()
			local materials = {}
			for _, m in MaterialData.materials do
				table.insert(
					materials,
					{ id = m.id, level = m.level, rarity = m.rarity, boss = m.boss }
				)
			end
			local ctx = { weapons = {}, categories = {}, armor = {}, materials = materials }
			local config = {
				ecusPerLevel = 0,
				rarities = {
					x = {
						ecusMin = 1,
						ecusMax = 2,
						materialRollsMin = 5,
						materialRollsMax = 5,
						materialCount = 1,
						materialBonus = 2,
						equipChance = 0,
						equipMax = 0,
						levelBonus = 0,
					},
				},
			}
			local rng = sequence(3)
			for _ = 1, 100 do
				local reward = Loot.chest(config, "x", 100, ctx, function()
					return "commun"
				end, rng)
				for _, m in reward.materials do
					expect(byId[m.id].boss).never.to.equal(true)
				end
			end
		end)

		it("les marchands vendent au comptoir ce qui n'a pas d'autre source", function()
			local materials = { { id = "thon", level = 1, family = "poisson", comptoir = true } }
			for i = 1, 500 do
				table.insert(materials, { id = "autre_" .. i, level = 1, family = "minerai" })
			end
			local offers = Shop.offers({
				data = ShopData,
				consumables = ConsumableData.consumables,
				materials = materials,
				weapons = {},
				categories = { "epees" },
				armor = {},
				priceMultiplier = {},
				materialValue = function()
					return 10
				end,
			}, "pnj_x", "Intendante", 1, 3)
			local found = false
			for _, offer in offers do
				found = found or (offer.rotating and offer.ref == "thon")
			end
			expect(found).to.equal(true)
		end)

		it(
			"la vente d'un drop suit sa valeur, et l'atelier sait ce qu'on peut fabriquer",
			function()
				local crafting =
					Crafting.new(CraftingData, MaterialData, ConsumableData, CraftRecipeData)
				local row = MaterialDrops.rows[1]
				expect(crafting.materialValue(row[1])).to.equal(byId[row[1]].value)
				local state = { materials = {}, consumables = {}, skills = {}, ecus = 0 }
				expect(crafting.hasInputs(state, "r_" .. row[1])).to.equal(false)
				state.materials[row[1]] = 1
				expect(crafting.hasInputs(state, "r_" .. row[1])).to.equal(true)
			end
		)

		it("les stats des matériaux pèsent au plus 5 % à la forge", function()
			local best = {
				durete = 100,
				tranchant = 100,
				souplesse = 100,
				conduction = 100,
				vitalite = 100,
			}
			for _, category in { "epees", "arcs", "batons_feu", "armure_casque" } do
				expect(Smithing.statsBonus(category, { { stats = best, count = 3 } })).to.equal(
					0.05
				)
				expect(Smithing.statsBonus(category, { { count = 3 } })).to.equal(0)
				expect(Smithing.statsBonus(category, {})).to.equal(0)
			end
		end)

		it("la provenance s'écrit en français", function()
			local nameOf = function(id)
				return species[id] and species[id].name or id
			end
			expect(MaterialInfo.source("creature:gelatin", nameOf)).to.equal("Butin : Gélatin")
			expect(MaterialInfo.source("coffre", nameOf)).to.equal("Coffres")
		end)
	end)
end
