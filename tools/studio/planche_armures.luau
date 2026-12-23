--!nocheck
-- Outil Studio de l'agent « equipement » (mode Edit) : planche des armures portées, 12 thèmes x 3 matières,
-- sur des mannequins R15 de couleur peau (un mannequin noir cache les défauts). À coller dans execute_luau.
-- Prendre le verrou .claude/studio.lock avant ; détruit Workspace._Test_equipement à la fin du mode "nettoyer".
--   "planche"   : 36 mannequins (colonne = thème, rangée = matière), plus un tableau de mesures par armure :
--                 orphelines (pièce à plus de ORPHAN_GAP de tout le reste), cachées (tout entière dans le corps),
--                 plus fort enfoncement, contraste main/trim/peau.
--   "nettoyer"  : détruit Workspace._Test_equipement.
-- Copies neuves de Shared (le cache `require` garde l'ancien code lu plus tôt dans la session Edit).

local MODE = "planche"
local ARMOR_VARIANT = nil -- nil = ArmorBuilder du lieu ; sinon texte Luau d'un ArmorBuilder à essayer

local Workspace = game:GetService("Workspace")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local TEST_NAME = "_Test_equipement"
local COLUMN = 6 -- studs entre deux thèmes
local ROW = 9 -- studs entre deux matières
local HEIGHT = 60 -- studs : au-dessus du monde
local ORPHAN_GAP = 0.15 -- studs : une pièce plus loin que cela de tout le reste « flotte »
local SKIN = Color3.fromRGB(226, 170, 130)
local MATERIALS = { "tissu", "cuir", "plaque" }
local SLOTS = { "casque", "plastron", "bottes" }

local function nettoyer()
	local old = Workspace:FindFirstChild(TEST_NAME)
	if old then
		old:Destroy()
	end
end

local function newRig(parent, name, at)
	local description = Instance.new("HumanoidDescription")
	description.HeadColor, description.TorsoColor = SKIN, SKIN
	description.LeftArmColor, description.RightArmColor = SKIN, SKIN
	description.LeftLegColor, description.RightLegColor = SKIN, SKIN
	local rig = Players:CreateHumanoidModelFromDescription(description, Enum.HumanoidRigType.R15)
	rig.Name = name
	rig.Parent = parent
	rig:PivotTo(CFrame.new(at))
	rig.HumanoidRootPart.Anchored = true
	return rig
end

-- Distance (0 si dedans) d'un point à une boîte orientée.
local function distance(point, part)
	local l = part.CFrame:PointToObjectSpace(point)
	local h = part.Size / 2
	local d = Vector3.new(
		math.max(math.abs(l.X) - h.X, 0),
		math.max(math.abs(l.Y) - h.Y, 0),
		math.max(math.abs(l.Z) - h.Z, 0)
	)
	return d.Magnitude
end

local function depthInside(point, part)
	local l = part.CFrame:PointToObjectSpace(point)
	local h = part.Size / 2
	return math.min(h.X - math.abs(l.X), h.Y - math.abs(l.Y), h.Z - math.abs(l.Z))
end

local function points(part)
	local list = { part.Position }
	local h = part.Size / 2
	for _, x in { -1, 1 } do
		for _, y in { -1, 1 } do
			for _, z in { -1, 1 } do
				table.insert(list, part.CFrame * Vector3.new(x * h.X, y * h.Y, z * h.Z))
			end
		end
	end
	return list
end

local function planche()
	nettoyer()
	local scene = Instance.new("Folder")
	scene.Name = TEST_NAME
	scene.Parent = Workspace
	local sharedCopy = ReplicatedStorage.Shared:Clone()
	sharedCopy.Name = "SharedCopy"
	sharedCopy.Parent = scene
	if ARMOR_VARIANT then
		sharedCopy.logic.ArmorBuilder.Source = ARMOR_VARIANT
	end
	local ArmorBuilder = require(sharedCopy.logic.ArmorBuilder)
	local ArmorData = require(sharedCopy.data.ArmorData)
	local report = {}
	for row, material in MATERIALS do
		for column, theme in ArmorData.themes do
			local rig = newRig(
				scene,
				material .. "_" .. theme.id,
				Vector3.new((column - 1) * COLUMN, HEIGHT - (row - 1) * ROW, 0)
			)
			for _, slot in SLOTS do
				ArmorBuilder.attach(rig, `armure_{material}_{slot}_{string.format("%02d", column)}`)
			end
			task.wait()
			local bodies, armor = {}, {}
			for _, part in rig:GetDescendants() do
				if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" then
					if part.Name == "ArmorPart" then
						table.insert(armor, part)
					else
						table.insert(bodies, part)
					end
				end
			end
			local orphan, hidden, deepest, sampleOrphan = 0, 0, 0, ""
			for _, piece in armor do
				local pts = points(piece)
				local nearest, allInside = math.huge, true
				for _, point in pts do
					for _, body in bodies do
						nearest = math.min(nearest, distance(point, body))
					end
					for _, other in armor do
						if other ~= piece then
							nearest = math.min(nearest, distance(point, other))
						end
					end
					local inside = false
					for _, body in bodies do
						local d = depthInside(point, body)
						if d > 0.05 then
							inside = true
						end
						deepest = math.max(deepest, d)
					end
					if not inside then
						allInside = false
					end
				end
				if nearest > ORPHAN_GAP then
					orphan += 1
					sampleOrphan = piece.Parent.Name .. "@" .. string.format("%.2f", nearest)
				end
				if allInside then
					hidden += 1
				end
			end
			table.insert(
				report,
				string.format(
					"%s/%s : %d pieces, %d orphelines %s, %d cachees, enfoncement max %.2f",
					material,
					theme.id,
					#armor,
					orphan,
					sampleOrphan,
					hidden,
					deepest
				)
			)
		end
	end
	return report
end

local actions = { planche = planche, nettoyer = nettoyer }
local run = actions[MODE]
assert(run, "MODE inconnu : " .. MODE)
return run()
