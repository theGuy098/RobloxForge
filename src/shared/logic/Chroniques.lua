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
	elseif fait.kind == "boss" then
		return (tonumber(data.storyFlags and data.storyFlags["boss_" .. fait.boss]) or 0) >= 1
	end
	return false
end

-- Un haut fait de chapitre ne se lit qu'après avoir fini ce chapitre ; un boss jamais rencontré (page « Boss
-- connus ») ne part pas du tout.
function Chroniques.visible(data: any, fait: any): boolean
	if fait.kind == "boss" then
		return data.storyFlags ~= nil and data.storyFlags["boss_" .. fait.boss] ~= nil
	end
	return fait.kind ~= "chapitre" or Chroniques.achieved(data, fait)
end

-- La salle vue par un joueur. `once(id)` : l'entrée du serveur ({ n = nom filtré, j = jour }) ou nil.
function Chroniques.view(data: any, once: (id: string) -> any): any
	local server, mine = {}, {}
	for _, fait in Data.faits do
		local seen = Chroniques.visible(data, fait)
		if not seen and fait.kind == "boss" then
			continue
		end
		local entry = if seen then once(fait.id) else nil
		table.insert(server, {
			id = if seen then fait.id else nil,
			kind = if seen then fait.kind else nil,
			value = if seen then fait.value else nil,
			bossName = if seen then fait.name else nil,
			nameKey = if seen then fait.nameKey else nil,
			hidden = not seen,
			name = if type(entry) == "table" then entry.n else nil,
			day = if type(entry) == "table" then entry.j else nil,
		})
		if Chroniques.achieved(data, fait) then
			table.insert(mine, {
				id = fait.id,
				kind = fait.kind,
				value = fait.value,
				bossName = fait.name,
				nameKey = fait.nameKey,
			})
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

-- Ce que l'objet a vécu, en un nombre : la somme du poids de ses souvenirs.
function Chroniques.fame(item: any, weights: { [string]: number }): number
	local score = 0
	for _, line in item.history or {} do
		local code: string? = if type(line) == "string" then string.match(line, "^[^|]+") else nil
		score += weights[code or ""] or 0
	end
	return score
end

return Chroniques
