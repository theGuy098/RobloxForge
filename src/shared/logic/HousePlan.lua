--!strict
-- Plan de la maison personnelle (logique pure, sans service Roblox). Pose, retrait et déplacement de
-- meubles sur une grille de cellules de 2 studs. Chaque opération renvoie un NOUVEAU plan : le plan reçu
-- n'est jamais modifié, ce qui permet de revenir en arrière en gardant l'ancien plan.
-- Règles : le meuble tient dans la pièce ; il ne recouvre ni un autre meuble ni la porte et son seuil ;
-- un meuble « mur » touche un bord de la pièce ; chaque catégorie a sa limite ; la maison compte au plus
-- MAX_ITEMS meubles ; les meubles « ancre » (établi, coffre) restent accessibles depuis la porte.
-- Aucune horloge ni aucun hasard : le même plan donne toujours le même résultat.

local HouseData = (require :: any)(
	if game ~= nil
		then game:GetService("ReplicatedStorage")
			:WaitForChild("Shared")
			:WaitForChild("data")
			:WaitForChild("HouseData")
		else "../data/HouseData"
)

export type Item = { id: string, x: number, z: number, rot: number }
export type Layout = { tier: number, items: { Item } }
export type Cell = { x: number, z: number }

local HousePlan = {}

-- Largeur maximale d'une pièce en cellules : sert à donner une clé unique à chaque cellule.
local KEY_STRIDE = 64
local DIRECTIONS = { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }

-- Index du catalogue par identifiant. Les identifiants doivent être uniques (voir les tests).
local byId: { [string]: any } = {}
for _, def in HouseData.items do
	byId[def.id] = def
end

-- Compatibilité : les anciennes sauvegardes désignent un meuble par sa place dans le catalogue de l'époque.
-- Cette liste fige cet ordre. Ne jamais la trier, l'allonger ni la modifier.
local LEGACY_ORDER: { string } = {
	"forge_etabli",
	"forge_enclume",
	"forge_fourneau",
	"atelier_tannerie",
	"atelier_alchimie",
	"atelier_couture",
	"coffre",
	"coffre_grand",
	"armoire",
	"tonneau",
	"caisse",
	"rayonnage",
	"mannequin_armure",
	"etagere_armes",
	"ratelier",
	"porte_bouclier",
	"lit",
	"lit_baldaquin",
	"table",
	"chaise",
	"banc",
	"bibliotheque",
	"tapis",
	"tapis_fourrure",
	"lampe",
	"chandelier",
	"plante",
	"jardiniere",
	"vitrail",
	"horloge",
	"trophee_boss",
	"trophee_monstre",
	"blason",
}

local function cellKey(x: number, z: number): number
	return z * KEY_STRIDE + x
end

local function tierOf(tier: any): any?
	if type(tier) ~= "number" then
		return nil
	end
	return HouseData.tiers[tier]
end

local function isRotation(rot: any): boolean
	return rot == 0 or rot == 1 or rot == 2 or rot == 3
end

-- Entier fini : refuse NaN, l'infini et les fractions.
local function isCoordinate(value: any): boolean
	return type(value) == "number" and value == math.floor(value) and math.abs(value) < 100000
end

-- Dimensions occupées par un meuble après rotation : un quart de tour échange largeur et profondeur.
local function footprint(def: any, rot: number): (number, number)
	if rot % 2 == 1 then
		return def.d, def.w
	end
	return def.w, def.d
end

-- Colonnes de la porte (deux cellules sur le mur du fond) et ligne du seuil / de la cellule d'entrée.
local function doorColumns(tier: any): { number }
	local left = math.floor(tier.width / 2) - 1
	return { left, left + 1 }
end

-- Cellules qui doivent rester libres en permanence : le seuil et la cellule juste devant la porte.
local function keepFreeKeys(tier: any): { [number]: boolean }
	local keep: { [number]: boolean } = {}
	for _, x in doorColumns(tier) do
		keep[cellKey(x, tier.depth - 1)] = true
		keep[cellKey(x, tier.depth - 2)] = true
	end
	return keep
end

local function markFootprint(
	taken: { [number]: boolean },
	def: any,
	x: number,
	z: number,
	rot: number
)
	local w, d = footprint(def, rot)
	for dz = 0, d - 1 do
		for dx = 0, w - 1 do
			taken[cellKey(x + dx, z + dz)] = true
		end
	end
end

-- Cellules occupées par les meubles du plan.
local function occupancy(layout: Layout): { [number]: boolean }
	local taken: { [number]: boolean } = {}
	for _, item in layout.items do
		local def = byId[item.id]
		if def ~= nil then
			markFootprint(taken, def, item.x, item.z, item.rot)
		end
	end
	return taken
end

local function countCategory(layout: Layout, category: string): number
	local count = 0
	for _, item in layout.items do
		local def = byId[item.id]
		if def ~= nil and def.category == category then
			count += 1
		end
	end
	return count
end

-- Parcours en largeur depuis les cellules devant la porte. Chaque meuble « ancre » doit toucher une
-- cellule atteinte : on peut donc arriver jusqu'à lui à pied, sans passer au travers.
local function checkPath(layout: Layout, tier: any, taken: { [number]: boolean }): string?
	local queue: { { number } } = {}
	local seen: { [number]: boolean } = {}
	local frontZ = tier.depth - 2
	for _, x in doorColumns(tier) do
		local key = cellKey(x, frontZ)
		if not taken[key] then
			seen[key] = true
			table.insert(queue, { x, frontZ })
		end
	end
	if #queue == 0 then
		return "devant la porte bloqué"
	end

	local head = 1
	while head <= #queue do
		local cx, cz = queue[head][1], queue[head][2]
		head += 1
		for _, step in DIRECTIONS do
			local nx, nz = cx + step[1], cz + step[2]
			if nx >= 0 and nx < tier.width and nz >= 0 and nz < tier.depth then
				local key = cellKey(nx, nz)
				if not seen[key] and not taken[key] then
					seen[key] = true
					table.insert(queue, { nx, nz })
				end
			end
		end
	end

	for _, item in layout.items do
		local def = byId[item.id]
		if def ~= nil and def.anchor then
			local w, d = footprint(def, item.rot)
			local reachable = false
			for dz = -1, d do
				for dx = -1, w do
					-- Seules les cellules à l'extérieur de l'empreinte comptent : celles de l'intérieur sont occupées.
					local inside = dx >= 0 and dx < w and dz >= 0 and dz < d
					if not inside and seen[cellKey(item.x + dx, item.z + dz)] then
						reachable = true
					end
				end
			end
			if not reachable then
				return string.format("« %s » inaccessible depuis la porte", def.label)
			end
		end
	end
	return nil
end

function HousePlan.empty(tier: number): Layout?
	if tierOf(tier) == nil then
		return nil
	end
	return { tier = tier, items = {} }
end

-- Empreinte d'un meuble (en cellules) selon sa rotation ; nil si le meuble n'existe pas.
function HousePlan.footprint(itemId: string, rot: number): (number?, number?)
	local def = if type(itemId) == "string" then byId[itemId] else nil
	if def == nil or not isRotation(rot) then
		return nil, nil
	end
	return footprint(def, rot)
end

-- Pose un meuble. Renvoie le nouveau plan, ou nil et la raison du refus. `cell` est la cellule du coin
-- inférieur-gauche (plus petits x et z) de l'empreinte ; `rot` vaut 0, 1, 2 ou 3 quarts de tour.
function HousePlan.place(
	layout: Layout,
	itemId: string,
	cell: Cell,
	rot: number
): (Layout?, string?)
	if type(layout) ~= "table" or type(layout.items) ~= "table" then
		return nil, "plan invalide"
	end
	local tier = tierOf(layout.tier)
	if tier == nil then
		return nil, "niveau de maison inconnu"
	end
	local def = if type(itemId) == "string" then byId[itemId] else nil
	if def == nil then
		return nil, "meuble inconnu"
	end
	if not isRotation(rot) then
		return nil, "rotation invalide"
	end
	if type(cell) ~= "table" or not isCoordinate(cell.x) or not isCoordinate(cell.z) then
		return nil, "emplacement invalide"
	end
	if #layout.items >= HouseData.MAX_ITEMS then
		return nil, string.format("maison pleine (%d meubles au maximum)", HouseData.MAX_ITEMS)
	end

	local category = HouseData.categories[def.category]
	if countCategory(layout, def.category) >= category.limit then
		return nil, string.format("limite atteinte pour %s (%d)", category.label, category.limit)
	end

	local x, z = cell.x, cell.z
	local w, d = footprint(def, rot)
	if x < 0 or z < 0 or x + w > tier.width or z + d > tier.depth then
		return nil, "hors de la pièce"
	end
	-- Un meuble « mur » doit toucher au moins un bord de la pièce.
	if
		def.placement == "mur"
		and not (x == 0 or z == 0 or x + w == tier.width or z + d == tier.depth)
	then
		return nil, string.format("%s doit être posé contre un mur", def.label)
	end

	local keep = keepFreeKeys(tier)
	local taken = occupancy(layout)
	for dz = 0, d - 1 do
		for dx = 0, w - 1 do
			local key = cellKey(x + dx, z + dz)
			if keep[key] then
				return nil, "bloque la porte"
			end
			if taken[key] then
				return nil, "emplacement occupé"
			end
		end
	end
	markFootprint(taken, def, x, z, rot)

	local items = table.clone(layout.items)
	table.insert(items, { id = def.id, x = x, z = z, rot = rot })
	local candidate: Layout = { tier = layout.tier, items = items }
	local reason = checkPath(candidate, tier, taken)
	if reason ~= nil then
		return nil, reason
	end
	return candidate, nil
end

-- Retire le meuble d'indice `index`. Retirer ne peut jamais bloquer le plan.
function HousePlan.remove(layout: Layout, index: number): (Layout?, string?)
	if type(layout) ~= "table" or type(layout.items) ~= "table" then
		return nil, "plan invalide"
	end
	if not isCoordinate(index) or index < 1 or index > #layout.items then
		return nil, "meuble introuvable"
	end
	local items = table.clone(layout.items)
	table.remove(items, index)
	return { tier = layout.tier, items = items }, nil
end

-- Déplace le meuble d'indice `index` : il est retiré puis reposé ailleurs. En cas de refus, le plan
-- d'origine reste inchangé (il n'est simplement pas remplacé).
function HousePlan.move(layout: Layout, index: number, cell: Cell, rot: number): (Layout?, string?)
	local reduced, reason = HousePlan.remove(layout, index)
	if reduced == nil then
		return nil, reason
	end
	local item = layout.items[index]
	return HousePlan.place(reduced, item.id, cell, rot)
end

-- Rejoue la pose de chaque meuble dans l'ordre sur un plan vide. Comme retirer un meuble ne fait
-- qu'ouvrir de la place, un plan valide reste valide à chaque étape de ce rejeu.
function HousePlan.validate(layout: Layout): (boolean, string?)
	if type(layout) ~= "table" or type(layout.items) ~= "table" then
		return false, "plan invalide"
	end
	local acc = HousePlan.empty(layout.tier)
	if acc == nil then
		return false, "niveau de maison inconnu"
	end
	for index, item in layout.items do
		if type(item) ~= "table" then
			return false, string.format("meuble %d : forme invalide", index)
		end
		local nextLayout, reason =
			HousePlan.place(acc, item.id, { x = item.x, z = item.z }, item.rot)
		if nextLayout == nil then
			return false, string.format("meuble %d : %s", index, reason or "refusé")
		end
		acc = nextLayout
	end
	return true, nil
end

-- Sérialisation compacte : "niveau;identifiant,x,z,rot;...". 25 caractères par meuble au plus : 60 meubles
-- tiennent sous 2 Ko. L'ancien format "niveau;numéro,x,z,rot;..." reste relu (voir LEGACY_ORDER).
function HousePlan.encode(layout: Layout): string
	local parts = { tostring(layout.tier) }
	for _, item in layout.items do
		table.insert(parts, string.format("%s,%d,%d,%d", item.id, item.x, item.z, item.rot))
	end
	return table.concat(parts, ";")
end

-- Lecture d'une sérialisation. Le résultat est re-validé : un texte falsifié ne produit jamais un
-- plan incohérent (meuble hors de la pièce, porte bloquée, etc.).
function HousePlan.decode(text: string): (Layout?, string?)
	if type(text) ~= "string" then
		return nil, "texte invalide"
	end
	local parts = string.split(text, ";")
	local tier = tonumber(parts[1])
	if tier == nil or tierOf(tier) == nil then
		return nil, "niveau de maison illisible"
	end
	local items: { Item } = {}
	for i = 2, #parts do
		local ref, x, z, rot = string.match(parts[i], "^([%w_]+),(%-?%d+),(%-?%d+),(%d)$")
		if ref == nil then
			return nil, string.format("meuble %d illisible", i - 1)
		end
		-- Un nombre vient de l'ancien format.
		local legacy = if string.match(ref, "^%d+$") then tonumber(ref) else nil
		local id: string? = if legacy ~= nil then LEGACY_ORDER[legacy] else ref
		local def = if id ~= nil then byId[id] else nil
		if def == nil then
			return nil, string.format("meuble %d : inconnu", i - 1)
		end
		table.insert(items, {
			id = def.id,
			x = tonumber(x) :: number,
			z = tonumber(z) :: number,
			rot = tonumber(rot) :: number,
		})
	end
	local layout: Layout = { tier = tier, items = items }
	local ok, reason = HousePlan.validate(layout)
	if not ok then
		return nil, reason
	end
	return layout, nil
end

return HousePlan
