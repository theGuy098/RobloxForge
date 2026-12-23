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

-- Palette de chaque thème : trois tons nets, clairs et doux comme les PNJ (teinte principale, liseré clair,
-- accent lumineux). Les ombres, le tissu et l'acier en sont dérivés dans `colors`.
local PALETTE: { [string]: { Color3 } } = {
	braise = {
		Color3.fromRGB(206, 98, 58),
		Color3.fromRGB(244, 226, 190),
		Color3.fromRGB(255, 170, 70),
	},
	givre = {
		Color3.fromRGB(116, 198, 228),
		Color3.fromRGB(236, 246, 252),
		Color3.fromRGB(170, 230, 255),
	},
	foudre = {
		Color3.fromRGB(228, 196, 70),
		Color3.fromRGB(250, 240, 200),
		Color3.fromRGB(255, 245, 140),
	},
	ombre = {
		Color3.fromRGB(122, 98, 170),
		Color3.fromRGB(226, 214, 240),
		Color3.fromRGB(190, 120, 255),
	},
	lumiere = {
		Color3.fromRGB(244, 232, 184),
		Color3.fromRGB(236, 196, 96),
		Color3.fromRGB(255, 244, 190),
	},
	sang = {
		Color3.fromRGB(190, 62, 72),
		Color3.fromRGB(244, 220, 200),
		Color3.fromRGB(255, 100, 100),
	},
	vent = {
		Color3.fromRGB(132, 208, 184),
		Color3.fromRGB(240, 252, 246),
		Color3.fromRGB(170, 255, 220),
	},
	nature = {
		Color3.fromRGB(98, 160, 84),
		Color3.fromRGB(236, 226, 180),
		Color3.fromRGB(170, 235, 110),
	},
	pierre = {
		Color3.fromRGB(178, 160, 118),
		Color3.fromRGB(232, 222, 196),
		Color3.fromRGB(235, 200, 120),
	},
	acier = {
		Color3.fromRGB(120, 140, 170),
		Color3.fromRGB(226, 232, 242),
		Color3.fromRGB(190, 215, 255),
	},
	arcane = {
		Color3.fromRGB(104, 100, 200),
		Color3.fromRGB(222, 218, 246),
		Color3.fromRGB(160, 190, 255),
	},
	venin = {
		Color3.fromRGB(132, 172, 62),
		Color3.fromRGB(238, 240, 196),
		Color3.fromRGB(170, 255, 90),
	},
}

-- Part du ton du thème dans la surface principale (le reste vient de la matière de base, claire). Le tissu
-- prend le thème presque en entier : à 0,45 les thèmes gris (givre, vent, pierre, acier) se confondaient.
local THEME_WEIGHT: { [string]: number } = { plaque = 0.5, cuir = 0.6, tissu = 0.8 }
-- Fraction du ton principal conservée pour les ombres : une ombre reste colorée, jamais noire.
local SHADOW = 0.62

local materialItems: { [string]: Enum.Material }? = nil

-- Matière Roblox d'après son nom (les noms viennent de ArmorMeshPlan, sans API Roblox).
local function materialOf(name: string): Enum.Material
	if materialItems == nil then
		local items: { [string]: Enum.Material } = {}
		for _, item in Enum.Material:GetEnumItems() do
			items[item.Name] = item
		end
		materialItems = items
	end
	return (materialItems :: { [string]: Enum.Material })[name] or Enum.Material.SmoothPlastic
end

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
		then Color3.fromRGB(196, 204, 218)
		elseif material == "cuir" then Color3.fromRGB(178, 128, 88)
		else Color3.fromRGB(234, 228, 210)
	return {
		main = base:Lerp(palette[1], THEME_WEIGHT[material] or 0.45),
		trim = palette[2],
		glow = palette[3],
		dark = palette[1]:Lerp(Color3.new(0, 0, 0), 1 - SHADOW),
		cloth = palette[1],
		gold = Color3.fromRGB(236, 206, 120),
		metal = Color3.fromRGB(178, 186, 200),
	}
end

-- Couleur éclaircie (facteur > 1) ou assombrie (facteur < 1), sans sortir de [0, 1].
local function shade(color: Color3, factor: number): Color3
	return Color3.new(
		math.min(1, color.R * factor),
		math.min(1, color.G * factor),
		math.min(1, color.B * factor)
	)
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
	texture: string?,
	index: number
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
	local materialName = ArmorMeshPlan.materialName(spec.col, material, theme, spec.glow)
	part.Color = shade(
		palette[spec.col] or palette.main,
		ArmorMeshPlan.tone(spec.col, index) * ArmorMeshPlan.light(materialName)
	)
	part.Material = materialOf(materialName)
	part.Reflectance = ArmorMeshPlan.reflectance(spec.col, material, spec.glow)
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
		local role = entree.name:match("__([^_]+)$")
		local volume = if gabarit and gabarit:IsA("MeshPart")
			then gabarit.Size.X * gabarit.Size.Y * gabarit.Size.Z
			else 0
		if
			os
			and os:IsA("BasePart")
			and gabarit
			and gabarit:IsA("MeshPart")
			and not ArmorMeshPlan.isDetail(role or "main", volume)
		then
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

-- Colore les MeshPart d'un modèle importé (GLB, gris à l'import) d'après le thème et la matière de la pièce.
-- Le rôle est le dernier segment du nom : <id>__<Os>__<rôle> (main, trim, glow, dark, cloth, gold, metal).
function ArmorBuilder.recolor(modele: Instance, pieceId: string)
	local piece = ArmorData.byId[pieceId]
	if piece == nil then
		return
	end
	local palette = colors(piece.material, piece.theme)
	local rang = 0
	for _, part in modele:GetDescendants() do
		if part:IsA("MeshPart") then
			rang += 1
			local role = part.Name:match("__([^_]+)$")
			local color = role and palette[role]
			if role and color then
				local materialName = ArmorMeshPlan.materialName(role, piece.material, piece.theme)
				part.Color =
					shade(color, ArmorMeshPlan.tone(role, rang) * ArmorMeshPlan.light(materialName))
				part.Material = materialOf(materialName)
				part.Reflectance = ArmorMeshPlan.reflectance(role, piece.material)
			end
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
		for index, spec in looks do
			local bone = character:FindFirstChild(spec.bone)
			local volume = if bone and bone:IsA("BasePart")
				then spec.size[1] * spec.size[2] * spec.size[3] * basis(bone).X * basis(bone).Y * basis(
					bone
				).Z
				else 0
			if bone and bone:IsA("BasePart") and not ArmorMeshPlan.isDetail(spec.col, volume) then
				partFor(
					spec,
					bone,
					piece.material,
					palette,
					piece.theme,
					ArmorTextures.ids[pieceId],
					index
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
