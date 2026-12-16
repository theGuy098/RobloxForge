--!strict
-- Catalogue d'équipement : index des armes, matériaux et recettes, avec contrôle d'intégrité.
-- Logique pure : les tables de données sont injectées (voir WeaponCatalog, MaterialData, RecipeData).

export type Recipe = {
	id: string,
	output: string,
	level: number,
	materialLevel: number,
	inputs: { { material: string, count: number } },
}

export type Catalog = {
	weapon: (id: string) -> any?,
	material: (id: string) -> any?,
	recipe: (id: string) -> Recipe?,
	recipes: () -> { Recipe },
	validate: () -> { string },
}

local Catalog = {}

function Catalog.new(weaponData: any, materialData: any, recipeData: any): Catalog
	local weapons: { [string]: any } = {}
	local materials: { [string]: any } = {}
	local recipes: { [string]: Recipe } = {}
	local recipeList: { Recipe } = {}
	local errors: { string } = {}

	for _, weapon in weaponData.weapons do
		if weapons[weapon.id] ~= nil then
			table.insert(errors, "duplicate weapon " .. weapon.id)
		end
		weapons[weapon.id] = weapon
	end
	for _, material in materialData.materials do
		if materials[material.id] ~= nil then
			table.insert(errors, "duplicate material " .. material.id)
		end
		materials[material.id] = material
	end
	for _, recipe in recipeData.recipes do
		if recipes[recipe.id] ~= nil then
			table.insert(errors, "duplicate recipe " .. recipe.id)
		end
		recipes[recipe.id] = recipe
		table.insert(recipeList, recipe)
	end

	local categories: { [string]: boolean } = {}
	for _, category in weaponData.categories do
		categories[category] = true
	end
	for id, weapon in weapons do
		if not categories[weapon.category] then
			table.insert(errors, "weapon " .. id .. " has unknown category")
		end
		if materials[weapon.material] == nil then
			table.insert(errors, "weapon " .. id .. " has unknown material")
		end
	end
	for id, recipe in recipes do
		if weapons[recipe.output] == nil then
			table.insert(errors, "recipe " .. id .. " has unknown output")
		end
		for _, input in recipe.inputs do
			if materials[input.material] == nil then
				table.insert(errors, "recipe " .. id .. " has unknown material " .. input.material)
			end
			if input.count < 1 then
				table.insert(errors, "recipe " .. id .. " has invalid count")
			end
		end
	end

	return {
		weapon = function(id: string): any?
			return weapons[id]
		end,
		material = function(id: string): any?
			return materials[id]
		end,
		recipe = function(id: string): Recipe?
			return recipes[id]
		end,
		recipes = function(): { Recipe }
			return recipeList
		end,
		validate = function(): { string }
			return errors
		end,
	}
end

return Catalog
