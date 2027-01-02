--!strict
-- Règles de la chambre (logique pure) sur le profil : plan dans `data.house` (HousePlan), carton, couleurs et
-- jardin dans le champ facultatif `data.chambre`. Aucune attente : chaque action réussit d'un bloc ou ne change
-- rien. C'est le joueur qui paie (HouseFlow : écus et matériaux du sac).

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
local ChambreData = sibling("data", "ChambreData")
local HouseData = sibling("data", "HouseData")
local HouseFlow = sibling("logic", "HouseFlow")
local HousePlan = sibling("logic", "HousePlan")

export type Action = {
	kind: string, -- "place" | "remove" | "upgrade" | "style" | "garden"
	id: string?,
	x: number?,
	z: number?,
	rot: number?,
	value: number?,
}

type Layout = { tier: number, items: { any } }

local Chambre = {}

local byId: { [string]: any } = {}
for _, def in HouseData.items do
	byId[def.id] = def
end

-- Motifs français de HousePlan et HouseFlow ramenés à un code que la page traduit.
local REASONS = {
	{ "hors de la pièce", "dehors" },
	{ "emplacement occupé", "occupe" },
	{ "porte", "porte" },
	{ "contre un mur", "mur" },
	{ "limite atteinte", "limite" },
	{ "maison pleine", "complet" },
	{ "inaccessible", "chemin" },
}

function Chambre.code(reason: string?): string
	for _, pair in REASONS do
		if reason ~= nil and string.find(reason, pair[1], 1, true) ~= nil then
			return pair[2]
		end
	end
	return "generique"
end

function Chambre.day(now: number): number
	return math.floor(now / 86400)
end

-- Crée le champ au premier passage, avec le carton de départ ; jamais redonné ensuite.
function Chambre.ensure(data: any): any
	if type(data.chambre) ~= "table" then
		data.chambre = { carton = table.clone(ChambreData.starter), style = 1, jardin = 0 }
	end
	local room = data.chambre
	if type(room.carton) ~= "table" then
		room.carton = {}
	end
	return room
end

-- Plan lu dans le profil ; nil : illisible, on n'y touche pas.
function Chambre.layout(data: any): Layout?
	return (HousePlan.decode(data.house))
end

-- Les meubles qui tiennent encore dans la pièce `tier` (reposés dans l'ordre) et ceux qui retournent au carton
-- (la porte se déplace avec la pièce, les meubles de mur perdent parfois leur mur).
function Chambre.resize(layout: Layout, tier: number): (Layout, { string })
	local after = HousePlan.empty(tier) :: Layout
	local boxed: { string } = {}
	for _, item in layout.items do
		local placed = HousePlan.place(after, item.id, { x = item.x, z = item.z }, item.rot)
		if placed ~= nil then
			after = placed
		else
			table.insert(boxed, item.id)
		end
	end
	return after, boxed
end

-- Prix du niveau suivant, ou nil au dernier.
function Chambre.nextCost(tier: number): any
	local following = HouseData.tiers[tier + 1]
	return if following ~= nil then following.upgrade else nil
end

function Chambre.affordable(ecus: number, materials: { [string]: number }, cost: any): boolean
	if ecus < (cost.ecus or 0) then
		return false
	end
	for _, need in cost.materials or {} do
		if (materials[need.id] or 0) < need.count then
			return false
		end
	end
	return true
end

-- Applique l'action au profil. Renvoie nil, ou le code du refus (profil alors inchangé). `frozen(clé)` : part
-- proposée à un échange en cours ("ecus" ou identifiant de matériau), qu'on ne dépense pas.
function Chambre.apply(
	data: any,
	action: Action,
	now: number,
	frozen: ((key: string) -> number)?
): string?
	local layout = Chambre.layout(data)
	if layout == nil then
		return "illisible"
	end
	local room = Chambre.ensure(data)
	local function reserved(key: string): number
		return if frozen ~= nil then frozen(key) else 0
	end
	local function payable(cost: any): boolean
		if (cost.ecus or 0) > 0 and data.ecus - cost.ecus < reserved("ecus") then
			return false
		end
		for _, need in cost.materials or {} do
			if (data.materials[need.id] or 0) - need.count < reserved(need.id) then
				return false
			end
		end
		return true
	end

	if action.kind == "place" then
		local id = action.id or ""
		local def = byId[id]
		if def == nil then
			return "inconnu"
		end
		if #layout.items >= ChambreData.maxItems then
			return "complet"
		end
		local cell = { x = action.x or -1, z = action.z or -1 }
		local after, reason = HousePlan.place(layout, id, cell, action.rot or 0)
		if after == nil then
			return Chambre.code(reason)
		end
		local stored = room.carton[id] or 0
		if stored >= 1 then
			room.carton[id] = if stored > 1 then stored - 1 else nil
			data.house = HousePlan.encode(after)
			return nil
		end
		if not Chambre.affordable(data.ecus, data.materials, def.cost) or not payable(def.cost) then
			return "moyens"
		end
		local paid = HouseFlow.place(
			{ layout = layout, ecus = data.ecus, materials = data.materials, storage = {} },
			id,
			cell,
			action.rot or 0
		)
		if paid == nil then
			return "moyens"
		end
		data.house = HousePlan.encode(paid.layout)
		data.ecus = paid.ecus
		-- La table du sac reste la même : d'autres services la tiennent.
		for _, need in def.cost.materials or {} do
			data.materials[need.id] = paid.materials[need.id]
		end
		return nil
	elseif action.kind == "remove" then
		-- Désigné par le meuble et sa case : un renvoi ne retire pas le voisin.
		for index, item in layout.items do
			if item.id == action.id and item.x == action.x and item.z == action.z then
				local after = HousePlan.remove(layout, index) :: Layout
				room.carton[item.id] = (room.carton[item.id] or 0) + 1
				data.house = HousePlan.encode(after)
				return nil
			end
		end
		return "introuvable"
	elseif action.kind == "upgrade" then
		-- `value` : le niveau voulu, pour qu'un double appui ne paie pas deux niveaux.
		local target = layout.tier + 1
		local cost = Chambre.nextCost(layout.tier)
		if cost == nil or action.value ~= target then
			return "niveau"
		end
		if not Chambre.affordable(data.ecus, data.materials, cost) or not payable(cost) then
			return "moyens"
		end
		local after, boxed = Chambre.resize(layout, target)
		data.ecus -= cost.ecus or 0
		for _, need in cost.materials or {} do
			local left = data.materials[need.id] - need.count
			data.materials[need.id] = if left > 0 then left else nil
		end
		for _, id in boxed do
			room.carton[id] = (room.carton[id] or 0) + 1
		end
		data.house = HousePlan.encode(after)
		return nil
	elseif action.kind == "style" then
		if ChambreData.styles[action.value or 0] == nil then
			return "inconnu"
		end
		room.style = action.value
		return nil
	elseif action.kind == "garden" then
		if layout.tier < ChambreData.gardenLevel then
			return "niveau"
		end
		if (room.jardin or 0) >= Chambre.day(now) then
			return "deja"
		end
		local plant = ChambreData.garden
		room.jardin = Chambre.day(now)
		data.materials[plant.material] = (data.materials[plant.material] or 0) + plant.count
		return nil
	end
	return "generique"
end

return Chambre
