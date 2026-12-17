--!strict
-- Construit les armures sur la poupée R15 (personnage ou mannequin d'aperçu). Deux chemins :
--  - MeshPart (optionnel) : si ReplicatedStorage.ArmorVisuals.<id> contient des MeshPart nommés
--    « <id>__<Os>__<rôle> » (voir docs/armures_meshpart.md), ils sont clonés et soudés à leur os ;
--  - Parts (repli, comportement d'origine) : primitives de data/ArmorLooks.lua.
-- Le serveur l'utilise pour habiller les joueurs, le client pour les aperçus de l'inventaire.
-- Seul le chemin MeshPart lit ReplicatedStorage ; les primitives n'ont aucune dépendance à un service.

local ArmorData = require("../data/ArmorData")
local ArmorLooks = require("../data/ArmorLooks")
local ArmorTextures = require("../data/ArmorTextures")
local ArmorMeshPlan = require("./ArmorMeshPlan")

local ArmorBuilder = {}

local FOLDER_PREFIX = "Armor_"

-- Palette de chaque thème : teinte principale, accent, lueur.
local PALETTE: { [string]: { Color3 } } = {
	braise = {
		Color3.fromRGB(150, 60, 40),
		Color3.fromRGB(235, 130, 50),
		Color3.fromRGB(255, 170, 70),
	},
	givre = {
		Color3.fromRGB(120, 160, 200),
		Color3.fromRGB(200, 230, 250),
		Color3.fromRGB(150, 220, 255),
	},
	foudre = {
		Color3.fromRGB(110, 110, 150),
		Color3.fromRGB(230, 220, 120),
		Color3.fromRGB(255, 245, 140),
	},
	ombre = {
		Color3.fromRGB(60, 50, 80),
		Color3.fromRGB(130, 90, 170),
		Color3.fromRGB(190, 110, 255),
	},
	lumiere = {
		Color3.fromRGB(225, 215, 180),
		Color3.fromRGB(255, 220, 130),
		Color3.fromRGB(255, 244, 190),
	},
	sang = { Color3.fromRGB(120, 30, 40), Color3.fromRGB(190, 50, 60), Color3.fromRGB(255, 70, 80) },
	vent = {
		Color3.fromRGB(150, 190, 170),
		Color3.fromRGB(210, 240, 230),
		Color3.fromRGB(170, 255, 220),
	},
	nature = {
		Color3.fromRGB(80, 110, 60),
		Color3.fromRGB(150, 120, 70),
		Color3.fromRGB(150, 230, 100),
	},
	pierre = {
		Color3.fromRGB(130, 120, 110),
		Color3.fromRGB(180, 165, 140),
		Color3.fromRGB(220, 190, 120),
	},
	acier = {
		Color3.fromRGB(150, 156, 168),
		Color3.fromRGB(205, 210, 220),
		Color3.fromRGB(220, 235, 255),
	},
	arcane = {
		Color3.fromRGB(70, 70, 140),
		Color3.fromRGB(160, 130, 230),
		Color3.fromRGB(150, 180, 255),
	},
	venin = {
		Color3.fromRGB(70, 90, 50),
		Color3.fromRGB(120, 150, 60),
		Color3.fromRGB(150, 255, 90),
	},
}

local MATERIAL: { [string]: Enum.Material } = {
	tissu = Enum.Material.Fabric,
	cuir = Enum.Material.Leather,
	plaque = Enum.Material.Metal,
}
local DARK = Color3.fromRGB(32, 28, 34)

-- Matière Roblox de la partie principale d'une armure en plaque, propre à son thème (sans image envoyée).
local THEME_PLATE: { [string]: Enum.Material } = {
	braise = Enum.Material.CorrodedMetal,
	givre = Enum.Material.Ice,
	foudre = Enum.Material.DiamondPlate,
	ombre = Enum.Material.Slate,
	lumiere = Enum.Material.Marble,
	sang = Enum.Material.Granite,
	vent = Enum.Material.Metal,
	nature = Enum.Material.Basalt,
	pierre = Enum.Material.Rock,
	acier = Enum.Material.Metal,
	arcane = Enum.Material.Glacier,
	venin = Enum.Material.Pebble,
}
local TEXTURE_FACES = {
	Enum.NormalId.Front,
	Enum.NormalId.Back,
	Enum.NormalId.Left,
	Enum.NormalId.Right,
	Enum.NormalId.Top,
}

-- Couleur de chaque rôle (main, trim, glow, dark) pour une pièce.
local function colors(material: string, theme: string): { [string]: Color3 }
	local palette = PALETTE[theme] or PALETTE.acier
	local base = if material == "plaque"
		then Color3.fromRGB(125, 132, 148)
		elseif material == "cuir" then Color3.fromRGB(110, 76, 50)
		else Color3.fromRGB(200, 192, 170)
	return {
		main = base:Lerp(palette[1], if material == "plaque" then 0.22 else 0.45),
		trim = palette[2],
		glow = palette[3],
		dark = DARK:Lerp(palette[1], 0.25),
		cloth = palette[1]:Lerp(Color3.new(0, 0, 0), 0.15),
		gold = Color3.fromRGB(214, 176, 80),
		metal = Color3.fromRGB(150, 156, 168),
	}
end

-- Dimensions de référence d'un os : la tête R15 mesure 2×1×1 mais paraît ~1,3 cube, comme dans l'export Blender.
local function basis(bone: BasePart): Vector3
	if bone.Name == "Head" then
		return Vector3.one * 1.3
	end
	return bone.Size
end

local function partFor(
	spec: any,
	bone: BasePart,
	material: string,
	palette: { [string]: Color3 },
	theme: string,
	texture: string?
): BasePart
	local reference = basis(bone)
	local size = Vector3.new(
		math.max(0.05, spec.size[1] * reference.X),
		math.max(0.05, spec.size[2] * reference.Y),
		math.max(0.05, spec.size[3] * reference.Z)
	)
	local part: BasePart
	if spec.shape == "wedge" then
		part = Instance.new("WedgePart")
	else
		local plain = Instance.new("Part")
		plain.Shape = if spec.shape == "ball"
			then Enum.PartType.Ball
			elseif spec.shape == "cylinder" then Enum.PartType.Cylinder
			else Enum.PartType.Block
		part = plain
	end
	part.Size = size
	part.Color = palette[spec.col] or palette.main
	part.Material = if spec.glow
		then Enum.Material.Neon
		elseif spec.col == "gold" or spec.col == "metal" then Enum.Material.Metal
		elseif spec.col == "cloth" then Enum.Material.Fabric
		elseif material == "plaque" and spec.col == "main" then THEME_PLATE[theme]
			or MATERIAL[material]
		else MATERIAL[material]
	-- Image propre à la pièce (une fois envoyée sur Roblox) sur la matière principale.
	if texture and spec.col == "main" and not spec.glow and spec.shape ~= "ball" then
		for _, face in TEXTURE_FACES do
			local decal = Instance.new("Texture")
			decal.Texture = texture
			decal.Face = face
			decal.StudsPerTileU = 3
			decal.StudsPerTileV = 3
			decal.Parent = part
		end
	end
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Massless = true
	part.Anchored = false
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	local rot = spec.rot
	local offset =
		CFrame.new(spec.pos[1] * reference.X, spec.pos[2] * reference.Y, spec.pos[3] * reference.Z)
	if rot then
		offset = offset * CFrame.Angles(math.rad(rot[1]), math.rad(rot[2]), math.rad(rot[3]))
	end
	part.CFrame = bone.CFrame * offset
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = bone
	weld.Part1 = part
	weld.Parent = part
	return part
end

-- Retire l'armure de cet emplacement.
function ArmorBuilder.clear(character: Model, slot: string)
	local folder = character:FindFirstChild(FOLDER_PREFIX .. slot)
	if folder then
		folder:Destroy()
	end
end

-- Modèle-patron ReplicatedStorage.ArmorVisuals.<id> et sa planification, ou nil, nil si aucun MeshPart exploitable.
local function patron(pieceId: string): (Instance?, ArmorMeshPlan.Plan?)
	local dossier = game:GetService("ReplicatedStorage"):FindFirstChild("ArmorVisuals")
	if dossier == nil then
		return nil, nil
	end
	local modele = dossier:FindFirstChild(pieceId)
	if modele == nil or not (modele:IsA("Model") or modele:IsA("Folder")) then
		return nil, nil
	end
	local noms: { string } = {}
	for _, enfant in modele:GetChildren() do
		if enfant:IsA("MeshPart") then
			table.insert(noms, enfant.Name)
		end
	end
	local plan = ArmorMeshPlan.plan(pieceId, noms)
	if #plan.entrees == 0 then
		return nil, nil
	end
	return modele, plan
end

-- Chemin MeshPart : clone chaque MeshPart du patron et le soude à son os. Convention : le pivot du MeshPart
-- est le centre de son os (décalage nul) ; l'attribut « Decalage » (Vector3, en studs à l'échelle 1) corrige
-- ce décalage. Taille et décalage suivent l'échelle du personnage (Model:ScaleTo).
local function attachMaillages(
	character: Model,
	folder: Folder,
	modele: Instance,
	plan: ArmorMeshPlan.Plan
)
	local facteur = ArmorMeshPlan.facteur(character:GetScale())
	for _, entree in plan.entrees do
		local os = character:FindFirstChild(entree.bone)
		local gabarit = modele:FindFirstChild(entree.name)
		if os and os:IsA("BasePart") and gabarit and gabarit:IsA("MeshPart") then
			local decalage = gabarit:GetAttribute("Decalage")
			local dec = if typeof(decalage) == "Vector3" then decalage :: Vector3 else Vector3.zero
			local piece = gabarit:Clone()
			piece.Name = "ArmorPart"
			piece.Size = gabarit.Size * facteur
			piece.CFrame = os.CFrame * CFrame.new(dec * facteur)
			piece.CanCollide = false
			piece.CanQuery = false
			piece.CanTouch = false
			piece.Massless = true
			piece.Anchored = false
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = os
			weld.Part1 = piece
			weld.Parent = piece
			piece.Parent = folder
		end
	end
end

-- Vrai si la pièce a un patron de maillages (ReplicatedStorage.ArmorVisuals.<id>) exploitable.
function ArmorBuilder.aMaillage(id: string): boolean
	local _, plan = patron(id)
	return plan ~= nil
end

-- Habille `character` (R15) avec la pièce `pieceId` ; remplace l'armure déjà posée à cet emplacement.
-- Prend le chemin MeshPart si le patron existe, sinon les primitives. Renvoie le dossier créé,
-- nil si la pièce est inconnue (ni patron ni primitives).
function ArmorBuilder.attach(character: Model, pieceId: string): Folder?
	local piece = ArmorData.byId[pieceId]
	if piece == nil then
		return nil
	end
	local modele, plan = patron(pieceId)
	local looks = (ArmorLooks :: any)[pieceId]
	if plan == nil and looks == nil then
		return nil
	end
	ArmorBuilder.clear(character, piece.slot)
	local folder = Instance.new("Folder")
	folder.Name = FOLDER_PREFIX .. piece.slot
	if modele ~= nil and plan ~= nil then
		attachMaillages(character, folder, modele, plan)
	else
		local palette = colors(piece.material, piece.theme)
		for _, spec in looks do
			local bone = character:FindFirstChild(spec.bone)
			if bone and bone:IsA("BasePart") then
				partFor(
					spec,
					bone,
					piece.material,
					palette,
					piece.theme,
					ArmorTextures.ids[pieceId]
				).Parent =
					folder
			end
		end
	end
	for _, part in folder:GetChildren() do
		if part:IsA("BasePart") then
			part.Name = "ArmorPart"
		end
	end
	folder.Parent = character
	return folder
end

-- Mannequin R15 minimal (os seulement, aux proportions standard) pour les aperçus.
function ArmorBuilder.mannequin(): Model
	local model = Instance.new("Model")
	model.Name = "Mannequin"
	local function bone(name: string, size: Vector3, at: Vector3): Part
		local part = Instance.new("Part")
		part.Name = name
		part.Size = size
		part.Position = at
		part.Anchored = true
		part.CanCollide = false
		part.Material = Enum.Material.SmoothPlastic
		part.Color = Color3.fromRGB(120, 110, 100)
		part.Parent = model
		return part
	end
	bone("Head", Vector3.new(2, 1, 1), Vector3.new(0, 4.5, 0))
	bone("UpperTorso", Vector3.new(2, 1.6, 1), Vector3.new(0, 3.2, 0))
	bone("LowerTorso", Vector3.new(2, 0.4, 1), Vector3.new(0, 2.2, 0))
	bone("LeftUpperArm", Vector3.new(1, 1.2, 1), Vector3.new(1.5, 3.5, 0))
	bone("RightUpperArm", Vector3.new(1, 1.2, 1), Vector3.new(-1.5, 3.5, 0))
	bone("LeftLowerLeg", Vector3.new(1, 1.2, 1), Vector3.new(0.5, 0.8, 0))
	bone("RightLowerLeg", Vector3.new(1, 1.2, 1), Vector3.new(-0.5, 0.8, 0))
	bone("LeftUpperLeg", Vector3.new(1, 0.8, 1), Vector3.new(0.5, 1.7, 0))
	bone("RightUpperLeg", Vector3.new(1, 0.8, 1), Vector3.new(-0.5, 1.7, 0))
	bone("LeftLowerArm", Vector3.new(1, 1.1, 1), Vector3.new(1.5, 2.5, 0))
	bone("RightLowerArm", Vector3.new(1, 1.1, 1), Vector3.new(-1.5, 2.5, 0))
	bone("LeftHand", Vector3.new(1, 0.3, 1), Vector3.new(1.5, 1.85, 0))
	bone("RightHand", Vector3.new(1, 0.3, 1), Vector3.new(-1.5, 1.85, 0))
	bone("LeftFoot", Vector3.new(1, 0.3, 1), Vector3.new(0.5, 0.05, 0))
	bone("RightFoot", Vector3.new(1, 0.3, 1), Vector3.new(-0.5, 0.05, 0))
	return model
end

return ArmorBuilder
