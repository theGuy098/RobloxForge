--!strict
-- Carnet de la Tour d'un joueur : inscription, rang, mérites, contrats du jour, rumeurs. Logique pure.
-- Rangé dans `storyFlags` (profil v11, 100 drapeaux de 32 caractères), sans champ nouveau, comme DungeonProgress :
--   tour_rang    « rang,mérites,date du dernier paiement »
--   tour_vies    « chasse,escorte,récolte,artisanat,exploration » (contrats rendus)
--   tour_jour    « jour:codes des contrats rendus:entraides »
--   tour_c1 à 3  contrats en cours « id|fait|date de prise »
--   tour_rumeurs « jour,entendues,éclaircies » (deux nombres en hexadécimal, un bit par rumeur)
-- Un drapeau absent vaut « jamais venu ». Un drapeau abîmé ne donne jamais un gain : il se lit comme zéro.

local DataSchema = require("./DataSchema")
local RangsData = require("../data/RangsData")

export type EnCours = { id: string, fait: number, pris: number }
export type Rumeurs = { jour: number, entendues: number, trouvees: number }
export type Carnet = {
	rang: number, -- 0 : pas inscrit
	merites: number,
	payeJusqua: number, -- le temps déjà payé, en secondes d'horloge
	vies: { [string]: number },
	jour: number,
	rendus: { string },
	entraides: number,
	enCours: { EnCours },
	rumeurs: Rumeurs,
}

local Rangs = {}

Rangs.vies = { "chasse", "escorte", "recolte", "artisanat", "exploration" }
Rangs.actifsMax = 3
-- Codes de deux caractères : douze tiennent dans un drapeau, avec le jour et les entraides.
Rangs.rendusMax = 10

local MERITES_MAX = 99999
local VIE_MAX = 9999
local BITS_MAX = 0xFFFFFFF

local function drapeaux(data: any): { [string]: any }
	return if type(data) == "table" and type(data.storyFlags) == "table"
		then data.storyFlags
		else {}
end

local function entier(text: string?, max: number): number
	local value = tonumber(text or "")
	if value == nil or value ~= value or value < 0 then
		return 0
	end
	return math.min(math.floor(value), max)
end

local function texte(value: any): string
	return if type(value) == "string" then value else ""
end

function Rangs.lire(data: any): Carnet
	local flags = drapeaux(data)
	local rang, merites, paye = string.match(texte(flags.tour_rang), "^(%d+),(%d+),(%d+)$")
	local vies: { [string]: number } = {}
	local parts = string.split(texte(flags.tour_vies), ",")
	for index, vie in Rangs.vies do
		vies[vie] = entier(parts[index], VIE_MAX)
	end
	local jour, codes, aides = string.match(texte(flags.tour_jour), "^(%d+):(%w*):(%d+)$")
	local rendus: { string } = {}
	for code in string.gmatch(codes or "", "%w%w") do
		table.insert(rendus, code)
	end
	local enCours: { EnCours } = {}
	for index = 1, Rangs.actifsMax do
		local id, fait, pris =
			string.match(texte(flags[`tour_c{index}`]), "^([%w%.]+)|(%d+)|(%d+)$")
		if id ~= nil then
			table.insert(
				enCours,
				{ id = id, fait = entier(fait, 1e6), pris = entier(pris, 1e11) }
			)
		end
	end
	local rj, re, rt = string.match(texte(flags.tour_rumeurs), "^(%d+),(%x+),(%x+)$")
	return {
		rang = entier(rang, #RangsData.rangs),
		merites = entier(merites, MERITES_MAX),
		payeJusqua = entier(paye, 1e11),
		vies = vies,
		jour = entier(jour, 1e7),
		rendus = rendus,
		entraides = entier(aides, 99),
		enCours = enCours,
		rumeurs = {
			jour = entier(rj, 1e7),
			entendues = math.min(tonumber(re or "0", 16) or 0, BITS_MAX),
			trouvees = math.min(tonumber(rt or "0", 16) or 0, BITS_MAX),
		},
	}
end

-- Écrit tout le carnet, ou rien : faux si le profil n'a plus de place pour un drapeau neuf.
function Rangs.ecrire(data: any, carnet: Carnet): boolean
	if type(data) ~= "table" then
		return false
	end
	local vies = {}
	for _, vie in Rangs.vies do
		table.insert(vies, tostring(math.min(carnet.vies[vie] or 0, VIE_MAX)))
	end
	local valeurs: { [string]: string } = {
		tour_rang = `{carnet.rang},{math.min(carnet.merites, MERITES_MAX)},{math.floor(
			carnet.payeJusqua
		)}`,
		tour_vies = table.concat(vies, ","),
		tour_jour = `{carnet.jour}:{table.concat(carnet.rendus)}:{carnet.entraides}`,
		tour_rumeurs = string.format(
			"%d,%x,%x",
			carnet.rumeurs.jour,
			carnet.rumeurs.entendues,
			carnet.rumeurs.trouvees
		),
	}
	for index = 1, Rangs.actifsMax do
		local un = carnet.enCours[index]
		valeurs[`tour_c{index}`] = if un ~= nil
			then `{un.id}|{math.floor(un.fait)}|{math.floor(un.pris)}`
			else ""
	end
	local flags = data.storyFlags or {}
	local count, neufs = 0, 0
	for _ in flags do
		count += 1
	end
	for key, value in valeurs do
		if #value > DataSchema.LIMITS.flagValue then
			return false
		end
		if flags[key] == nil then
			neufs += 1
		end
	end
	if count + neufs > DataSchema.LIMITS.storyFlags then
		return false
	end
	for key, value in valeurs do
		flags[key] = value
	end
	data.storyFlags = flags
	return true
end

-- Passe au jour donné : la liste des contrats rendus et les entraides repartent de zéro. Un jour plus ancien
-- (horloge reculée) ne remet rien à zéro.
function Rangs.auJour(carnet: Carnet, jour: number)
	if jour > carnet.jour then
		carnet.jour = jour
		carnet.rendus = {}
		carnet.entraides = 0
	end
end

function Rangs.def(rang: number): RangsData.Rang?
	return RangsData.rangs[rang]
end

function Rangs.inscrire(carnet: Carnet): (boolean, string?)
	if carnet.rang > 0 then
		return false, "deja_inscrit"
	end
	carnet.rang = 1
	return true, nil
end

-- Vies où le joueur a assez rendu pour qu'elles comptent.
function Rangs.viesPleines(carnet: Carnet): number
	local count = 0
	for _, vie in Rangs.vies do
		if (carnet.vies[vie] or 0) >= RangsData.contratsParVie then
			count += 1
		end
	end
	return count
end

export type Manque = { merites: number, vies: number, niveau: number }

-- Ce qui manque pour le rang suivant ; nil au dernier rang ou sans inscription.
function Rangs.manque(carnet: Carnet, niveau: number): Manque?
	local suivant = if carnet.rang > 0 then RangsData.rangs[carnet.rang + 1] else nil
	if suivant == nil then
		return nil
	end
	return {
		merites = math.max(0, suivant.merites - carnet.merites),
		vies = math.max(0, suivant.vies - Rangs.viesPleines(carnet)),
		niveau = math.max(0, suivant.niveau - niveau),
	}
end

-- Monte d'un rang, un seul à la fois : chaque rang a sa cérémonie.
function Rangs.monter(carnet: Carnet, niveau: number): (boolean, string?)
	if carnet.rang == 0 then
		return false, "pas_inscrit"
	end
	local manque = Rangs.manque(carnet, niveau)
	if manque == nil then
		return false, "dernier_rang"
	end
	if manque.merites > 0 then
		return false, "merites"
	elseif manque.vies > 0 then
		return false, "vies"
	elseif manque.niveau > 0 then
		return false, "niveau"
	end
	carnet.rang += 1
	return true, nil
end

-- L'étage est-il ouvert à ce rang ? Les étages d'un rang restent ouverts aux rangs suivants.
function Rangs.etageOuvert(rang: number, etage: number): boolean
	for index = 1, math.min(rang, #RangsData.rangs) do
		if table.find(RangsData.rangs[index].etages, etage) ~= nil then
			return true
		end
	end
	return false
end

function Rangs.estNouveau(rang: number, niveau: number): boolean
	return rang == 1 and niveau <= RangsData.entraide.nouveauNiveauMax
end

-- `ancien` peut-il parrainer `nouveau` dans un contrat commun ?
function Rangs.parraine(
	ancien: { rang: number, niveau: number },
	nouveau: { rang: number, niveau: number }
): boolean
	local regle = RangsData.entraide
	return ancien.rang >= regle.ancienRangMin
		and Rangs.estNouveau(nouveau.rang, nouveau.niveau)
		and ancien.niveau >= nouveau.niveau + regle.ecartNiveau
end

return Rangs
