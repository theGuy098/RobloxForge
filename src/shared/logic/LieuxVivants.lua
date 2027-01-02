--!strict
-- Règles des petits lieux le long des routes : butin des coffres (matériaux de la région, très peu d'écus, une fois
-- par jour et par joueur), récolte, vue et répliques des voyageurs. Pur : testé sous Lune.

local Shared = if game ~= nil then (script :: any).Parent.Parent else nil
local function load(folder: string, name: string): any
	if Shared ~= nil then
		return (require :: any)(Shared[folder][name])
	end
	return (require :: any)("../" .. folder .. "/" .. name)
end

local GatherData = load("data", "GatherData")
local MaterialData = load("data", "MaterialData")
local GatherPlan = load("logic", "GatherPlan")
local Region = load("logic", "Region")

local LieuxVivants = {}

local JOUR = 86400
LieuxVivants.JOUR = JOUR
-- Écus : seulement aux premiers coffres de la journée, et très peu (la simulation dit que les coffres donnent trop).
LieuxVivants.COFFRES_A_ECUS = 5
LieuxVivants.ECUS_MIN = 2
LieuxVivants.ECUS_MAX = 6
LieuxVivants.REPLIQUES = 12
-- Valeur de l'attribut `Raison` écrit par tools/carte/lieux.py (jamais affichée).
LieuxVivants.RAISON_RECOLTE = "récolte"

-- Sorte de récolte selon la mise en scène du lieu (attribut `Genre` du repère).
LieuxVivants.SORTES = {
	champ = "champ",
	ferme = "champ",
	champignons = "champignon",
	sanctuaire = "herbe",
}
-- Ce qu'un coffre de bord de route peut contenir.
local BUTIN = { "herbe", "arbre", "minerai", "champignon" }

-- Région de récolte (identifiant attendu par GatherData) d'un point du continent.
function LieuxVivants.region(x: number, z: number): string
	local id = Region.regionAt(x, z)
	local region = if id ~= nil then Region.get(id) else nil
	-- La Côte des Brisants n'a pas d'ancien identifiant : elle prend le palier des Champs de sel.
	return if region ~= nil then region.oldId or "champs_de_sel" else "rives"
end

function LieuxVivants.recoltable(sorte: string, region: string): boolean
	return GatherPlan.pick(GatherData, MaterialData.bySource, sorte, region, function()
		return 0
	end) ~= nil
end

local function demain(now: number): number
	return (math.floor(now / JOUR) + 1) * JOUR
end

-- Note la visite du jour dans `profile.chests` (clé « prefixe:id ») ; vrai la première fois de la journée.
function LieuxVivants.noter(
	profile: any,
	prefixe: string,
	id: string,
	now: number
): (boolean, number)
	if profile.chests == nil then
		profile.chests = {}
	end
	local chests = profile.chests
	local readyAt = demain(now)
	if type(chests) ~= "table" then
		return false, readyAt
	end
	local cle = prefixe .. ":" .. id
	if (chests[cle] or 0) > now then
		return false, chests[cle]
	end
	local perimes = {}
	for key, value in chests do
		if value <= now then
			table.insert(perimes, key)
		end
	end
	for _, key in perimes do
		chests[key] = nil
	end
	chests[cle] = readyAt
	return true, readyAt
end

local function coffresDuJour(chests: { [string]: number }, now: number): number
	local n = 0
	for key, readyAt in chests do
		if string.sub(key, 1, 5) == "lieu:" and readyAt > now then
			n += 1
		end
	end
	return n
end

-- Ouvre le coffre d'un lieu. nil s'il a déjà été ouvert aujourd'hui par ce joueur.
-- `rng` : nombre dans [0, 1[.
function LieuxVivants.ouvrir(
	profile: any,
	id: string,
	region: string,
	now: number,
	rng: () -> number
): (any?, number)
	local neuf, readyAt = LieuxVivants.noter(profile, "lieu", id, now)
	if not neuf then
		return nil, readyAt
	end
	local parId: { [string]: number }, materials = {}, {}
	for _ = 1, 2 do
		local depart = math.floor(rng() * #BUTIN)
		for pas = 0, #BUTIN - 1 do
			local sorte = BUTIN[(depart + pas) % #BUTIN + 1]
			local material = GatherPlan.pick(GatherData, MaterialData.bySource, sorte, region, rng)
			if material ~= nil then
				local count = 1 + math.floor(rng() * 2)
				local index = parId[material.id]
				if index ~= nil then
					materials[index].count += count
				else
					table.insert(materials, { id = material.id, count = count })
					parId[material.id] = #materials
				end
				break
			end
		end
	end
	local ecus = 0
	if coffresDuJour(profile.chests, now) <= LieuxVivants.COFFRES_A_ECUS then
		local etendue = LieuxVivants.ECUS_MAX - LieuxVivants.ECUS_MIN + 1
		ecus = LieuxVivants.ECUS_MIN + math.floor(rng() * etendue)
	end
	return { ecus = ecus, materials = materials, equipment = {} }, readyAt
end

-- Trois répliques différentes pour le voyageur d'un lieu, toujours les mêmes pour lui.
function LieuxVivants.repliques(id: string): { number }
	local somme = 7
	for i = 1, #id do
		somme = (somme * 31 + string.byte(id, i)) % 100003
	end
	local n = LieuxVivants.REPLIQUES
	local premier = somme % n
	-- Pas de 5 : premier avec 12, les trois numéros sont distincts.
	return { premier + 1, (premier + 5) % n + 1, (premier + 10) % n + 1 }
end

return LieuxVivants
