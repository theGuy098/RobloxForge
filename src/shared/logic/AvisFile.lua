--!strict
-- File d'attente des avis brefs (invitation, demande d'échange, serment). Logique pure : le temps est passé en
-- paramètre, l'affichage est dans client/ui/AvisBulle.

local AvisFile = {}

export type Item = {
	id: string,
	expiresAt: number,
	shownAt: number?,
	payload: any,
}

export type State = { items: { Item } }

-- Durée à l'écran (s), durée de vie par défaut, attente comprise (s), et avis gardés au plus.
AvisFile.VISIBLE = 8
AvisFile.TTL = 30
AvisFile.MAX = 5

local function indexOf(state: State, id: string): number?
	for index, item in state.items do
		if item.id == id then
			return index
		end
	end
	return nil
end

function AvisFile.new(): State
	return { items = {} }
end

-- Ajoute un avis en fin de file. Refusé (false) s'il y est déjà ou si la file est pleine.
function AvisFile.push(state: State, id: string, payload: any, now: number, ttl: number?): boolean
	if indexOf(state, id) ~= nil or #state.items >= AvisFile.MAX then
		return false
	end
	table.insert(
		state.items,
		{ id = id, payload = payload, expiresAt = now + (ttl or AvisFile.TTL), shownAt = nil }
	)
	return true
end

function AvisFile.remove(state: State, id: string): boolean
	local index = indexOf(state, id)
	if index == nil then
		return false
	end
	table.remove(state.items, index)
	return true
end

-- Avis à montrer maintenant, ou nil. `held` : l'écran est occupé, l'avis attend (sa durée de vie court toujours).
function AvisFile.current(state: State, now: number, held: boolean): Item?
	for index = #state.items, 1, -1 do
		local item = state.items[index]
		local shown = item.shownAt
		if now >= item.expiresAt or (shown ~= nil and now - shown >= AvisFile.VISIBLE) then
			table.remove(state.items, index)
		end
	end
	local head = state.items[1]
	if head == nil then
		return nil
	end
	if held then
		head.shownAt = nil
		return nil
	end
	head.shownAt = head.shownAt or now
	return head
end

return AvisFile
