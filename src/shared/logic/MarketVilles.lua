--!strict
-- Où sont les marchés. Nouveau monde : les villes de la carte réelle (celles des coffres, des passeurs et des
-- contrats). Profil `ancien` : les villes de l'ancien continent ou du monde local, comme avant. Logique pure.

local CoffresData = require("../data/CoffresData")
local MarketData = require("../data/MarketData")
local MarketTownData = require("../data/MarketTownData")
local Coffres = require("./Coffres")
local WorldPlaces = require("./WorldPlaces")

export type Ville = { id: string, x: number, z: number, radius: number }

local MarketVilles = {}

-- Données de logic/Market : règles de MarketData, villes du monde joué.
function MarketVilles.donnees(ancien: boolean): any
	if ancien then
		return MarketData
	end
	local data = table.clone(MarketTownData)
	-- La taxe propre à Auréval attend que la page affiche les taux envoyés par le serveur.
	data.cityRates = nil
	return data
end

function MarketVilles.villes(ancien: boolean, continent: boolean): { Ville }
	return if ancien then WorldPlaces.cities(continent) :: any else CoffresData.towns :: any
end

-- Identifiants à qui ouvrir un carnet.
function MarketVilles.carnets(ancien: boolean): { string }
	local ids = table.clone(MarketVilles.donnees(ancien).cities)
	if ancien then
		for _, place in WorldPlaces.cities(false) do
			if table.find(ids, place.id) == nil then
				table.insert(ids, place.id)
			end
		end
	end
	return ids
end

-- Ville avec carnet où se trouve le point (la plus proche si deux se recouvrent).
function MarketVilles.villeDe(
	villes: { Ville },
	carnets: { [string]: any },
	x: number,
	z: number
): string?
	local ouvertes = {}
	for _, ville in villes do
		if carnets[ville.id] ~= nil then
			table.insert(ouvertes, ville)
		end
	end
	return Coffres.townAt(ouvertes, x, z)
end

return MarketVilles
