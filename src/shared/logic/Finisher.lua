--!strict
-- Règles pures des finitions : choix équipé, déclenchement et portée de diffusion. Aucun appel Roblox.

export type Entry = { id: string, name: string, rarity: string, duration: number }

export type Data = {
	list: { Entry },
	default: string,
	rules: { monsterOneIn: number, cooldownSeconds: number, broadcastRadius: number },
}

export type Kill = {
	-- "monster" ou "player".
	victim: string,
	boss: boolean,
	-- Tirage uniforme dans [0, 1[.
	roll: number,
	-- Secondes depuis la dernière finition automatique de ce joueur.
	sinceLast: number,
}

local Finisher = {}

function Finisher.new(data: Data)
	local byId: { [string]: Entry } = {}
	for _, entry in data.list do
		byId[entry.id] = entry
	end

	local api = {}

	function api.get(id: any): Entry?
		if type(id) ~= "string" then
			return nil
		end
		return byId[id]
	end

	-- Finition à jouer pour un choix quelconque : celle par défaut si le choix est inconnu.
	function api.resolve(id: any): Entry
		return api.get(id) or byId[data.default]
	end

	function api.triggers(kill: Kill): boolean
		if kill.victim == "player" or kill.boss then
			return true
		end
		if kill.sinceLast < data.rules.cooldownSeconds then
			return false
		end
		return kill.roll < 1 / data.rules.monsterOneIn
	end

	function api.hears(distance: number): boolean
		return distance <= data.rules.broadcastRadius
	end

	return api
end

-- Avancement d'une étape qui va de `from` à `to` secondes, borné entre 0 et 1.
function Finisher.phase(t: number, from: number, to: number): number
	if to <= from then
		return if t >= to then 1 else 0
	end
	return math.clamp((t - from) / (to - from), 0, 1)
end

return Finisher
