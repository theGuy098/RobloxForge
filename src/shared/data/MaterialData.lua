--!strict
-- Matériaux (données) : famille, niveau (1 à 8) et source indicative. Provisoire, extensible.
-- Après les lignes de base viennent celles de MaterialCatalog, puis les drops uniques des créatures
-- (MaterialDrops, source « creature »). Chaque entrée reçoit ensuite sa fiche (MaterialStats) : rareté propre,
-- élément, stats, poids, valeur, usages, provenance.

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
		-- Tombé du ciel pendant une ouverture de la Fêlure, et nulle part ailleurs (fiche plus bas).
		{ id = "eclat_de_felure", family = "gemme", level = 5 },
	},
}

-- Matériaux générés (tools/gen/gen_materials.py) : familles, niveaux, sources (mine, coupe, cueillette,
-- champ, chasse, pêche, monstre, transformation, commerce), région d'origine et animal ou silhouette.
local Catalog = require("./MaterialCatalog")
MaterialData.names = {} :: { [string]: string }
MaterialData.bySource = {} :: { [string]: { any } }
local function add(material: any)
	table.insert(MaterialData.materials, material)
	MaterialData.names[material.id] = material.name
	local list = MaterialData.bySource[material.source]
	if list == nil then
		list = {}
		MaterialData.bySource[material.source] = list
	end
	table.insert(list, material)
end

for _, row in Catalog do
	add({
		id = row[1] :: string,
		family = row[2] :: string,
		level = row[3] :: number,
		name = row[4] :: string,
		source = row[5] :: string,
		region = if row[6] then row[6] :: string else nil,
		animal = if row[7] then row[7] :: string else nil,
	})
end

local Drops = require("./MaterialDrops")
for _, row in Drops.rows do
	add({
		id = row[1] :: string,
		family = row[2] :: string,
		level = row[3] :: number,
		name = row[4] :: string,
		source = "creature",
		region = row[5] :: string,
		species = row[6] :: string,
		boss = row[7] == true,
	})
end

local RARITIES = { "commun", "rare", "epique", "legendaire" }
local Stats = require("./MaterialStats")
MaterialData.byId = {} :: { [string]: any }
for _, material in MaterialData.materials do
	MaterialData.byId[material.id] = material
	local sheet = Stats[material.id]
	if sheet then
		material.rarity = RARITIES[sheet[1]]
		material.element = if sheet[2] ~= "" then sheet[2] else nil
		material.stats = {
			durete = sheet[3],
			tranchant = sheet[4],
			souplesse = sheet[5],
			conduction = sheet[6],
			vitalite = sheet[7],
		}
		material.weight = sheet[8]
		material.value = sheet[9]
		material.usages = string.split(sheet[10], ",")
		material.provenance = string.split(sheet[11], ";")
		-- Nom français corrigé : l'identifiant ne change jamais (sauvegardes des joueurs).
		if sheet[12] then
			material.name = sheet[12]
			MaterialData.names[material.id] = sheet[12]
		end
	end
end

-- La fiche de l'éclat de Fêlure est écrite ici : MaterialStats est généré.
local shard = MaterialData.byId.eclat_de_felure
shard.name = "Éclat de Fêlure"
MaterialData.names[shard.id] = shard.name
shard.rarity = "epique"
shard.element = "lumiere"
shard.stats = { durete = 70, tranchant = 60, souplesse = 20, conduction = 85, vitalite = 40 }
shard.weight = 0.4
shard.value = 220
shard.usages = { "forge", "enchantement" }
shard.source = "felure"
shard.provenance = { "felure" }

return MaterialData
