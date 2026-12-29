--!strict
-- Objets tenus pendant les gestes : fabrique les pièces décrites dans GestureData.objects et EmoteData.objects, puis
-- les replace à chaque image avec le même calcul que les aperçus (GestureTimeline.place).
-- Pièces locales, sans collision ni requête : rien n'existe sur le serveur.

local Workspace = game:GetService("Workspace")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local GestureTimeline = require(Shared.logic.GestureTimeline)
local Rig = require(Shared.data.combat.Rig)
local Theme = require(script.Parent.Theme)

export type Held = {
	object: GestureTimeline.Object,
	parts: { Part },
	light: PointLight?,
	folder: Folder,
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
	folder.Parent = Workspace.CurrentCamera or Workspace
	return { object = object, parts = parts, light = light, folder = folder }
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

-- Replace l'objet à l'instant `t` du geste ; `fade` : 0 visible, 1 invisible. Renvoie les coins (monde) de la surface
-- qui devient la page.
function HeldObjects.update(held: Held, character: Model, t: number, fade: number): { Vector3 }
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
	for index, part in held.parts do
		-- `vector` et Vector3 sont le même type dans Roblox.
		local p: any = placed[index]
		if p == nil then
			part.Transparency = 1
			continue
		end
		part.Size = p.size * scale
		part.CFrame = base * CFrame.fromMatrix(p.pos * scale, p.rot[1], p.rot[2], p.rot[3])
		part.Transparency = 1 - (1 - p.clear) * (1 - fade)
		if p.toColor ~= nil then
			part.Color = Theme.object[p.color]:Lerp(Theme.object[p.toColor], p.mix)
			if p.mix > 0.5 and part.Material ~= Enum.Material.Neon then
				part.Material = Enum.Material.Neon
			elseif p.mix <= 0.5 and p.color ~= "mark" then
				part.Material = MATERIALS[p.color] or Enum.Material.SmoothPlastic
			end
		end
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
	held.folder:Destroy()
end

return HeldObjects
