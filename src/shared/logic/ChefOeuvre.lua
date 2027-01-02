--!strict
-- Chef-d'œuvre : logique pure. Champs facultatifs `item.chef` (rang chez son artisan) et `data.chefsOeuvre`
-- (combien il en a fait). L'objet garde ses chiffres : rien ne change en combat. Aucun hasard.

local function sibling(folder: string, name: string): any
	return (require :: any)(
		if game ~= nil
			then game:GetService("ReplicatedStorage")
				:WaitForChild("Shared")
				:WaitForChild(folder)
				:WaitForChild(name)
			else `../{folder}/{name}`
	)
end
local Data = sibling("data", "ChefOeuvreData")

export type Frozen =
	{ ecus: number, item: (uid: string) -> number, material: (id: string) -> number }

local ChefOeuvre = {}

-- Une pièce forgée par ce joueur, assez réussie pour être candidate (déjà faite comprise).
function ChefOeuvre.candidate(item: any, smith: string): boolean
	return type(item) == "table"
		and item.smithName == smith
		and type(item.quality) == "number"
		and item.quality >= Data.quality
		and not item.storyItem
end

-- Matériaux qui seraient pris, ou nil s'il en manque. `rarityOf` : rareté d'un matériau.
function ChefOeuvre.cost(
	data: any,
	rarityOf: (id: string) -> string?,
	frozen: ((id: string) -> number)?
): ({ [string]: number }?, number)
	local taken: { [string]: number } = {}
	local missing = Data.materials
	local owned = 0
	for _, rarity in Data.rarities do
		local ids = {}
		for id in data.materials do
			if rarityOf(id) == rarity then
				table.insert(ids, id)
			end
		end
		table.sort(ids)
		for _, id in ids do
			local free = data.materials[id] - (if frozen then frozen(id) else 0)
			if free > 0 then
				owned += free
				local n = math.min(free, missing)
				if n > 0 then
					taken[id] = n
					missing -= n
				end
			end
		end
	end
	return if missing == 0 then taken else nil, owned
end

-- Fait le chef-d'œuvre. Renvoie nil, ou la raison du refus (rien ne change alors).
function ChefOeuvre.make(
	data: any,
	uid: string,
	smith: string,
	rarityOf: (id: string) -> string?,
	frozen: Frozen
): string?
	local item = data.items[uid]
	if not ChefOeuvre.candidate(item, smith) then
		return "pas_digne"
	end
	if item.chef ~= nil then
		return "deja_fait"
	end
	if frozen.item(uid) > 0 then
		return "en_echange"
	end
	if data.ecus - frozen.ecus < Data.ecus then
		return "ecus"
	end
	local taken = ChefOeuvre.cost(data, rarityOf, frozen.material)
	if taken == nil then
		return "materiaux"
	end
	for id, n in taken do
		local left = data.materials[id] - n
		data.materials[id] = if left > 0 then left else nil
	end
	data.ecus -= Data.ecus
	data.chefsOeuvre = (data.chefsOeuvre or 0) + 1
	item.chef = data.chefsOeuvre
	return nil
end

return ChefOeuvre
