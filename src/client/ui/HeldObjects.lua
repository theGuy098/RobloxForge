--!strict
-- Objets tenus pendant les gestes : fabrique les pièces décrites dans GestureData.objects et EmoteData.objects, puis
-- les replace à chaque image avec le même calcul que les aperçus (GestureTimeline.place).
-- Pièces locales, sans collision ni requête : rien n'existe sur le serveur.
-- Drapeau `objets3D` : si les vrais modèles de l'objet (data/ObjetsTenusData) sont dans ReplicatedStorage, ils prennent
-- sa place. Les pièces restent, invisibles : elles portent la lumière et la chaleur du métal (ForgeScene les colore).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GestureTimeline = require(Shared.logic.GestureTimeline)
local ObjetsTenusData = require(Shared.data.ObjetsTenusData)
local ServerConfig = require(Shared.data.ServerConfig)
local Rig = require(Shared.data.combat.Rig)
local Theme = require(script.Parent.Theme)

-- Une pièce d'un vrai modèle : sa place et sa taille dans le repère du modèle.
type Maille = {
	part: BasePart,
	element: number,
	ecart: CFrame,
	taille: Vector3,
	facteur: boolean, -- suit le facteur de taille de l'élément
	chaud: boolean,
}

type Vrai = {
	-- Les modèles vus comme des pièces : GestureTimeline.place les met au même endroit que l'objet d'origine.
	object: GestureTimeline.Object,
	mailles: { Maille },
	garde: { [number]: boolean },
	chaud: number?,
	vu: boolean,
}

export type Held = {
	object: GestureTimeline.Object,
	parts: { Part },
	light: PointLight?,
	folder: Folder,
	vrai: Vrai?,
	effaces: { [BasePart]: number }?, -- transparences du sac porté, à rendre
}

local HeldObjects = {}

local MATERIALS: { [string]: Enum.Material } = {
	wood = Enum.Material.Wood,
	woodDark = Enum.Material.Wood,
	leather = Enum.Material.Leather,
	leatherDark = Enum.Material.Leather,
	leatherRed = Enum.Material.Leather,
	leatherBlue = Enum.Material.Leather,
	brass = Enum.Material.Metal,
	iron = Enum.Material.Metal,
	cloth = Enum.Material.Fabric,
	clothFold = Enum.Material.Fabric,
	rope = Enum.Material.Fabric,
	parchment = Enum.Material.Cardboard,
	parchmentEdge = Enum.Material.Cardboard,
}
local LIMBS = { "RightHand", "LeftHand", "Head", "LeftLowerArm", "UpperTorso" }
local LIGHT_BRIGHTNESS = 1.6
local OBJETS_3D = (ServerConfig.features :: any).objets3D == true
-- Drapeau `petitsObjets3d` : le sac porté au dos (SacDosService) s'efface pendant un geste qui montre le sien.
local SAC_PORTE = (ServerConfig.features :: any).petitsObjets3d == true
local GESTES_DU_SAC: { [string]: boolean } = { sac = true, carte_du_sac = true }

-- Vrai modèle rangé par tools/studio/installer_objets3d.luau : origine au point de prise. Nil : drapeau éteint ou
-- modèle pas encore importé, l'appelant garde son objet d'aujourd'hui.
function HeldObjects.modele(dossier: string, nom: string): Model?
	if not OBJETS_3D then
		return nil
	end
	local range = ReplicatedStorage:FindFirstChild(dossier)
	local source = if range ~= nil then range:FindFirstChild(nom) else nil
	return if source ~= nil and source:IsA("Model") then source:Clone() else nil
end

-- Vrais modèles de cet objet, ou nil s'il en manque un seul : jamais une moitié d'objet.
local function vraiObjet(object: GestureTimeline.Object, folder: Folder): Vrai?
	local cle = (object :: any).modele
	local fiche = if cle ~= nil then ObjetsTenusData.tenus[cle] else nil
	if fiche == nil then
		return nil
	end
	local modeles: { Model } = {}
	for index, element in fiche.elements do
		local model = HeldObjects.modele(ObjetsTenusData.dossiers.tenus, element.modele)
		if model == nil then
			for _, autre in modeles do
				autre:Destroy()
			end
			return nil
		end
		modeles[index] = model
	end
	local mailles: { Maille } = {}
	for index, model in modeles do
		local element = fiche.elements[index]
		local origine = model:GetPivot()
		for _, part in model:GetDescendants() do
			if part:IsA("BasePart") then
				part.Anchored = true
				part.CanCollide = false
				part.CanTouch = false
				part.CanQuery = false
				part.Transparency = 1
				table.insert(mailles, {
					part = part,
					element = index,
					ecart = origine:ToObjectSpace(part.CFrame),
					taille = part.Size,
					facteur = element.seulement == nil or element.seulement == part.Name,
					chaud = fiche.chaud ~= nil and part.Name == "Chaud",
				})
			end
		end
		model.Parent = folder
	end
	local garde: { [number]: boolean } = {}
	for _, index in (fiche.garde or {}) :: { number } do
		garde[index] = true
	end
	return {
		object = {
			appear = object.appear,
			gone = object.gone,
			open = object.open,
			ecart = object.ecart,
			fondu = object.fondu,
			stations = object.stations,
			parts = fiche.elements :: { any },
		},
		mailles = mailles,
		garde = garde,
		chaud = fiche.chaud,
		vu = false,
	}
end

function HeldObjects.create(object: GestureTimeline.Object, name: string): Held
	local folder = Instance.new("Folder")
	folder.Name = "Held_" .. name
	local parts: { Part } = {}
	local light: PointLight? = nil
	for index, piece in object.parts do
		local part = Instance.new("Part")
		part.Anchored = true
		part.CanCollide = false
		part.CanTouch = false
		part.CanQuery = false
		part.CastShadow = not piece.glow
		part.Color = Theme.object[piece.color] or Theme.object.leather
		part.Material = if piece.glow and piece.openColor == nil
			then Enum.Material.Neon
			else MATERIALS[piece.color] or Enum.Material.SmoothPlastic
		if piece.color == "mark" then
			part.Material = Enum.Material.Neon
		end
		part.Shape = if piece.shape == "cylinder"
			then Enum.PartType.Cylinder
			elseif piece.shape == "ball" then Enum.PartType.Ball
			else Enum.PartType.Block
		part.TopSurface = Enum.SurfaceType.Smooth
		part.BottomSurface = Enum.SurfaceType.Smooth
		part.Transparency = 1
		part.Parent = folder
		parts[index] = part
		if piece.glow and light == nil and object.light ~= nil then
			local created = Instance.new("PointLight")
			created.Brightness = 0
			created.Color = Theme.gold.halo
			created.Range = object.light
			created.Shadows = false
			created.Parent = part
			light = created
		end
	end
	local vrai = vraiObjet(object, folder)
	folder.Parent = Workspace.CurrentCamera or Workspace
	return { object = object, parts = parts, light = light, folder = folder, vrai = vrai }
end

-- Membres du personnage dans le repère du HumanoidRootPart, à la taille du rig de référence.
local function limbs(character: Model, root: BasePart, scale: number): { [string]: any }?
	local frames: { [string]: any } = {}
	for _, name in LIMBS do
		local limb = character:FindFirstChild(name)
		if limb == nil or not limb:IsA("BasePart") then
			return nil
		end
		local at = root.CFrame:ToObjectSpace(limb.CFrame)
		frames[name] = {
			pos = at.Position / scale,
			rot = { at.XVector, at.YVector, at.ZVector },
		}
	end
	return frames
end

function HeldObjects.scale(character: Model): number
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")
	if humanoid == nil or root == nil or not root:IsA("BasePart") then
		return 1
	end
	return math.clamp((humanoid.HipHeight + root.Size.Y / 2) / -Rig.floorY, 0.5, 2)
end

local function placerVrai(
	held: Held,
	vrai: Vrai,
	frames: { [string]: any },
	base: CFrame,
	scale: number,
	t: number,
	fade: number
)
	local placed = GestureTimeline.place(vrai.object, frames, t)
	local source = if vrai.chaud ~= nil then held.parts[vrai.chaud] else nil
	for _, maille in vrai.mailles do
		local part = maille.part
		local p: any = placed[maille.element]
		if p == nil then
			part.Transparency = 1
			continue
		end
		local facteur: Vector3 = if maille.facteur then p.size * scale else Vector3.one * scale
		part.Size = maille.taille * facteur
		part.CFrame = base
			* CFrame.fromMatrix(p.pos * scale, p.rot[1], p.rot[2], p.rot[3])
			* CFrame.new(maille.ecart.Position * facteur)
			* maille.ecart.Rotation
		part.Transparency = 1 - (1 - p.clear) * (1 - fade)
		-- La première image vient avant la vraie couleur du métal : il garde la sienne.
		if maille.chaud and source ~= nil and vrai.vu then
			part.Color = source.Color
			part.Material = source.Material
		end
	end
	vrai.vu = true
end

-- Efface le sac porté et retient ses transparences (une seule fois par objet tenu).
local function effacerSac(held: Held, character: Model)
	local cle = (held.object :: any).modele
	if not SAC_PORTE or held.effaces ~= nil or not GESTES_DU_SAC[cle or ""] then
		return
	end
	local porte = character:FindFirstChild("SacDos")
	if porte == nil then
		return
	end
	local effaces: { [BasePart]: number } = {}
	for _, part in porte:GetDescendants() do
		if part:IsA("BasePart") then
			effaces[part] = part.Transparency
			part.Transparency = 1
		end
	end
	held.effaces = effaces
end

-- Replace l'objet à l'instant `t` du geste ; `fade` : 0 visible, 1 invisible. Renvoie les coins (monde) de la surface
-- qui devient la page.
function HeldObjects.update(held: Held, character: Model, t: number, fade: number): { Vector3 }
	effacerSac(held, character)
	local root = character:FindFirstChild("HumanoidRootPart")
	if root == nil or not root:IsA("BasePart") then
		return {}
	end
	local scale = HeldObjects.scale(character)
	local frames = limbs(character, root, scale)
	if frames == nil then
		return {}
	end
	local placed = GestureTimeline.place(held.object, frames, t)
	local base = root.CFrame
	local vrai = held.vrai
	for index, part in held.parts do
		-- `vector` et Vector3 sont le même type dans Roblox.
		local p: any = placed[index]
		if p == nil then
			part.Transparency = 1
			continue
		end
		part.Size = p.size * scale
		part.CFrame = base * CFrame.fromMatrix(p.pos * scale, p.rot[1], p.rot[2], p.rot[3])
		part.Transparency = if vrai ~= nil and not vrai.garde[index]
			then 1
			else 1 - (1 - p.clear) * (1 - fade)
		if p.toColor ~= nil then
			part.Color = Theme.object[p.color]:Lerp(Theme.object[p.toColor], p.mix)
			if p.mix > 0.5 and part.Material ~= Enum.Material.Neon then
				part.Material = Enum.Material.Neon
			elseif p.mix <= 0.5 and p.color ~= "mark" then
				part.Material = MATERIALS[p.color] or Enum.Material.SmoothPlastic
			end
		end
	end
	if vrai ~= nil then
		placerVrai(held, vrai, frames, base, scale, t, fade)
	end
	if held.light ~= nil then
		local first = held.object.open[1]
		local a = math.clamp((t - first) / math.max(0.01, held.object.open[2] - first), 0, 1)
		held.light.Brightness = LIGHT_BRIGHTNESS * a * (1 - fade)
	end
	local corners: { Vector3 } = {}
	for _, corner in GestureTimeline.screenCorners(held.object, placed) do
		table.insert(corners, base:PointToWorldSpace((corner * scale) :: any))
	end
	return corners
end

function HeldObjects.destroy(held: Held)
	local effaces = held.effaces
	if effaces ~= nil then
		for part, transparence in effaces do
			part.Transparency = transparence
		end
		held.effaces = nil
	end
	held.folder:Destroy()
end

return HeldObjects
