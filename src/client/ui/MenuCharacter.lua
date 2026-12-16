--!strict
-- Personnage de l'écran d'accueil : copie figée de l'avatar du joueur, assise au coin du feu.
-- La pose est calculée à partir des articulations (R6 ou R15), sans animation à téléverser.

local Players = game:GetService("Players")

local MenuCharacter = {}

type Link = { a: BasePart, b: BasePart, ca: CFrame, cb: CFrame, joint: string }

local function angles(x: number, y: number?, z: number?): CFrame
	return CFrame.Angles(math.rad(x), math.rad(y or 0), math.rad(z or 0))
end

-- Rotations exprimées dans les axes de la partie parente (x droite, y haut, -z devant).
local POSE: { [string]: CFrame } = {
	Root = angles(22),
	RootJoint = angles(22),
	Waist = angles(-8),
	Neck = angles(-14, -14),
	["Right Hip"] = angles(72, 0, 5),
	["Left Hip"] = angles(66, 0, -9),
	RightHip = angles(102, 0, 5),
	LeftHip = angles(66, 0, -7),
	RightKnee = angles(-96),
	LeftKnee = angles(-6),
	RightShoulder = angles(18, 0, 10),
	LeftShoulder = angles(-52, 0, -18),
	["Right Shoulder"] = angles(18, 0, 10),
	["Left Shoulder"] = angles(-52, 0, -18),
	RightElbow = angles(55),
	LeftElbow = angles(8),
}

local function collectLinks(model: Model): { Link }
	local links: { Link } = {}
	for _, item in model:GetDescendants() do
		if item:IsA("Motor6D") or item:IsA("Weld") then
			local a, b = item.Part0, item.Part1
			if a and b then
				local joint = if item:IsA("Motor6D") then item.Name else ""
				table.insert(links, { a = a, b = b, ca = item.C0, cb = item.C1, joint = joint })
			end
		elseif item:IsA("AnimationConstraint") or item:IsA("RigidConstraint") then
			local first = (item :: any).Attachment0 :: Attachment?
			local second = (item :: any).Attachment1 :: Attachment?
			local a = first and first.Parent
			local b = second and second.Parent
			if first and second and a and b and a:IsA("BasePart") and b:IsA("BasePart") then
				local joint = if item:IsA("AnimationConstraint") then item.Name else ""
				table.insert(
					links,
					{ a = a, b = b, ca = first.CFrame, cb = second.CFrame, joint = joint }
				)
			end
		elseif item:IsA("WeldConstraint") then
			local a, b = item.Part0, item.Part1
			if a and b then
				local offset = a.CFrame:ToObjectSpace(b.CFrame)
				table.insert(links, { a = a, b = b, ca = offset, cb = CFrame.identity, joint = "" })
			end
		end
	end
	return links
end

local function pose(model: Model, root: BasePart, at: CFrame)
	local links = collectLinks(model)
	local placed: { [BasePart]: CFrame? } = { [root] = at }
	local queue = { root }
	local index = 1
	while index <= #queue do
		local part = queue[index]
		index += 1
		local frame = placed[part] :: CFrame
		for _, link in links do
			local turn = POSE[link.joint] or CFrame.identity
			if link.a == part and placed[link.b] == nil then
				local pivot = CFrame.new(link.ca.Position) * turn * link.ca.Rotation
				placed[link.b] = frame * pivot * link.cb:Inverse()
				table.insert(queue, link.b)
			elseif link.b == part and placed[link.a] == nil then
				placed[link.a] = frame * link.cb * link.ca:Inverse()
				table.insert(queue, link.a)
			end
		end
	end
	for _, item in model:GetDescendants() do
		if item:IsA("JointInstance") or item:IsA("Constraint") or item:IsA("WeldConstraint") then
			item:Destroy()
		end
	end
	for part, frame in placed do
		part.CFrame = frame :: CFrame
	end
end

-- Pose les pieds (ou le bassin) sur le sol, quelle que soit la taille de l'avatar.
local function settle(model: Model, groundY: number)
	local lowest = math.huge
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") and item.Transparency < 1 and item.Parent == model then
			local frame, half = item.CFrame, item.Size / 2
			local extent = math.abs(frame.RightVector.Y) * half.X
				+ math.abs(frame.UpVector.Y) * half.Y
				+ math.abs(frame.LookVector.Y) * half.Z
			lowest = math.min(lowest, item.Position.Y - extent)
		end
	end
	if lowest < math.huge then
		local lift = Vector3.new(0, groundY - lowest - 0.08, 0)
		for _, item in model:GetDescendants() do
			if item:IsA("BasePart") then
				item.CFrame += lift
			end
		end
	end
end

local function copyAvatar(): Model?
	local character = Players.LocalPlayer.Character
	if character == nil or character:FindFirstChild("HumanoidRootPart") == nil then
		return nil
	end
	local previous = character.Archivable
	character.Archivable = true
	local copy = character:Clone()
	character.Archivable = previous
	return copy
end

-- Silhouette encapuchonnée de secours si l'avatar n'arrive pas.
local function wanderer(): Model
	local model = Instance.new("Model")
	local function limb(name: string, size: Vector3, color: Color3): Part
		local part = Instance.new("Part")
		part.Name = name
		part.Size = size
		part.Color = color
		part.Material = Enum.Material.Fabric
		part.Parent = model
		return part
	end
	local cloak = Color3.fromRGB(58, 34, 40)
	local leather = Color3.fromRGB(74, 52, 38)
	local root = limb("HumanoidRootPart", Vector3.new(2, 2, 1), cloak)
	root.Transparency = 1
	local torso = limb("Torso", Vector3.new(2, 2, 1), cloak)
	local function join(name: string, a: BasePart, b: BasePart, c0: Vector3, c1: Vector3)
		local motor = Instance.new("Motor6D")
		motor.Name = name
		motor.Part0 = a
		motor.Part1 = b
		motor.C0 = CFrame.new(c0)
		motor.C1 = CFrame.new(c1)
		motor.Parent = a
	end
	join("RootJoint", root, torso, Vector3.zero, Vector3.zero)
	local head = limb("Head", Vector3.new(1.2, 1.2, 1.2), cloak)
	head.Shape = Enum.PartType.Ball
	join("Neck", torso, head, Vector3.new(0, 1, 0), Vector3.new(0, -0.55, 0))
	for _, side in { -1, 1 } do
		local word = if side < 0 then "Left" else "Right"
		local arm = limb(word .. " Arm", Vector3.new(0.9, 2, 0.9), cloak)
		join(
			word .. " Shoulder",
			torso,
			arm,
			Vector3.new(side, 0.5, 0),
			Vector3.new(-side / 2, 0.5, 0)
		)
		local leg = limb(word .. " Leg", Vector3.new(0.95, 2, 0.95), leather)
		join(word .. " Hip", torso, leg, Vector3.new(side / 2, -1, 0), Vector3.new(0, 1, 0))
	end
	return model
end

-- `at` : position et orientation voulues ; `groundY` : hauteur du sol.
function MenuCharacter.build(
	parent: Instance,
	at: CFrame,
	groundY: number,
	fallback: boolean
): Model?
	local model = copyAvatar()
	if model == nil then
		if not fallback then
			return nil
		end
		model = wanderer()
	end
	assert(model, "personnage du menu manquant")
	model.Name = "MenuCharacter"
	for _, item in model:GetDescendants() do
		if item:IsA("BaseScript") or item:IsA("Tool") or item:IsA("Animator") then
			item:Destroy()
		end
	end
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.RequiresNeck = false
		humanoid.BreakJointsOnDeath = false
		humanoid.EvaluateStateMachine = false
		humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	end
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") then
			item.Anchored = true
			item.CanCollide = false
			item.CanQuery = false
			item.CanTouch = false
		end
	end
	local root = model:FindFirstChild("HumanoidRootPart")
	if root == nil or not root:IsA("BasePart") then
		model:Destroy()
		return nil
	end
	pose(model, root, at)
	settle(model, groundY)
	model.Parent = parent
	return model
end

return MenuCharacter
