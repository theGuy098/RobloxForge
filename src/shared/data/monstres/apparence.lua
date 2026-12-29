--!strict
-- Palettes et matériaux de chaque espèce (§3.4). Un fichier par région dans apparences/.
-- Format d'une entrée :
--   id = {
--     dominante = "corps", secondaire = "second", accent = "detail",  -- noms de rôles du maillage
--     roles = { corps = { rgb = { r, g, b }, materiau = "Leather" }, ... },  -- tous les rôles du modèle
--   }

export type Role = { rgb: { number }, materiau: string }
export type Apparence = {
	dominante: string,
	secondaire: string,
	accent: string,
	roles: { [string]: Role },
}

local regions: { any } = {
	require("./apparences/rives"),
	require("./apparences/champs_de_sel"),
	require("./apparences/sylve_grise"),
	require("./apparences/brume_noire"),
	require("./apparences/col_noir"),
	require("./apparences/sablerune"),
	require("./apparences/cendres_vives"),
	require("./apparences/couronne_blanche"),
	require("./apparences/antique_couronne"),
}

local Apparences: { [string]: Apparence } = {}
for _, region in regions do
	for id, def in region :: any do
		Apparences[id] = def
	end
end

return Apparences
