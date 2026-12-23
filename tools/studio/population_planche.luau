-- Planche de PNJ assemblés (Edit, execute_luau) : reproduit NpcService.spawnNpc avec les vraies compositions du
-- roster (16 PNJ de départ + autres métiers) et mesure : semelles au sol (±0,05), trous cou/taille/poignets/chevilles
-- (écart vertical des boîtes de membres), yeux visibles (2 rayons), MeshParts et instances.
-- Dossier Workspace._Test_population ; `Planche.nettoyer()` le supprime. Aucun effet hors Workspace.
-- Les rayons exigent CanQuery : activé sur les pièces de visage/cheveux/chapeau/barbe, puis une pause laisse
-- l'index spatial se mettre à jour avant de lancer les rayons.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local NpcComposer = require(Shared.logic.NpcComposer)
local NpcData = require(Shared.data.NpcData)
local NpcLook = require(Shared.logic.NpcLook)
local NpcModules = require(Shared.data.NpcModules)
local Services = ServerScriptService.Server.services
local NpcAssembler = require(Services.NpcAssembler)
local NpcOutfit = require(Services.NpcOutfit)

local FOLDER = "_Test_population"
local COLUMNS = 8
local SPACING = 5.5
local SOLE_TOLERANCE = 0.05
local GAP_TOLERANCE = 0.05
local EYE_SLOTS = { blanc = true, yeux = true, pupille = true }
local Planche = {}

function Planche.nettoyer()
	local old = Workspace:FindFirstChild(FOLDER)
	if old then
		old:Destroy()
	end
end

local function template(build)
	local description = Instance.new("HumanoidDescription")
	local model = Players:CreateHumanoidModelFromDescription(description, Enum.HumanoidRigType.R15)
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

-- Les PNJ de départ d'abord, puis un PNJ par métier encore absent jusqu'à `count`.
local function pick(count)
	local picked, seenJob, starts = {}, {}, {}
	for _, place in NpcData.startPlaces do
		starts[place.id] = true
	end
	for _, npc in NpcData.npcs do
		if starts[npc.place] then
			table.insert(picked, npc)
			seenJob[NpcLook.tradeOf(npc)] = true
		end
	end
	for _, npc in NpcData.npcs do
		if #picked >= count then
			break
		end
		local trade = NpcLook.tradeOf(npc)
		if not starts[npc.place] and not seenJob[trade] then
			seenJob[trade] = true
			table.insert(picked, npc)
		end
	end
	return picked
end

local function boxOf(parts)
	local minV, maxV =
		Vector3.new(math.huge, math.huge, math.huge),
		Vector3.new(-math.huge, -math.huge, -math.huge)
	for _, part in parts do
		local half, cf = part.Size / 2, part.CFrame
		local ext = Vector3.new(
			math.abs(cf.RightVector.X) * half.X
				+ math.abs(cf.UpVector.X) * half.Y
				+ math.abs(cf.LookVector.X) * half.Z,
			math.abs(cf.RightVector.Y) * half.X
				+ math.abs(cf.UpVector.Y) * half.Y
				+ math.abs(cf.LookVector.Y) * half.Z,
			math.abs(cf.RightVector.Z) * half.X
				+ math.abs(cf.UpVector.Z) * half.Y
				+ math.abs(cf.LookVector.Z) * half.Z
		)
		minV = Vector3.new(
			math.min(minV.X, cf.X - ext.X),
			math.min(minV.Y, cf.Y - ext.Y),
			math.min(minV.Z, cf.Z - ext.Z)
		)
		maxV = Vector3.new(
			math.max(maxV.X, cf.X + ext.X),
			math.max(maxV.Y, cf.Y + ext.Y),
			math.max(maxV.Z, cf.Z + ext.Z)
		)
	end
	return minV, maxV
end

local function limbParts(model, limbName, groups)
	local list = {}
	for _, item in model:GetChildren() do
		if item.Name == "Tenue" and item:IsA("BasePart") then
			local limb, group = item:GetAttribute("Limb"), item:GetAttribute("Group")
			if limb == limbName and (groups == nil or table.find(groups, group)) then
				table.insert(list, item)
			end
		end
	end
	return list
end

local function gapBelow(upper, lower)
	if #upper == 0 or #lower == 0 then
		return nil
	end
	local uMin = boxOf(upper)
	local _, lMax = boxOf(lower)
	return uMin.Y - lMax.Y
end

local function geometry(model, soleY, groundY)
	local report = { problems = {} }
	report.soleGap = soleY - groundY
	if math.abs(report.soleGap) > SOLE_TOLERANCE then
		table.insert(report.problems, string.format("semelles %.3f", report.soleGap))
	end
	local function check(name, gap)
		report[name] = gap
		if gap ~= nil and gap > GAP_TOLERANCE then
			table.insert(report.problems, string.format("trou %s %.3f", name, gap))
		end
	end
	local body = { "outfit", "face" }
	check("cou", gapBelow(limbParts(model, "Head", body), limbParts(model, "UpperTorso", body)))
	check(
		"taille",
		gapBelow(limbParts(model, "UpperTorso", body), limbParts(model, "LowerTorso", body))
	)
	for _, side in { "Left", "Right" } do
		check(
			"poignet" .. side,
			gapBelow(
				limbParts(model, side .. "LowerArm", body),
				limbParts(model, side .. "Hand", body)
			)
		)
		check(
			"cheville" .. side,
			gapBelow(
				limbParts(model, side .. "LowerLeg", body),
				limbParts(model, side .. "Foot", body)
			)
		)
	end
	local parts, instances = 0, 0
	for _, item in model:GetDescendants() do
		instances += 1
		if item:IsA("MeshPart") and item.Name == "Tenue" then
			parts += 1
		end
	end
	report.meshParts, report.instances = parts, instances
	return report
end

-- Deux rayons de face vers les yeux : le premier objet touché doit être une pièce d'oeil, ou la peau du visage
-- (jamais cheveux, chapeau ou barbe).
local function eyes(model, facing)
	local pieces = {}
	for _, part in limbParts(model, "Head", { "face" }) do
		if EYE_SLOTS[part:GetAttribute("Slot")] then
			table.insert(pieces, part)
		end
	end
	if #pieces == 0 then
		return 0, "aucune pièce d'oeil"
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { model }
	local minV, maxV = boxOf(pieces)
	local center = (minV + maxV) / 2
	local seen, blockers = 0, {}
	for _, sx in { -0.25, 0.25 } do
		local target = center + Vector3.new((maxV.X - minV.X) * sx, 0, 0)
		local hit = Workspace:Raycast(target + facing * 3, -facing * 6, params)
		local group = hit and hit.Instance:GetAttribute("Group")
		if hit and group == "face" then
			seen += 1
		else
			table.insert(blockers, tostring(group))
		end
	end
	return seen, table.concat(blockers, ",")
end

function Planche.construire(opts)
	opts = opts or {}
	local count = opts.count or 24
	local origin = opts.origin or Vector3.new(0, 600, 0)
	local columns = opts.columns or COLUMNS
	Planche.nettoyer()
	NpcAssembler.tagParts = true
	local folder = Instance.new("Folder")
	folder.Name = FOLDER
	folder.Parent = Workspace
	local picked = pick(count)
	local rows = math.ceil(#picked / columns)
	local floor = Instance.new("Part")
	floor.Name = "Sol"
	floor.Anchored = true
	floor.Size = Vector3.new(columns * SPACING + 12, 1, rows * SPACING + 12)
	floor.Position = origin
		+ Vector3.new((columns - 1) * SPACING / 2, -0.5, (rows - 1) * SPACING / 2)
	floor.Color = Color3.fromRGB(112, 124, 96)
	floor.Material = Enum.Material.Grass
	floor.Parent = folder
	local compositions = compositionsOfGame()
	local templates, results, failures = {}, {}, {}
	for index, npc in picked do
		local composition = compositions[npc.id]
		if composition == nil then
			table.insert(failures, npc.id .. " : pas de composition")
			continue
		end
		local build = composition.build
		templates[build.id] = templates[build.id] or template(build)
		local model = templates[build.id]:Clone()
		model.Name = npc.id
		local sole = NpcAssembler.assemble(model, composition)
		if sole == nil then
			table.insert(failures, npc.id .. " : repli en blocs")
			model:Destroy()
			continue
		end
		local column, row = (index - 1) % columns, (index - 1) // columns
		local lift = model:GetPivot().Position.Y - sole
		local position = origin + Vector3.new(column * SPACING, 0, row * SPACING)
		model:PivotTo(CFrame.new(position + Vector3.new(0, lift, 0)) * CFrame.Angles(0, math.pi, 0))
		model.Parent = folder
		local lowest = math.huge
		for _, limb in { "LeftFoot", "RightFoot" } do
			for _, part in limbParts(model, limb, { "outfit" }) do
				lowest = math.min(lowest, (boxOf({ part })).Y)
			end
		end
		local info = geometry(model, lowest, position.Y)
		info.id, info.job, info.outfit, info.model =
			npc.id, NpcLook.tradeOf(npc), composition.outfit.id, model
		table.insert(results, info)
		if index % 6 == 0 then
			task.wait()
		end
	end
	NpcAssembler.tagParts = false
	-- Rayons : activer CanQuery, laisser l'index spatial se mettre à jour, puis mesurer.
	for _, item in folder:GetDescendants() do
		if item:IsA("MeshPart") and item.Name == "Tenue" then
			item.CanQuery = true
		end
	end
	task.wait(0.5)
	for _, info in results do
		local seen, why = eyes(info.model, Vector3.new(0, 0, 1))
		info.eyesSeen = seen
		if seen < 2 then
			table.insert(info.problems, string.format("yeux %d/2 (%s)", seen, why))
		end
	end
	local lines, bad = {}, 0
	for _, info in results do
		if #info.problems > 0 then
			bad += 1
		end
		table.insert(
			lines,
			string.format(
				"%-32s %-12s %-16s p=%d i=%d sole=%+.3f yeux=%s %s",
				info.id,
				info.job,
				info.outfit,
				info.meshParts,
				info.instances,
				info.soleGap,
				tostring(info.eyesSeen),
				if #info.problems > 0 then "PB: " .. table.concat(info.problems, "; ") else "ok"
			)
		)
	end
	for _, failure in failures do
		table.insert(lines, "ECHEC " .. failure)
	end
	table.insert(
		lines,
		string.format("PNJ=%d avec problème=%d échecs=%d", #results, bad, #failures)
	)
	return table.concat(lines, "\n")
end

return Planche.construire({ count = 24 })
