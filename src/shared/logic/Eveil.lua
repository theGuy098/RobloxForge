--!strict
-- Éveil : logique pure sur le champ facultatif `data.eveil = { essais = { [épreuve] = { kills, clears } },
-- voies = { [épreuve] = voie } }`. Le serveur seul compte et décide ; le choix d'une voie ne se reprend pas.

local function sibling(folder: string, name: string): any
	return (require :: any)(
		if game ~= nil
			then game:GetService("ReplicatedStorage")
				:WaitForChild("Shared")
				:WaitForChild(folder)
				:WaitForChild(name)
			else `../{folder}/{name}`
	)
end
local Data = sibling("data", "EveilData")

local Eveil = {}

local byFamily: { [string]: any } = {}
local byId: { [string]: any } = {}
for _, trial in Data.trials do
	byId[trial.id] = trial
	for _, family in trial.families do
		byFamily[family] = trial
	end
end

function Eveil.trialOf(family: string?): any
	return if family then byFamily[family] else nil
end

function Eveil.voie(id: string?): any
	for _, voie in Data.voies do
		if voie.id == id then
			return voie
		end
	end
	return nil
end

-- Lecture seule : ne crée jamais le champ.
function Eveil.progress(data: any, id: string): (number, number)
	local entry = data.eveil and data.eveil.essais and data.eveil.essais[id]
	if entry == nil then
		return 0, 0
	end
	return entry.kills or 0, entry.clears or 0
end

function Eveil.chosen(data: any, id: string): string?
	return data.eveil and data.eveil.voies and data.eveil.voies[id]
end

function Eveil.complete(data: any, id: string): boolean
	local trial = byId[id]
	if trial == nil then
		return false
	end
	local kills, clears = Eveil.progress(data, id)
	return kills >= trial.kills and clears >= trial.clears
end

-- Ajoute un fait à l'épreuve de la famille tenue. Renvoie l'épreuve qui vient d'être réussie, ou nil.
local function add(data: any, family: string?, field: "kills" | "clears"): (string?, boolean)
	local trial = Eveil.trialOf(family)
	if trial == nil or data.level < Data.level then
		return nil, false
	end
	local id = trial.id
	local kills, clears = Eveil.progress(data, id)
	local current = if field == "kills" then kills else clears
	if current >= trial[field] then
		return nil, false
	end
	local state = data.eveil or {}
	data.eveil = state
	state.essais = state.essais or {}
	local entry = state.essais[id] or { kills = 0, clears = 0 }
	state.essais[id] = entry
	entry[field] = current + 1
	return if Eveil.complete(data, id) then id else nil, true
end

function Eveil.kill(data: any, family: string?, monsterLevel: number): (string?, boolean)
	if monsterLevel < Data.monsterLevel then
		return nil, false
	end
	return add(data, family, "kills")
end

-- Victoire d'un donjon de haut niveau (le serveur a déjà vérifié son niveau).
function Eveil.clear(data: any, family: string?): (string?, boolean)
	return add(data, family, "clears")
end

-- Renvoie nil si la voie est prise, sinon la raison du refus.
function Eveil.choose(data: any, id: string, voie: string): string?
	if byId[id] == nil or Eveil.voie(voie) == nil then
		return "inconnu"
	end
	if not Eveil.complete(data, id) then
		return "pas_fini"
	end
	if Eveil.chosen(data, id) ~= nil then
		return "deja_choisi"
	end
	data.eveil.voies = data.eveil.voies or {}
	data.eveil.voies[id] = voie
	return nil
end

-- (dégâts en plus, coups reçus en moins) avec cette famille en main. (0, 0) sans éveil.
function Eveil.bonus(data: any, family: string?): (number, number)
	local trial = Eveil.trialOf(family)
	local voie = trial and Eveil.voie(Eveil.chosen(data, trial.id))
	if voie == nil then
		return 0, 0
	end
	return voie.degats, voie.garde
end

return Eveil
