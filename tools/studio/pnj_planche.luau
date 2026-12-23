-- Planche des PNJ des villes de départ dans leurs vrais corps (Edit, execute_luau, VERROU Studio obligatoire).
-- Reproduit NpcService.spawnNpc comme population_planche.luau : composition du roster -> NpcAssembler.assemble.
-- Une rangée par ville (Anse, Mareval, Brèchemoulin), tous les PNJ de départ et tous les habitants, face au sud ;
-- plus une planche de MARCHE DE PROFIL pour les jupes longues (attribut LongSkirt) : 8 phases, avec et sans la
-- réduction de NpcMarcheData.longSkirt, et mesure de la sortie des jambes hors de la jupe.
-- Tout est dans Workspace._Test_pnj ; Planche.nettoyer() le supprime. Aucun effet hors Workspace.
-- Les modules partagés sont lus dans une COPIE de Shared (le cache de require garde l'ancien code après synchro).
-- Usage : local Planche = require(<ce module cloné>) ; Planche.construire() ; Planche.marche() ; Planche.nettoyer().
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local COPY = "_Test_pnj_shared"
local FOLDER = "_Test_pnj"
local ORIGIN = Vector3.new(0, 600, 0) -- ciel : loin du décor
local SPACING = 3.6 -- studs entre deux PNJ
local ROW_GAP = 40 -- studs entre deux villes
local WALK_PHASES = 8
local WALK_SPACING = 7

for _, old in ServerStorage:GetChildren() do
	if old.Name == COPY then
		old:Destroy()
	end
end
local Shared = ReplicatedStorage:WaitForChild("Shared"):Clone()
Shared.Name = COPY
Shared.Parent = ServerStorage
local NpcComposer = require(Shared.logic.NpcComposer)
local NpcData = require(Shared.data.NpcData)
local NpcLook = require(Shared.logic.NpcLook)
local NpcModules = require(Shared.data.NpcModules)
local NpcMarcheData = require(Shared.data.NpcMarcheData)
local Marche = require(Shared.logic.npc.Marche)
local Services = ServerScriptService.Server.services
local NpcAssembler = require(Services.NpcAssembler)
local NpcOutfit = require(Services.NpcOutfit)

local Planche = {}

function Planche.nettoyer()
	local old = Workspace:FindFirstChild(FOLDER)
	if old then
		old:Destroy()
	end
	for _, item in ServerStorage:GetChildren() do
		if item.Name == COPY then
			item:Destroy()
		end
	end
end

local function template(build)
	local model = Players:CreateHumanoidModelFromDescription(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15)
	for _, item in model:GetDescendants() do
		if item:IsA("BaseScript") or item:IsA("BodyColors") then
			item:Destroy()
		elseif item:IsA("BasePart") then
			item.CastShadow = false
			item.CanTouch = false
		end
	end
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		humanoid.EvaluateStateMachine = false
		humanoid.AutomaticScalingEnabled = false
	end
	model.HumanoidRootPart.Anchored = true
	NpcOutfit.prepare(model)
	NpcOutfit.shape(model, build)
	return model
end

local function compositionsOfGame()
	local people = {}
	for _, npc in NpcData.npcs do
		local list = people[npc.place] or {}
		people[npc.place] = list
		table.insert(list, {
			id = npc.id,
			job = NpcLook.tradeOf(npc),
			sex = if NpcLook.isFemale(npc) then "femme" else "homme",
		})
	end
	local result = {}
	for _, list in people do
		for id, composition in NpcComposer.composePlace(NpcModules, list) do
			result[id] = composition
		end
	end
	return result
end

local function assembled(npc, compositions, templates)
	local composition = compositions[npc.id]
	if composition == nil then
		return nil, "pas de composition"
	end
	local build = composition.build
	templates[build.id] = templates[build.id] or template(build)
	local model = templates[build.id]:Clone()
	model.Name = npc.id
	local sole = NpcAssembler.assemble(model, composition)
	if sole == nil then
		model:Destroy()
		return nil, "repli en blocs"
	end
	return model, sole, composition
end

local function folderOf()
	local folder = Workspace:FindFirstChild(FOLDER)
	if folder == nil then
		folder = Instance.new("Folder")
		folder.Name = FOLDER
		folder.Parent = Workspace
	end
	return folder
end

-- Une rangée par ville de départ : renvoie le rapport texte ; positions de rangée : ORIGIN + (0, 0, ROW_GAP * (n-1)).
function Planche.construire()
	local folder = folderOf()
	local compositions = compositionsOfGame()
	local templates, lines, failures = {}, {}, 0
	local colorSum = {}
	for row, start in NpcData.startPlaces do
		local members = {}
		for _, npc in NpcData.npcs do
			if npc.place == start.id then
				table.insert(members, npc)
			end
		end
		local columns = #members
		local floor = Instance.new("Part")
		floor.Name = "Sol_" .. start.id
		floor.Anchored = true
		floor.Size = Vector3.new(columns * SPACING + 16, 1, 30)
		floor.Position = ORIGIN + Vector3.new((columns - 1) * SPACING / 2, -0.5, ROW_GAP * (row - 1))
		floor.Color = Color3.fromRGB(112, 124, 96)
		floor.Material = Enum.Material.Grass
		floor.Parent = folder
		local outfits, skirts, count = {}, 0, 0
		for index, npc in members do
			local model, sole, composition = assembled(npc, compositions, templates)
			if model == nil then
				failures += 1
				table.insert(lines, ("ECHEC %s : %s"):format(npc.id, tostring(sole)))
				continue
			end
			local lift = model:GetPivot().Position.Y - sole
			local position = ORIGIN + Vector3.new((index - 1) * SPACING, 0, ROW_GAP * (row - 1))
			model:PivotTo(CFrame.new(position + Vector3.new(0, lift, 0)) * CFrame.Angles(0, math.pi, 0))
			model.Parent = folder
			count += 1
			outfits[composition.outfit.id] = true
			if model:GetAttribute("LongSkirt") then
				skirts += 1
			end
			if index % 6 == 0 then
				task.wait()
			end
		end
		local kinds = 0
		for _ in outfits do
			kinds += 1
		end
		table.insert(lines, ("%s : %d PNJ, %d tenues distinctes, %d jupes longues, rangée z=%d"):format(start.id, count, kinds, skirts, ROW_GAP * (row - 1)))
	end
	table.insert(lines, ("echecs=%d"):format(failures))
	return table.concat(lines, "\n")
end

local function jointsOf(model)
	local joints = {}
	for _, item in model:GetDescendants() do
		if item:IsA("Motor6D") or item.ClassName == "AnimationConstraint" then
			joints[item.Name] = item
		end
	end
	return joints
end

local function set(joint, transform)
	if joint then
		joint.Transform = transform
	end
end

-- Même pose des articulations que NpcMarcheController.apply.
local function apply(joints, pose)
	local rad = math.rad
	set(joints.Root, CFrame.new(pose.side, pose.height, 0) * CFrame.Angles(0, -rad(pose.pelvisYaw), -rad(pose.pelvisRoll)))
	set(joints.Waist, CFrame.Angles(-rad(pose.torsoLean), -rad(pose.torsoYaw), -rad(pose.torsoRoll)))
	set(joints.Neck, CFrame.Angles(-rad(pose.headPitch), -rad(pose.headYaw), -rad(pose.headRoll)))
	for _, side in { "Left", "Right" } do
		local key = if side == "Left" then "L" else "R"
		local out = if side == "Left" then -1 else 1
		set(joints[side .. "Hip"], CFrame.Angles(rad(pose["hip" .. key]), 0, 0))
		set(joints[side .. "Knee"], CFrame.Angles(-rad(pose["knee" .. key]), 0, 0))
		set(joints[side .. "Ankle"], CFrame.Angles(rad(pose["ankle" .. key]), 0, 0))
		set(joints[side .. "Shoulder"], CFrame.Angles(rad(pose["shoulder" .. key]), 0, out * rad(pose["armOut" .. key])))
		set(joints[side .. "Elbow"], CFrame.Angles(rad(pose["elbow" .. key]), 0, 0))
		set(joints[side .. "Wrist"], CFrame.Angles(rad(pose["wrist" .. key]), 0, 0))
	end
end

-- Étendue (min, max) d'un ensemble de pièces le long de l'axe `axis` (Vector3 unitaire), boîtes alignées sur la pièce.
local function extent(parts, axis)
	local lo, hi = math.huge, -math.huge
	for _, part in parts do
		local half = part.Size / 2
		local reach = math.abs(part.CFrame.RightVector:Dot(axis)) * half.X
			+ math.abs(part.CFrame.UpVector:Dot(axis)) * half.Y
			+ math.abs(part.CFrame.LookVector:Dot(axis)) * half.Z
		local center = part.Position:Dot(axis)
		lo, hi = math.min(lo, center - reach), math.max(hi, center + reach)
	end
	return lo, hi
end

-- Marche de profil : pour chaque PNJ à jupe longue (au plus `count`), une rangée de WALK_PHASES poses sans réduction
-- (rangée du fond) puis avec (rangée devant). Mesure : sortie des pieds hors de la jupe, devant et derrière, en studs.
-- Rangées à z = ORIGIN.Z + 200 + 12 * k ; modèles tournés vers +X (profil face à une caméra placée au sud).
function Planche.marche(count)
	local folder = folderOf()
	local compositions = compositionsOfGame()
	local templates, report = {}, {}
	local picked = {}
	for _, npc in NpcData.npcs do
		if #picked >= (count or 3) then
			break
		end
		local model = assembled(npc, compositions, templates)
		if model ~= nil then
			if model:GetAttribute("LongSkirt") then
				table.insert(picked, { npc = npc, composition = compositions[npc.id] })
			end
			model:Destroy()
		end
	end
	local swing = NpcMarcheData.longSkirt.swing
	for k, item in picked do
		for variant = 1, 2 do
			local limited = variant == 2
			local worst = 0
			local skirtFront, skirtBack = 0, 0
			for phase = 0, WALK_PHASES - 1 do
				local model, sole = assembled(item.npc, compositions, templates)
				local lift = model:GetPivot().Position.Y - sole
				local z = ORIGIN.Z + 200 + 12 * (k - 1) + (if limited then 4.5 else 0)
				local position = Vector3.new(ORIGIN.X + phase * WALK_SPACING, ORIGIN.Y + lift, z)
				model:PivotTo(CFrame.new(position) * CFrame.Angles(0, -math.pi / 2, 0)) -- face à +X
				model.Name = ("%s_%s_%d"):format(item.npc.id, if limited then "reduit" else "libre", phase)
				model.Parent = folder
				local pose = Marche.walkPose(NpcMarcheData, phase / WALK_PHASES, Marche.variation(item.npc.id, NpcMarcheData))
				if limited then
					Marche.limitLegs(pose, swing)
				end
				apply(jointsOf(model), pose)
				-- Axe avant du PNJ : +X du monde. La jupe = pièces d'outfit du bassin ; les pieds = pièces d'outfit des pieds.
				local axis = Vector3.new(1, 0, 0)
				local skirt, feet = {}, {}
				for _, part in model:GetChildren() do
					if part.Name == "Tenue" and part:IsA("BasePart") and part:GetAttribute("Group") == "outfit" then
						local limb = part:GetAttribute("Limb")
						if limb == "LowerTorso" or limb == "LeftUpperLeg" or limb == "RightUpperLeg" then
							table.insert(skirt, part)
						elseif limb == "LeftFoot" or limb == "RightFoot" then
							table.insert(feet, part)
						end
					end
				end
				if #skirt > 0 and #feet > 0 then
					local sLo, sHi = extent(skirt, axis)
					local fLo, fHi = extent(feet, axis)
					worst = math.max(worst, fHi - sHi, sLo - fLo)
					skirtFront, skirtBack = math.max(skirtFront, sHi - position.X), math.max(skirtBack, position.X - sLo)
				end
				if phase % 3 == 0 then
					task.wait()
				end
			end
			table.insert(report, ("%s %s : sortie max des pieds hors de la jupe %.2f stud (jupe devant %.2f, derrière %.2f)"):format(item.npc.id, if limited then "REDUIT" else "libre ", worst, skirtFront, skirtBack))
		end
	end
	table.insert(report, ("PNJ à jupe longue trouvés : %d"):format(#picked))
	return table.concat(report, "\n")
end

return Planche
