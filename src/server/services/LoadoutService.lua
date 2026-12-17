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
local WeaponCatalog = require(Shared.data.WeaponCatalog)

local MODEL_NAME = "HeldWeapon"
local REFRESH_SECONDS = 2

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

-- Place de l'arme rangée dans le dos, dans le repère du torse (lame vers -Z et largeur +Y en main).
local BLADE_DOWN = CFrame.new(0.45, 0.65, 0.62)
	* CFrame.Angles(0, 0, math.rad(-35))
	* CFrame.Angles(math.rad(-90), 0, 0)
	* CFrame.Angles(0, 0, math.rad(90))
local HEAD_UP = CFrame.new(0.3, -0.35, 0.65)
	* CFrame.Angles(0, 0, math.rad(25))
	* CFrame.Angles(math.rad(90), 0, 0)
	* CFrame.Angles(0, 0, math.rad(90))
local BACK: { [string]: CFrame } = {
	-- Tenu en main, l'arc est dans le plan vertical devant-derrière : un quart de tour le plaque au dos.
	arcs = CFrame.new(0, 0.1, 0.65)
		* CFrame.Angles(0, 0, math.rad(30))
		* CFrame.Angles(0, math.rad(90), 0),
	-- L'arbalète est tenue à plat : un quart de tour autour du fût la plaque au dos.
	arbaletes = BLADE_DOWN * CFrame.Angles(0, 0, math.rad(90)),
	lances = HEAD_UP,
	batons_feu = HEAD_UP,
	batons_givre = HEAD_UP,
	batons_lumiere = HEAD_UP,
	batons_damnes = HEAD_UP,
}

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
		weld:Destroy()
		local base = if sheathed
			then torso.CFrame * (BACK[category :: any] or BLADE_DOWN)
			else hand.CFrame
		part.CFrame = base * (held :: CFrame)
		local joint = Instance.new("WeldConstraint")
		joint.Part0 = anchor :: BasePart
		joint.Part1 = part
		joint.Parent = part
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
local access: { [Player]: boolean } = {}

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

-- Le créateur (ou tout joueur en Studio) peut se donner des pièces d'essai.
function LoadoutService.canUseDebug(player: Player): boolean
	return canUseArsenal(player)
end

function LoadoutService.weaponCategory(player: Player): string
	local category = player.Character and player.Character:GetAttribute("WeaponCategory")
	return if type(category) == "string" then category else "epees"
end

local function watch(player: Player)
	player.CharacterAppearanceLoaded:Connect(function()
		task.defer(safeRefresh, player)
	end)
	task.spawn(canUseArsenal, player)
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
