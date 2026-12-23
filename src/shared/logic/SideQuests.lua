--!strict
-- Quêtes secondaires : acceptation, progression, rendu et abandon. Logique pure : les données
-- sont injectées, les récompenses sont renvoyées à l'appelant qui les applique.

export type State = {
	active: { [string]: number }, -- identifiant de quête -> monstres déjà tués
	done: { [string]: boolean },
}

export type Entry = {
	quest: any,
	-- "available" | "locked" | "active" | "ready"
	status: string,
	progress: number,
}

export type SideQuests = {
	newState: () -> State,
	turnInNpc: (quest: any) -> string,
	progress: (state: State, questId: string, materials: { [string]: number }) -> number,
	isComplete: (state: State, questId: string, materials: { [string]: number }) -> boolean,
	accept: (state: State, questId: string, npcId: string, level: number) -> (boolean, string?),
	abandon: (state: State, questId: string) -> (boolean, string?),
	recordKill: (state: State, monsterLevel: number, species: string?) -> { any },
	turnIn: (
		state: State,
		questId: string,
		npcId: string,
		materials: { [string]: number }
	) -> (boolean, string?, { xp: number, ecus: number }?),
	forNpc: (
		state: State,
		npcId: string,
		level: number,
		materials: { [string]: number }
	) -> { Entry },
}

local SideQuests = {}

function SideQuests.new(data: any): SideQuests
	local function turnInNpc(quest: any): string
		return quest.target or quest.giver
	end

	-- Quêtes proposées ou réceptionnées par chaque PNJ, et rang de chaque quête dans les données :
	-- évite de parcourir les centaines de quêtes à chaque discussion ou monstre tué.
	local byNpc: { [string]: { any } } = {}
	local rank: { [string]: number } = {}
	local function link(npcId: string, quest: any)
		local list = byNpc[npcId]
		if list == nil then
			list = {}
			byNpc[npcId] = list
		end
		table.insert(list, quest)
	end
	for i, quest in data.quests do
		rank[quest.id] = i
		link(quest.giver, quest)
		if turnInNpc(quest) ~= quest.giver then
			link(turnInNpc(quest), quest)
		end
	end

	local function progress(state: State, questId: string, materials: { [string]: number }): number
		local quest = data.byId[questId]
		if quest == nil then
			return 0
		end
		if quest.kind == "kill" then
			return math.min(state.active[questId] or 0, quest.count)
		elseif quest.kind == "harvest" then
			return math.min(materials[quest.material] or 0, quest.count)
		end
		return 0
	end

	local function isComplete(
		state: State,
		questId: string,
		materials: { [string]: number }
	): boolean
		local quest = data.byId[questId]
		if quest == nil or state.active[questId] == nil then
			return false
		end
		-- Un message n'a pas d'objectif chiffré : il suffit d'arriver chez le destinataire.
		return quest.kind == "message" or progress(state, questId, materials) >= quest.count
	end

	local function accept(
		state: State,
		questId: string,
		npcId: string,
		level: number
	): (boolean, string?)
		local quest = data.byId[questId]
		if quest == nil then
			return false, "unknown_quest"
		end
		if quest.giver ~= npcId then
			return false, "wrong_npc"
		end
		if state.done[questId] then
			return false, "already_done"
		end
		if state.active[questId] ~= nil then
			return false, "already_active"
		end
		-- Suite d'une histoire : la quête précédente doit être rendue.
		if quest.after ~= nil and not state.done[quest.after] then
			return false, "requires_previous"
		end
		if level < quest.level then
			return false, "level_too_low"
		end
		local count = 0
		for _ in state.active do
			count += 1
		end
		if count >= data.maxActive then
			return false, "too_many"
		end
		state.active[questId] = 0
		return true, nil
	end

	local function abandon(state: State, questId: string): (boolean, string?)
		if state.active[questId] == nil then
			return false, "not_active"
		end
		state.active[questId] = nil
		return true, nil
	end

	-- Vrai si ce monstre compte pour cette quête de chasse. Une chasse nommée (`hunt`, avis de recherche) ne
	-- compte que l'espèce visée, quel que soit son niveau ; sinon seul le niveau minimal compte.
	local function counts(quest: any, monsterLevel: number, species: string?): boolean
		if quest.hunt ~= nil then
			return species == quest.hunt
		end
		return monsterLevel >= quest.monsterLevel
	end

	-- Compte un monstre tué pour toutes les quêtes de chasse concernées. `species` : identifiant de l'espèce du
	-- monstre (attribut Species du camp), nil quand l'appelant ne la connaît pas.
	-- Renvoie les quêtes qui ont avancé.
	local function recordKill(state: State, monsterLevel: number, species: string?): { any }
		local advanced = {}
		for questId, done in state.active do
			-- Une quête retirée des données peut rester dans une ancienne sauvegarde.
			local quest = data.byId[questId]
			if
				quest ~= nil
				and quest.kind == "kill"
				and counts(quest, monsterLevel, species)
				and done < quest.count
			then
				state.active[questId] = done + 1
				table.insert(advanced, quest)
			end
		end
		table.sort(advanced, function(a, b)
			return rank[a.id] < rank[b.id]
		end)
		return advanced
	end

	local function turnIn(
		state: State,
		questId: string,
		npcId: string,
		materials: { [string]: number }
	): (boolean, string?, { xp: number, ecus: number }?)
		local quest = data.byId[questId]
		if quest == nil then
			return false, "unknown_quest", nil
		end
		if state.active[questId] == nil then
			return false, "not_active", nil
		end
		if turnInNpc(quest) ~= npcId then
			return false, "wrong_npc", nil
		end
		if not isComplete(state, questId, materials) then
			return false, "incomplete", nil
		end
		if quest.kind == "harvest" then
			materials[quest.material] -= quest.count
		end
		state.active[questId] = nil
		state.done[questId] = true
		return true, nil, quest.reward
	end

	-- Quêtes à afficher quand on parle à un PNJ : celles qu'il propose et celles qu'il réceptionne.
	local function forNpc(
		state: State,
		npcId: string,
		level: number,
		materials: { [string]: number }
	): { Entry }
		local entries: { Entry } = {}
		local related: { any } = byNpc[npcId] or {}
		for _, quest in related do
			if state.done[quest.id] then
				continue
			end
			local status: string? = nil
			if state.active[quest.id] ~= nil then
				if turnInNpc(quest) == npcId then
					status = if isComplete(state, quest.id, materials) then "ready" else "active"
				elseif quest.giver == npcId then
					status = "active"
				end
			elseif quest.giver == npcId then
				-- Une suite d'histoire n'est montrée qu'une fois la quête d'avant rendue : pas de ligne grisée.
				if quest.after ~= nil and not state.done[quest.after] then
					continue
				end
				status = if level >= quest.level then "available" else "locked"
			end
			if status ~= nil then
				table.insert(entries, {
					quest = quest,
					status = status,
					progress = progress(state, quest.id, materials),
				})
			end
		end
		return entries
	end

	return {
		newState = function(): State
			return { active = {}, done = {} }
		end,
		turnInNpc = turnInNpc,
		progress = progress,
		isComplete = isComplete,
		accept = accept,
		abandon = abandon,
		recordKill = recordKill,
		turnIn = turnIn,
		forNpc = forNpc,
	}
end

return SideQuests
