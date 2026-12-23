--!nocheck
-- Planche de marche de profil des PNJ à jupe longue (agent « pnj »).
-- À coller dans execute_luau (Edit) SOUS VERROU. Reproduit : _Test_pnj (workspace) avec, pour chaque PNJ à jupe longue,
-- deux rangées de 8 phases de marche : « libre » (jambes pleines) et « reduit » (Marche.limitLegs, NpcMarcheData.longSkirt).
-- Mesure, par rangée, de combien les pieds dépassent le tissu du bassin (axe de marche X). Rien n'est détruit ici :
-- relancer avec nettoyer = true détruit _Test_pnj et les copies _Test_pnj_*.
-- Les modules lus sont clonés pour éviter le cache de require (Rojo met le code à jour, require garde l'ancien).

local nettoyer = false

local ServerStorage = game:GetService("ServerStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local PHASES = 8 -- poses par cycle de marche
local SPACING = 7 -- studs entre deux poses
local MAX_SKIRTS = 3 -- PNJ à jupe longue montrés
local ORIGIN = Vector3.new(0, 600, 300)

local function wipe()
	local old = Workspace:FindFirstChild("_Test_pnj")
	if old then
		old:Destroy()
	end
	for _, item in ServerStorage:GetChildren() do
		if string.sub(item.Name, 1, 9) == "_Test_pnj" then
			item:Destroy()
		end
	end
end

wipe()
if nettoyer then
	return "nettoye"
end

local shared = ReplicatedStorage:WaitForChild("Shared"):Clone()
shared.Name = "_Test_pnj_shared"
shared.Parent = ServerStorage
local services = Instance.new("Folder")
services.Name = "_Test_pnj_services"
services.Parent = ServerStorage
for _, name in { "NpcAssembler", "NpcOutfit", "AuditLog" } do
	ServerScriptService.Server.services[name]:Clone().Parent = services
end
local NpcAssembler = require(services.NpcAssembler)
local NpcOutfit = require(services.NpcOutfit)
NpcAssembler.tagParts = true
local NpcComposer = require(shared.logic.NpcComposer)
local NpcData = require(shared.data.NpcData)
local NpcLook = require(shared.logic.NpcLook)
local NpcModules = require(shared.data.NpcModules)
local NpcMarcheData = require(shared.data.NpcMarcheData)
local Marche = require(shared.logic.npc.Marche)

local folder = Instance.new("Folder")
folder.Name = "_Test_pnj"
folder.Parent = Workspace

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
local compositions = {}
for _, list in people do
	for id, composition in NpcComposer.composePlace(NpcModules, list) do
		compositions[id] = composition
	end
end

local templates = {}
local function template(build)
	local model = Players:CreateHumanoidModelFromDescription(
		Instance.new("HumanoidDescription"),
		Enum.HumanoidRigType.R15
	)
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
		humanoid.AutomaticScalingEnabled = false
	end
	model.HumanoidRootPart.Anchored = true
	NpcOutfit.prepare(model)
	NpcOutfit.shape(model, build)
	return model
end

local function assemble(npc)
	local composition = compositions[npc.id]
	if composition == nil then
		return nil
	end
	templates[composition.build.id] = templates[composition.build.id] or template(composition.build)
	local model = templates[composition.build.id]:Clone()
	model.Name = npc.id
	local sole = NpcAssembler.assemble(model, composition)
	if sole == nil then
		model:Destroy()
		return nil
	end
	return model, sole
end

-- Recensement des jupes longues par ville + choix des PNJ montrés.
local census, picked = {}, {}
for index, npc in NpcData.npcs do
	local model = assemble(npc)
	if model then
		local key = npc.place
		census[key] = census[key] or { total = 0, skirts = 0 }
		census[key].total += 1
		if model:GetAttribute("LongSkirt") == true then
			census[key].skirts += 1
			if #picked < MAX_SKIRTS then
				table.insert(picked, npc)
			end
		end
		model:Destroy()
	end
	if index % 8 == 0 then
		task.wait()
	end
end

local function set(joint, transform)
	if joint then
		joint.Transform = transform
	end
end

local function extent(parts)
	local low, high = math.huge, -math.huge
	for _, part in parts do
		local half = part.Size / 2
		local reach = math.abs(part.CFrame.RightVector.X) * half.X
			+ math.abs(part.CFrame.UpVector.X) * half.Y
			+ math.abs(part.CFrame.LookVector.X) * half.Z
		low, high = math.min(low, part.Position.X - reach), math.max(high, part.Position.X + reach)
	end
	return low, high
end

local report = {}
for k, npc in picked do
	for variant = 1, 2 do
		local limited = variant == 2
		local worst, overlap = 0, 0
		for phase = 0, PHASES - 1 do
			local model, sole = assemble(npc)
			local lift = model:GetPivot().Position.Y - sole
			local x = ORIGIN.X + phase * SPACING
			local z = ORIGIN.Z + 12 * (k - 1) + (if limited then 5 else 0)
			model:PivotTo(CFrame.new(x, ORIGIN.Y + lift, z) * CFrame.Angles(0, -math.pi / 2, 0))
			model.Name = ("%s_%s_%d"):format(npc.id, if limited then "reduit" else "libre", phase)
			model.Parent = folder
			local pose = Marche.walkPose(
				NpcMarcheData,
				phase / PHASES,
				Marche.variation(npc.id, NpcMarcheData)
			)
			if limited then
				Marche.limitLegs(pose, NpcMarcheData.longSkirt.swing)
			end
			local joints = {}
			for _, item in model:GetDescendants() do
				if item:IsA("Motor6D") or item.ClassName == "AnimationConstraint" then
					joints[item.Name] = item
				end
			end
			for _, side in { "Left", "Right" } do
				local key = if side == "Left" then "L" else "R"
				set(joints[side .. "Hip"], CFrame.Angles(math.rad(pose["hip" .. key] or 0), 0, 0))
				set(
					joints[side .. "Knee"],
					CFrame.Angles(-math.rad(pose["knee" .. key] or 0), 0, 0)
				)
				set(
					joints[side .. "Ankle"],
					CFrame.Angles(math.rad(pose["ankle" .. key] or 0), 0, 0)
				)
			end
			-- Les poses ne bougent que les articulations : recaler les pièces soudées avant de mesurer.
			task.wait()
			local skirt, feet = {}, {}
			for _, part in model:GetChildren() do
				if
					part.Name == "Tenue"
					and part:IsA("BasePart")
					and part:GetAttribute("Group") == "outfit"
				then
					local limb = part:GetAttribute("Limb")
					local slot = part:GetAttribute("Slot")
					if limb == "LowerTorso" and (slot == "tissu1" or slot == "tissu2") then
						table.insert(skirt, part)
					elseif limb == "LeftFoot" or limb == "RightFoot" then
						table.insert(feet, part)
					end
				end
			end
			if #skirt > 0 and #feet > 0 then
				local sLow, sHigh = extent(skirt)
				local fLow, fHigh = extent(feet)
				worst = math.max(worst, fHigh - sHigh, sLow - fLow)
				overlap = math.max(overlap, sHigh - sLow)
			end
		end
		table.insert(
			report,
			("%s %s : pieds hors de la jupe au pire %.2f stud (largeur jupe %.2f)"):format(
				npc.id,
				if limited then "REDUIT" else "libre ",
				worst,
				overlap
			)
		)
	end
end
for place, c in census do
	table.insert(report, ("%s : %d PNJ dont %d jupes longues"):format(place, c.total, c.skirts))
end
return table.concat(report, "\n")
