--!strict
-- Fil conducteur du joueur : une seule liste de quêtes (principales et secondaires), la quête liée, et le point
-- à montrer pour elle. Une quête principale verrouillée par le niveau n'est jamais une impasse : elle devient
-- « monte au niveau N », avec le camp de monstres qui convient au joueur.
-- Logique pure : le serveur fournit les positions, les camps et les textes ; aucune API Roblox ici.

local QuestGuide = {}

export type Point = { x: number, z: number }
export type Camp =
	{ key: string, x: number, z: number, level: number, zone: string?, boss: boolean? }
export type Lookup = {
	npc: (id: string) -> Point?,
	harvest: (material: string) -> Point?,
	forge: () -> Point?,
}
export type Texts = {
	kill: (quest: any) -> string,
	harvest: (quest: any) -> string,
	message: (quest: any) -> string,
	back: (npcId: string) -> string,
	pickup: (npcId: string) -> string,
	train: (level: number) -> string,
	titleKey: (questId: string) -> string?,
}

-- Écart de niveau accepté au-dessus du joueur pour un camp d'entraînement.
QuestGuide.TRAIN_ABOVE = 2
-- Quêtes secondaires proposées mais pas encore prises, montrées dans le menu.
QuestGuide.MAX_AVAILABLE = 12

-- Camp conseillé : le plus haut niveau que le joueur peut affronter ; à défaut le plus faible. `minLevel` et `zone`
-- restreignent le choix (chasse d'une quête). Un camp de boss n'est jamais un camp d'entraînement.
function QuestGuide.trainingCamp(
	camps: { Camp },
	level: number,
	minLevel: number?,
	zone: string?
): Camp?
	local best: Camp? = nil
	local weakest: Camp? = nil
	for _, camp in camps do
		if
			camp.boss == true
			or (minLevel ~= nil and camp.level < minLevel)
			or (zone ~= nil and camp.zone ~= zone)
		then
			continue
		end
		if weakest == nil or camp.level < weakest.level then
			weakest = camp
		end
		if
			camp.level <= level + QuestGuide.TRAIN_ABOVE
			and (best == nil or camp.level > best.level)
		then
			best = camp
		end
	end
	return best or weakest
end

local function pointOf(camp: Camp?): Point?
	return if camp ~= nil then { x = camp.x, z = camp.z } else nil
end

-- Point à rejoindre pour une quête secondaire selon son état ("available", "active" ou "ready").
-- Repaire d'une créature nommée (créature rare ou boss) : le camp dont la clé est `monster_<id>`.
function QuestGuide.lairOf(camps: { Camp }, speciesId: string): Camp?
	local key = "monster_" .. speciesId
	for _, camp in camps do
		if camp.key == key then
			return camp
		end
	end
	return nil
end

function QuestGuide.sideTarget(
	quest: any,
	status: string,
	level: number,
	camps: { Camp },
	lookup: Lookup
): Point?
	if status == "available" then
		return lookup.npc(quest.giver)
	elseif status == "ready" or quest.kind == "message" then
		return lookup.npc(quest.target or quest.giver)
	elseif quest.kind == "kill" and quest.hunt ~= nil then
		-- Avis de recherche : le repère est le repaire de la créature nommée, jamais un camp d'entraînement.
		return pointOf(QuestGuide.lairOf(camps, quest.hunt))
	elseif quest.kind == "kill" then
		return pointOf(QuestGuide.trainingCamp(camps, level, quest.monsterLevel))
	elseif quest.kind == "harvest" then
		return lookup.harvest(quest.material)
	end
	return nil
end

-- Point propre à un objectif de l'intrigue que la carte des lieux ne sait pas placer : zone de chasse (le camp
-- qui convient), récolte et fabrication. nil : l'appelant garde la règle générale (Guide.targetOf).
function QuestGuide.mainTarget(
	objective: any,
	level: number,
	camps: { Camp },
	lookup: Lookup
): Point?
	if type(objective) ~= "table" then
		return nil
	end
	if objective.type == "kill" then
		for _, camp in camps do
			if camp.zone == objective.target then
				return pointOf(
					QuestGuide.trainingCamp(camps, level, nil, objective.target :: string)
				)
			end
		end
		-- Objectif visant un boss précis (fin d'acte) : son repaire.
		if type(objective.target) == "string" then
			return pointOf(QuestGuide.lairOf(camps, objective.target))
		end
		return nil
	elseif objective.type == "gather" then
		return lookup.harvest(objective.target)
	elseif objective.type == "craft" then
		return lookup.forge()
	end
	return nil
end

-- État d'une quête secondaire pour ce joueur, ou nil si elle ne doit pas figurer dans le menu.
local function sideStatus(
	quest: any,
	logic: any,
	state: any,
	level: number,
	materials: { [string]: number },
	lookup: Lookup
): string?
	if state.done[quest.id] == true then
		return "done"
	end
	if state.active[quest.id] ~= nil then
		return if logic.isComplete(state, quest.id, materials) and quest.kind ~= "message"
			then "ready"
			else "active"
	end
	-- Une suite d'histoire n'est proposée qu'une fois la quête d'avant rendue.
	if quest.after ~= nil and state.done[quest.after] ~= true then
		return nil
	end
	-- Une quête dont le donneur n'est pas dans ce monde serait introuvable : elle n'est pas montrée.
	if level >= quest.level and lookup.npc(quest.giver) ~= nil then
		return "available"
	end
	return nil
end

-- Lignes de journal des quêtes secondaires : en cours, à rendre, proposées par un PNJ présent, terminées.
function QuestGuide.sideEntries(
	quests: { any },
	logic: any,
	state: any,
	level: number,
	materials: { [string]: number },
	lookup: Lookup,
	texts: Texts
): { any }
	local entries: { any } = {}
	local available = 0
	for _, quest in quests do
		local status = sideStatus(quest, logic, state, level, materials, lookup)
		if status == nil then
			continue
		end
		if status == "available" then
			available += 1
			if available > QuestGuide.MAX_AVAILABLE then
				continue
			end
		end
		local entry: { [string]: any } = {
			id = quest.id,
			source = "side",
			title = quest.title,
			titleKey = texts.titleKey(quest.id),
			level = quest.level,
			status = if status == "ready" then "active" else status,
			ready = if status == "ready" then true else nil,
			xp = quest.reward.xp,
			ecus = quest.reward.ecus,
		}
		if status == "available" then
			entry.label = texts.pickup(quest.giver)
		elseif status == "ready" then
			entry.label = texts.back(quest.target or quest.giver)
		elseif status == "active" then
			if quest.kind == "message" then
				entry.label = texts.message(quest)
			else
				entry.label = if quest.kind == "kill"
					then texts.kill(quest)
					else texts.harvest(quest)
				entry.count = logic.progress(state, quest.id, materials)
				entry.required = quest.count
			end
		end
		table.insert(entries, entry)
	end
	return entries
end

-- La quête principale en cours mais trop haute pour le joueur : « verrouillée » devient un vrai objectif,
-- « monte au niveau N », avec la progression du niveau. Modifie et renvoie la liste.
function QuestGuide.openTraining(
	entries: { any },
	currentId: string?,
	level: number,
	texts: Texts
): { any }
	for _, entry in entries do
		if entry.id == currentId and entry.status == "locked" and level < entry.level then
			entry.status = "active"
			entry.training = true
			entry.label = texts.train(entry.level)
			entry.count = level
			entry.required = entry.level
		end
	end
	return entries
end

-- Quête réellement liée : celle que le joueur a choisie si elle est encore à faire, sinon l'intrigue en cours.
-- Le joueur a donc toujours un point à suivre tant qu'il reste une quête principale.
function QuestGuide.linked(entries: { any }, chosen: string?, currentId: string?): any?
	local main: any = nil
	for _, entry in entries do
		if entry.status == "active" or entry.status == "available" then
			if entry.id == chosen then
				return entry
			end
			if entry.id == currentId then
				main = entry
			end
		end
	end
	return main
end

-- Empreinte de l'état des quêtes secondaires : elle change quand le menu ou le repère doit être renvoyé.
function QuestGuide.signature(entries: { any }): string
	local parts: { string } = {}
	for _, entry in entries do
		table.insert(
			parts,
			table.concat({
				entry.id,
				entry.status,
				tostring(entry.ready == true),
				tostring(entry.count or 0),
			}, ":")
		)
	end
	table.sort(parts)
	return table.concat(parts, "|")
end

return QuestGuide
