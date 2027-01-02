--!strict
-- Maîtrise d'arme : logique pure sur `data.maitriseArmes = { [famille] = { level, xp, trainee? } }`, champ facultatif.
-- La progression est celle de logic/Mastery (jusque-là utilisée par aucun service).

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
local Data = sibling("data", "MaitriseArmesData")
local Mastery = sibling("logic", "Mastery")

export type Entry = { level: number, xp: number, trainee: string? }

local MaitriseArmes = {}

local families: { [string]: boolean } = {}
for _, id in Data.order do
	families[id] = true
end

function MaitriseArmes.entry(data: any, family: string): Entry
	local all = data.maitriseArmes
	local found = type(all) == "table" and all[family]
	return found or { level = 1, xp = 0 }
end

-- Expérience d'un monstre abattu : rien s'il est trop faible pour le joueur.
function MaitriseArmes.gain(playerLevel: number, monsterLevel: number): number
	if playerLevel - monsterLevel > Mastery.TRIVIAL_GAP then
		return 0
	end
	return Mastery.gain(playerLevel, Data.xpPerKill, monsterLevel, 1)
end

-- Compte un monstre abattu avec cette famille. Renvoie (expérience gagnée, niveaux gagnés).
function MaitriseArmes.kill(data: any, family: string, monsterLevel: number): (number, number)
	if not families[family] then
		return 0, 0
	end
	local amount = MaitriseArmes.gain(data.level, monsterLevel)
	local current = MaitriseArmes.entry(data, family)
	if amount <= 0 or current.level >= Mastery.MAX_LEVEL then
		return 0, 0
	end
	local level, xp, gained = Mastery.advance(current.level, current.xp, amount)
	if data.maitriseArmes == nil then
		data.maitriseArmes = {}
	end
	data.maitriseArmes[family] = { level = level, xp = math.floor(xp), trainee = current.trainee }
	return amount, gained
end

function MaitriseArmes.title(level: number): string
	local best = Data.titles[1].id
	for _, title in Data.titles do
		if level >= title.level then
			best = title.id
		end
	end
	return best
end

function MaitriseArmes.damageBonus(level: number): number
	return math.floor(math.min(level, Mastery.MAX_LEVEL) / Data.damageStep) * Data.damagePerStep
end

function MaitriseArmes.trailOf(id: string?): any
	for _, trail in Data.trails do
		if trail.id == id then
			return trail
		end
	end
	return nil
end

-- Choisit la traînée d'une famille. Renvoie la raison du refus.
function MaitriseArmes.choose(data: any, family: string, id: string): string?
	local trail = MaitriseArmes.trailOf(id)
	if not families[family] or trail == nil then
		return "inconnue"
	end
	local current = MaitriseArmes.entry(data, family)
	if current.level < trail.level then
		return "niveau"
	end
	if data.maitriseArmes == nil then
		data.maitriseArmes = {}
	end
	data.maitriseArmes[family] = {
		level = current.level,
		xp = current.xp,
		trainee = if id == "origine" then nil else id,
	}
	return nil
end

function MaitriseArmes.best(data: any): number
	local best = 1
	for _, family in Data.order do
		best = math.max(best, MaitriseArmes.entry(data, family).level)
	end
	return best
end

return MaitriseArmes
