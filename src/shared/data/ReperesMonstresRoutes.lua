--!strict
-- Repaires des régions que l'histoire traverse après le Val d'Aube : Brèchemoulin, la route de la capitale
-- (drapeau `repairesRoute`) et les abords de Hautépine (drapeau `repairesSylve`). Même forme que les régions de
-- ReperesMonstresData, mais à part : les contrats et le Val d'Aube ne les voient pas. Chaque zone a ses propres
-- fiches (niveaux, anneau, biomes), et ses monstres ne sont posés qu'à l'approche d'un joueur
-- (ReperesMonstresService). Une espèce n'apparaît que si elle n'est pas retirée et qu'elle a un modèle.

local Data = require("./ReperesMonstresData")
local Retires = require("./monstres/retires")
local ModelesV2 = require("./MonsterModelIdsV2")

export type Zone = Data.Region & {
	drapeau: string,
	fiches: { [string]: Data.Espece },
}

local Routes = {}

-- En dessous, une zone serait ratée : elle ne compte pas comme prête et le remplaçant d'histoire reste.
Routes.especesMin = 2
-- Pose et retrait des monstres d'un repaire selon la distance du joueur le plus proche (studs).
Routes.pose = 380
Routes.retrait = 540
Routes.periode = 2

local HUGE = math.huge
local TOUJOURS = { { 0, 24 } }

-- Comportements des espèces absentes du Val d'Aube. Les signes d'attaque sont ceux que le client connaît déjà.
local HIBOU: Data.Comportement = {
	archetype = "curieux",
	detection = { jour = 9, nuit = 24 },
	alerte = 18,
	annonce = { secondes = 0.6, signe = "corbeau_ailes_ouvertes" },
	fuite = { pv = 0.3, vitesse = 1.4, distance = 50 },
	appel = nil,
	feu = "indifferent",
	calme = 8,
}
local SANGLIER: Data.Comportement = {
	archetype = "territorial",
	detection = { jour = 14, nuit = 12 },
	alerte = 20,
	annonce = { secondes = 0.8, signe = "herisson_boule" },
	fuite = nil,
	appel = nil,
	feu = "indifferent",
	calme = 10,
}
local OURS: Data.Comportement = {
	archetype = "territorial",
	detection = { jour = 16, nuit = 16 },
	alerte = 22,
	annonce = { secondes = 0.9, signe = "loup_retrousse" },
	fuite = nil,
	appel = nil,
	feu = "craint",
	calme = 12,
}

-- Fiche d'une espèce dans une zone : ce qui n'est pas dit reprend le comportement du Val d'Aube.
local function fiche(id: string, f: any): Data.Espece
	local val = Data.especes[id]
	local comportement = f.comportement
	local traces = f.traces
	if val ~= nil then
		comportement = comportement or val.comportement
		traces = traces or val.traces
	end
	return {
		id = id,
		niveaux = f.niveaux,
		anneau = f.anneau,
		biomes = f.biomes,
		denivele = { -90, 260 },
		eau = f.eau or { 12, HUGE },
		route = f.route or { 14, HUGE },
		pente = f.pente or 0.45,
		reperes = f.reperes,
		groupe = f.groupe,
		groupeRayon = f.groupeRayon or 12,
		heures = TOUJOURS,
		traces = traces,
		comportement = comportement,
	}
end

local function fiches(liste: { Data.Espece }): ({ string }, { [string]: Data.Espece })
	local ids, parId = {}, {}
	for _, f in liste do
		table.insert(ids, f.id)
		parId[f.id] = f
	end
	return ids, parId
end

local function zone(champs: any, liste: { Data.Espece }): Zone
	local ids, parId = fiches(liste)
	champs.especes = ids
	champs.fiches = parId
	champs.separation = champs.separation or 70
	champs.arrivees = champs.arrivees or {}
	champs.reserves = champs.reserves or {}
	champs.villages = champs.villages or {}
	return champs
end

local CHAMPS = { "bocage_agricole", "prairie_vallonnee", "vallee_fluviale", "foret_feuillus" }
local SYLVE = { "foret_feuillus", "marais_tempere", "vallee_fluviale", "bois_feerique" }
local PLUMES = { { genre = "plumes", nombre = { 3, 5 }, distance = { 5, 30 } } }
local GRIFFES = { { genre = "griffures", nombre = { 2, 4 }, distance = { 6, 25 } } }

-- Ordre stable : la pose et les essais parcourent cette liste.
Routes.zones = {
	-- Autour de Brèchemoulin : les bêtes que la quête de la cave sait compter (histoire : niveaux 11 à 17).
	zone({
		id = "brechemoulin",
		drapeau = "repairesRoute",
		centre = { x = -2950, z = 5050, r = 1500 },
		hauteurRef = 100,
		villages = { { x = -2950, z = 5050, r = 600 } },
		-- Champ des Lueurs.
		reserves = { { x = -1580, z = 5450, r = 160 } },
	}, {
		fiche("mulot_meunier", {
			niveaux = { 10, 13 },
			anneau = { 660, 1150 },
			biomes = CHAMPS,
			reperes = { 5, 6 },
			groupe = { 2, 3 },
		}),
		fiche("corbeau_des_moulins", {
			niveaux = { 11, 14 },
			anneau = { 660, 1300 },
			biomes = CHAMPS,
			reperes = { 4, 5 },
			groupe = { 2, 3 },
		}),
		fiche("loup_gris", {
			niveaux = { 12, 16 },
			anneau = { 850, 1500 },
			biomes = CHAMPS,
			route = { 50, HUGE },
			reperes = { 4, 5 },
			groupe = { 2, 3 },
		}),
	}),
	-- La route de la capitale, au sud de la porte d'Auréval (histoire : niveaux 13 à 21).
	zone(
		{
			id = "route_capitale",
			drapeau = "repairesRoute",
			centre = { x = -1500, z = 2800, r = 950 },
			hauteurRef = 120,
			-- L'emprise bâtie d'Auréval (data/carte, terrains calmes) : aucun repaire dans la ville.
			rectangles = { { x0 = -5100, x1 = 3100, z0 = -5100, z1 = 1800 } },
			-- Registre de la porte, grand portrait, Tour de Haute-Garde.
			reserves = {
				{ x = -786, z = 1918, r = 160 },
				{ x = -697, z = 2186, r = 160 },
				{ x = -3190, z = 3190, r = 220 },
			},
		},
		{
			fiche("herisson_des_digues", {
				niveaux = { 14, 18 },
				anneau = { 0, 950 },
				biomes = CHAMPS,
				reperes = { 7, 8 },
				groupe = { 1, 2 },
			}),
			fiche("hibou_des_moulins", {
				niveaux = { 17, 20 },
				anneau = { 0, 950 },
				biomes = CHAMPS,
				reperes = { 6, 7 },
				groupe = { 1, 2 },
				comportement = HIBOU,
				traces = PLUMES,
			}),
			fiche("sanglier_cuirasse", {
				niveaux = { 18, 22 },
				anneau = { 0, 950 },
				biomes = CHAMPS,
				reperes = { 6, 7 },
				groupe = { 1, 2 },
				comportement = SANGLIER,
				traces = GRIFFES,
			}),
		}
	),
	-- Autour de Hautépine, hors de la ville (histoire : niveaux 20 à 28).
	zone({
		id = "hautepine",
		drapeau = "repairesSylve",
		centre = { x = -1000, z = -10750, r = 2700 },
		hauteurRef = 80,
		villages = { { x = -1000, z = -10750, r = 1700 } },
		-- Scierie noire, Souche de l'Apprentie.
		reserves = { { x = -100, z = -13190, r = 200 }, { x = -3260, z = -9320, r = 200 } },
	}, {
		fiche("sanglier_cuirasse", {
			niveaux = { 20, 24 },
			anneau = { 1750, 2300 },
			biomes = SYLVE,
			reperes = { 7, 8 },
			groupe = { 1, 2 },
			comportement = SANGLIER,
			traces = GRIFFES,
		}),
		fiche("loup_gris", {
			niveaux = { 23, 27 },
			anneau = { 1800, 2500 },
			biomes = SYLVE,
			route = { 50, HUGE },
			reperes = { 6, 7 },
			groupe = { 2, 3 },
		}),
		fiche("ours_brumeux", {
			niveaux = { 25, 30 },
			anneau = { 1900, 2700 },
			biomes = SYLVE,
			reperes = { 6, 7 },
			groupe = { 1, 1 },
			comportement = OURS,
			traces = GRIFFES,
		}),
	}),
} :: { Zone }

-- L'espèce peut-elle apparaître : pas retirée, et son modèle est envoyé (v2) ou accepté (remplacements.prets).
function Routes.disponible(id: string): boolean
	if Retires.retiree(id) then
		return false
	end
	return ModelesV2.assetDe(id) ~= nil or Retires.prete(id)
end

function Routes.especesPretes(z: Zone): { string }
	local liste = {}
	for _, id in z.especes do
		if Routes.disponible(id) then
			table.insert(liste, id)
		end
	end
	return liste
end

function Routes.zonePrete(z: Zone): boolean
	return #Routes.especesPretes(z) >= Routes.especesMin
end

-- Vrai si toutes les zones du drapeau ont de quoi chasser (le drapeau lui-même est lu par l'appelant).
function Routes.pret(drapeau: string): boolean
	local trouve = false
	for _, z in Routes.zones do
		if z.drapeau == drapeau then
			if not Routes.zonePrete(z) then
				return false
			end
			trouve = true
		end
	end
	return trouve
end

return Routes
