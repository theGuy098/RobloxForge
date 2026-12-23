--!strict
-- Énigmes simples des donjons (logique pure). Trois familles :
--   rythme   : agir sur chaque repère pendant que le lieu « retient » son souffle ; un raté n'efface rien d'autre ;
--   ordre    : toucher les repères dans le bon ordre ; une erreur recommence la suite ;
--   maintien : tenir tous les repères à la fois. Le nombre demandé ne dépasse jamais celui des joueurs présents :
--              seul, on les tient l'un après l'autre.
-- Aucune énigme ne bloque : un indice arrive, puis la porte s'ouvre d'elle-même (Reglages.puzzleRescueSeconds).

export type Def = { kind: string, keys: { string } }
export type State = {
	kind: string,
	keys: { string },
	order: { string },
	done: { [string]: boolean },
	step: number,
	solved: boolean,
	startedAt: number,
	hinted: boolean,
	holders: { [string]: number },
	tries: number,
}

local DungeonPuzzle = {}

DungeonPuzzle.KINDS = { "rythme", "ordre", "maintien" }

function DungeonPuzzle.new(def: Def, rng: () -> number, now: number): State
	local order = table.clone(def.keys)
	for i = #order, 2, -1 do
		local j = math.floor(rng() * i) + 1
		order[i], order[j] = order[j], order[i]
	end
	return {
		kind = def.kind,
		keys = table.clone(def.keys),
		order = order,
		done = {},
		step = 0,
		solved = false,
		startedAt = now,
		hinted = false,
		holders = {},
		tries = 0,
	}
end

local function countDone(state: State): number
	local count = 0
	for _ in state.done do
		count += 1
	end
	return count
end

-- Un joueur agit sur le repère `key`. `phase` : moment du souffle ; `players` : joueurs présents dans la salle.
-- Renvoie "allume", "eteint", "deja", "resolu" ou "inconnu".
function DungeonPuzzle.act(
	state: State,
	userId: number,
	key: string,
	phase: string,
	players: number
): string
	if table.find(state.keys, key) == nil then
		return "inconnu"
	end
	if state.solved or state.done[key] then
		return "deja"
	end
	state.tries += 1
	if state.kind == "rythme" then
		if phase ~= "retient" then
			return "eteint"
		end
		state.done[key] = true
	elseif state.kind == "ordre" then
		if state.order[state.step + 1] ~= key then
			state.step = 0
			table.clear(state.done)
			return "eteint"
		end
		state.step += 1
		state.done[key] = true
	else
		local needed = math.clamp(players, 1, #state.keys)
		if needed == 1 then
			state.done[key] = true
		else
			-- Un joueur ne tient qu'un repère à la fois.
			for held, holder in state.holders do
				if holder == userId then
					state.holders[held] = nil
				end
			end
			state.holders[key] = userId
			local held = 0
			for _ in state.holders do
				held += 1
			end
			if held >= needed then
				for _, name in state.keys do
					state.done[name] = true
				end
			end
		end
	end
	if countDone(state) >= #state.keys then
		state.solved = true
		return "resolu"
	end
	return "allume"
end

-- Le joueur lâche tout (il sort, meurt ou se déconnecte).
function DungeonPuzzle.release(state: State, userId: number)
	for key, holder in state.holders do
		if holder == userId then
			state.holders[key] = nil
		end
	end
end

-- Renvoie "indice" une seule fois, "secours" quand la porte cède, ou nil.
function DungeonPuzzle.tick(
	state: State,
	now: number,
	hintAfter: number,
	rescueAfter: number
): string?
	if state.solved then
		return nil
	end
	if now - state.startedAt >= rescueAfter then
		state.solved = true
		return "secours"
	end
	if not state.hinted and now - state.startedAt >= hintAfter then
		state.hinted = true
		return "indice"
	end
	return nil
end

return DungeonPuzzle
