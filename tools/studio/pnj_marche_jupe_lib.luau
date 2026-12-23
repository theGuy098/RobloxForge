--!nocheck
-- Partie 1/2 de la preuve des jupes (agent « pnj ») : cinématique directe et mesure de saillie, copiées de
-- population_poses.luau. À coller comme Source du ModuleScript ServerStorage._Test_pnj_lib (sous verrou).
-- En Edit un Motor6D ne bouge pas par Transform : enfant = parent * C0 * Transform * C1^-1, pièces = membre * Weld.C0.
local M = {}

-- Cinématique directe (copie de population_poses.luau et de NpcMarcheController.apply).
function M.setPose(joints, pose)
	local function set(joint, cf)
		if joint then
			joint.Transform = cf
		end
	end
	local rad = math.rad
	set(
		joints.Root,
		CFrame.new(pose.side, pose.height, 0)
			* CFrame.Angles(0, -rad(pose.pelvisYaw), -rad(pose.pelvisRoll))
	)
	set(
		joints.Waist,
		CFrame.Angles(-rad(pose.torsoLean), -rad(pose.torsoYaw), -rad(pose.torsoRoll))
	)
	set(joints.Neck, CFrame.Angles(-rad(pose.headPitch), -rad(pose.headYaw), -rad(pose.headRoll)))
	for _, side in { "Left", "Right" } do
		local key = if side == "Left" then "L" else "R"
		local out = if side == "Left" then -1 else 1
		set(joints[side .. "Hip"], CFrame.Angles(rad(pose["hip" .. key]), 0, 0))
		set(joints[side .. "Knee"], CFrame.Angles(-rad(pose["knee" .. key]), 0, 0))
		set(joints[side .. "Ankle"], CFrame.Angles(rad(pose["ankle" .. key]), 0, 0))
		set(
			joints[side .. "Shoulder"],
			CFrame.Angles(rad(pose["shoulder" .. key]), 0, out * rad(pose["armOut" .. key]))
		)
		set(joints[side .. "Elbow"], CFrame.Angles(rad(pose["elbow" .. key]), 0, 0))
		set(joints[side .. "Wrist"], CFrame.Angles(rad(pose["wrist" .. key]), 0, 0))
	end
end

function M.rigOf(model)
	local joints, list, welds = {}, {}, {}
	for _, item in model:GetDescendants() do
		if item:IsA("Motor6D") or item.ClassName == "AnimationConstraint" then
			joints[item.Name] = item
			table.insert(list, item)
		elseif item:IsA("Weld") and item.Part0 and item.Part1 and item.Part1.Name == "Tenue" then
			table.insert(welds, item)
		end
	end
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") then
			item.Anchored = true
		end
	end
	return {
		model = model,
		joints = joints,
		list = list,
		welds = welds,
		root = model.HumanoidRootPart,
		base = model.HumanoidRootPart.CFrame,
	}
end

function M.solve(rig)
	rig.root.CFrame = rig.base
	local placed = { [rig.root] = true }
	local progress = true
	while progress do
		progress = false
		for _, joint in rig.list do
			local p0, p1 = joint.Part0, joint.Part1
			if p0 and p1 and placed[p0] and not placed[p1] then
				p1.CFrame = p0.CFrame * joint.C0 * joint.Transform * joint.C1:Inverse()
				placed[p1] = true
				progress = true
			end
		end
	end
	for _, weld in rig.welds do
		weld.Part1.CFrame = weld.Part0.CFrame * weld.C0 * weld.C1:Inverse()
	end
end

local function pieces(model, limbName)
	local list = {}
	for _, item in model:GetChildren() do
		if item.Name == "Tenue" and item:GetAttribute("Limb") == limbName then
			local group = item:GetAttribute("Group")
			if group == "outfit" or group == "face" then
				table.insert(list, item)
			end
		end
	end
	return list
end

local function gridPoints(part)
	local points, h = {}, part.Size / 2
	for _, x in { -1, 0, 1 } do
		for _, y in { -1, 0, 1 } do
			for _, z in { -1, 0, 1 } do
				table.insert(points, part.CFrame * Vector3.new(x * h.X, y * h.Y, z * h.Z))
			end
		end
	end
	return points
end

function M.skirtsOf(rig)
	local ground = math.huge
	for _, limb in { "LeftFoot", "RightFoot" } do
		for _, piece in pieces(rig.model, limb) do
			ground = math.min(ground, piece.Position.Y - piece.Size.Y / 2)
		end
	end
	local list = {}
	for _, item in pieces(rig.model, "LowerTorso") do
		local slot = item:GetAttribute("Slot")
		if
			slot ~= "cuir"
			and slot ~= "metal"
			and item.Position.Y - item.Size.Y / 2 < ground + 1.5
		then
			table.insert(list, item)
		end
	end
	return list
end

function M.protrusion(rig, skirts)
	local worst = 0
	for _, limb in
		{
			"LeftUpperLeg",
			"RightUpperLeg",
			"LeftLowerLeg",
			"RightLowerLeg",
			"LeftFoot",
			"RightFoot",
		}
	do
		for _, piece in pieces(rig.model, limb) do
			for _, point in gridPoints(piece) do
				local inside, over = false, math.huge
				for _, s in skirts do
					local p = s.CFrame:PointToObjectSpace(point)
					local h = s.Size / 2
					if math.abs(p.Y) <= h.Y then
						inside = true
						over = math.min(over, math.max(math.abs(p.X) - h.X, math.abs(p.Z) - h.Z))
					end
				end
				if inside then
					worst = math.max(worst, over)
				end
			end
		end
	end
	return worst
end

return M
