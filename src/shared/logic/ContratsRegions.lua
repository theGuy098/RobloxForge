--!strict
-- Contrats de la Tour pour les régions au-delà du Val d'Aube, jusqu'au niveau maximum. Logique pure.
-- Rien ne change tant que `installer` n'a pas été appelé (drapeau `contratsRegions`) : il complète le module
-- Contrats sur place, sans le réécrire. Un contrat n'est proposé que si ses drapeaux permettent de le finir ;
-- une vie sans contrat de région reprend ceux des paliers 2 et 3 du Val.

local Catalogue = require("../data/contrats/Catalogue")
local ContratsData = require("../data/ContratsData")
local RegionMap = require("../data/RegionMap")

local ContratsRegions = {}

-- Vie du carnet (onglet de la Tour) de chaque genre : les rangs comptent les vies, pas les genres.
ContratsRegions.vies = {
	chasse = "chasse",
	boss = "chasse",
	recolte = "recolte",
	livraison = "exploration",
	exploration = "exploration",
	donjon = "exploration",
}
ContratsRegions.parVie = 2
ContratsRegions.marche = 16 -- studs par seconde, à pied
ContratsRegions.minutesDonjon = 15
-- Un donjon paie déjà ses ennemis : le contrat n'ajoute que ce tiers de sa durée.
ContratsRegions.partDonjon = 1 / 3
-- Chasse en donjon : ce qu'une seule partie offre toujours.
ContratsRegions.ennemisDonjon = 6

local PALIER_VAL = 3

local lieux: { [string]: { id: string, x: number, z: number, radius: number } } = {}
for _, source in { RegionMap.towns :: { any }, RegionMap.places :: { any } } do
	for _, lieu in source do
		-- « ct_ » : NpcService connaît déjà des villes de l'ancien continent sous les mêmes noms, ailleurs.
		lieux[lieu.id] = {
			id = "ct_" .. lieu.id,
			x = lieu.x,
			z = lieu.z,
			radius = lieu.radius or ContratsData.visite.rayon,
		}
	end
end
ContratsRegions.lieux = lieux

-- Longueur du trajet (studs) : de la ville de la région aux lieux, dans l'ordre.
function ContratsRegions.trajet(base: string, noms: { string }): number
	local d, ici = 0, lieux[base]
	for _, nom in noms do
		local la = lieux[nom]
		d += math.sqrt((la.x - ici.x) ^ 2 + (la.z - ici.z) ^ 2)
		ici = la
	end
	return d
end

local function tranche(niveau: number): number?
	for index = #Catalogue.tranches, 1, -1 do
		if niveau >= Catalogue.tranches[index] then
			return PALIER_VAL + index
		end
	end
	return nil
end

local function construire(numero: number, region: any, index: number): any
	local row = region[index]
	local genre, niveau, cible = row[1], row[2], row[3]
	local code = Catalogue.code(numero, index)
	local contrat: any = {
		code = code,
		palier = tranche(niveau),
		rangRequis = 1,
		vie = ContratsRegions.vies[genre],
		genre = genre,
		region = region.region,
		texte = code,
		role = "r_" .. code,
		niveau = niveau,
		debout = row.debout,
		drapeaux = { "terrainContinent" },
	}
	local function donjon(id: string)
		local def = Catalogue.donjons[id]
		contrat.donjon = id
		contrat.drapeaux = { "dungeons", def.drapeau :: any }
	end
	-- Durée des contrats qui comptent des gestes : de 7 à 14 minutes, toujours la même pour un même contrat.
	local minutes = 7 + (index * 3 + numero) % 8
	if genre == "chasse" then
		contrat.cible = cible
		contrat.minutes = minutes
		contrat.quantite = math.floor(minutes * ContratsData.quantites.monstre + 0.5)
		if row.donjon ~= nil then
			donjon(row.donjon)
			contrat.quantite = ContratsRegions.ennemisDonjon
		else
			contrat.drapeaux = { "terrainContinent", "monstresVal", region.monde }
		end
	elseif genre == "recolte" then
		local lot = region.lots[cible]
		local accepte: { [string]: boolean } = {}
		for _, materiau in ipairs(lot) do
			accepte[materiau] = true
		end
		contrat.cible = `{string.sub(code, 1, 1)}_{cible}`
		contrat.accepte = accepte
		contrat.minutes = minutes
		contrat.quantite = math.floor(
			minutes * ContratsData.quantites.recolte * ContratsData.gestes.unitesParGeste + 0.5
		)
		contrat.drapeaux = { "terrainContinent", "recolte", region.recolte }
	elseif genre == "livraison" or genre == "exploration" then
		local ids = {}
		for _, nom in cible do
			table.insert(ids, lieux[nom].id)
		end
		local secondes = ContratsRegions.trajet(region.base, cible) / ContratsRegions.marche
		contrat.lieux = ids
		contrat.quantite = #ids
		contrat.minutes = math.clamp(
			math.ceil(secondes / 60) + 3,
			ContratsData.minutes.min,
			ContratsData.minutes.max
		)
	else
		donjon(cible)
		contrat.minutes = ContratsRegions.minutesDonjon
		contrat.quantite = 1
		if genre == "boss" then
			contrat.cible = "maitre_" .. cible
		else
			contrat.lieux = { "donjon_" .. cible }
		end
	end
	return contrat
end

local parTranche: { [number]: { any } } = {}
local parCode: { [string]: any } = {}
local tous: { any } = {}
for numero, region in Catalogue.regions do
	for index = 1, #region do
		local contrat = construire(numero, region, index)
		table.insert(tous, contrat)
		parCode[contrat.code] = contrat
		local liste = parTranche[contrat.palier] or {}
		table.insert(liste, contrat)
		parTranche[contrat.palier] = liste
	end
end
ContratsRegions.tous = tous

local function ouvert(contrat: any, actif: (string) -> boolean): boolean
	for _, drapeau in contrat.drapeaux do
		if not actif(drapeau) then
			return false
		end
	end
	return true
end

-- Deux contrats du même jour ne demandent pas la même chose ; un donjon n'est demandé qu'une fois à finir, sinon
-- une seule partie paierait « donjon » et « boss ».
local function sujet(contrat: any): string
	if contrat.genre == "donjon" or contrat.genre == "boss" then
		return "fin:" .. contrat.donjon
	end
	return contrat.cible or table.concat(contrat.lieux, ",")
end

local function duJour(jour: number, palier: number, actif: (string) -> boolean): { any }
	local libres = {}
	for _, contrat in (parTranche[palier] or {}) :: { any } do
		if ouvert(contrat, actif) then
			table.insert(libres, contrat)
		end
	end
	local etat = (jour * 131 + palier * 17) % 2147483646 + 1
	for index = #libres, 2, -1 do
		etat = (etat * 48271) % 2147483647
		local autre = 1 + etat % index
		libres[index], libres[autre] = libres[autre], libres[index]
	end
	local pris: { [string]: boolean } = {}
	local compte: { [string]: number } = {}
	local liste = {}
	for _, vie in { "chasse", "recolte", "exploration" } do
		for _, modele in libres do
			local cle = sujet(modele)
			if
				modele.vie == vie
				and not pris[cle]
				and (compte[vie] or 0) < ContratsRegions.parVie
			then
				pris[cle] = true
				compte[vie] = (compte[vie] or 0) + 1
				local contrat = table.clone(modele)
				contrat.jour = jour
				contrat.id = `{jour}.{contrat.code}`
				table.insert(liste, contrat)
			end
		end
	end
	return liste
end

local function progres(contrat: any, fait: number, nom: string, charge: any): number?
	if contrat.genre == "livraison" and nom == "reach" then
		local index = table.find(contrat.lieux, charge.target)
		-- Dans l'ordre : l'arrivée ne compte qu'après le départ (bits 1 puis 2).
		if index == 1 and fait == 0 then
			return 1
		elseif index == 2 and fait == 1 then
			return 3
		end
	elseif nom == "dungeon" and charge.target == contrat.donjon then
		if contrat.genre == "donjon" or contrat.genre == "boss" then
			return 1
		end
	end
	return nil
end

-- `Contrats` : le module logic/Contrats ; `actif` : ce drapeau de ServerConfig.features est-il allumé ?
function ContratsRegions.installer(Contrats: any, actif: (string) -> boolean)
	if Contrats.regionsInstallees then
		return
	end
	Contrats.regionsInstallees = true
	local base = {
		palierDe = Contrats.palierDe,
		tableau = Contrats.tableau,
		trouver = Contrats.trouver,
		fait = Contrats.fait,
		minutesPayees = Contrats.minutesPayees,
		reperes = Contrats.reperes,
	}
	for index = 1, #Catalogue.tranches do
		ContratsData.rangParPalier[PALIER_VAL + index] = 1
	end

	Contrats.palierDe = function(niveau: number): number
		return tranche(niveau) or base.palierDe(niveau)
	end

	Contrats.tableau = function(jour: number, palier: number): { any }
		if palier <= PALIER_VAL then
			return base.tableau(jour, palier)
		end
		local liste = duJour(jour, palier, actif)
		local servies: { [string]: boolean } = {}
		for _, contrat in liste do
			servies[contrat.vie] = true
		end
		for _, duVal in { 2, PALIER_VAL } do
			for _, contrat in base.tableau(jour, duVal) do
				if not servies[contrat.vie] then
					table.insert(liste, contrat)
				end
			end
		end
		return liste
	end

	Contrats.trouver = function(id: any): any
		if type(id) ~= "string" or #id > 16 then
			return nil
		end
		local jour, code = string.match(id, "^(%d+)%.(%a%w)$")
		local j = tonumber(jour)
		if j == nil then
			return base.trouver(id)
		end
		local modele = parCode[code :: string]
		if modele == nil then
			return nil
		end
		for _, contrat in duJour(j, modele.palier, actif) do
			if contrat.id == id then
				return contrat
			end
		end
		return nil
	end

	Contrats.fait = function(carnet: any, nom: string, charge: any, heure: number): boolean
		if type(charge) ~= "table" then
			return false
		end
		local change = false
		for _, un in carnet.enCours do
			local contrat = Contrats.trouver(un.id)
			if contrat == nil then
				continue
			end
			if
				contrat.genre == "livraison"
				or contrat.genre == "donjon"
				or contrat.genre == "boss"
			then
				local suite = progres(contrat, un.fait, nom, charge)
				if suite ~= nil and suite ~= un.fait then
					un.fait = suite
					change = true
				end
			elseif base.fait({ enCours = { un } } :: any, nom, charge, heure) then
				change = true
			end
		end
		return change
	end

	Contrats.minutesPayees = function(contrat: any): number
		if contrat.donjon ~= nil then
			return contrat.minutes * ContratsRegions.partDonjon
		end
		return base.minutesPayees(contrat)
	end

	Contrats.reperes = function(): { any }
		local liste = base.reperes()
		local vus: { [string]: boolean } = {}
		for _, contrat in tous do
			if contrat.genre == "livraison" or contrat.genre == "exploration" then
				for _, id in contrat.lieux do
					if not vus[id] then
						vus[id] = true
						table.insert(liste, lieux[string.sub(id, 4)])
					end
				end
			end
		end
		return liste
	end
end

return ContratsRegions
