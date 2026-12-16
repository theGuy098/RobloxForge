--!strict
-- Construit des KeyframeSequence (avec KeyframeMarkers) depuis les AnimDef (§6). Sert à
-- prévisualiser dans Studio et à publier : la publication elle-même reste une action humaine
-- (éditeur d'animation), après laquelle l'identifiant est reporté dans les données.
--
-- Dans la barre de commande de Studio :
--   local G = require(game.ServerScriptService.Server.tools.SequenceGenerator)
--   G.export("epees")            -- ServerStorage.AnimationExports.epees
--   G.export("epees", true)      -- versions miroir en plus

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AnimDef = require(Shared.logic.combat.AnimDef)
local Moveset = require(Shared.logic.combat.Moveset)
local Categories = require(Shared.data.combat.Categories)
local Rig = require(Shared.data.combat.Rig)

local FPS = 30

local SequenceGenerator = {}

local PRIORITIES = {
	Idle = Enum.AnimationPriority.Idle,
	Movement = Enum.AnimationPriority.Movement,
	Action = Enum.AnimationPriority.Action,
	Action2 = Enum.AnimationPriority.Action2,
	Action3 = Enum.AnimationPriority.Action3,
	Action4 = Enum.AnimationPriority.Action4,
}

-- Instants à écrire : échantillonnage régulier plus chaque pose clé et chaque marqueur.
local function times(def: AnimDef.AnimDef): { number }
	local set: { [number]: boolean } = {}
	local function add(t: number)
		set[math.floor(math.clamp(t, 0, def.duration) * 1000 + 0.5) / 1000] = true
	end
	for i = 0, math.ceil(def.duration * FPS) do
		add(i / FPS)
	end
	for _, keypose in def.keyposes do
		add(keypose.t)
	end
	for _, marker in def.markers do
		add(marker.t)
	end
	local list = {}
	for t in set do
		table.insert(list, t)
	end
	table.sort(list)
	return list
end

local function keyframe(sample: AnimDef.Sample, t: number): Keyframe
	local frame = Instance.new("Keyframe")
	frame.Time = t
	local root = Instance.new("Pose")
	root.Name = "HumanoidRootPart"
	root.Weight = 0
	frame:AddPose(root)
	local poses: { [string]: Pose } = { HumanoidRootPart = root }
	for _, name in Rig.order do
		local joint = Rig.joints[name]
		local parent = poses[joint.parent]
		if not parent then
			continue
		end
		local pose = Instance.new("Pose")
		pose.Name = joint.part
		local values = sample[name]
		if values then
			local rotation = CFrame.fromEulerAnglesYXZ(
				math.rad(values[1]),
				math.rad(values[2]),
				math.rad(values[3])
			)
			pose.CFrame = if values[4]
				then CFrame.new(values[4], values[5], values[6]) * rotation
				else rotation
		else
			pose.Weight = 0
		end
		pose.EasingStyle = Enum.PoseEasingStyle.Linear
		parent:AddSubPose(pose)
		poses[joint.part] = pose
	end
	return frame
end

function SequenceGenerator.build(def: AnimDef.AnimDef): KeyframeSequence
	local sequence = Instance.new("KeyframeSequence")
	sequence.Name = def.id
	sequence.Loop = def.looped
	sequence.Priority = PRIORITIES[def.priority] or Enum.AnimationPriority.Action
	local marker = 1
	for _, t in times(def) do
		local frame = keyframe(AnimDef.sample(def, t), t)
		while marker <= #def.markers and def.markers[marker].t <= t + 1e-4 do
			local data = def.markers[marker]
			local item = Instance.new("KeyframeMarker")
			item.Name = data.name
			item.Value = data.param or ""
			frame:AddMarker(item)
			marker += 1
		end
		sequence:AddKeyframe(frame)
	end
	return sequence
end

-- Aperçu immédiat sans publier (valable dans Studio seulement).
function SequenceGenerator.register(def: AnimDef.AnimDef): string
	local provider = game:GetService("KeyframeSequenceProvider") :: any
	return provider:RegisterKeyframeSequence(SequenceGenerator.build(def))
end

function SequenceGenerator.export(categoryId: string, mirrored: boolean?): Folder
	local exports = ServerStorage:FindFirstChild("AnimationExports")
	if not exports then
		exports = Instance.new("Folder")
		exports.Name = "AnimationExports"
		exports.Parent = ServerStorage
	end
	local category = Categories.get(categoryId)
	local old = (exports :: Instance):FindFirstChild(category.id)
	if old then
		old:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = category.id

	local set = Moveset.get(category.id)
	local defs: { AnimDef.AnimDef } = {}
	for _, step in set.combo do
		table.insert(defs, step.anim)
	end
	for _, anim in set.common do
		table.insert(defs, anim)
	end
	for _, skill in category.skills do
		for _, step in skill.steps do
			table.insert(defs, Moveset.brick(category.id, step.brick, step.params).anim)
		end
	end
	for _, def in defs do
		SequenceGenerator.build(def).Parent = folder
		if mirrored then
			SequenceGenerator.build(AnimDef.mirror(def)).Parent = folder
		end
	end
	folder.Parent = exports
	return folder
end

return SequenceGenerator
