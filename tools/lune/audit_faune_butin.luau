--!nocheck
-- Audit du butin de la faune : pour chaque espèce, dépouilles disponibles et usage en recette (aucune modification).
-- Usage : lune run tools/lune/audit_faune_butin
local Loader = require("../../tests/support/Loader")
local WildlifeData = Loader.load("data", "WildlifeData")
local MaterialData = Loader.load("data", "MaterialData")

local used = {}
local function scan(list, where)
	for _, recipe in list do
		for _, input in recipe.inputs or {} do
			local id = input.material or input.id
			if id then
				used[id] = used[id] or {}
				used[id][where] = true
			end
		end
	end
end
scan(Loader.load("data", "RecipeData").recipes, "forge")
scan(Loader.load("data", "CraftRecipeData").recipes, "artisanat")
local okC, CookingData = pcall(function()
	return require("../../src/shared/data/CookingData")
end)
if okC and CookingData.recipes then
	scan(CookingData.recipes, "cuisine")
end
local okA, ArmorData = pcall(function()
	return Loader.load("data", "ArmorData")
end)
if okA then
	for _, set in ArmorData.sets or ArmorData.recipes or {} do
		scan({ set }, "armure")
	end
end

local byAnimal = {}
for _, m in MaterialData.materials do
	if m.source == "chasse" and m.animal then
		byAnimal[m.animal] = byAnimal[m.animal] or {}
		table.insert(byAnimal[m.animal], m)
	end
end
local gaps = 0
for _, species in WildlifeData.species do
	local list = byAnimal[species.animal] or {}
	local fam, unused = {}, {}
	for _, m in list do
		fam[m.family] = (fam[m.family] or 0) + 1
		if used[m.id] == nil then
			table.insert(unused, m.id)
		end
	end
	local hide = fam.cuir or fam.fourrure or fam.plume
	print(
		species.id,
		species.animal,
		"materiaux=" .. #list,
		"viande=" .. tostring(fam.viande ~= nil),
		"peau/plume=" .. tostring(hide ~= nil),
		"sans_recette=" .. #unused
	)
	if fam.viande == nil or hide == nil then
		gaps += 1
	end
end
print("especes avec lacune de depouille:", gaps)

-- Synthèse par famille de dépouille : matériaux de chasse utilisés / non utilisés en recette.
local famUsed, famFree = {}, {}
for _, list in byAnimal do
	for _, m in list do
		if used[m.id] then
			famUsed[m.family] = (famUsed[m.family] or 0) + 1
		else
			famFree[m.family] = (famFree[m.family] or 0) + 1
		end
	end
end
for family in { viande = 1, cuir = 1, fourrure = 1, os = 1, griffe = 1, plume = 1, trophee = 1 } do
	print(
		"famille",
		family,
		"avec recette=" .. (famUsed[family] or 0),
		"sans recette=" .. (famFree[family] or 0)
	)
end
local ex = {}
for animal, list in byAnimal do
	if animal == "cerf" or animal == "faisan" then
		for _, m in list do
			table.insert(ex, m.id .. ":" .. m.family .. ":" .. tostring(used[m.id] ~= nil))
		end
	end
end
print(table.concat(ex, " | "))
