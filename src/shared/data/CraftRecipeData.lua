--!strict
-- Recettes d'artisanat hors forge (données) : station, niveau, ingrédients et résultat.
-- `output.kind` vaut "material" ou "consumable".

local CraftRecipeData: any = {
	recipes = {
		{
			id = "c_lingot_fer",
			station = "fonderie",
			level = 1,
			inputs = { { material = "fer_brut", count = 2 } },
			output = { kind = "material", id = "lingot_fer", count = 1 },
		},
		{
			id = "c_planche_cendre",
			station = "etabli",
			level = 1,
			inputs = { { material = "bois_cendre", count = 2 } },
			output = { kind = "material", id = "planche_cendre", count = 1 },
		},
		{
			id = "c_tissu_lin",
			station = "tannerie",
			level = 3,
			inputs = { { material = "fil_lin", count = 2 } },
			output = { kind = "material", id = "tissu_lin", count = 1 },
		},
		{
			id = "c_cuir_tanne",
			station = "tannerie",
			level = 5,
			inputs = { { material = "cuir_gris", count = 2 } },
			output = { kind = "material", id = "cuir_tanne", count = 1 },
		},
		{
			id = "c_potion_soin",
			station = "alchimie",
			level = 1,
			inputs = { { material = "herbe_pale", count = 2 } },
			output = { kind = "consumable", id = "potion_soin", count = 1 },
		},
		{
			id = "c_potion_soin_sup",
			station = "alchimie",
			level = 10,
			inputs = {
				{ material = "herbe_pale", count = 2 },
				{ material = "cristal_givre", count = 1 },
			},
			output = { kind = "consumable", id = "potion_soin_sup", count = 1 },
		},
		{
			id = "c_pain_cuit",
			station = "cuisine",
			level = 1,
			inputs = { { material = "farine_cendre", count = 2 } },
			output = { kind = "consumable", id = "pain_cuit", count = 1 },
		},
		{
			id = "c_ragout",
			station = "cuisine",
			level = 8,
			inputs = {
				{ material = "farine_cendre", count = 1 },
				{ material = "herbe_pale", count = 1 },
			},
			output = { kind = "consumable", id = "ragout", count = 1 },
		},
		{
			id = "c_potion_soin_majeure",
			station = "alchimie",
			level = 20,
			inputs = {
				{ material = "herbe_pale", count = 4 },
				{ material = "cristal_givre", count = 2 },
			},
			output = { kind = "consumable", id = "potion_soin_majeure", count = 1 },
		},
		{
			id = "c_elixir_vital",
			station = "alchimie",
			level = 35,
			inputs = {
				{ material = "herbe_pale", count = 6 },
				{ material = "braise_pure", count = 2 },
			},
			output = { kind = "consumable", id = "elixir_vital", count = 1 },
		},
		{
			id = "c_panacee",
			station = "alchimie",
			level = 50,
			inputs = {
				{ material = "herbe_pale", count = 8 },
				{ material = "braise_pure", count = 2 },
				{ material = "cristal_givre", count = 2 },
			},
			output = { kind = "consumable", id = "panacee", count = 1 },
		},
		{
			id = "c_festin",
			station = "cuisine",
			level = 20,
			inputs = {
				{ material = "farine_cendre", count = 4 },
				{ material = "herbe_pale", count = 2 },
			},
			output = { kind = "consumable", id = "festin", count = 1 },
		},
		{
			id = "c_banquet",
			station = "cuisine",
			level = 35,
			inputs = {
				{ material = "farine_cendre", count = 6 },
				{ material = "herbe_pale", count = 3 },
			},
			output = { kind = "consumable", id = "banquet", count = 1 },
		},
	},
}

-- Recettes générées (tools/gen/gen_recipes.py) : transformations, plats et potions.
for _, row in require("./CraftRecipeCatalog") do
	local inputs = {}
	for _, input in row[4] do
		table.insert(inputs, { material = input[1], count = input[2] })
	end
	table.insert(CraftRecipeData.recipes, {
		id = row[1],
		station = row[2],
		level = row[3],
		inputs = inputs,
		output = { kind = row[5], id = row[6], count = row[7] },
	})
end

-- Recettes des drops uniques (tools/gen/gen_materiaux_uniques.py). `hidden` : l'atelier ne les montre
-- qu'au joueur qui possède l'ingrédient (il y en a près d'un millier).
for _, row in require("./MaterialRecipes") do
	local inputs = {}
	for _, input in row[4] do
		table.insert(inputs, { material = input[1], count = input[2] })
	end
	table.insert(CraftRecipeData.recipes, {
		id = row[1],
		station = row[2],
		level = row[3],
		inputs = inputs,
		output = { kind = row[5], id = row[6], count = row[7] },
		hidden = true,
	})
end

return CraftRecipeData
