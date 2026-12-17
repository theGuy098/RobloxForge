--!strict
-- Matériaux (données) : famille, niveau (1 à 8) et source indicative. Provisoire, extensible.

local MaterialData: any = {
	materials = {
		{ id = "fer_brut", family = "minerai", level = 1 },
		{ id = "lingot_fer", family = "metal", level = 2 },
		{ id = "bois_cendre", family = "bois", level = 1 },
		{ id = "planche_cendre", family = "bois", level = 2 },
		{ id = "cuir_gris", family = "cuir", level = 1 },
		{ id = "fil_lin", family = "tissu", level = 1 },
		{ id = "braise_pure", family = "essence", level = 3 },
		{ id = "cristal_givre", family = "gemme", level = 3 },
		{ id = "herbe_pale", family = "herbe", level = 1 },
		{ id = "farine_cendre", family = "cereale", level = 1 },
		{ id = "tissu_lin", family = "tissu", level = 2 },
		{ id = "cuir_tanne", family = "cuir", level = 2 },
	},
}

-- Matériaux générés (tools/gen/gen_materials.py) : familles, niveaux, sources (mine, coupe, cueillette,
-- champ, chasse, pêche, monstre, transformation, commerce), région d'origine et animal ou silhouette.
local Catalog = require("./MaterialCatalog")
MaterialData.names = {} :: { [string]: string }
MaterialData.bySource = {} :: { [string]: { any } }
for _, row in Catalog do
	local material = {
		id = row[1] :: string,
		family = row[2] :: string,
		level = row[3] :: number,
		name = row[4] :: string,
		source = row[5] :: string,
		region = if row[6] then row[6] :: string else nil,
		animal = if row[7] then row[7] :: string else nil,
	}
	table.insert(MaterialData.materials, material)
	MaterialData.names[material.id] = material.name
	local list = MaterialData.bySource[material.source]
	if list == nil then
		list = {}
		MaterialData.bySource[material.source] = list
	end
	table.insert(list, material)
end

return MaterialData
