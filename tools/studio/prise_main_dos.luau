--!nocheck
-- Outil Studio de l'agent « equipement » (mode Edit) : contrôles des armes tenues, rangées dans le dos et
-- changées. À coller dans execute_luau après avoir réglé MODE, sous le verrou (tools/verrou_studio.sh).
--   "prise"   : les 324 armes en main ; pire enfoncement dans le corps par catégorie, pour un décalage latéral
--               de la prise de 0 à 0,3 stud vers l'extérieur (calculé sans déplacer les pièces).
--   "course"  : armes au dos (armure de plaque) pendant une pose de course (jambe arrière relevée) :
--               enfoncement dans les jambes, par catégorie.
--   "echange" : 60 changements d'arme rapides + dégainer/rengainer, puis vérifie : une seule arme, une soudure
--               par pièce reliée au personnage, aucune soudure orpheline ; puis détruit le personnage (mort)
--               et vérifie qu'il ne reste aucune pièce d'arme dans la scène.
-- Copies neuves des modules (le cache `require` garde l'ancien code). Dossier d'essai : Workspace._Test_equipement.

local MODE = "tout" -- prise | course | echange | tout

local Workspace = game:GetService("Workspace")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local TEST_NAME = "_Test_equipement"
local SHIFTS = { 0, 0.1, 0.2, 0.3 } -- studs vers l'extérieur
local SAMPLE_POINTS = 9 -- centre + 8 coins par pièce
local ARMOR_SET =
	{ "armure_plaque_casque_01", "armure_plaque_plastron_01", "armure_plaque_bottes_01" }
local RUN_HIP_BACK, RUN_HIP_FRONT, RUN_KNEE = 55, -35, 90 -- degrés : jambe arrière relevée, jambe avant
local SWAPS = 60

local function scene()
	local folder = Workspace:FindFirstChild(TEST_NAME)
	if folder == nil then
		folder = Instance.new("Folder")
		folder.Name = TEST_NAME
		folder.Parent = Workspace
	end
	return folder
end

local function modules(folder)
	local shared = folder:FindFirstChild("SharedCopy")
	if shared == nil then
		shared = ReplicatedStorage.Shared:Clone()
		shared.Name = "SharedCopy"
		shared.Parent = folder
		local loadout = ServerScriptService.Server.services.LoadoutService:Clone()
		loadout.Name = "LoadoutCopy"
		loadout.Source = string.gsub(
			loadout.Source,
			'ReplicatedStorage:WaitForChild%("Shared"%)',
			"workspace." .. TEST_NAME .. ".SharedCopy"
		)
		loadout.Parent = folder
	end
	return require(folder.LoadoutCopy),
		require(shared.logic.ArmorBuilder),
		require(shared.data.WeaponCatalog)
end

local function newRig(folder, name, at)
	local rig = Players:CreateHumanoidModelFromDescription(
		Instance.new("HumanoidDescription"),
		Enum.HumanoidRigType.R15
	)
	rig.Name = name
	rig.Parent = folder
	rig:PivotTo(CFrame.new(at))
	rig.HumanoidRootPart.Anchored = true
	return rig
end

local function bodyBoxes(rig, skip)
	local boxes = {}
	for _, part in rig:GetDescendants() do
		if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" and not skip[part.Name] then
			if part.Parent == rig or part.Name == "ArmorPart" then
				table.insert(boxes, { inverse = part.CFrame:Inverse(), half = part.Size / 2 })
			end
		end
	end
	return boxes
end

local function worstDepth(model, boxes, shift)
	local worst = 0
	for _, part in model:GetChildren() do
		if part:IsA("BasePart") then
			local h = part.Size / 2
			local pts = { part.Position }
			for _, x in { -1, 1 } do
				for _, y in { -1, 1 } do
					for _, z in { -1, 1 } do
						table.insert(pts, part.CFrame * Vector3.new(x * h.X, y * h.Y, z * h.Z))
					end
				end
			end
			for _, p in pts do
				p += shift
				for _, b in boxes do
					local l = b.inverse * p
					local d = math.min(
						b.half.X - math.abs(l.X),
						b.half.Y - math.abs(l.Y),
						b.half.Z - math.abs(l.Z)
					)
					if d > worst then
						worst = d
					end
				end
			end
		end
	end
	return worst
end

local function prise()
	local folder = scene()
	local Loadout, _, Catalog = modules(folder)
	local rig = newRig(folder, "main", Vector3.new(0, 60, 0))
	rig:SetAttribute("Sheathed", false)
	local result = {}
	for _, category in Catalog.categories do
		local left = category == "arcs" or category == "arbaletes"
		local skip = {
			[if left then "LeftHand" else "RightHand"] = true,
			[if left then "LeftLowerArm" else "RightLowerArm"] = true,
		}
		local hand = rig[if left then "LeftHand" else "RightHand"]
		local outward = hand.CFrame.RightVector
			* (
				if (hand.Position - rig.UpperTorso.Position):Dot(hand.CFrame.RightVector) >= 0
					then 1
					else -1
			)
		local boxes = bodyBoxes(rig, skip)
		local worst, over, count, worstId = {}, 0, 0, ""
		for _, weapon in Catalog.weapons do
			if weapon.category == category then
				local model = Loadout.build(rig, weapon.id, weapon.rarity)
				if model then
					count += 1
					for i, s in SHIFTS do
						local d = worstDepth(model, boxes, outward * s)
						if d > (worst[i] or 0) then
							worst[i] = d
							if i == 1 then
								worstId = weapon.id
							end
						end
						if i == 1 and d > 0.05 then
							over += 1
						end
					end
				end
			end
		end
		result[category] = string.format(
			"%d armes ; enfoncement max par decalage 0/0.1/0.2/0.3 : %.2f %.2f %.2f %.2f ; pire %s ; >0.05 : %d",
			count,
			worst[1] or 0,
			worst[2] or 0,
			worst[3] or 0,
			worst[4] or 0,
			worstId,
			over
		)
		task.wait()
	end
	return result
end

local function course()
	local folder = scene()
	local Loadout, Armor, Catalog = modules(folder)
	local result = {}
	for _, pose in { "repos", "course" } do
		local rig = newRig(folder, "dos_" .. pose, Vector3.new(0, 60, 0))
		for _, id in ARMOR_SET do
			Armor.attach(rig, id)
		end
		rig:SetAttribute("Sheathed", true)
		if pose == "course" then
			rig.LeftUpperLeg.LeftHip.Transform = CFrame.Angles(math.rad(RUN_HIP_BACK), 0, 0)
			rig.LeftLowerLeg.LeftKnee.Transform = CFrame.Angles(math.rad(-RUN_KNEE), 0, 0)
			rig.RightUpperLeg.RightHip.Transform = CFrame.Angles(math.rad(RUN_HIP_FRONT), 0, 0)
		end
		task.wait()
		local skip = {}
		for _, category in Catalog.categories do
			local boxes = {}
			for _, part in rig:GetChildren() do
				if
					part:IsA("BasePart")
					and (string.find(part.Name, "Leg") or string.find(part.Name, "Foot"))
				then
					table.insert(boxes, { inverse = part.CFrame:Inverse(), half = part.Size / 2 })
				end
			end
			local worst, id = 0, ""
			for _, weapon in Catalog.weapons do
				if
					weapon.category == category
					and (string.sub(weapon.id, -2) == "01" or string.sub(weapon.id, -2) == "13")
				then
					local model = Loadout.build(rig, weapon.id, weapon.rarity)
					if model then
						local d = worstDepth(model, boxes, Vector3.zero)
						if d > worst then
							worst, id = d, weapon.id
						end
					end
				end
			end
			result[pose .. " " .. category] = string.format("%.2f (%s)", worst, id)
			task.wait()
		end
		rig:Destroy()
		local _ = skip
	end
	return result
end

local function echange()
	local folder = scene()
	local Loadout, _, Catalog = modules(folder)
	local rig = newRig(folder, "echange", Vector3.new(0, 60, 0))
	local ids = {}
	for _, weapon in Catalog.weapons do
		table.insert(ids, weapon)
	end
	local random = Random.new(7)
	local problems = {}
	for i = 1, SWAPS do
		local weapon = ids[random:NextInteger(1, #ids)]
		rig:SetAttribute("Sheathed", i % 3 == 0)
		Loadout.build(rig, weapon.id, weapon.rarity)
		if i % 4 == 0 then
			rig:SetAttribute("Sheathed", not rig:GetAttribute("Sheathed"))
			Loadout.carry(rig)
			Loadout.carry(rig)
		end
		local models = 0
		for _, child in rig:GetChildren() do
			if child.Name == "HeldWeapon" then
				models += 1
			end
		end
		local welds, orphans, parts = 0, 0, 0
		for _, descendant in rig:GetDescendants() do
			if descendant:IsA("WeldConstraint") then
				welds += 1
				if
					descendant.Part0 == nil
					or descendant.Part1 == nil
					or not descendant.Part0:IsDescendantOf(rig)
					or not descendant.Part1:IsDescendantOf(rig)
				then
					orphans += 1
				end
			end
		end
		local held = rig:FindFirstChild("HeldWeapon")
		if held then
			for _, part in held:GetChildren() do
				if part:IsA("BasePart") then
					parts += 1
				end
			end
		end
		local armorWelds = 0
		for _, descendant in rig:GetDescendants() do
			if
				descendant:IsA("WeldConstraint")
				and descendant.Part1
				and descendant.Part1.Name == "ArmorPart"
			then
				armorWelds += 1
			end
		end
		if models ~= 1 or orphans > 0 or welds - armorWelds ~= parts then
			table.insert(
				problems,
				string.format(
					"tour %d %s : %d armes, %d soudures, %d pieces, %d orphelines",
					i,
					weapon.id,
					models,
					welds,
					parts,
					orphans
				)
			)
		end
		if i % 10 == 0 then
			task.wait()
		end
	end
	local weaponParts = {}
	local held = rig:FindFirstChild("HeldWeapon")
	for _, part in held:GetChildren() do
		table.insert(weaponParts, part)
	end
	rig:Destroy() -- mort : le personnage disparait avec son arme
	task.wait()
	local left = 0
	for _, part in weaponParts do
		if part.Parent ~= nil then
			left += 1
		end
	end
	local sceneLeft = 0
	for _, descendant in folder:GetDescendants() do
		if descendant.Name == "HeldWeapon" or descendant.Name == "Core" then
			sceneLeft += 1
		end
	end
	return {
		swaps = SWAPS,
		problems = problems,
		piecesRestantesApresMort = left,
		armesRestantesDansLaScene = sceneLeft,
	}
end

local actions = { prise = prise, course = course, echange = echange }
if MODE == "tout" then
	return { prise = prise(), course = course(), echange = echange() }
end
return assert(actions[MODE], "MODE inconnu")()
