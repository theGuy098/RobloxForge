--!strict
-- Base des récoltes régionales : mêmes outils, gestes et règles de pose qu'au Val d'Aube (GatherRegions), sans
-- dépendre de ce module (c'est lui qui requiert les régions : pas de boucle).

local Commun = {}

-- Drapeau à allumer, en plus de `recolte` (à déclarer éteint dans ServerConfig).
Commun.drapeau = "recolteRegions"

local function gesture(duration: number, sweetMin: number, sweetMax: number, width: number)
	return { duration = duration, sweetMin = sweetMin, sweetMax = sweetMax, width = width }
end

local templates: { [string]: any } = {
	arbre = {
		tool = "hache",
		respawn = 240,
		stock = 4,
		slope = { 0, 0.5 },
		shore = { 3, 1000 },
		gesture = gesture(2.2, 0.5, 0.8, 0.14),
	},
	verger = {
		tool = "panier",
		respawn = 200,
		stock = 4,
		slope = { 0, 0.4 },
		shore = { 4, 1000 },
		gesture = gesture(1.6, 0.45, 0.75, 0.16),
	},
	herbe = {
		tool = "faucille",
		respawn = 150,
		stock = 3,
		slope = { 0, 0.6 },
		shore = { 3, 1000 },
		gesture = gesture(1.4, 0.4, 0.75, 0.17),
		boostHours = { 5, 9 },
		boost = 1.6,
	},
	champignon = {
		tool = "panier",
		respawn = 180,
		stock = 3,
		slope = { 0, 0.6 },
		shore = { 4, 1000 },
		gesture = gesture(1.5, 0.45, 0.8, 0.15),
		boostHours = { 17, 22 },
		boost = 1.5,
	},
	champ = {
		tool = "faucille",
		respawn = 200,
		stock = 4,
		slope = { 0, 0.3 },
		shore = { 6, 1000 },
		gesture = gesture(1.6, 0.5, 0.8, 0.16),
	},
	minerai = {
		tool = "pioche",
		respawn = 300,
		stock = 4,
		slope = { 0.25, 1.6 },
		shore = { 6, 1000 },
		gesture = gesture(2.4, 0.55, 0.82, 0.12),
	},
}

function Commun.entry(id: string, weight: number, minLevel: number?): any
	return { id = id, weight = weight, minLevel = minLevel }
end

-- Sorte de gisement : le gabarit, puis les biomes, la table de matières et les écarts de la région.
function Commun.kind(sorte: string, own: any): any
	local kind = table.clone(templates[sorte])
	for key, value in own do
		kind[key] = value
	end
	return kind
end

function Commun.region(own: any): any
	own.drapeau = Commun.drapeau
	own.cell = 150
	own.attempts = 3
	own.chance = 0.5
	own.roadMargin = 10
	own.waterMargin = 3
	return own
end

return Commun
