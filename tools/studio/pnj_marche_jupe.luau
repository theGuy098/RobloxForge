--!nocheck
-- Partie 2/2 de la preuve des jupes longues en marche (agent « pnj »). À coller comme Source du ModuleScript
-- ServerStorage._Test_pnj_ctx (sous verrou), après _Test_pnj_lib (pnj_marche_jupe_lib.luau). Un seul appel d'execute_luau
-- trop long est coupé par le pont (« Target is not reachable ») : on pilote donc le module en appels courts, sans Clone
-- (l'état et le cache des gabarits restent dans le module) :
--   local ctx = require(game.ServerStorage._Test_pnj_ctx)
--   ctx.setup()           -- copies de Shared et des services (require en cache), compositions
--   ctx.pick()            -- PNJ à jupe longue des villes de départ (un par ville) : renvoie la liste
--   ctx.measure(id)       -- saillie hors de la jupe, sur 8 phases, pour chaque facteur de FACTORS
--   ctx.summary()         -- pire saillie par facteur et plus grand facteur sous LIMIT
--   ctx.board(id, factor) -- planche de profil : rangée libre (z=300) et réduite (z=305, factor), y=600
--   ctx.clean()           -- détruit _Test_pnj et les copies _Test_pnj_*, sauf ce module et la lib
local M = {}
local FACTORS = { 1, 0.6, 0.5, 0.4, 0.3 }
local LIMIT = 0.1 -- stud : saillie tolérée
local PHASES = 8
local SPACING = 6
local ORIGIN = Vector3.new(0, 600, 300)

local ServerStorage = game:GetService("ServerStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local lib = require(ServerStorage._Test_pnj_lib)
local NpcAssembler, NpcOutfit, NpcData, NpcMarcheData, Marche
local compositions, templates, totals, shown = {}, {}, {}, {}

function M.clean()
	local old = Workspace:FindFirstChild("_Test_pnj")
	if old then
		old:Destroy()
	end
	for _, item in ServerStorage:GetChildren() do
		local name = item.Name
		if
			string.sub(name, 1, 9) == "_Test_pnj"
			and name ~= "_Test_pnj_ctx"
			and name ~= "_Test_pnj_lib"
		then
			item:Destroy()
		end
	end
end

function M.setup()
	M.clean()
	local shared = ReplicatedStorage:WaitForChild("Shared"):Clone()
	shared.Name = "_Test_pnj_shared"
	shared.Parent = ServerStorage
	local services = Instance.new("Folder")
	services.Name = "_Test_pnj_services"
	services.Parent = ServerStorage
	for _, name in { "NpcAssembler", "NpcOutfit", "AuditLog" } do
		ServerScriptService.Server.services[name]:Clone().Parent = services
	end
	NpcAssembler = require(services.NpcAssembler)
	NpcOutfit = require(services.NpcOutfit)
	NpcAssembler.tagParts = true
	local NpcComposer = require(shared.logic.NpcComposer)
	local NpcLook = require(shared.logic.NpcLook)
	local NpcModules = require(shared.data.NpcModules)
	NpcData = require(shared.data.NpcData)
	NpcMarcheData = require(shared.data.NpcMarcheData)
	Marche = require(shared.logic.npc.Marche)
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
	compositions, templates, totals = {}, {}, {}
	for _, list in people do
		for id, composition in NpcComposer.composePlace(NpcModules, list) do
			compositions[id] = composition
		end
	end
	return "pret : " .. #NpcData.npcs .. " PNJ"
end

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
	if NpcAssembler.assemble(model, composition) == nil then
		model:Destroy()
		return nil
	end
	return model
end

local function walk(npc, phase, factor)
	local pose = Marche.walkPose(NpcMarcheData, phase, Marche.variation(npc.id, NpcMarcheData))
	if factor < 1 then
		Marche.limitLegs(pose, factor)
	end
	return pose
end

function M.pick()
	local startIds = {}
	for _, start in NpcData.startPlaces do
		startIds[start.id] = true
	end
	shown = {}
	local seen = {}
	for _, npc in NpcData.npcs do
		if startIds[npc.place] and not seen[npc.place] then
			local model = assemble(npc)
			if model then
				if model:GetAttribute("LongSkirt") == true then
					seen[npc.place] = true
					table.insert(shown, npc)
				end
				model:Destroy()
			end
		end
	end
	local ids = {}
	for _, npc in shown do
		table.insert(ids, npc.id .. " (" .. npc.place .. ")")
	end
	return table.concat(ids, ", ")
end

function M.measure(id)
	local npc = NpcData.byId[id]
	local model = assemble(npc)
	model.Parent = Workspace._Test_pnj
	model:PivotTo(CFrame.new(ORIGIN + Vector3.new(0, 20, -40)))
	local rig = lib.rigOf(model)
	lib.setPose(
		rig.joints,
		Marche.restPose(NpcMarcheData, 0, Marche.variation(npc.id, NpcMarcheData), false)
	)
	lib.solve(rig)
	local skirts = lib.skirtsOf(rig)
	local rest = lib.protrusion(rig, skirts)
	local line = { ("%-34s jupes=%d repos=%.3f"):format(id, #skirts, rest) }
	for _, factor in FACTORS do
		local worst = 0
		for step = 0, PHASES - 1 do
			lib.setPose(rig.joints, walk(npc, step / PHASES, factor))
			lib.solve(rig)
			worst = math.max(worst, lib.protrusion(rig, skirts) - rest)
		end
		totals[factor] = math.max(totals[factor] or 0, worst)
		table.insert(line, ("x%.1f=%.3f"):format(factor, worst))
	end
	model:Destroy()
	return table.concat(line, " ")
end

function M.summary()
	local parts, best = {}, nil
	for _, factor in FACTORS do
		local worst = totals[factor] or 0
		table.insert(
			parts,
			("x%.1f pire=%.3f%s"):format(factor, worst, if worst < LIMIT then " OK" else "")
		)
		if worst < LIMIT and (best == nil or factor > best) then
			best = factor
		end
	end
	return table.concat(parts, " | ") .. "\nplus grand facteur sous la limite : " .. tostring(best)
end

function M.board(id, factor)
	local npc = NpcData.byId[id]
	for variant = 1, 2 do
		for step = 0, PHASES - 1 do
			local model = assemble(npc)
			model:PivotTo(
				CFrame.new(ORIGIN + Vector3.new(step * SPACING, 0, if variant == 2 then 5 else 0))
					* CFrame.Angles(0, -math.pi / 2, 0)
			)
			model.Name = ("%s_%s_%d"):format(id, if variant == 2 then "reduit" else "libre", step)
			model.Parent = Workspace._Test_pnj
			local rig = lib.rigOf(model)
			lib.setPose(rig.joints, walk(npc, step / PHASES, if variant == 2 then factor else 1))
			lib.solve(rig)
		end
		task.wait()
	end
	return "planche prete : libre z=300, reduit z=305, x=0..42, y=600"
end

return M
