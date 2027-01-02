--!strict
-- Salle des Chroniques : qui a accompli quoi, et qui a le droit de le lire. Logique pure.

local Data = (require :: any)(
	if game ~= nil then script.Parent.Parent.data.ChroniquesData else "../data/ChroniquesData"
)

local Chroniques = {}

function Chroniques.achieved(data: any, fait: any): boolean
	if fait.kind == "chapitre" then
		local main = data.mainQuest
		return type(main) == "table"
			and type(main.done) == "table"
			and main.done[fait.quest] == true
	elseif fait.kind == "niveau" then
		return (tonumber(data.level) or 0) >= fait.value
	elseif fait.kind == "aide" then
		local state = data.hospice
		return type(state) == "table" and (tonumber(state.total) or 0) >= fait.value
	end
	return false
end

-- Un haut fait de chapitre ne se lit qu'après avoir fini ce chapitre : ni nom ni date avant.
function Chroniques.visible(data: any, fait: any): boolean
	return fait.kind ~= "chapitre" or Chroniques.achieved(data, fait)
end

-- La salle vue par un joueur. `once(id)` : l'entrée du serveur ({ n = nom filtré, j = jour }) ou nil.
function Chroniques.view(data: any, once: (id: string) -> any): any
	local server, mine = {}, {}
	for _, fait in Data.faits do
		local seen = Chroniques.visible(data, fait)
		local entry = if seen then once(fait.id) else nil
		table.insert(server, {
			id = if seen then fait.id else nil,
			kind = if seen then fait.kind else nil,
			value = if seen then fait.value else nil,
			hidden = not seen,
			name = if type(entry) == "table" then entry.n else nil,
			day = if type(entry) == "table" then entry.j else nil,
		})
		if Chroniques.achieved(data, fait) then
			table.insert(mine, { id = fait.id, kind = fait.kind, value = fait.value })
		end
	end
	local function count(set: any): number
		local n = 0
		if type(set) == "table" then
			for _ in set do
				n += 1
			end
		end
		return n
	end
	return {
		server = server,
		mine = mine,
		counts = {
			quetes = count(data.quests and data.quests.done),
			lieux = count(data.discovered),
			malades = type(data.hospice) == "table" and tonumber(data.hospice.total) or 0,
		},
	}
end

return Chroniques
