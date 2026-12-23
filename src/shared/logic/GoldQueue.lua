--!strict
-- File des fenêtres d'or (plan §20.3) : la marque parle rarement. Une seule fenêtre à la fois ; au-delà de
-- trois en une soirée, seuls les messages de l'histoire passent. Logique pure.

local GoldQueue = {}

-- Une « soirée » (s) et le nombre de fenêtres ordinaires permises.
GoldQueue.EVENING = 3 * 3600
GoldQueue.PER_EVENING = 3
GoldQueue.MAX_WAITING = 4
-- Lecture : temps minimal, plus un temps par caractère (s).
local READ_BASE = 2.6
local READ_PER_CHARACTER = 0.055
local READ_MAX = 9

export type Message = {
	-- Texte déjà traduit.
	text: string,
	-- Vrai pour un message de l'histoire : il passe toujours.
	story: boolean?,
	-- Même identifiant qu'un message en attente ou affiché : ignoré.
	id: string?,
}
export type State = { shown: { number }, waiting: { Message }, current: Message? }

function GoldQueue.new(): State
	return { shown = {}, waiting = {}, current = nil }
end

local function recent(state: State, now: number): number
	local kept: { number } = {}
	for _, at in state.shown do
		if at <= now and now - at < GoldQueue.EVENING then
			table.insert(kept, at)
		end
	end
	state.shown = kept
	return #kept
end

-- Ajoute un message. Renvoie false s'il est refusé (vide, en double, file pleine, soirée déjà remplie).
function GoldQueue.push(state: State, message: any, now: number): boolean
	if type(message) ~= "table" or type(message.text) ~= "string" or message.text == "" then
		return false
	end
	if message.id ~= nil then
		if state.current ~= nil and state.current.id == message.id then
			return false
		end
		for _, other in state.waiting do
			if other.id == message.id then
				return false
			end
		end
	end
	if message.story ~= true then
		local ordinary = 0
		for _, other in state.waiting do
			ordinary += if other.story then 0 else 1
		end
		if recent(state, now) + ordinary >= GoldQueue.PER_EVENING then
			return false
		end
	end
	if #state.waiting >= GoldQueue.MAX_WAITING and message.story ~= true then
		return false
	end
	table.insert(state.waiting, message)
	return true
end

-- Prend le message suivant si aucun n'est affiché.
function GoldQueue.next(state: State, now: number): Message?
	if state.current ~= nil or #state.waiting == 0 then
		return nil
	end
	local message = table.remove(state.waiting, 1) :: Message
	state.current = message
	recent(state, now)
	table.insert(state.shown, now)
	return message
end

function GoldQueue.finish(state: State)
	state.current = nil
end

-- Durée d'affichage d'un texte (s) ; `utf8.len` compte les lettres, accents compris.
function GoldQueue.readTime(text: string): number
	local length = utf8.len(text) or #text
	return math.min(READ_MAX, READ_BASE + length * READ_PER_CHARACTER)
end

return GoldQueue
