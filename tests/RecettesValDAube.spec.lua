--!nocheck
-- Artisanat au Val d'Aube (niveaux 1 à 20) : avec la seule récolte de la région et le butin de ses huit
-- espèces (plan directeur §13), on forge les 12 catégories d'armes et les 5 pièces d'armure (forge libre),
-- chaque métier a une recette de départ, et l'argent de la boutique ne se multiplie pas.
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local ArmorData = Loader.load("data", "ArmorData")
local ConsumableData = Loader.load("data", "ConsumableData")
local CraftRecipeData = Loader.load("data", "CraftRecipeData")
local Crafting = Loader.load("logic", "Crafting")
local CraftingData = Loader.load("data", "CraftingData")
local GatherRegions = Loader.load("data", "GatherRegions")
local MaterialData = Loader.load("data", "MaterialData")
local MaterialDrops = Loader.load("data", "MaterialDrops")
local ShopData = Loader.load("data", "ShopData")
local Smithing = Loader.load("logic", "Smithing")
local WeaponCatalog = Loader.load("data", "WeaponCatalog")

local crafting = Crafting.new(CraftingData, MaterialData, ConsumableData, CraftRecipeData)

local SPECIES = {
	"gelatin",
	"mulot_meunier",
	"corbeau_des_moulins",
	"loup_gris",
	"epouvantail_cendre",
	"herisson_des_digues",
	"rainette_perlee",
	"faucon_des_digues",
}

-- Matériaux obtenus sur place : récolte, butin, puis ce qu'on en transforme (niveau de métier <= 20).
local function regionMaterials()
	local have = {}
	for _, kind in GatherRegions.regions.val_d_aube.kinds do
		for _, entry in kind.pool do
			have[entry.id] = true
		end
	end
	for _, species in SPECIES do
		for _, drop in MaterialDrops.bySpecies[species] do
			have[drop[1]] = true
		end
	end
	local feasible = {}
	local changed = true
	while changed do
		changed = false
		for _, recipe in CraftRecipeData.recipes do
			if not feasible[recipe.id] and recipe.level <= 20 then
				local ok = true
				for _, input in recipe.inputs do
					ok = ok and have[input.material] == true
				end
				if ok then
					feasible[recipe.id] = recipe
					if recipe.output.kind == "material" then
						have[recipe.output.id] = true
					end
					changed = true
				end
			end
		end
	end
	return have, feasible
end

return function()
	local have, feasible = regionMaterials()

	describe("Val d'Aube : forge libre", function()
		local used = { "lingot_lingot_de_fer", "planche_planche_de_chene_des_rives" }

		it("les matériaux de base viennent de la région et la forge les accepte", function()
			for _, id in used do
				expect(have[id]).to.equal(true)
			end
			expect(Smithing.parseMaterials(used[1] .. ":3," .. used[2] .. ":1")).to.be.ok()
		end)

		it("les 12 catégories d'armes ont une arme à forger", function()
			for _, category in WeaponCatalog.categories do
				expect(Smithing.pickVariant(WeaponCatalog.weapons, category, 1)).to.be.ok()
			end
		end)

		it("chaque pièce d'armure existe en tissu et en plaque", function()
			expect(have.tissu_tissu_de_lin).to.equal(true)
			for _, slot in ArmorData.slots do
				for _, material in { "tissu", "plaque" } do
					local piece = Smithing.pickArmor(ArmorData.pieces, slot, material, 1, function()
						return 0
					end)
					expect(piece).to.be.ok()
				end
			end
		end)
	end)

	describe("Val d'Aube : métiers et potions", function()
		it("chaque métier a une recette faisable dès le niveau 1", function()
			local first = {}
			for _, recipe in feasible do
				if recipe.level == 1 then
					first[recipe.station] = true
				end
			end
			for _, station in CraftingData.activities do
				expect(first[station]).to.equal(true)
			end
		end)

		it("la potion de soin et les potions d'herbes se fabriquent sur place", function()
			local soin, herbes = false, 0
			for _, recipe in feasible do
				if recipe.output.id == "potion_soin" then
					soin = true
				elseif recipe.station == "alchimie" then
					herbes += 1
				end
			end
			expect(soin).to.equal(true)
			expect(herbes >= 5).to.equal(true)
		end)
	end)

	describe("Val d'Aube : argent", function()
		it("acheter les ingrédients, fabriquer puis revendre fait toujours perdre", function()
			for _, recipe in feasible do
				local cost = 0
				for _, input in recipe.inputs do
					local value = crafting.materialValue(input.material)
					cost += math.max(1, math.floor(value * ShopData.materialMarkup)) * input.count
				end
				-- Les consommables ne se revendent pas : prix de vente nul.
				local revenue = crafting.sellPrice(recipe.output.id) * recipe.output.count
				expect(revenue < cost).to.equal(true)
			end
		end)
	end)
end
