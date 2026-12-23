--!strict
-- Arsenal : qui peut équiper toutes les armes, quel modèle correspond à une arme du catalogue, et comment
-- ce modèle se tient. Logique pure (aucun service) : les vecteurs sont des tableaux { x, y, z }.

local WeaponAccess = {}

export type AccessInfo = {
	isStudio: boolean,
	userId: number,
	creatorType: string, -- "User" ou "Group"
	creatorId: number,
	groupOwnerId: number?, -- propriétaire du groupe créateur
}

export type Vec = { number }
export type Piece = { role: string, center: Vec, half: Vec }
-- Repère des modèles Blender tel qu'il a été importé : `lateral` = côté de la tête des fléaux et ventre des
-- arcs (+X du glTF), `long` = direction de la lame (+Y du glTF).
export type Basis = { lateral: Vec, long: Vec }
-- Dans le repère du modèle : `forward` part devant la main (lame), `up` est le haut de l'arme tenue,
-- `anchor` est le point qui tombe dans la main.
export type Hold = { forward: Vec, up: Vec, anchor: Vec }
-- Limites de l'arme rangée dans le dos, dans le repère du torse (+Z = le dos) : `plane` est le plan arrière
-- du corps ou de l'armure que l'arme ne doit pas franchir, `yMin` et `yMax` la hauteur permise (de la cheville
-- au-dessus de la tête), `midY` et `midX` l'endroit où centrer l'arme si elle tient.
export type BackLimits = { plane: number, yMin: number, yMax: number, midY: number, midX: number }

-- Rayon d'une branche d'arc au centre, et distance entre la détente et le talon de crosse (weapons.py).
local BOW_RADIUS = 0.16
local CROSSBOW_BUTT = 1.6
-- Pièces de prise : le manche de l'arme tient dans la main.
local GRIP_ROLES: { [string]: boolean } = { cuir = true, bois = true }
-- Un manche est étroit. Plus large que cela, la pièce « cuir » ou « bois » est autre chose (lanière de
-- fouet, fanion de lance) et ne sert pas à placer la main.
local GRIP_WIDTH = 0.75
-- Catégories dont la poignée de cuir est centrée sur le point de prise des modèles.
local LEATHER_GRIP: { [string]: boolean } = { epees = true, dagues = true }
-- Distance entre le bas de la pièce « cuir » et le point de prise, pour les armes dont cette pièce porte
-- aussi des lanières plus haut (masses, fouets) ou plus bas (bâtons) que la poignée (weapons.py).
local BUTT_TO_GRIP: { [string]: number } = {
	haches = 0.57,
	masses = 0.6,
	fleaux = 0.6,
	batons_feu = 2.1,
	batons_givre = 2.1,
	batons_lumiere = 2.1,
	batons_damnes = 2.1,
}
-- Écart minimal entre la tête et le manche pour dire de quel côté elle est (haches doubles : aucun).
local HEAD_OFFSET = 0.12

local IDENTITY: Basis = { lateral = { 1, 0, 0 }, long = { 0, 1, 0 } }

function WeaponAccess.isAllowed(info: AccessInfo): boolean
	if info.isStudio then
		return true
	end
	if info.creatorId <= 0 then
		return false
	end
	if info.creatorType == "User" then
		return info.userId == info.creatorId
	end
	-- Jeu détenu par un groupe : seul le propriétaire du groupe est le créateur.
	return info.creatorType == "Group" and info.groupOwnerId == info.userId
end

-- "epe_14" -> "EPE-14" ; les armes de départ gardent leur identifiant ("haches_001").
function WeaponAccess.modelName(weaponId: string): string
	local code, number = string.match(weaponId, "^(%a%a%a)_(%d%d)$")
	if code and number then
		return string.upper(code) .. "-" .. number
	end
	return weaponId
end

function WeaponAccess.weaponId(modelName: string): string
	return (string.lower((string.gsub(modelName, "-", "_"))))
end

-- Modèle d'une arme dans ReplicatedStorage.WeaponVisuals (rangé dans un sous-dossier).
function WeaponAccess.findModel(folder: any, weaponId: string): any
	return folder:FindFirstChild(WeaponAccess.modelName(weaponId), true)
end

function WeaponAccess.parts(model: any): { any }
	local list = {}
	for _, child in model:GetDescendants() do
		if child:IsA("BasePart") then
			table.insert(list, child)
		end
	end
	return list
end

-- Traduit des BasePart en pièces : rôle tiré du nom ("EPE-01_cuir"), boîte alignée sur les axes.
function WeaponAccess.pieces(parts: { any }): { Piece }
	local list: { Piece } = {}
	for _, part in parts do
		local cf, size = part.CFrame, part.Size
		local position = cf.Position
		local x, y, z = cf.XVector, cf.YVector, cf.ZVector
		table.insert(list, {
			role = string.match(part.Name, "_([^_]+)$") or "",
			center = { position.X, position.Y, position.Z },
			half = {
				(math.abs(x.X) * size.X + math.abs(y.X) * size.Y + math.abs(z.X) * size.Z) / 2,
				(math.abs(x.Y) * size.X + math.abs(y.Y) * size.Y + math.abs(z.Y) * size.Z) / 2,
				(math.abs(x.Z) * size.X + math.abs(y.Z) * size.Y + math.abs(z.Z) * size.Z) / 2,
			},
		})
	end
	return list
end

-- Boîte englobante des pièces (toutes, ou d'un seul rôle) ; nil s'il n'y en a aucune.
local function bounds(pieces: { Piece }, role: string?): (Vec?, Vec?)
	local low: Vec = { math.huge, math.huge, math.huge }
	local high: Vec = { -math.huge, -math.huge, -math.huge }
	local found = false
	for _, piece in pieces do
		if role == nil or piece.role == role then
			found = true
			for i = 1, 3 do
				low[i] = math.min(low[i], piece.center[i] - piece.half[i])
				high[i] = math.max(high[i], piece.center[i] + piece.half[i])
			end
		end
	end
	if not found then
		return nil, nil
	end
	return low, high
end

local function middle(low: Vec, high: Vec): Vec
	return { (low[1] + high[1]) / 2, (low[2] + high[2]) / 2, (low[3] + high[3]) / 2 }
end

-- Vrai si la pièce est étroite en travers de l'arme (`long` = axe de l'arme).
local function narrow(piece: Piece, long: number): boolean
	for i = 1, 3 do
		if i ~= long and piece.half[i] * 2 > GRIP_WIDTH then
			return false
		end
	end
	return true
end

-- Centre moyen des pièces de prise étroites (toutes les prises, ou un seul rôle).
local function gripPoint(pieces: { Piece }, long: number, role: string?): Vec?
	local sum: Vec = { 0, 0, 0 }
	local count = 0
	for _, piece in pieces do
		local wanted = if role then piece.role == role else GRIP_ROLES[piece.role] == true
		if wanted and narrow(piece, long) then
			count += 1
			for i = 1, 3 do
				sum[i] += piece.center[i]
			end
		end
	end
	if count == 0 then
		return nil
	end
	return { sum[1] / count, sum[2] / count, sum[3] / count }
end

local function signOf(value: number): number
	return if value < 0 then -1 else 1
end

local function axisVector(axis: number, sign: number): Vec
	local v: Vec = { 0, 0, 0 }
	v[axis] = sign
	return v
end

local function axisOf(v: Vec): (number, number)
	local best = 1
	for i = 2, 3 do
		if math.abs(v[i]) > math.abs(v[best]) then
			best = i
		end
	end
	return best, signOf(v[best])
end

local function cross(a: Vec, b: Vec): Vec
	return { a[2] * b[3] - a[3] * b[2], a[3] * b[1] - a[1] * b[3], a[1] * b[2] - a[2] * b[1] }
end

-- Axe le plus long de la boîte, et le plus large des deux autres.
local function longAndWide(low: Vec, high: Vec): (number, number)
	local size = { high[1] - low[1], high[2] - low[2], high[3] - low[3] }
	local long = axisOf(size)
	local first = if long == 1 then 2 else 1
	local second = if long == 3 then 2 else 3
	return long, if size[first] >= size[second] then first else second
end

-- Repère d'import relevé sur un fléau (manche au point de prise, boule sur le côté). Tous les modèles
-- ont été importés de la même façon : un seul relevé suffit.
function WeaponAccess.reference(pieces: { Piece }): Basis?
	local low, high = bounds(pieces)
	local headLow, headHigh = bounds(pieces, "metal")
	if not low or not high or not headLow or not headHigh then
		return nil
	end
	local long = longAndWide(low, high)
	-- Les fléaux à lanière de cuir ne donnent pas de point de prise fiable : ils sont écartés.
	local grip = gripPoint(pieces, long, "cuir")
	if not grip then
		return nil
	end
	local box, head = middle(low, high), middle(headLow, headHigh)
	local side: number? = nil
	for i = 1, 3 do
		if
			i ~= long
			and (side == nil or math.abs(head[i] - grip[i]) > math.abs(head[side] - grip[side]))
		then
			side = i
		end
	end
	local lateral = side :: number
	if math.abs(head[lateral] - grip[lateral]) < 0.1 then
		return nil
	end
	return {
		long = axisVector(long, signOf(box[long] - grip[long])),
		lateral = axisVector(lateral, signOf(head[lateral] - grip[lateral])),
	}
end

-- Premier fléau du dossier des modèles qui donne un repère d'import fiable.
function WeaponAccess.importBasis(folder: any): Basis?
	for _, model in folder:GetDescendants() do
		if model:IsA("Model") and string.sub(WeaponAccess.weaponId(model.Name), 1, 3) == "fle" then
			local basis = WeaponAccess.reference(WeaponAccess.pieces(WeaponAccess.parts(model)))
			if basis then
				return basis
			end
		end
	end
	return nil
end

-- Façon de tenir un modèle d'arme selon sa catégorie. La main suit la convention des animations de
-- combat : lame vers l'avant, fil ou branches vers le haut.
function WeaponAccess.hold(category: string, pieces: { Piece }, basis: Basis?): Hold
	local frame = basis or IDENTITY
	local low, high = bounds(pieces)
	assert(low and high, "weapon without pieces")
	local box = middle(low, high)

	if category == "arcs" then
		-- Arc debout, ventre devant, corde vers l'archer ; la poignée est au bord du bois, côté ventre.
		local woodLow, woodHigh = bounds(pieces, "bois")
		local from, to = woodLow or low, woodHigh or high
		local anchor = middle(from, to)
		local axis, sign = axisOf(frame.lateral)
		anchor[axis] = (if sign > 0 then to[axis] else from[axis]) - sign * BOW_RADIUS
		return { forward = frame.lateral, up = frame.long, anchor = anchor }
	end

	if category == "arbaletes" then
		-- Fût devant, arc à plat, carreau dessus ; la main droite doit tomber sur la détente.
		local top = cross(frame.lateral, frame.long)
		local anchor = table.clone(box)
		local axis, sign = axisOf(frame.long)
		anchor[axis] = (if sign > 0 then low[axis] else high[axis]) + sign * CROSSBOW_BUTT
		local woodLow, woodHigh = bounds(pieces, "bois")
		if woodLow and woodHigh then
			local depth = axisOf(top)
			anchor[depth] = (woodLow[depth] + woodHigh[depth]) / 2
		end
		return { forward = frame.long, up = top, anchor = anchor }
	end

	local long, wide = longAndWide(low, high)
	local grip = gripPoint(pieces, long)
	local anchor = table.clone(
		(if LEATHER_GRIP[category] then gripPoint(pieces, long, "cuir") else nil) or grip or box
	)
	local sign = if grip and grip[long] > box[long] then -1 else 1
	local forward = axisVector(long, sign)
	local butt = BUTT_TO_GRIP[category]
	local leatherLow, leatherHigh = bounds(pieces, "cuir")
	if butt and leatherLow and leatherHigh then
		anchor[long] = (if sign > 0 then leatherLow[long] else leatherHigh[long]) + sign * butt
	end
	local upSign = 1
	if category == "haches" or category == "fleaux" then
		local head = box[wide] - anchor[wide]
		if math.abs(head) > HEAD_OFFSET then
			-- Le tranchant d'une hache suit le « haut » de la main ; la boule d'un fléau pend dessous.
			upSign = signOf(head) * (if category == "fleaux" then -1 else 1)
		end
	end
	return { forward = forward, up = axisVector(wide, upSign), anchor = anchor }
end

-- Translation (dans le repère du torse) qui range l'arme dans le dos. `corners` sont les coins de ses pièces,
-- déjà orientés comme au dos. L'arme est collée derrière le plan arrière (jamais dans le corps), centrée en X,
-- et centrée en hauteur sur `midY` tant qu'elle tient entre `yMin` et `yMax` ; trop longue, elle dépasse des
-- deux bouts à parts égales. Les valeurs fixes d'avant (une pose par catégorie) faisaient traverser le dos et
-- dépasser sous les pieds les armes dont la prise n'est pas au milieu.
function WeaponAccess.backShift(corners: { Vec }, limits: BackLimits): Vec
	local low = { math.huge, math.huge, math.huge }
	local high = { -math.huge, -math.huge, -math.huge }
	for _, corner in corners do
		for axis = 1, 3 do
			low[axis] = math.min(low[axis], corner[axis])
			high[axis] = math.max(high[axis], corner[axis])
		end
	end
	local half = (high[2] - low[2]) / 2
	local lowest, highest = limits.yMin + half, limits.yMax - half
	local mid = if lowest <= highest
		then math.clamp(limits.midY, lowest, highest)
		else (limits.yMin + limits.yMax) / 2
	return {
		limits.midX - (low[1] + high[1]) / 2,
		mid - (low[2] + high[2]) / 2,
		limits.plane - low[3],
	}
end

return WeaponAccess
