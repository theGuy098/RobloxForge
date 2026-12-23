--!strict
-- Équipement visible : place l'arme (modèle Blender, sinon des Parts) dans la main du personnage et publie
-- dessus la catégorie et la rareté de l'arme et de l'armure. Le client en déduit les auras. Tient aussi
-- l'arsenal : le créateur du jeu (ou tout joueur en Studio) peut équiper n'importe quelle arme.
-- `build` ne dépend ni d'un Player ni d'un remote : il habille aussi un mannequin en mode Edit, d'où les
-- services chargés à la demande.

local GroupService = game:GetService("GroupService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ClassData = require(Shared.data.ClassData)
local ArmorBuilder = require(Shared.logic.ArmorBuilder)
local ArmorData = require(Shared.data.ArmorData)
local VfxRules = require(Shared.logic.VfxRules)
local WeaponAccess = require(Shared.logic.WeaponAccess)
local WeaponSkin = require(Shared.logic.WeaponSkin)
local WeaponCatalog = require(Shared.data.WeaponCatalog)

local MODEL_NAME = "HeldWeapon"
local REFRESH_SECONDS = 2
local SKIN_ATTRIBUTE = "WeaponSkin" -- skin choisi (1 Origine, 2 Thème, 3 Animation), écrit côté serveur seulement

local LoadoutService = {}

local classCategory: { [string]: string } = {}
for _, def in ClassData.classes do
	if def.weaponCategory then
		classCategory[def.id] = def.weaponCategory
	end
end

local WOOD = Color3.fromRGB(105, 74, 48)
local LEATHER = Color3.fromRGB(62, 44, 34)
local STEEL = Color3.fromRGB(196, 204, 216)
local IRON = Color3.fromRGB(110, 114, 124)

local RARITY_TINT: { [string]: Color3 } = {
	rare = Color3.fromRGB(90, 160, 255),
	epique = Color3.fromRGB(190, 110, 255),
	legendaire = Color3.fromRGB(255, 170, 60),
}

-- Une pièce : taille, position le long de l'arme (l'axe -Z part vers l'avant de la main).
type Piece = {
	size: Vector3,
	at: CFrame,
	color: Color3,
	material: Enum.Material,
	shape: Enum.PartType?,
	core: boolean?,
}

local function piece(
	size: Vector3,
	at: CFrame,
	color: Color3,
	material: Enum.Material,
	core: boolean?,
	shape: Enum.PartType?
): Piece
	return { size = size, at = at, color = color, material = material, core = core, shape = shape }
end

local function along(z: number, x: number?, y: number?): CFrame
	return CFrame.new(x or 0, y or 0, z)
end

local function grip(length: number, center: number): Piece
	return piece(Vector3.new(0.22, 0.22, length), along(center), LEATHER, Enum.Material.Fabric)
end

local function shaft(length: number, center: number): Piece
	return piece(Vector3.new(0.2, 0.2, length), along(center), WOOD, Enum.Material.Wood)
end

local function orb(z: number, color: Color3): Piece
	return piece(Vector3.one * 0.75, along(z), color, Enum.Material.Neon, true, Enum.PartType.Ball)
end

local function staff(color: Color3): { Piece }
	return {
		shaft(4.2, -0.9),
		piece(Vector3.new(0.45, 0.45, 0.25), along(-3), IRON, Enum.Material.Metal),
		orb(-3.45, color),
	}
end

local SHAPES: { [string]: { Piece } } = {
	epees = {
		grip(0.9, 0.1),
		piece(Vector3.new(1.1, 0.22, 0.22), along(-0.45), IRON, Enum.Material.Metal),
		piece(Vector3.new(0.42, 0.12, 3), along(-2), STEEL, Enum.Material.Metal, true),
		piece(
			Vector3.new(0.12, 0.3, 0.3),
			along(-3.5) * CFrame.Angles(math.rad(45), 0, 0),
			STEEL,
			Enum.Material.Metal
		),
	},
	dagues = {
		grip(0.7, 0.1),
		piece(Vector3.new(0.7, 0.18, 0.18), along(-0.35), IRON, Enum.Material.Metal),
		piece(Vector3.new(0.3, 0.1, 1.4), along(-1.1), STEEL, Enum.Material.Metal, true),
	},
	haches = {
		shaft(3, -0.8),
		piece(Vector3.new(1.2, 0.16, 0.9), along(-1.95, 0.6), STEEL, Enum.Material.Metal, true),
		piece(Vector3.new(0.4, 0.3, 0.5), along(-1.95), IRON, Enum.Material.Metal),
	},
	lances = {
		shaft(5, -1.4),
		piece(Vector3.new(0.35, 0.12, 1.1), along(-4.4), STEEL, Enum.Material.Metal, true),
	},
	arcs = {
		grip(0.7, 0),
		piece(
			Vector3.new(0.16, 1.7, 0.16),
			CFrame.new(0, 1.05, 0.25) * CFrame.Angles(math.rad(22), 0, 0),
			WOOD,
			Enum.Material.Wood,
			true
		),
		piece(
			Vector3.new(0.16, 1.7, 0.16),
			CFrame.new(0, -1.05, 0.25) * CFrame.Angles(math.rad(-22), 0, 0),
			WOOD,
			Enum.Material.Wood
		),
		piece(Vector3.new(0.04, 3.4, 0.04), CFrame.new(0, 0, 0.62), STEEL, Enum.Material.Fabric),
	},
	arbaletes = {
		piece(Vector3.new(0.3, 0.3, 2), along(-0.7), WOOD, Enum.Material.Wood),
		piece(Vector3.new(2.2, 0.16, 0.22), along(-1.6), IRON, Enum.Material.Metal, true),
		piece(Vector3.new(0.08, 0.08, 1.3), along(-1.3, 0, 0.2), STEEL, Enum.Material.Metal),
	},
	masses = {
		shaft(2.4, -0.6),
		piece(Vector3.new(0.9, 0.9, 1), along(-2.1), IRON, Enum.Material.Metal, true),
		piece(Vector3.new(1.15, 0.3, 0.3), along(-2.1), STEEL, Enum.Material.Metal),
		piece(Vector3.new(0.3, 1.15, 0.3), along(-2.1), STEEL, Enum.Material.Metal),
	},
	fleaux = {
		shaft(1.8, -0.4),
		piece(Vector3.new(0.12, 0.12, 0.8), along(-1.65), IRON, Enum.Material.Metal),
		piece(Vector3.one * 0.85, along(-2.4), IRON, Enum.Material.Metal, true, Enum.PartType.Ball),
		piece(Vector3.new(1.15, 0.16, 0.16), along(-2.4), STEEL, Enum.Material.Metal),
		piece(Vector3.new(0.16, 1.15, 0.16), along(-2.4), STEEL, Enum.Material.Metal),
	},
	batons_feu = staff(Color3.fromRGB(255, 110, 30)),
	batons_givre = staff(Color3.fromRGB(130, 210, 255)),
	batons_lumiere = staff(Color3.fromRGB(255, 232, 150)),
	batons_damnes = staff(Color3.fromRGB(140, 50, 180)),
}

local RARITY_RANK: { [string]: number } = { commun = 1, rare = 2, epique = 3, legendaire = 4 }
local weaponById: { [string]: WeaponCatalog.Weapon } = {}
for _, weapon in WeaponCatalog.weapons do
	weaponById[weapon.id] = weapon
end

-- Arme la plus forte possédée dans une catégorie (même classement que VfxRules.pickWeapon).
local function bestOwnedDefId(items: { [string]: any }, category: string): string?
	local best: string? = nil
	local bestScore = -1
	for _, item in items do
		local defId = item.defId
		if
			type(defId) == "string"
			and weaponById[defId] ~= nil
			and weaponById[defId].category == category
		then
			local score = (RARITY_RANK[item.rarity] or 1) * 1e9 + (item.power or 0)
			if score > bestScore then
				bestScore = score
				best = defId
			end
		end
	end
	return best
end

-- Accès à l'arsenal décidé par le serveur (créateur du jeu, ou tout joueur en Studio).
local access: { [Player]: boolean } = {}

-- Droit sur les skins 2 et 3 (voir setSkinEntitlement). Le skin 1, l'Origine, est offert à tous.
local skinEntitlement: ((Player, string, number) -> boolean)? = nil

local function ownsSkin(player: Player, key: string, index: number): boolean
	if WeaponSkin.isFree(index) or access[player] == true then
		return true
	end
	local check = skinEntitlement
	return check ~= nil and check(player, key, index) == true
end

-- Skin à afficher pour ce joueur : son choix, sinon l'Origine. Le choix passe par la même validation que
-- setSkin, au cas où un autre code serveur aurait écrit l'attribut sans elle.
local function skinFor(player: Player?, key: string): number
	if player == nil then
		return 1
	end
	local verdict = WeaponSkin.validate(
		key,
		player:GetAttribute(SKIN_ATTRIBUTE),
		function(index: number): boolean
			return ownsSkin(player, key, index)
		end
	)
	return verdict.index
end

-- Repère d'import des modèles (voir WeaponAccess.reference), relevé une fois.
local importBasis: WeaponAccess.Basis? = nil

local function weldTo(part: BasePart, anchor: BasePart)
	local joint = Instance.new("WeldConstraint")
	joint.Part0 = anchor
	joint.Part1 = part
	joint.Parent = part
end

local function prepare(part: BasePart)
	-- Une pièce d'arme ne doit pas être ancrée, sinon la main ne peut plus la porter.
	part.Anchored = false
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Massless = true
end

local function toVector(v: WeaponAccess.Vec): Vector3
	return Vector3.new(v[1], v[2], v[3])
end

-- Arme Blender posée sur la main : la lame part vers l'avant, les arcs restent debout, les arbalètes à plat.
local function buildFromModel(
	folder: Instance,
	source: Instance,
	category: string,
	hand: BasePart,
	base: CFrame
): Model?
	local clone = source:Clone()
	local parts: { BasePart } = WeaponAccess.parts(clone)
	if #parts == 0 then
		clone:Destroy()
		return nil
	end
	importBasis = importBasis or WeaponAccess.importBasis(folder)
	local hold = WeaponAccess.hold(category, WeaponAccess.pieces(parts), importBasis)
	local forward, up = toVector(hold.forward), toVector(hold.up)
	-- Repère du modèle -> repère de la main : lame vers -Z (devant), haut de l'arme vers +Y.
	local modelBasis = CFrame.fromMatrix(Vector3.zero, forward, up, forward:Cross(up))
	local handBasis =
		CFrame.fromMatrix(Vector3.zero, Vector3.new(0, 0, -1), Vector3.yAxis, Vector3.xAxis)
	local offset = if category == "arcs" then CFrame.identity else CFrame.new(0, 0, 0.1)
	local placement = base
		* offset
		* handBasis
		* modelBasis:Inverse()
		* CFrame.new(-toVector(hold.anchor))

	local core = parts[1]
	for _, part in parts do
		if
			math.max(part.Size.X, part.Size.Y, part.Size.Z)
			> math.max(core.Size.X, core.Size.Y, core.Size.Z)
		then
			core = part
		end
	end

	local model = Instance.new("Model")
	model.Name = MODEL_NAME
	-- Les pièces vont être renommées Core et Piece : le rôle (cuir, tranchant...) passe d'abord en attribut,
	-- sinon WeaponSkin ne retrouve plus rien à peindre.
	WeaponSkin.tagRoles(parts)
	for _, part in parts do
		-- Une soudure restée dans le modèle d'origine gênerait le rangement dans le dos.
		for _, child in part:GetChildren() do
			if child:IsA("JointInstance") or child:IsA("WeldConstraint") then
				child:Destroy()
			end
		end
		prepare(part)
		part.CFrame = placement * part.CFrame
		part.Name = if part == core then "Core" else "Piece"
		weldTo(part, hand)
		part.Parent = model
	end
	clone:Destroy()

	-- Points d'accroche de la traînée, aux deux bouts de la plus grande dimension de la lame.
	local size = core.Size
	local half = if size.X >= size.Y and size.X >= size.Z
		then Vector3.new(size.X / 2, 0, 0)
		elseif size.Y >= size.Z then Vector3.new(0, size.Y / 2, 0)
		else Vector3.new(0, 0, size.Z / 2)
	local tip = Instance.new("Attachment")
	tip.Name = "TrailTip"
	tip.Position = -half
	tip.Parent = core
	local foot = Instance.new("Attachment")
	foot.Name = "TrailBase"
	foot.Position = half
	foot.Parent = core
	model.PrimaryPart = core
	return model
end

-- Arme rangée dans le dos : l'orientation est fixe par catégorie (repère du torse, +Z = le dos), la position
-- se calcule pour chaque arme (WeaponAccess.backShift) d'après ses vraies dimensions et l'armure portée.
-- Avant, une pose fixe par catégorie faisait traverser l'armure à certaines armes et dépasser sous les
-- pieds les lances, bâtons et fléaux dont la prise n'est pas au milieu.
local BLADE_BASE = CFrame.Angles(math.rad(-90), 0, 0) * CFrame.Angles(0, 0, math.rad(90)) -- lame vers le bas
local HEAD_BASE = CFrame.Angles(math.rad(90), 0, 0) * CFrame.Angles(0, 0, math.rad(90)) -- tête vers le haut

local function backOrientation(tiltDegrees: number, base: CFrame): CFrame
	return CFrame.Angles(0, 0, math.rad(tiltDegrees)) * base
end

-- Inclinaison (degrés) de chaque catégorie : une lance de 10 studs doit pencher beaucoup pour ne pas
-- dépasser des pieds et de la tête ; une épée ou une hache restent proches de la verticale.
local BACK_BLADE = backOrientation(-35, BLADE_BASE)
local BACK: { [string]: CFrame } = {
	-- Tenu en main, l'arc est dans le plan vertical devant-derrière : un quart de tour le plaque au dos.
	arcs = backOrientation(30, CFrame.Angles(0, math.rad(90), 0)),
	-- L'arbalète est tenue à plat : un quart de tour autour du fût la plaque au dos.
	arbaletes = backOrientation(-35, BLADE_BASE * CFrame.Angles(0, 0, math.rad(90))),
	lances = backOrientation(45, HEAD_BASE),
	batons_feu = backOrientation(40, HEAD_BASE),
	batons_givre = backOrientation(40, HEAD_BASE),
	batons_lumiere = backOrientation(40, HEAD_BASE),
	batons_damnes = backOrientation(40, HEAD_BASE),
}

-- Réglages du rangement dans le dos (studs, repère du torse).
local BACK_GAP = 0.05 -- l'arme ne touche pas l'armure
local BACK_MID_Y = 0.3 -- centre voulu en hauteur : le milieu du dos
local BACK_MID_X = 0.25 -- un peu à droite : la poignée dépasse de l'épaule droite
local BACK_ANKLE = 0.3 -- l'arme descend jusqu'à la cheville au plus
local BACK_ABOVE_HEAD = 1.9 -- ... et monte au plus de la hauteur de la tête
local BACK_ZONE_Y_LOW, BACK_ZONE_Y_HIGH, BACK_ZONE_X = -1.6, 1.0, 1.3 -- zone du dos où l'armure compte
local FEET_DEFAULT_Y, HEAD_DEFAULT_Y = -3.2, 2.2 -- R15 standard, si un os manque

-- Limites du rangement pour ce personnage : plan arrière (torse nu ou armure la plus épaisse dans le dos),
-- cheville, haut de la tête.
local function backLimits(character: Model, torso: BasePart): WeaponAccess.BackLimits
	local plane = torso.Size.Z / 2
	for _, folder in character:GetChildren() do
		if folder:IsA("Folder") and string.sub(folder.Name, 1, 6) == "Armor_" then
			for _, part in folder:GetChildren() do
				if part:IsA("BasePart") then
					local cf = torso.CFrame:ToObjectSpace(part.CFrame)
					local at = cf.Position
					if
						at.Y > BACK_ZONE_Y_LOW
						and at.Y < BACK_ZONE_Y_HIGH
						and math.abs(at.X) < BACK_ZONE_X
					then
						local h = part.Size / 2
						local reach = math.abs(cf.RightVector.Z) * h.X
							+ math.abs(cf.UpVector.Z) * h.Y
							+ math.abs(cf.LookVector.Z) * h.Z
						plane = math.max(plane, at.Z + reach)
					end
				end
			end
		end
	end
	local yMin, headTop = FEET_DEFAULT_Y, HEAD_DEFAULT_Y
	local foot = character:FindFirstChild("LeftFoot") or character:FindFirstChild("RightFoot")
	if foot and foot:IsA("BasePart") then
		yMin = torso.CFrame:PointToObjectSpace(foot.Position).Y - foot.Size.Y / 2
	end
	local head = character:FindFirstChild("Head")
	if head and head:IsA("BasePart") then
		headTop = torso.CFrame:PointToObjectSpace(head.Position).Y + head.Size.Y / 2
	end
	return {
		plane = plane + BACK_GAP,
		yMin = yMin + BACK_ANKLE,
		yMax = headTop + BACK_ABOVE_HEAD,
		midY = BACK_MID_Y,
		midX = BACK_MID_X,
	}
end

-- Met l'arme tenue dans le dos ou la rend à la main, selon l'attribut « Sheathed ».
local function carry(character: Model)
	local model = character:FindFirstChild(MODEL_NAME)
	if not model then
		return
	end
	local category = character:GetAttribute("WeaponCategory")
	local left = category == "arcs" or category == "arbaletes"
	local hand = character:FindFirstChild(if left then "LeftHand" else "RightHand")
	local torso = character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso")
	if not hand or not torso or not hand:IsA("BasePart") or not torso:IsA("BasePart") then
		return
	end
	local sheathed = character:GetAttribute("Sheathed") == true
	local anchor = if sheathed then torso else hand
	local moves: { { part: BasePart, weld: WeldConstraint, held: CFrame } } = {}
	for _, part in model:GetDescendants() do
		if not part:IsA("BasePart") then
			continue
		end
		local weld = part:FindFirstChildOfClass("WeldConstraint")
		if not weld or weld.Part0 == anchor then
			continue
		end
		local held = part:GetAttribute("Grip") -- position dans la main, gardée pour dégainer
		if typeof(held) ~= "CFrame" then
			held = hand.CFrame:ToObjectSpace(part.CFrame)
			part:SetAttribute("Grip", held)
		end
		table.insert(moves, { part = part, weld = weld, held = held :: CFrame })
	end
	if #moves == 0 then
		return
	end
	local base = hand.CFrame
	if sheathed then
		local orientation = BACK[category :: any] or BACK_BLADE
		local corners: { WeaponAccess.Vec } = {}
		for _, move in moves do
			local frame = orientation * move.held
			local half = move.part.Size / 2
			for _, sx in { -1, 1 } do
				for _, sy in { -1, 1 } do
					for _, sz in { -1, 1 } do
						local corner = frame * Vector3.new(sx * half.X, sy * half.Y, sz * half.Z)
						table.insert(corners, { corner.X, corner.Y, corner.Z })
					end
				end
			end
		end
		local shift = WeaponAccess.backShift(corners, backLimits(character, torso))
		base = torso.CFrame * CFrame.new(shift[1], shift[2], shift[3]) * orientation
	end
	for _, move in moves do
		move.weld:Destroy()
		move.part.CFrame = base * move.held
		local joint = Instance.new("WeldConstraint")
		joint.Part0 = anchor :: BasePart
		joint.Part1 = move.part
		joint.Parent = move.part
	end
end

-- Forme de secours en Parts, quand le modèle Blender manque dans la place.
local function buildShape(category: string, rarity: string, hand: BasePart, base: CFrame): Model
	local model = Instance.new("Model")
	model.Name = MODEL_NAME
	for _, spec in SHAPES[category] or SHAPES.epees do
		local part = Instance.new("Part")
		part.Name = if spec.core then "Core" else "Piece"
		if spec.shape then
			part.Shape = spec.shape
		end
		part.Size = spec.size
		part.Color = spec.color
		part.Material = spec.material
		if spec.core then
			local tint = RARITY_TINT[rarity]
			if tint then
				part.Color = spec.color:Lerp(tint, 0.65)
				if rarity == "legendaire" then
					part.Material = Enum.Material.Neon
				end
			end
		end
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.Massless = true
		part.CFrame = base * spec.at
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = hand
		weld.Part1 = part
		weld.Parent = part
		part.Parent = model
		if spec.core then
			-- Points d'accroche de la traînée, aux deux bouts de la plus grande dimension.
			local size = spec.size
			local half = if size.Y > size.Z
				then Vector3.new(0, size.Y / 2, 0)
				else Vector3.new(0, 0, size.Z / 2)
			local tip = Instance.new("Attachment")
			tip.Name = "TrailTip"
			tip.Position = -half
			tip.Parent = part
			local foot = Instance.new("Attachment")
			foot.Name = "TrailBase"
			foot.Position = half
			foot.Parent = part
			model.PrimaryPart = part
		end
	end
	return model
end

-- Décalage latéral (studs, vers l'extérieur du corps, dans le repère de la main) de la prise, par catégorie.
-- Mesuré au repos, bras le long du corps, sur les 27 armes de chaque catégorie (arcs : grille 0 à 0,6, enfoncement
-- 0,37 à 0,00 à 0,6).
local HAND_OUTWARD: { [string]: number } =
	{ haches = 0.4, fleaux = 0.4, arbaletes = 0.1, arcs = 0.6 }

-- Pose l'arme sur un personnage (joueur ou mannequin) et publie catégorie, identifiant et rareté.
local function dress(character: Model, category: string, rarity: string, defId: string?): Model?
	local old = character:FindFirstChild(MODEL_NAME)
	if old then
		old:Destroy()
	end
	-- Les arcs et les arbalètes se tiennent de la main gauche (la droite encoche et recharge).
	local left = category == "arcs" or category == "arbaletes"
	local hand = character:FindFirstChild(if left then "LeftHand" else "RightHand")
		or character:FindFirstChild(if left then "Left Arm" else "Right Arm")
	local model: Model? = nil
	if hand ~= nil and hand:IsA("BasePart") then
		local offset = if hand.Name == "RightHand" or hand.Name == "LeftHand"
			then CFrame.new(0, -0.1, 0)
			else CFrame.new(0, -1, 0)
		-- L'arbalète recule d'un bras : la détente tombe près de la main droite.
		if category == "arbaletes" then
			offset *= CFrame.new(0, 0, 0.9)
		end
		-- Écarte l'arme du corps : bras le long du corps, la tête d'une hache ou la boule d'un fléau
		-- touchait la hanche (enfoncement jusqu'à 0,39 stud avant, mesuré sur les 27 armes de la catégorie).
		local outward = HAND_OUTWARD[category]
		if outward ~= nil then
			offset *= CFrame.new(if hand.Name == "LeftHand" then -outward else outward, 0, 0)
		end
		local base = hand.CFrame * offset
		local folder = ReplicatedStorage:FindFirstChild("WeaponVisuals")
		local source = if folder and defId then WeaponAccess.findModel(folder, defId) else nil
		local built = if folder and source
			then buildFromModel(folder, source, category, hand, base)
			else nil
		local held: Model = built or buildShape(category, rarity, hand, base)
		if built == nil and defId ~= nil then
			warn("[RobloxForge] modèle d'arme introuvable : " .. WeaponAccess.modelName(defId))
		end
		held:SetAttribute("FromBlender", built ~= nil)
		if built ~= nil and source ~= nil then
			-- Skin choisi par le joueur (1 Origine, 2 Thème du nom, 3 Animation), puis palier de rareté.
			local owner = Players:GetPlayerFromCharacter(character)
			WeaponSkin.apply(held, source.Name, skinFor(owner, source.Name), rarity)
		end
		held.Parent = character
		model = held
	end
	character:SetAttribute("WeaponCategory", category)
	character:SetAttribute("WeaponId", defId)
	character:SetAttribute("WeaponRarity", rarity)
	if model then
		carry(character)
	end
	return model
end

-- Équipe n'importe quelle arme du catalogue sur un personnage, sans joueur ni remote. Renvoie le modèle
-- « HeldWeapon » (attribut FromBlender faux si c'est la forme de secours), ou nil si l'arme est inconnue
-- ou si le personnage n'a pas la main voulue.
function LoadoutService.build(character: Model, defId: string, rarity: string?): Model?
	local weapon = weaponById[defId]
	if weapon == nil then
		return nil
	end
	return dress(character, weapon.category, rarity or weapon.rarity, defId)
end

-- Vrai si l'arme tenue existe et reste soudée au personnage (le chargement de l'avatar peut remplacer
-- les mains).
local function attached(character: Model): boolean
	local model = character:FindFirstChild(MODEL_NAME)
	local part = model and model:FindFirstChildWhichIsA("BasePart")
	local joint = part and part:FindFirstChildOfClass("WeldConstraint")
	local anchor = joint and joint.Part0
	return anchor ~= nil and anchor:IsDescendantOf(character)
end

-- Arme choisie dans l'arsenal : gardée après la mort, jusqu'à un autre choix (ici ou dans l'inventaire).
local arsenal: { [Player]: string } = {}

local function setArsenal(player: Player, defId: string?)
	arsenal[player] = defId :: any
	player:SetAttribute("ArsenalWeapon", defId)
end

function LoadoutService.clearArsenal(player: Player)
	setArsenal(player, nil)
end

-- Décision du serveur ; l'attribut « ArsenalAccess » ne sert au client qu'à montrer la page.
local function canUseArsenal(player: Player): boolean
	local known = access[player]
	if known ~= nil then
		return known
	end
	local group = game.CreatorType == Enum.CreatorType.Group
	local info: WeaponAccess.AccessInfo = {
		isStudio = RunService:IsStudio(),
		userId = player.UserId,
		creatorType = if group then "Group" else "User",
		creatorId = game.CreatorId,
	}
	if group and not info.isStudio then
		local ok, result = pcall(function(): any
			return GroupService:GetGroupInfoAsync(game.CreatorId)
		end)
		if not ok then
			return false -- rien n'est mémorisé : le prochain appel réessaie
		end
		info.groupOwnerId = if result.Owner then result.Owner.Id else nil
	end
	local allowed = WeaponAccess.isAllowed(info)
	access[player] = allowed
	player:SetAttribute("ArsenalAccess", allowed)
	return allowed
end

local function refresh(player: Player)
	local DataService = require(script.Parent.Parent.persistence.DataService)
	local character = player.Character
	local data = DataService.get(player)
	if character == nil or data == nil or character.Parent == nil then
		return
	end
	local items = (data :: any).items
	-- Armures portées : habille le personnage (visible de tous) et publie type et rareté pour les auras.
	local worn: { [string]: any } = {}
	for _, slot in ArmorData.slots do
		local uid = if data.equipment then data.equipment[slot] else nil
		local item = if uid then items[uid] else nil
		local pieceId = if item and ArmorData.byId[item.defId] then item.defId else nil
		if pieceId then
			worn[slot] = item
		end
		local attr = "Worn_" .. slot
		if
			character:GetAttribute(attr) ~= pieceId
			or (pieceId and character:FindFirstChild("Armor_" .. slot) == nil)
		then
			character:SetAttribute(attr, pieceId)
			if pieceId then
				ArmorBuilder.attach(character, pieceId)
			else
				ArmorBuilder.clear(character, slot)
			end
		end
	end
	local armorType, armorRarity = VfxRules.pickArmor(worn)
	character:SetAttribute("ArmorType", armorType)
	character:SetAttribute("ArmorRarity", armorRarity)

	local category: any, rarity: any
	local defId: string?
	local chosen = arsenal[player]
	local equipped = if data.equippedWeaponId then items[data.equippedWeaponId] else nil
	if chosen then
		local weapon = weaponById[chosen]
		category, rarity, defId = weapon.category, weapon.rarity, chosen
	elseif equipped then
		-- Arme choisie par le joueur : n'importe quelle arme possédée, sans limite de classe.
		local weapon = weaponById[equipped.defId]
		category = if weapon then weapon.category else "epees"
		rarity = equipped.rarity
		defId = equipped.defId
	else
		category, rarity = VfxRules.pickWeapon(
			items,
			WeaponCatalog.weapons :: any,
			if data.classId then classCategory[data.classId] else nil
		)
		defId = bestOwnedDefId(items, category) or (category .. "_001")
	end
	if
		character:GetAttribute("WeaponCategory") == category
		and character:GetAttribute("WeaponRarity") == rarity
		and character:GetAttribute("WeaponId") == defId
		and attached(character)
	then
		return
	end
	dress(character, category, rarity, defId)
end

local function safeRefresh(player: Player)
	local ok, err = pcall(function(): any
		refresh(player)
		return nil
	end)
	if not ok then
		warn("[RobloxForge] équipement visible : " .. tostring(err))
	end
end

LoadoutService.refresh = safeRefresh
LoadoutService.carry = carry

-- Repeint l'arme tenue avec le skin que le joueur a le droit d'avoir, sans rééquiper.
local function repaintHeld(player: Player)
	local character = player.Character
	local held = character and character:FindFirstChild(MODEL_NAME)
	local key = held and held:GetAttribute(WeaponSkin.KEY_ATTRIBUTE)
	if held and type(key) == "string" then
		WeaponSkin.repaint(held, skinFor(player, key))
	end
end

-- POINT UNIQUE de choix d'un skin : valide l'arme tenue, le numéro (1 à 3) et le droit, puis écrit
-- l'attribut « WeaponSkin » du joueur ; l'arme tenue est repeinte aussitôt. Un refus ne change rien et
-- donne la raison (« unknown_weapon », « bad_index », « locked »). Le remote « WeaponSkinSelect » (voir
-- start) l'appelle ; aucun écran ne l'envoie encore. La vente des skins viendra se brancher sur
-- setSkinEntitlement.
function LoadoutService.setSkin(player: Player, requested: any): WeaponSkin.Verdict
	local character = player.Character
	local held = character and character:FindFirstChild(MODEL_NAME)
	local key = held and held:GetAttribute(WeaponSkin.KEY_ATTRIBUTE)
	local verdict = WeaponSkin.validate(
		if type(key) == "string" then key else nil,
		requested,
		function(index: number): boolean
			return type(key) == "string" and ownsSkin(player, key, index)
		end
	)
	if verdict.ok then
		player:SetAttribute(SKIN_ATTRIBUTE, verdict.index)
	end
	return verdict
end

-- EXTENSION (gamepass, achat de skin) : `check(player, modelKey, index)` répond true si le joueur possède
-- ce skin. Sans fonction, seul l'Origine est offerte ; le créateur et Studio ont tout. L'appelant décide
-- seul de la source du droit (MarketplaceService:UserOwnsGamePassAsync mis en cache, donnée du joueur...) :
-- la fonction ne doit pas céder du temps, elle est appelée à chaque habillage.
function LoadoutService.setSkinEntitlement(check: ((Player, string, number) -> boolean)?)
	skinEntitlement = check
end

-- Le créateur (ou tout joueur en Studio) peut se donner des pièces d'essai.
function LoadoutService.canUseDebug(player: Player): boolean
	return canUseArsenal(player)
end

function LoadoutService.weaponCategory(player: Player): string
	local category = player.Character and player.Character:GetAttribute("WeaponCategory")
	return if type(category) == "string" then category else "epees"
end

local skinWatchers: { [Player]: RBXScriptConnection? } = {}
local appearanceWatchers: { [Player]: RBXScriptConnection? } = {}

local function watch(player: Player)
	-- Un seul abonnement par joueur : « watch » est appelé pour les joueurs déjà là ET par PlayerAdded.
	if appearanceWatchers[player] == nil then
		appearanceWatchers[player] = player.CharacterAppearanceLoaded:Connect(function()
			task.defer(safeRefresh, player)
		end)
	end
	-- Changer l'attribut du skin repeint l'arme tenue sans la reconstruire.
	if skinWatchers[player] == nil then
		skinWatchers[player] = player:GetAttributeChangedSignal(SKIN_ATTRIBUTE):Connect(function()
			repaintHeld(player)
		end)
	end
	task.spawn(function()
		-- Le droit du créateur est connu après coup : l'arme déjà tenue prend alors son skin.
		canUseArsenal(player)
		repaintHeld(player)
	end)
end

function LoadoutService.start()
	local RemoteService = require(script.Parent.Parent.remotes.RemoteService)
	local AuditLog = require(script.Parent.AuditLog)
	Players.PlayerAdded:Connect(watch)
	for _, player in Players:GetPlayers() do
		watch(player)
	end
	Players.PlayerRemoving:Connect(function(player: Player)
		arsenal[player] = nil
		access[player] = nil
		for _, watchers in { skinWatchers, appearanceWatchers } do
			local watcher = watchers[player]
			if watcher then
				watcher:Disconnect()
				watchers[player] = nil
			end
		end
	end)
	-- Choix d'un skin par le joueur : le serveur ne fait que passer le numéro à setSkin (arme tenue, droit).
	RemoteService.on("WeaponSkinSelect", function(player: Player, index: number): any
		return LoadoutService.setSkin(player, index)
	end)
	-- Arsenal : remote présent aussi en ligne, l'autorisation est vérifiée à chaque appel.
	RemoteService.on("ArsenalEquip", function(player: Player, weaponId: string): any
		if not canUseArsenal(player) then
			AuditLog.record("arsenal_denied", { userId = player.UserId }, "warn")
			return { ok = false, reason = "denied" }
		end
		if weaponId ~= "none" and weaponById[weaponId] == nil then
			return { ok = false, reason = "unknown" }
		end
		setArsenal(player, if weaponId == "none" then nil else weaponId)
		safeRefresh(player)
		return { ok = true }
	end)
	task.spawn(function()
		while true do
			for _, player in Players:GetPlayers() do
				safeRefresh(player)
			end
			task.wait(REFRESH_SECONDS)
		end
	end)
end

return LoadoutService
