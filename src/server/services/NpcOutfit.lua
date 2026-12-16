--!strict
-- Habille un corps de PNJ à partir de la description de shared/logic/NpcLook : couleurs des
-- membres puis pièces soudées (sans collision, sans masse, sans ombre). Les pièces sont clonées
-- à partir de gabarits mis en cache, un par couple forme / matériau.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local NpcComposer = require(Shared.logic.NpcComposer)
local NpcLook = require(Shared.logic.NpcLook)

local NpcOutfit = {}

-- Squelette R15, du bassin vers les extrémités : { membre, parent, articulation }.
NpcOutfit.rig = {
	{ "LowerTorso", "HumanoidRootPart", "Root" },
	{ "UpperTorso", "LowerTorso", "Waist" },
	{ "Head", "UpperTorso", "Neck" },
	{ "LeftUpperArm", "UpperTorso", "LeftShoulder" },
	{ "LeftLowerArm", "LeftUpperArm", "LeftElbow" },
	{ "LeftHand", "LeftLowerArm", "LeftWrist" },
	{ "RightUpperArm", "UpperTorso", "RightShoulder" },
	{ "RightLowerArm", "RightUpperArm", "RightElbow" },
	{ "RightHand", "RightLowerArm", "RightWrist" },
	{ "LeftUpperLeg", "LowerTorso", "LeftHip" },
	{ "LeftLowerLeg", "LeftUpperLeg", "LeftKnee" },
	{ "LeftFoot", "LeftLowerLeg", "LeftAnkle" },
	{ "RightUpperLeg", "LowerTorso", "RightHip" },
	{ "RightLowerLeg", "RightUpperLeg", "RightKnee" },
	{ "RightFoot", "RightLowerLeg", "RightAnkle" },
}

local prototypes: { [string]: BasePart? } = {}

local function rgb(value: { number }): Color3
	return Color3.fromRGB(value[1], value[2], value[3])
end

local function prototype(shape: string, material: string): BasePart
	local key = shape .. ":" .. material
	local cached = prototypes[key]
	if cached ~= nil then
		return cached
	end
	local part: BasePart
	if shape == "wedge" then
		part = Instance.new("WedgePart")
	else
		local block = Instance.new("Part")
		if shape == "post" then
			block.Shape = Enum.PartType.Cylinder
		elseif shape == "ball" then
			-- Un maillage sphérique s'étire en ellipsoïde, contrairement à la forme Ball.
			local mesh = Instance.new("SpecialMesh")
			mesh.MeshType = Enum.MeshType.Sphere
			mesh.Parent = block
		end
		part = block
	end
	part.Name = "Tenue"
	part.Material = (Enum.Material :: any)[material]
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Anchored = false
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.Massless = true
	prototypes[key] = part
	return part
end

-- Replace chaque membre d'après les points d'attache, y compris hors du Workspace (où les
-- articulations ne déplacent rien).
function NpcOutfit.solveRig(model: Model)
	for _, joint in NpcOutfit.rig do
		local child = model:FindFirstChild(joint[1])
		local parent = model:FindFirstChild(joint[2])
		if child == nil or parent == nil or not child:IsA("BasePart") then
			continue
		end
		local name = joint[3] .. "RigAttachment"
		local a0 = parent:FindFirstChild(name)
		local a1 = child:FindFirstChild(name)
		if a0 == nil or a1 == nil or not a0:IsA("Attachment") or not a1:IsA("Attachment") then
			continue
		end
		child.CFrame = (parent :: BasePart).CFrame * a0.CFrame * a1.CFrame:Inverse()
		local motor = child:FindFirstChild(joint[3])
		if motor ~= nil and motor:IsA("Motor6D") then
			motor.C0 = a0.CFrame
			motor.C1 = a1.CFrame
		end
	end
end

-- Applique une corpulence à un corps R15 : taille des membres et position des articulations.
-- La racine reste inchangée ; NpcService repose ensuite les pieds au sol.
function NpcOutfit.shape(model: Model, build: NpcComposer.Build)
	for name in NpcLook.reference do
		local limb = model:FindFirstChild(name)
		if limb ~= nil and limb:IsA("BasePart") then
			local factor = Vector3.new(NpcComposer.limbScale(build, name))
			limb.Size *= factor
			for _, item in limb:GetChildren() do
				if item:IsA("Attachment") then
					item.Position *= factor
				end
			end
		end
	end
	NpcOutfit.solveRig(model)
end

-- Retire le visage d'origine : les traits sont refaits en volume.
function NpcOutfit.prepare(model: Model)
	local head = model:FindFirstChild("Head")
	if head == nil then
		return
	end
	for _, item in head:GetDescendants() do
		if item:IsA("Decal") or item:IsA("FaceControls") or item:IsA("SurfaceAppearance") then
			item:Destroy()
		end
	end
	if head:IsA("MeshPart") then
		head.TextureID = ""
	end
end

function NpcOutfit.dress(model: Model, npc: NpcLook.Input)
	local look = NpcLook.describe(npc)
	local limbs: { [string]: BasePart? } = {}
	local scales: { [string]: Vector3 } = {}
	for name, reference in NpcLook.reference do
		local limb = model:FindFirstChild(name)
		if limb ~= nil and limb:IsA("BasePart") then
			limbs[name] = limb
			scales[name] = limb.Size / Vector3.new(reference[1], reference[2], reference[3])
			limb.Color = rgb(look.limbs[name])
		end
	end
	-- Silhouette de secours : une seule pièce visible, teinte de l'habit.
	if limbs.Head == nil then
		local root = model:FindFirstChild("HumanoidRootPart")
		if root ~= nil and root:IsA("BasePart") then
			root.Color = rgb(look.cloth)
		end
		return
	end

	for _, spec in look.parts do
		local limb = limbs[spec.limb]
		if limb == nil then
			continue
		end
		local scale = scales[spec.limb]
		local size = Vector3.new(spec.size[1], spec.size[2], spec.size[3])
		local offset = CFrame.new(Vector3.new(spec.pos[1], spec.pos[2], spec.pos[3]) * scale)
		local rot = spec.rot
		if rot ~= nil then
			offset *= CFrame.Angles(math.rad(rot[1]), math.rad(rot[2]), math.rad(rot[3]))
			-- Une pièce inclinée garde ses proportions.
			size *= (scale.X + scale.Y + scale.Z) / 3
		else
			size *= scale
		end
		if spec.shape == "post" then
			-- L'axe d'un cylindre Roblox est X : on le redresse.
			size = Vector3.new(size.Y, size.X, size.Z)
			offset *= CFrame.Angles(0, 0, math.rad(90))
		end

		local part = prototype(spec.shape, spec.material):Clone()
		part.Size = size
		part.Color = rgb(spec.color)
		part.CFrame = limb.CFrame * offset
		local weld = Instance.new("Weld")
		weld.Part0 = limb
		weld.Part1 = part
		weld.C0 = offset
		weld.Parent = part
		part.Parent = model
	end
end

return NpcOutfit
