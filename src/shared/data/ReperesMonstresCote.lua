--!strict
-- Repaires de la Côte des Brisants et des Basses-Fanges (drapeau `repairesCote`). Même forme que les zones de
-- ReperesMonstresRoutes, posées et retirées de la même façon par ReperesMonstresService. Seules des espèces dont
-- le modèle est envoyé et qui ne sont pas retirées : les bêtes prévues pour les Fanges n'en ont pas encore, des
-- bêtes d'eau déjà modélisées tiennent leur place. Une espèce de ces zones garde les gestes d'attaque du Val.

local Data = require("./ReperesMonstresData")
local Routes = require("./ReperesMonstresRoutes")

local Cote = {}

Cote.drapeau = "repairesCote"

local HUGE = math.huge
local TOUJOURS = { { 0, 24 } }

local RIVAGE = {
	"plages_dunes_cotieres",
	"lande_bruyere",
	"prairie_vallonnee",
	"cote_rocheuse",
	"vallee_fluviale",
}
local FANGE =
	{ "marais_tempere", "mangrove", "vallee_fluviale", "foret_feuillus", "plages_dunes_cotieres" }

-- Une fiche : l'espèce, ses niveaux, et l'espèce du Val d'Aube dont elle reprend le comportement.
local function fiche(
	id: string,
	niveaux: { number },
	anneau: { number },
	biomes: { string },
	comme: string,
	reperes: { number },
	groupe: { number }
): Data.Espece
	local modele = assert(Data.especes[comme], "comportement inconnu : " .. comme)
	return {
		id = id,
		niveaux = niveaux,
		anneau = anneau,
		biomes = biomes,
		denivele = { -90, 260 },
		eau = { 12, HUGE },
		route = { 14, HUGE },
		pente = 0.45,
		reperes = reperes,
		groupe = groupe,
		groupeRayon = 12,
		heures = TOUJOURS,
		traces = modele.traces,
		comportement = modele.comportement,
	}
end

local function zone(
	id: string,
	centre: Data.Cercle,
	hauteurRef: number,
	village: number,
	reserves: { Data.Cercle },
	liste: { Data.Espece }
): Routes.Zone
	local ids: { string }, fiches: { [string]: Data.Espece } = {}, {}
	for _, f in liste do
		table.insert(ids, f.id)
		fiches[f.id] = f
	end
	return {
		id = id,
		drapeau = Cote.drapeau,
		centre = centre,
		hauteurRef = hauteurRef,
		villages = if village > 0 then { { x = centre.x, z = centre.z, r = village } } else {},
		arrivees = {},
		reserves = reserves,
		separation = 70,
		especes = ids,
		fiches = fiches,
	}
end

-- Ordre stable : la pose et les essais parcourent cette liste.
Cote.zones = {
	-- Les abords de Port-de-Mareval.
	zone("mareval", { x = -27450, z = 1000, r = 1500 }, 55, 420, {}, {
		fiche(
			"mouette_charognarde",
			{ 27, 29 },
			{ 500, 1200 },
			RIVAGE,
			"corbeau_des_moulins",
			{ 5, 6 },
			{ 2, 3 }
		),
		fiche(
			"rat_des_cales",
			{ 28, 30 },
			{ 500, 1300 },
			RIVAGE,
			"mulot_meunier",
			{ 5, 6 },
			{ 2, 3 }
		),
		fiche(
			"crabe_de_roche",
			{ 29, 31 },
			{ 600, 1500 },
			RIVAGE,
			"herisson_des_digues",
			{ 5, 6 },
			{ 1, 2 }
		),
	}),
	-- La côte au sud, entre le phare et les épaves.
	zone("brisants", { x = -26600, z = 5000, r = 2000 }, 20, 0, {
		{ x = -27000, z = 3500, r = 160 },
		{ x = -26550, z = 6610, r = 200 },
	}, {
		fiche(
			"naufrage_errant",
			{ 32, 34 },
			{ 0, 1900 },
			RIVAGE,
			"epouvantail_cendre",
			{ 7, 8 },
			{ 1, 2 }
		),
		fiche("lancier_sale", { 34, 36 }, { 0, 1900 }, RIVAGE, "loup_gris", { 6, 7 }, { 1, 2 }),
		fiche("brigand_du_phare", { 36, 38 }, { 0, 2000 }, RIVAGE, "loup_gris", { 6, 7 }, { 2, 2 }),
	}),
	-- L'anse au sud de la côte.
	zone("anse", { x = -25300, z = 11950, r = 1400 }, 10, 320, {}, {
		fiche(
			"mouette_charognarde",
			{ 28, 30 },
			{ 380, 1300 },
			RIVAGE,
			"corbeau_des_moulins",
			{ 4, 5 },
			{ 2, 3 }
		),
		fiche(
			"crabe_de_roche",
			{ 30, 32 },
			{ 380, 1400 },
			RIVAGE,
			"herisson_des_digues",
			{ 4, 5 },
			{ 1, 2 }
		),
	}),
	-- Autour de Croquevase.
	zone("croquevase", { x = 17250, z = 16600, r = 1600 }, 18, 330, {
		{ x = 17560, z = 17020, r = 180 },
	}, {
		fiche(
			"crapaud_cristallin",
			{ 40, 42 },
			{ 450, 1400 },
			FANGE,
			"rainette_perlee",
			{ 6, 7 },
			{ 2, 3 }
		),
		fiche(
			"heron_de_sel",
			{ 42, 44 },
			{ 500, 1500 },
			FANGE,
			"herisson_des_digues",
			{ 5, 6 },
			{ 1, 2 }
		),
		fiche(
			"serpent_des_bassins",
			{ 44, 46 },
			{ 600, 1600 },
			FANGE,
			"loup_gris",
			{ 5, 6 },
			{ 1, 2 }
		),
	}),
	-- Le grand marais, à l'est.
	zone("noyes", { x = 20400, z = 19400, r = 1300 }, 60, 0, {
		{ x = 20420, z = 19420, r = 180 },
	}, {
		fiche(
			"naufrage_errant",
			{ 46, 48 },
			{ 200, 1100 },
			FANGE,
			"epouvantail_cendre",
			{ 6, 7 },
			{ 2, 2 }
		),
		fiche(
			"feu_follet_de_sel",
			{ 48, 50 },
			{ 200, 1200 },
			FANGE,
			"rainette_perlee",
			{ 5, 6 },
			{ 1, 2 }
		),
		fiche(
			"serpent_des_bassins",
			{ 49, 51 },
			{ 250, 1300 },
			FANGE,
			"loup_gris",
			{ 4, 5 },
			{ 1, 2 }
		),
	}),
	-- La mangrove profonde, au sud.
	zone("mangrove", { x = 15320, z = 22100, r = 1300 }, 35, 0, {
		{ x = 15320, z = 22100, r = 160 },
	}, {
		fiche(
			"feu_follet_de_sel",
			{ 50, 52 },
			{ 180, 1100 },
			FANGE,
			"rainette_perlee",
			{ 6, 7 },
			{ 1, 2 }
		),
		fiche(
			"fantome_blanc",
			{ 52, 54 },
			{ 250, 1300 },
			FANGE,
			"epouvantail_cendre",
			{ 5, 6 },
			{ 1, 2 }
		),
	}),
} :: { Routes.Zone }

-- Vrai si toutes les zones ont de quoi chasser (le drapeau lui-même est lu par l'appelant).
function Cote.pret(): boolean
	for _, z in Cote.zones do
		if not Routes.zonePrete(z) then
			return false
		end
	end
	return true
end

-- Les zones des routes puis celles-ci : ce que ReperesMonstresService prépare.
function Cote.avecRoutes(): { Routes.Zone }
	local liste = table.clone(Routes.zones)
	for _, z in Cote.zones do
		table.insert(liste, z)
	end
	return liste
end

return Cote
