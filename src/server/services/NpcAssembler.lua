--!strict
-- Assemble un PNJ à partir des maillages importés dans ServerStorage.Assets.Pnj.<categorie>.<id>
-- (MeshParts "<id>__<PartieR15>__<slot>"), selon la composition de shared/logic/NpcComposer.
--
-- Contrat de art/blender/npc_modules.py : toutes les pièces partagent un squelette et une origine
-- (0, 0, 0) entre les pieds. L'origine est lue dans le pivot du maillage ; à défaut, les modèles
-- doivent avoir été importés à l'origine du monde. S'il manque une seule pièce, rien n'est
-- modifié : NpcOutfit prend le relais.

local ServerStorage = game:GetService("ServerStorage")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local NpcComposer = require(ReplicatedStorage:WaitForChild("Shared").logic.NpcComposer)
local AuditLog = require(script.Parent.AuditLog)
local NpcOutfit = require(script.Parent.NpcOutfit)

local NpcAssembler = {}

-- Vrai seulement dans les scripts de mesure de Studio (tools/studio/population_*.luau) : chaque pièce
-- reçoit alors les attributs Slot et Group pour qu'on puisse retrouver visage, cheveux, tenue...
NpcAssembler.tagParts = false

type Piece = {
	limb: string,
	slot: string,
	template: MeshPart,
	-- Placement par rapport à l'origine commune, dans les axes de l'import.
	offset: CFrame,
}

local CATEGORIES = {
	{ field = "outfit", folder = "outfits" },
	{ field = "face", folder = "faces" },
	{ field = "hair", folder = "hairs" },
	{ field = "beard", folder = "beards" },
	{ field = "hat", folder = "hats" },
	{ field = "accessory", folder = "accessories" },
}

-- Plus loin que cela de son origine, un maillage a été déplacé à l'import.
local MAX_REACH = 12
-- Tissu du bassin qui descend à moins de cette hauteur du sol : jupe longue (attribut LongSkirt).
local LONG_SKIRT_HEIGHT = 1.5
-- Pièces de visage qui forment les yeux : cachées au loin.
local EYE_SLOTS: { [string]: boolean } = { blanc = true, yeux = true, pupille = true }

-- Couleurs des slots qui ne dépendent pas du PNJ.
local FIXED: { [string]: Color3 } = {
	blanc = Color3.fromRGB(232, 228, 220),
	pupille = Color3.fromRGB(22, 16, 16),
	metal = Color3.fromRGB(158, 160, 166),
	bois = Color3.fromRGB(122, 86, 54),
	lin = Color3.fromRGB(224, 214, 190),
	paille = Color3.fromRGB(210, 178, 104),
	rouge = Color3.fromRGB(176, 54, 60),
	vert = Color3.fromRGB(86, 128, 68),
	bleu = Color3.fromRGB(60, 124, 168),
	flamme = Color3.fromRGB(255, 196, 92),
}

local MATERIALS: { [string]: Enum.Material } = {
	metal = Enum.Material.Metal,
	flamme = Enum.Material.Neon,
}

local cache: { [string]: { Piece } } = {}
local reported: { [string]: boolean } = {}

local function piecesOf(category: string, id: string): { Piece }?
	local key = category .. "/" .. id
	local cached = cache[key]
	if cached ~= nil then
		return cached
	end
	local assets = ServerStorage:FindFirstChild("Assets")
	local root = assets and assets:FindFirstChild("Pnj")
	local group = root and root:FindFirstChild(category)
	local folder = group and group:FindFirstChild(id)
	if folder == nil then
		return nil
	end
	local pieces: { Piece } = {}
	for _, item in folder:GetDescendants() do
		if not item:IsA("MeshPart") then
			continue
		end
		local names = string.split(item.Name, "__")
		if #names < 3 or names[1] ~= id then
			continue
		end
		local pivot = item.PivotOffset
		local offset = if pivot.Position.Magnitude > 0.01 then pivot:Inverse() else item.CFrame
		if offset.Position.Magnitude > MAX_REACH then
			return nil
		end
		local template = item:Clone()
		template:ClearAllChildren()
		template.Name = "Tenue"
		template.Anchored = false
		template.CanCollide = false
		template.CanTouch = false
		template.CanQuery = false
		template.CastShadow = false
		template.Massless = true
		template.TextureID = ""
		table.insert(pieces, {
			limb = names[2],
			slot = names[3],
			template = template,
			offset = offset,
		})
	end
	if #pieces == 0 then
		return nil
	end
	cache[key] = pieces
	return pieces
end

local function rgb(value: { number }): Color3
	return Color3.fromRGB(value[1], value[2], value[3])
end

-- Mêmes teintes que l'aperçu Blender.
local function slotColor(c: NpcComposer.Composition, slot: string): Color3?
	local skin = rgb(c.skin)
	if slot == "peau" then
		return skin
	elseif slot == "peau_ombre" then
		return skin:Lerp(Color3.fromRGB(150, 74, 60), 0.16)
	elseif slot == "levres" then
		return skin:Lerp(Color3.fromRGB(168, 62, 66), 0.4)
	elseif slot == "bouche" then
		return skin:Lerp(Color3.fromRGB(60, 24, 24), 0.72)
	elseif slot == "cheveux" then
		return rgb(c.hairColor)
	elseif slot == "yeux" then
		return rgb(c.eyeColor)
	elseif slot == "tissu1" then
		return rgb(c.fabric.tissu1)
	elseif slot == "tissu2" then
		return rgb(c.fabric.tissu2)
	elseif slot == "cuir" then
		return rgb(c.fabric.cuir)
	end
	return FIXED[slot]
end

-- Articulations du squelette commun, en coordonnées Roblox (face vers -Z, droite vers +X).
local function skeleton(): { [string]: Vector3 }
	local shoulder = 0.655
	local joints: { [string]: Vector3 } = {
		LowerTorso = Vector3.new(0, 2.7, 0),
		UpperTorso = Vector3.new(0, 3, 0),
		Head = Vector3.new(0, 4.45, 0.02),
	}
	for side, prefix in { [1] = "Right", [-1] = "Left" } do
		joints[prefix .. "UpperArm"] = Vector3.new(side * shoulder, 4.08, 0.02)
		joints[prefix .. "LowerArm"] = Vector3.new(side * (shoulder + 0.15), 3.27, 0.04)
		joints[prefix .. "Hand"] = Vector3.new(side * (shoulder + 0.24), 2.54, -0.08)
		joints[prefix .. "UpperLeg"] = Vector3.new(side * 0.235, 2.62, 0.01)
		joints[prefix .. "LowerLeg"] = Vector3.new(side * 0.27, 1.47, -0.01)
		joints[prefix .. "Foot"] = Vector3.new(side * 0.295, 0.3, 0.04)
	end
	return joints
end

local function attachmentName(limb: string): string?
	for _, joint in NpcOutfit.rig do
		if joint[1] == limb then
			return joint[3] .. "RigAttachment"
		end
	end
	return nil
end

local function attachment(part: Instance, name: string?): Attachment?
	local found = name and part:FindFirstChild(name)
	return if found and found:IsA("Attachment") then found else nil
end

-- Rapproche les articulations du corps R15 de celles pour lesquelles les pièces sont modelées.
local function fitRig(model: Model, build: NpcComposer.Build, joints: { [string]: Vector3 })
	for _, joint in NpcOutfit.rig do
		local childName, parentName = joint[1], joint[2]
		local from: Vector3?, to: Vector3? = joints[parentName], joints[childName]
		local parent = model:FindFirstChild(parentName)
		if from == nil or to == nil or parent == nil then
			continue
		end
		local base = attachment(parent, attachmentName(parentName))
		local target = attachment(parent, joint[3] .. "RigAttachment")
		if base and target then
			local factor = Vector3.new(NpcComposer.limbScale(build, parentName))
			target.Position = base.Position + (to - from) * factor
		end
	end
	NpcOutfit.solveRig(model)
end

local function missing(id: string): nil
	if not reported[id] then
		reported[id] = true
		AuditLog.record("npc_mesh_missing", { module = id }, "warn")
	end
	return nil
end

-- Habille `model` (corps R15 déjà à la bonne corpulence, pas encore déplacé). Renvoie la hauteur
-- des semelles, ou nil si le personnage ne peut pas être assemblé.
function NpcAssembler.assemble(model: Model, c: NpcComposer.Composition): number?
	if model:FindFirstChild("Head") == nil then
		return nil
	end
	local chosen: { { field: string, pieces: { Piece } } } = {}
	for _, category in CATEGORIES do
		local entry = (c :: any)[category.field]
		if entry == nil then
			continue
		end
		local pieces = piecesOf(category.folder, entry.id)
		if pieces == nil then
			return missing(entry.id)
		end
		table.insert(chosen, { field = category.field, pieces = pieces })
	end

	-- L'import peut ou non retourner le personnage : la main droite doit finir du côté +X.
	local turn = CFrame.identity
	local hasFoot = false
	for _, piece in chosen[1].pieces do
		if piece.limb == "RightHand" and piece.offset.Position.X < 0 then
			turn = CFrame.Angles(0, math.pi, 0)
		end
		hasFoot = hasFoot or string.find(piece.limb, "Foot") ~= nil
	end
	if not hasFoot then
		return missing(c.outfit.id)
	end
	local joints = skeleton()
	fitRig(model, c.build, joints)

	local covered: { [string]: boolean } = {}
	local sole = math.huge
	-- Bas du tissu qui couvre le bassin : une jupe longue descend jusqu'aux chevilles.
	local hem = math.huge
	for _, group in chosen do
		for _, piece in group.pieces do
			local limb = model:FindFirstChild(piece.limb)
			local origin: Vector3? = joints[piece.limb]
			if limb == nil or not limb:IsA("BasePart") or origin == nil then
				continue
			end
			local own = attachment(limb, attachmentName(piece.limb))
			local factor = Vector3.new(NpcComposer.limbScale(c.build, piece.limb))
			local placed = turn * piece.offset
			local position = (if own then own.Position else Vector3.zero)
				+ (placed.Position - origin) * factor
			local offset = CFrame.new(position) * placed.Rotation

			local part = piece.template:Clone()
			part.Size *= factor
			local color = slotColor(c, piece.slot)
			if color then
				part.Color = color
			end
			part.Material = MATERIALS[piece.slot] or Enum.Material.SmoothPlastic
			part.CFrame = limb.CFrame * offset
			local weld = Instance.new("Weld")
			weld.Part0 = limb
			weld.Part1 = part
			weld.C0 = offset
			weld.Parent = part
			part.Parent = model
			-- Niveau de détail : le client masque les yeux et les accessoires des PNJ lointains (NpcDetailController).
			if group.field == "accessory" then
				part:SetAttribute("Lod", "accessory")
			elseif group.field == "face" and EYE_SLOTS[piece.slot] then
				part:SetAttribute("Lod", "eyes")
			end
			if NpcAssembler.tagParts then
				part:SetAttribute("Slot", piece.slot)
				part:SetAttribute("Group", group.field)
				part:SetAttribute("Limb", piece.limb)
			end

			if group.field == "outfit" or group.field == "face" then
				covered[piece.limb] = true
			end
			if group.field == "outfit" and string.find(piece.limb, "Foot") then
				sole = math.min(sole, part.Position.Y - part.Size.Y / 2)
			end
			if
				group.field == "outfit"
				and piece.limb == "LowerTorso"
				and (piece.slot == "tissu1" or piece.slot == "tissu2")
			then
				hem = math.min(hem, part.Position.Y - part.Size.Y / 2)
			end
		end
	end

	-- Les membres remplacés par un maillage deviennent invisibles ; les autres prennent la peau.
	for _, joint in NpcOutfit.rig do
		local limb = model:FindFirstChild(joint[1])
		if limb ~= nil and limb:IsA("BasePart") then
			if covered[joint[1]] then
				limb.Transparency = 1
			else
				limb.Color = rgb(c.skin)
			end
		end
	end
	-- Les jambes qui se balancent sortiraient de la jupe rigide : la marche lit cet attribut pour réduire le pas.
	model:SetAttribute("LongSkirt", hem - sole < LONG_SKIRT_HEIGHT)
	return sole
end

return NpcAssembler
