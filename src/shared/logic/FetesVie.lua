--!strict
-- Règles des moments communs, des tenues et de la remise du marchand. Logique pure. La garde-robe est dans
-- `profile.fetes.garde` ({ possede = { [tenue] = true }, porte = tenue?, moments = { [fête] = jour } }).

local shared = game ~= nil
local Data = (require :: any)(
	if shared then script.Parent.Parent.data.FetesVieData else "../data/FetesVieData"
)
local SeasonEvents = (require :: any)(
	if shared then script.Parent.SeasonEvents else "./SeasonEvents"
)

local FetesVie = {}

-- La garde-robe du profil, créée au besoin ; nil si le champ est abîmé (rien n'est alors écrit ni donné).
function FetesVie.garde(profile: any): any
	if profile.fetes == nil then
		profile.fetes = {}
	end
	if type(profile.fetes) ~= "table" then
		return nil
	end
	local garde = profile.fetes.garde
	if garde == nil then
		garde = { possede = {}, moments = {} }
		profile.fetes.garde = garde
	end
	if
		type(garde) ~= "table"
		or type(garde.possede) ~= "table"
		or type(garde.moments) ~= "table"
	then
		return nil
	end
	return garde
end

-- Lecture sans rien créer.
function FetesVie.lire(profile: any): ({ [string]: any }, string?)
	local fetes = profile.fetes
	local garde = if type(fetes) == "table" then fetes.garde else nil
	if type(garde) ~= "table" or type(garde.possede) ~= "table" then
		return {}, nil
	end
	return garde.possede, if type(garde.porte) == "string" then garde.porte else nil
end

function FetesVie.tenue(id: string): any
	for _, tenue in Data.tenues do
		if tenue.id == id then
			return tenue
		end
	end
	return nil
end

-- La tenue offerte à qui finit toutes les activités d'une fête.
function FetesVie.offrir(profile: any, feteId: string): string?
	local garde = FetesVie.garde(profile)
	if garde == nil then
		return nil
	end
	for _, tenue in Data.tenues do
		if tenue.fete == feteId and tenue.prix == nil and not garde.possede[tenue.id] then
			garde.possede[tenue.id] = true
			return tenue.id
		end
	end
	return nil
end

function FetesVie.enCours(feteId: string, now: number): boolean
	for _, event in SeasonEvents.active(now) do
		if event.id == feteId then
			return true
		end
	end
	return false
end

-- Achat : rend le prix à prélever, ou le refus. Le profil n'est noté qu'en cas de succès.
function FetesVie.acheter(profile: any, id: string, now: number, ecus: number): (number?, string?)
	local tenue = FetesVie.tenue(id)
	if tenue == nil or tenue.prix == nil or not FetesVie.enCours(tenue.fete, now) then
		return nil, "pas_en_vente"
	end
	local garde = FetesVie.garde(profile)
	if garde == nil then
		return nil, "pas_en_vente"
	end
	if garde.possede[id] then
		return nil, "deja"
	end
	local prix = FetesVie.prix(tenue.prix, now)
	if ecus < prix then
		return nil, "ecus"
	end
	garde.possede[id] = true
	return prix, nil
end

-- Remise sur les prix pendant les fêtes (bonus « price » de SeasonEventData).
function FetesVie.prix(prix: number, now: number): number
	return math.ceil(prix * (1 - SeasonEvents.combinedBonus(now).price) - 1e-9)
end

-- `id` nil : ne plus rien porter.
function FetesVie.porter(profile: any, id: string?): boolean
	local garde = FetesVie.garde(profile)
	if garde == nil or (id ~= nil and not garde.possede[id]) then
		return false
	end
	garde.porte = id
	return true
end

-- Début (secondes Unix) du moment commun en cours pour cette fête, ou nil.
function FetesVie.moment(feteId: string, now: number): number?
	local fiche = Data.fetes[feteId]
	if fiche == nil or not FetesVie.enCours(feteId, now) then
		return nil
	end
	local jour = math.floor(now / 86400) * 86400
	for _, heure in fiche.moment.heures do
		local debut = jour + heure * 3600
		if now >= debut and now < debut + Data.momentDuree then
			return debut
		end
	end
	return nil
end

-- Écus du moment, une fois par fête et par jour.
function FetesVie.reussir(profile: any, feteId: string, now: number): number?
	local garde = FetesVie.garde(profile)
	local jour = math.floor(now / 86400)
	if garde == nil or garde.moments[feteId] == jour then
		return nil
	end
	garde.moments[feteId] = jour
	return Data.momentEcus
end

return FetesVie
