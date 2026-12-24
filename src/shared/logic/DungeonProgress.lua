--!strict
-- Ce qu'un joueur a fait dans les donjons, rangé dans `storyFlags` (profil v11), et les règles d'entrée. Logique pure.
-- Un drapeau par donjon : `donjon_<id>` = « victoires,rang de la meilleure difficulté,dernier butin de boss ».
-- Aucun champ nouveau dans le profil ; un drapeau absent ou abîmé vaut « jamais venu ».

local function shared(group: string, name: string): any
	return (require :: any)(
		if game ~= nil
			then game:GetService("ReplicatedStorage")
				:WaitForChild("Shared")
				:WaitForChild(group)
				:WaitForChild(name)
			else if group == "logic" then `./{name}` else `../{group}/{name}`
	)
end
local DataSchema = shared("logic", "DataSchema")
local Reglages = (require :: any)(
	if game ~= nil
		then game:GetService("ReplicatedStorage")
			:WaitForChild("Shared")
			:WaitForChild("data")
			:WaitForChild("donjons")
			:WaitForChild("Reglages")
		else "../data/donjons/Reglages"
)

export type Progress = { wins: number, best: number, lastBossAt: number }

local DungeonProgress = {}

local MAX_WINS = 9999
-- Marge au-delà de laquelle une date dans le futur est jugée abîmée.
local CLOCK_MARGIN = 86400

local function flagOf(dungeonId: string): string
	return `donjon_{dungeonId}`
end

function DungeonProgress.read(data: any, dungeonId: string): Progress
	local flags = if type(data) == "table" and type(data.storyFlags) == "table"
		then data.storyFlags
		else {}
	local text = flags[flagOf(dungeonId)]
	local wins, best, at = nil, nil, nil
	if type(text) == "string" then
		wins, best, at = string.match(text, "^(%d+),(%d+),(%d+)$")
	end
	return {
		wins = math.min(tonumber(wins) or 0, MAX_WINS),
		best = math.min(tonumber(best) or 0, #Reglages.difficultyOrder),
		lastBossAt = tonumber(at) or 0,
	}
end

local function setFlag(data: any, key: string, value: string): boolean
	if type(data) ~= "table" then
		return false
	end
	local flags = data.storyFlags or {}
	if flags[key] == nil then
		local count = 0
		for _ in flags do
			count += 1
		end
		if count >= DataSchema.LIMITS.storyFlags then
			return false
		end
	end
	flags[key] = value
	data.storyFlags = flags
	return true
end

-- Le butin du boss est-il disponible ? Le reste de la récompense ne dépend pas de ce délai.
function DungeonProgress.bossReady(progress: Progress, delaySeconds: number, wall: number): boolean
	return progress.lastBossAt == 0
		or wall - progress.lastBossAt >= delaySeconds
		or progress.lastBossAt > wall + CLOCK_MARGIN
end

-- Récompense finale au moment de payer. La partie a jugé le délai du boss à l'entrée ; le joueur a pu toucher ce butin
-- dans une autre partie depuis (sortie puis retour, part gardée). Le profil tranche ici, juste avant le versement.
function DungeonProgress.atPayment(
	data: any,
	dungeonId: string,
	reward: any,
	delaySeconds: number,
	wall: number
): any
	if
		not reward.bossLoot
		or DungeonProgress.bossReady(DungeonProgress.read(data, dungeonId), delaySeconds, wall)
	then
		return reward
	end
	local late = table.clone(reward)
	late.bossLoot = false
	late.materials = {}
	return late
end

function DungeonProgress.recordWin(
	data: any,
	dungeonId: string,
	difficulty: string,
	tookBossLoot: boolean,
	wall: number
): boolean
	local progress = DungeonProgress.read(data, dungeonId)
	local rank = table.find(Reglages.difficultyOrder, difficulty) or 0
	local at = if tookBossLoot then math.floor(wall) else progress.lastBossAt
	return setFlag(
		data,
		flagOf(dungeonId),
		`{math.min(progress.wins + 1, MAX_WINS)},{math.max(progress.best, rank)},{at}`
	)
end

-- Peut-il ouvrir ou rejoindre cette difficulté ? Rejoindre un ami en Histoire est toujours permis.
function DungeonProgress.canEnter(data: any, def: any, difficulty: string): (boolean, string?)
	local rules = Reglages.difficulties[difficulty]
	if rules == nil then
		return false, "difficulte_inconnue"
	end
	if type(data) ~= "table" or type(data.level) ~= "number" then
		return false, "profil_absent"
	end
	local needed = rules.needs
	if needed ~= nil then
		local rank = table.find(Reglages.difficultyOrder, needed) or 0
		if DungeonProgress.read(data, def.id).best < rank then
			return false, "difficulte_fermee"
		end
	end
	return true, nil
end

function DungeonProgress.choice(data: any, flag: string): string?
	local flags = if type(data) == "table" and type(data.storyFlags) == "table"
		then data.storyFlags
		else {}
	local value = flags[flag]
	return if type(value) == "string" and value ~= "" then value else nil
end

-- Écrit un choix d'histoire. Un choix fait ne change plus jamais. Renvoie vrai s'il est écrit (ou l'était déjà).
function DungeonProgress.choose(
	data: any,
	flag: string,
	value: string,
	values: { string }
): (boolean, string?)
	if table.find(values, value) == nil then
		return false, "choix_inconnu"
	end
	local current = DungeonProgress.choice(data, flag)
	if current ~= nil then
		return current == value, if current == value then nil else "deja_choisi"
	end
	if not setFlag(data, flag, value) then
		return false, "profil_plein"
	end
	return true, nil
end

return DungeonProgress
