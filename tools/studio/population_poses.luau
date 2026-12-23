-- Poses sur la planche de PNJ (à lancer APRÈS population_planche.luau, Edit via execute_luau, lecture seule des
-- données de jeu). En Edit les articulations ne bougent pas les pièces : la cinématique directe est refaite ici
-- (enfant = parent * C0 * Transform * C1^-1, puis pièces = membre * Weld.C0) avec la même formule que
-- NpcMarcheController.apply (copie) et les poses de Marche (repos, marche) et Gestures (geste du métier).
--
-- Mesures par PNJ et par pose :
--   * ouverture des raccords : pour chaque articulation, les points de grille (3x3x3) des pièces à moins de 0,35 de
--     l'articulation, côté enfant puis côté parent, doivent rester proches des pièces de l'autre côté ; l'écart
--     maximal en pose, moins celui au repos, est l'ouverture (plus de 0,10 = fente visible) ;
--   * saillie sous la jupe : sur les tenues dont la pièce de bassin descend sous 1,5 (jupes longues), plus grand
--     dépassement horizontal d'un coin de jambe (cuisse, mollet, pied) hors de la boîte de la jupe.
-- Mode d'affichage : un PNJ sur trois en marche (contact), en geste de métier, au repos (pour la capture).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Marche = require(Shared.logic.npc.Marche)
local Gestures = require(Shared.logic.npc.Gestures)
local NpcLook = require(Shared.logic.NpcLook)
local NpcData = require(Shared.data.NpcData)
local NpcMarcheData = require(Shared.data.NpcMarcheData)

local NEAR = 0.35
local OPEN_LIMIT = 0.10
local tradeById = {}
for _, npc in NpcData.npcs do
	tradeById[npc.id] = NpcLook.tradeOf(npc)
end

local function rad(v)
	return math.rad(v)
end

-- Copie exacte de NpcMarcheController.apply (client, non requis ici : il dépend du combat).
local function setPose(joints, pose)
	local function set(joint, cf)
		if joint then
			joint.Transform = cf
		end
	end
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

local function rigOf(model)
	local joints, list = {}, {}
	for _, item in model:GetDescendants() do
		if item:IsA("Motor6D") or item.ClassName == "AnimationConstraint" then
			joints[item.Name] = item
			table.insert(list, item)
		end
	end
	local welds = {}
	for _, item in model:GetDescendants() do
		if item:IsA("Weld") and item.Part0 and item.Part1 and item.Part1.Name == "Tenue" then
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

-- Cinématique directe : membres depuis la racine, puis pièces collées.
local function solve(rig)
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

local function visiblePieces(model, limbName)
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

local function distanceToBox(part, point)
	local p = part.CFrame:PointToObjectSpace(point)
	local h = part.Size / 2
	return Vector3.new(
		math.max(math.abs(p.X) - h.X, 0),
		math.max(math.abs(p.Y) - h.Y, 0),
		math.max(math.abs(p.Z) - h.Z, 0)
	).Magnitude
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

-- Plus grand écart entre les points proches de `center` d'un côté et les pièces de l'autre côté.
local function seam(side, other, center)
	local worst = 0
	for _, part in side do
		for _, point in gridPoints(part) do
			if (point - center).Magnitude <= NEAR then
				local best = math.huge
				for _, target in other do
					best = math.min(best, distanceToBox(target, point))
				end
				if best ~= math.huge then
					worst = math.max(worst, best)
				end
			end
		end
	end
	return worst
end

local function seams(rig)
	local result = {}
	for _, joint in rig.list do
		if joint.Name ~= "Root" and joint.Part0 and joint.Part1 then
			local parent, child =
				visiblePieces(rig.model, joint.Part0.Name),
				visiblePieces(rig.model, joint.Part1.Name)
			if #parent > 0 and #child > 0 then
				local center = (joint.Part0.CFrame * joint.C0).Position
				result[joint.Name] =
					math.max(seam(child, parent, center), seam(parent, child, center))
			end
		end
	end
	return result
end

-- Dépassement horizontal des jambes hors de la jupe (boîte de la pièce de bassin d'une jupe longue).
local function skirt(rig)
	local ground = math.huge
	for _, limb in { "LeftFoot", "RightFoot" } do
		for _, piece in visiblePieces(rig.model, limb) do
			ground = math.min(ground, piece.Position.Y - piece.Size.Y / 2)
		end
	end
	local skirts = {}
	for _, item in visiblePieces(rig.model, "LowerTorso") do
		local slot = item:GetAttribute("Slot")
		if
			slot ~= "cuir"
			and slot ~= "metal"
			and item.Position.Y - item.Size.Y / 2 < ground + 1.5
		then
			table.insert(skirts, item)
		end
	end
	return skirts
end

local function protrusion(rig, skirts)
	if #skirts == 0 then
		return nil
	end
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
		for _, piece in visiblePieces(rig.model, limb) do
			for _, point in gridPoints(piece) do
				local inside = false
				local over = math.huge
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

local function poseList(trade, variation)
	local poses = {}
	for _, phase in { 0, 0.125, 0.25, 0.375, 0.5, 0.75 } do
		table.insert(
			poses,
			{ label = "marche " .. phase, pose = Marche.walkPose(NpcMarcheData, phase, variation) }
		)
	end
	for i = 0, 11 do
		local t = i * 0.8
		local pose = Marche.restPose(NpcMarcheData, t, variation, false)
		Gestures.apply(trade, t + variation.offset, pose, 1)
		table.insert(poses, { label = "geste t=" .. t, pose = pose })
	end
	return poses
end

local folder = Workspace:FindFirstChild("_Test_population")
if not folder then
	return "planche absente : lancer population_planche.luau d'abord"
end
local lines, flagged, worstSeam, worstSkirt = {}, 0, 0, 0
local index = 0
local models = {}
for _, model in folder:GetChildren() do
	if model:IsA("Model") then
		table.insert(models, model)
	end
end
table.sort(models, function(a, b)
	return a.Name < b.Name
end)
-- Au plus LIMIT PNJ répartis sur la liste triée (le coût croît avec poses x pièces).
local LIMIT = 14
local chosen = {}
for i, model in models do
	if #models <= LIMIT or (i - 1) % math.ceil(#models / LIMIT) == 0 then
		table.insert(chosen, model)
	end
end
models = chosen
for _, model in models do
	index += 1
	local rig = rigOf(model)
	local trade = tradeById[model.Name] or ""
	local variation = Marche.variation(model.Name, NpcMarcheData)
	setPose(rig.joints, Marche.restPose(NpcMarcheData, 0, variation, false))
	solve(rig)
	local skirts = skirt(rig)
	local restSeams = seams(rig)
	local restSkirt = protrusion(rig, skirts)
	local openWorst, openJoint, openLabel, skirtWorst = 0, "", "", 0
	for _, entry in poseList(trade, variation) do
		setPose(rig.joints, entry.pose)
		solve(rig)
		for name, value in seams(rig) do
			local delta = value - (restSeams[name] or 0)
			if delta > openWorst then
				openWorst, openJoint, openLabel = delta, name, entry.label
			end
		end
		local out = protrusion(rig, skirts)
		if out and restSkirt then
			skirtWorst = math.max(skirtWorst, out - restSkirt)
		end
	end
	worstSeam, worstSkirt = math.max(worstSeam, openWorst), math.max(worstSkirt, skirtWorst)
	local problem = openWorst > OPEN_LIMIT
	if problem then
		flagged += 1
	end
	table.insert(
		lines,
		string.format(
			"%-32s %-12s jupe=%s fente=%.3f (%s, %s) saillie jupe=%s %s",
			model.Name,
			trade,
			tostring(#skirts > 0),
			openWorst,
			openJoint,
			openLabel,
			if #skirts > 0 then string.format("%.3f", skirtWorst) else "-",
			if problem then "PB" else "ok"
		)
	)
	-- Affichage : un sur trois en marche, en geste, au repos.
	local show = index % 3
	if show == 0 then
		setPose(rig.joints, Marche.walkPose(NpcMarcheData, 0, variation))
	elseif show == 1 then
		local pose = Marche.restPose(NpcMarcheData, 0, variation, false)
		Gestures.apply(trade, 1.6 + variation.offset, pose, 1)
		setPose(rig.joints, pose)
	else
		setPose(rig.joints, Marche.restPose(NpcMarcheData, 0, variation, false))
	end
	solve(rig)
	if index % 6 == 0 then
		task.wait()
	end
end
table.insert(
	lines,
	string.format(
		"PNJ=%d fentes>%.2f=%d pire fente=%.3f pire saillie jupe=%.3f",
		#models,
		OPEN_LIMIT,
		flagged,
		worstSeam,
		worstSkirt
	)
)
return table.concat(lines, "\n")
