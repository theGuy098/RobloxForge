--!strict
-- Contrats de la Tour : tableau du jour, prise, avancée, prime. Logique pure.
-- Le tableau se déduit du jour, du palier et des données du jeu : le même partout, rien à sauvegarder. Un contrat en
-- cours ne garde donc que son identifiant « jour.palier vie fente » (ex. « 20816.212 »), son avancée et sa prise
-- (voir logic/Rangs). Le serveur seul appelle ces fonctions qui changent le carnet.

local ContratsData = require("../data/ContratsData")
local CraftRecipeData = require("../data/CraftRecipeData")
local ProgressionData = require("../data/ProgressionData")
local RegionMap = require("../data/RegionMap")
local ReperesMonstresData = require("../data/ReperesMonstresData")
local Progression = require("./Progression")
local Rangs = require("./Rangs")
local Stats = require("./Stats")

export type Contrat = {
	id: string,
	code: string, -- deux chiffres, pour la liste des rendus du jour
	jour: number,
	palier: number,
	rangRequis: number,
	vie: string,
	texte: string,
	role: string,
	niveau: number,
	minutes: number,
	quantite: number,
	cible: string?, -- chasse : espèce ; récolte et artisanat : lot
	accepte: { [string]: boolean }?, -- matériaux récoltés ou objets fabriqués qui comptent
	lieux: { string }?,
	heures: { number }?,
	debout: boolean?,
}

local Contrats = {}

local progression = Progression.new(ProgressionData.xp)
local stats =
	Stats.new(ProgressionData.stats, ProgressionData.advancements, ProgressionData.economy)

local function regionDe(id: string): RegionMap.Region
	for _, region in RegionMap.regions do
		if region.id == id then
			return region
		end
	end
	error("région inconnue : " .. id)
end

local function bande(palier: number): (number, number)
	local region = regionDe(ContratsData.region)
	local taille = (region.maxLevel - region.minLevel + 1) / ContratsData.paliers
	local bas = region.minLevel + math.floor((palier - 1) * taille)
	local haut = region.minLevel + math.floor(palier * taille) - 1
	return bas, haut
end

function Contrats.palierDe(niveau: number): number
	for palier = ContratsData.paliers, 2, -1 do
		local bas = bande(palier)
		if niveau >= bas then
			return palier
		end
	end
	return 1
end

function Contrats.dansHeures(heure: number, fenetre: { number }?): boolean
	if fenetre == nil then
		return true
	end
	local debut, fin = fenetre[1], fenetre[2]
	if debut <= fin then
		return heure >= debut and heure < fin
	end
	return heure >= debut or heure < fin
end

local function vitAux(plages: { any }, fenetre: { number }?): boolean
	if fenetre == nil then
		return true
	end
	for heure = 0, 23 do
		if Contrats.dansHeures(heure, fenetre) then
			for _, plage in plages do
				if Contrats.dansHeures(heure, plage) then
					return true
				end
			end
		end
	end
	return false
end

-- Suite pseudo-aléatoire reproductible (Lehmer) : le tableau ne dépend que de sa graine.
local function tirage(graine: number): (number, number) -> number
	local etat = graine % 2147483646 + 1
	local function avancer()
		etat = (etat * 48271) % 2147483647
	end
	for _ = 1, 8 do
		avancer()
	end
	return function(min: number, max: number): number
		avancer()
		return min + etat % (max - min + 1)
	end
end

local function especes(palier: number, heures: { number }?): { string }
	local bas, haut = bande(palier)
	local liste = {}
	local region = (ReperesMonstresData.regions :: any)[ContratsData.region]
	for _, id in region.especes do
		local espece = (ReperesMonstresData.especes :: any)[id]
		if
			espece ~= nil
			and espece.niveaux[1] <= haut
			and espece.niveaux[2] >= bas
			and vitAux(espece.heures, heures)
		then
			table.insert(liste, id)
		end
	end
	return liste
end

local sortiesParRecette: { [string]: string } = {}
for _, recette in CraftRecipeData.recipes do
	sortiesParRecette[recette.id] = recette.output.id
end

local function lots(vie: string, palier: number, permis: { string }?): { ContratsData.Lot }
	local source = if vie == "recolte" then ContratsData.recolte else ContratsData.artisanat
	local liste = {}
	for _, lot in (source[ContratsData.region] or {}) :: { ContratsData.Lot } do
		if
			(lot.palierMin == nil or palier >= lot.palierMin)
			and (permis == nil or table.find(permis, lot.id) ~= nil)
		then
			table.insert(liste, lot)
		end
	end
	return liste
end

local function lieux(): { string }
	local liste = {}
	for _, ville in RegionMap.towns do
		if ville.region == ContratsData.region and not ContratsData.lieuxReserves[ville.id] then
			table.insert(liste, ville.id)
		end
	end
	for _, lieu in RegionMap.places do
		if
			lieu.region == ContratsData.region
			and not ContratsData.lieuxReserves[lieu.id]
			and not ContratsData.genresReserves[lieu.kind]
		then
			table.insert(liste, lieu.id)
		end
	end
	return liste
end

-- Lieux que les contrats peuvent demander : { id, x, z, radius }, à faire suivre par le serveur.
function Contrats.reperes(): { { id: string, x: number, z: number, radius: number } }
	local liste = {}
	local permis = lieux()
	for _, source in { RegionMap.towns :: { any }, RegionMap.places :: { any } } do
		for _, lieu in source do
			if table.find(permis, lieu.id) ~= nil then
				table.insert(liste, {
					id = lieu.id,
					x = lieu.x,
					z = lieu.z,
					radius = lieu.radius or ContratsData.visite.rayon,
				})
			end
		end
	end
	return liste
end

-- Complète un contrat avec sa cible selon sa vie ; faux si les données n'offrent rien pour cette situation.
local function viser(
	contrat: Contrat,
	texte: ContratsData.Texte,
	hasard: (number, number) -> number,
	prises: { [string]: boolean }
): boolean
	local quantites = ContratsData.quantites
	if contrat.vie == "exploration" then
		local libres = lieux()
		local choisis = {}
		while #choisis < (texte.lieux or 1) and #libres > 0 do
			table.insert(choisis, table.remove(libres, hasard(1, #libres)) :: string)
		end
		contrat.lieux = choisis
		contrat.quantite = #choisis
		return #choisis == (texte.lieux or 1)
	end
	local candidats: { any } = if contrat.vie == "chasse"
		then especes(contrat.palier, texte.heures)
		else lots(contrat.vie, contrat.palier, texte.lots)
	for index = #candidats, 1, -1 do
		local id = if contrat.vie == "chasse" then candidats[index] else candidats[index].id
		if prises[id] then
			table.remove(candidats, index)
		end
	end
	if #candidats == 0 then
		return false
	end
	local choix = candidats[hasard(1, #candidats)]
	if contrat.vie == "chasse" then
		contrat.cible = choix
		contrat.quantite = math.max(1, math.floor(contrat.minutes * quantites.monstre + 0.5))
	else
		contrat.cible = choix.id
		local accepte: { [string]: boolean } = {}
		if contrat.vie == "recolte" then
			for _, materiau in choix.materiaux do
				accepte[materiau] = true
			end
			contrat.quantite = math.max(
				1,
				math.floor(
					contrat.minutes * quantites.recolte * ContratsData.gestes.unitesParGeste + 0.5
				)
			)
		else
			for _, recette in choix.recettes do
				local sortie = sortiesParRecette[recette]
				if sortie ~= nil then
					accepte[sortie] = true
				end
			end
			contrat.quantite = math.max(1, math.floor(contrat.minutes * quantites.artisanat + 0.5))
		end
		contrat.accepte = accepte
		if next(accepte) == nil then
			return false
		end
	end
	prises[contrat.cible :: string] = true
	return true
end

local function contratsDe(jour: number, palier: number, vieIndex: number): { Contrat }
	local vie = ContratsData.vies[vieIndex]
	local hasard = tirage(jour * 1000 + palier * 100 + vieIndex * 10)
	local textes = table.clone(ContratsData.textes[vie])
	local prises: { [string]: boolean } = {}
	local bas, haut = bande(palier)
	local liste: { Contrat } = {}
	while #liste < ContratsData.fentes and #textes > 0 do
		local texte = table.remove(textes, hasard(1, #textes)) :: ContratsData.Texte
		local fente = #liste + 1
		local contrat: Contrat = {
			id = `{jour}.{palier}{vieIndex}{fente}`,
			code = `{palier}{(vieIndex - 1) * ContratsData.fentes + fente - 1}`,
			jour = jour,
			palier = palier,
			rangRequis = ContratsData.rangParPalier[palier],
			vie = vie,
			texte = texte.id,
			role = ContratsData.roles[hasard(1, #ContratsData.roles)],
			niveau = (bas + haut) // 2,
			minutes = hasard(ContratsData.minutes.min, ContratsData.minutes.max),
			quantite = 0,
			heures = texte.heures,
			debout = texte.debout,
		}
		if viser(contrat, texte, hasard, prises) then
			table.insert(liste, contrat)
		end
	end
	return liste
end

function Contrats.tableau(jour: number, palier: number): { Contrat }
	local liste = {}
	for vieIndex in ContratsData.vies do
		for _, contrat in contratsDe(jour, palier, vieIndex) do
			table.insert(liste, contrat)
		end
	end
	return liste
end

-- Contrat désigné par un identifiant, ou nil : tout texte venu du client passe par ici.
function Contrats.trouver(id: any): Contrat?
	if type(id) ~= "string" or #id > 16 then
		return nil
	end
	local jour, palier, vie = string.match(id, "^(%d+)%.(%d)(%d)%d$")
	local j, p, v = tonumber(jour), tonumber(palier), tonumber(vie)
	if j == nil or p == nil or v == nil or p < 1 or p > ContratsData.paliers then
		return nil
	end
	if ContratsData.vies[v] == nil then
		return nil
	end
	for _, contrat in contratsDe(j, p, v) do
		if contrat.id == id then
			return contrat
		end
	end
	return nil
end

local function indexEnCours(carnet: Rangs.Carnet, id: string): number?
	for index, un in carnet.enCours do
		if un.id == id then
			return index
		end
	end
	return nil
end

-- Passe au jour : les contrats périmés ou devenus illisibles (données changées) quittent le carnet.
function Contrats.auJour(carnet: Rangs.Carnet, jour: number)
	Rangs.auJour(carnet, jour)
	for index = #carnet.enCours, 1, -1 do
		local contrat = Contrats.trouver(carnet.enCours[index].id)
		if contrat == nil or carnet.jour - contrat.jour >= ContratsData.joursPourFinir then
			table.remove(carnet.enCours, index)
		end
	end
end

function Contrats.prendre(
	carnet: Rangs.Carnet,
	id: any,
	niveau: number,
	maintenant: number
): (boolean, string?)
	if carnet.rang == 0 then
		return false, "pas_inscrit"
	end
	local contrat = Contrats.trouver(id)
	if contrat == nil or contrat.jour ~= carnet.jour then
		return false, "inconnu"
	elseif contrat.palier > Contrats.palierDe(niveau) then
		return false, "niveau"
	elseif carnet.rang < contrat.rangRequis then
		return false, "rang"
	elseif indexEnCours(carnet, contrat.id) ~= nil then
		return false, "deja_pris"
	elseif table.find(carnet.rendus, contrat.code) ~= nil then
		return false, "deja_rendu"
	elseif #carnet.enCours >= Rangs.actifsMax then
		return false, "trop"
	elseif #carnet.rendus + #carnet.enCours >= Rangs.rendusMax then
		return false, "quota"
	end
	table.insert(carnet.enCours, { id = contrat.id, fait = 0, pris = maintenant })
	return true, nil
end

function Contrats.abandonner(carnet: Rangs.Carnet, id: any): (boolean, string?)
	local index = if type(id) == "string" then indexEnCours(carnet, id) else nil
	if index == nil then
		return false, "pas_pris"
	end
	table.remove(carnet.enCours, index)
	return true, nil
end

local function bits(valeur: number): number
	local n = 0
	while valeur > 0 do
		n += valeur % 2
		valeur //= 2
	end
	return n
end

-- Avancée affichée : pour l'exploration, `fait` porte un bit par lieu vu.
function Contrats.compte(contrat: Contrat, fait: number): number
	return math.min(contrat.quantite, if contrat.vie == "exploration" then bits(fait) else fait)
end

function Contrats.pret(contrat: Contrat, fait: number): boolean
	return Contrats.compte(contrat, fait) >= contrat.quantite
end

local function avance(
	contrat: Contrat,
	fait: number,
	nom: string,
	charge: any,
	heure: number
): number
	if nom == "kill" and contrat.vie == "chasse" then
		local espece = charge.species or charge.target
		if espece == contrat.cible and Contrats.dansHeures(heure, contrat.heures) then
			return math.min(contrat.quantite, fait + 1)
		end
	elseif
		(nom == "gather" and contrat.vie == "recolte")
		or (nom == "craft" and contrat.vie == "artisanat")
	then
		local n = charge.amount
		if type(n) == "number" and n >= 1 and (contrat.accepte :: any)[charge.target] then
			return math.min(contrat.quantite, fait + math.floor(n))
		end
	elseif nom == "reach" and contrat.vie == "exploration" then
		local index = table.find(contrat.lieux :: { string }, charge.target)
		if index ~= nil and Contrats.dansHeures(heure, contrat.heures) then
			local bit = 2 ^ (index - 1)
			if (fait // bit) % 2 == 0 then
				return fait + bit
			end
		end
	end
	return fait
end

-- Un fait de jeu venu du serveur (noms de GameEventMap). Vrai si un contrat a avancé.
function Contrats.fait(carnet: Rangs.Carnet, nom: string, charge: any, heure: number): boolean
	if type(charge) ~= "table" then
		return false
	end
	local change = false
	for _, un in carnet.enCours do
		local contrat = Contrats.trouver(un.id)
		if contrat ~= nil then
			local suite = avance(contrat, un.fait, nom, charge, heure)
			change = change or suite ~= un.fait
			un.fait = suite
		end
	end
	return change
end

-- Tomber efface l'avancée des contrats « debout ».
function Contrats.tombe(carnet: Rangs.Carnet): boolean
	local change = false
	for _, un in carnet.enCours do
		local contrat = Contrats.trouver(un.id)
		if contrat ~= nil and contrat.debout and un.fait > 0 then
			un.fait = 0
			change = true
		end
	end
	return change
end

-- Minutes que le contrat paie : sa durée moins ce que l'activité paie déjà elle-même.
function Contrats.minutesPayees(contrat: Contrat): number
	local gestes = ContratsData.gestes
	local deja = 0
	if contrat.vie == "chasse" then
		deja = contrat.quantite * gestes.monstre
	elseif contrat.vie == "recolte" then
		deja = contrat.quantite / gestes.unitesParGeste * gestes.recolte
	elseif contrat.vie == "artisanat" then
		deja = contrat.quantite * gestes.artisanat
	end
	return math.max(1, contrat.minutes - deja)
end

function Contrats.prime(contrat: Contrat, minutes: number): (number, number)
	local xp = math.floor(progression.xpPerMinute(contrat.niveau) * minutes + 0.5)
	local ecus =
		math.floor(stats.hourlyIncome(contrat.niveau) / 60 * minutes * ContratsData.partEcus + 0.5)
	return xp, ecus
end

export type Paie = { xp: number, ecus: number, merites: number }

-- Remise : retire le contrat du carnet, le note rendu et dit ce qui est dû. Une seule fois par contrat.
function Contrats.rendre(
	carnet: Rangs.Carnet,
	id: any,
	maintenant: number
): (boolean, string?, Paie?)
	local index = if type(id) == "string" then indexEnCours(carnet, id) else nil
	if index == nil then
		return false, "pas_pris", nil
	end
	local un = carnet.enCours[index]
	local contrat = Contrats.trouver(un.id)
	if contrat == nil then
		return false, "inconnu", nil
	elseif not Contrats.pret(contrat, un.fait) then
		return false, "pas_fini", nil
	end
	table.remove(carnet.enCours, index)
	-- Un contrat de la veille n'est plus au tableau : inutile de le noter.
	if contrat.jour == carnet.jour then
		table.insert(carnet.rendus, contrat.code)
	end
	local ecoule = math.max(0, maintenant - math.max(un.pris, carnet.payeJusqua))
	local minutes = math.min(Contrats.minutesPayees(contrat), ecoule / 60 * ContratsData.rythmeMax)
	carnet.payeJusqua = math.max(carnet.payeJusqua, maintenant)
	local merites = contrat.minutes // 5
	carnet.merites += merites
	carnet.vies[contrat.vie] = (carnet.vies[contrat.vie] or 0) + 1
	local xp, ecus = Contrats.prime(contrat, minutes)
	return true, nil, { xp = xp, ecus = ecus, merites = merites }
end

return Contrats
