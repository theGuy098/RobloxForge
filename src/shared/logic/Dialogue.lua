--!strict
-- Dialogue à choix : un arbre est une table de nœuds, la conversation commence à "start".
-- Un choix sans `next` met fin à la conversation. Logique pure.

export type Choice = { label: string, next: string? }
-- `textKey` : clé de Strings/StringsEn de la réplique quand elle est traduite (sinon `text`, en français).
export type Node = { text: string, choices: { Choice }, textKey: string? }
export type Tree = { [string]: Node }

local Dialogue = {}

Dialogue.start = "start"

function Dialogue.node(tree: Tree, id: string): Node?
	return tree[id]
end

-- Renvoie la liste des défauts : début absent, choix vers un nœud inconnu, nœud inaccessible.
function Dialogue.validate(tree: Tree): { string }
	local errors: { string } = {}
	if tree[Dialogue.start] == nil then
		table.insert(errors, "missing start node")
		return errors
	end
	local reached: { [string]: boolean } = { [Dialogue.start] = true }
	local queue = { Dialogue.start }
	while #queue > 0 do
		local id = table.remove(queue) :: string
		for _, choice in tree[id].choices do
			local nextId = choice.next
			if nextId == nil then
				continue
			end
			if tree[nextId] == nil then
				table.insert(errors, "node " .. id .. " points to unknown node " .. nextId)
			elseif not reached[nextId] then
				reached[nextId] = true
				table.insert(queue, nextId)
			end
		end
	end
	for id in tree do
		if not reached[id] then
			table.insert(errors, "unreachable node " .. id)
		end
	end
	return errors
end

return Dialogue
