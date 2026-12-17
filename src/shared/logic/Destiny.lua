--!strict
-- Règles pures du panneau du destin : niveau d'une branche selon son XP, bonus cumulés.

local Destiny = {}

type Data = {
	maxLevel: number,
	xpBase: number,
	xpExponent: number,
	bonusCap: number,
	tracks: {
		{
			id: string,
			group: string,
			angle: number,
			ring: number,
			bonus: string,
			perLevel: number,
			category: string?,
		}
	},
}

function Destiny.new(data: Data)
	local self = {}
	local byId = {}
	for _, track in data.tracks do
		byId[track.id] = track
	end

	function self.has(trackId: string): boolean
		return byId[trackId] ~= nil
	end

	-- XP nécessaire pour passer du niveau `level` au suivant.
	function self.xpForNext(level: number): number
		return math.floor(data.xpBase * level ^ data.xpExponent)
	end

	-- Niveau, XP dans le niveau et XP requise, à partir de l'XP totale de la branche.
	function self.levelOf(totalXp: number): (number, number, number)
		local level, left = 0, math.max(0, totalXp)
		while level < data.maxLevel do
			local need = self.xpForNext(level + 1)
			if left < need then
				return level, left, need
			end
			left -= need
			level += 1
		end
		return level, 0, 0
	end

	-- Ajoute de l'XP à une branche ; renvoie le nombre de niveaux gagnés.
	function self.add(store: { [string]: number }, trackId: string, amount: number): number
		if byId[trackId] == nil or amount <= 0 then
			return 0
		end
		local before = self.levelOf(store[trackId] or 0)
		store[trackId] = (store[trackId] or 0) + math.floor(amount)
		return (self.levelOf(store[trackId])) - before
	end

	-- Bonus total d'un type (degats, defense, xp, ecus), plafonné.
	-- Sans `category` : branches générales ; avec : seulement les branches de cette catégorie d'arme.
	function self.bonus(store: { [string]: number }?, kind: string, category: string?): number
		if store == nil then
			return 0
		end
		local total = 0
		for _, track in data.tracks do
			if track.bonus == kind and track.category == category then
				total += (self.levelOf(store[track.id] or 0)) * track.perLevel
			end
		end
		return math.min(total, data.bonusCap)
	end

	return self
end

return Destiny
