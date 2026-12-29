--!strict
-- Vie des grottes du plateau : cristaux lumineux le long des galeries et dans la chambre (chargés par
-- case autour des joueurs, comme le terrain), et boss de la chambre, posé au démarrage par le même
-- chemin que les lieux à explorer (WorldService.spawnSpecial), à partir de la fiche du bestiaire.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Bestiary = require(Shared.data.Bestiary)
local ContinentData = require(Shared.data.ContinentData)
local PlateauData = require(Shared.data.PlateauData)
local CavePlan = require(Shared.logic.CavePlan)
local Spawning = require(Shared.logic.Spawning)
local WorldService = require(script.Parent.WorldService)

local CaveService = {}

local REGION = "antique_couronne" -- zone du bestiaire qui contient le boss de la chambre
local CHUNK = 128
local LOAD_RADIUS = 700 -- lumières posées autour des joueurs
local UNLOAD_RADIUS = 900 -- au-delà, la case est retirée
local TICK_SECONDS = 2
local LIGHT_COLOR = Color3.fromRGB(140, 220, 255)

local root: Folder? = nil
local loaded: { [string]: Folder } = {}

local function key(cx: number, cz: number): string
	return cx .. ":" .. cz
end

-- Cristal : petit bloc lumineux sans collision, éclairé par une PointLight dimmée.
local function makeCrystal(light: any, parent: Folder)
	local part = Instance.new("Part")
	part.Name = "CristalGrotte"
	part.Size = Vector3.new(1, 2, 1)
	part.CFrame = CFrame.new(light.x, light.y, light.z)
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Material = Enum.Material.Neon
	part.Color = LIGHT_COLOR
	local glow = Instance.new("PointLight")
	glow.Color = LIGHT_COLOR
	glow.Range = 18
	glow.Brightness = 0.7
	glow.Shadows = false
	glow.Parent = part
	part.Parent = parent
end

local function loadChunk(cx: number, cz: number)
	local id = key(cx, cz)
	local folder = Instance.new("Folder")
	folder.Name = id
	folder:SetAttribute("X", cx)
	folder:SetAttribute("Z", cz)
	folder.Parent = root
	loaded[id] = folder
	for _, light in CavePlan.lightsInBox(cx, cz, cx + CHUNK, cz + CHUNK) do
		makeCrystal(light, folder)
	end
end

local function near(x: number, z: number, positions: { Vector3 }, radius: number): boolean
	for _, p in positions do
		if (p.X - x) ^ 2 + (p.Z - z) ^ 2 < radius ^ 2 then
			return true
		end
	end
	return false
end

local function playerPositions(): { Vector3 }
	local positions = {}
	for _, player in Players:GetPlayers() do
		local character = player.Character
		if character then
			table.insert(positions, character:GetPivot().Position)
		end
	end
	return positions
end

-- Un seul boss par chambre : la fiche vient du bestiaire (zone antique_couronne, liste des boss).
local function spawnChamberBoss(parent: Folder)
	local spawning = Spawning.new(Bestiary :: any, ContinentData :: any)
	local zone = spawning.zoneForRegion(REGION)
	if zone == nil then
		warn("[Grottes] zone du bestiaire introuvable : " .. REGION)
		return
	end
	local chamber = PlateauData.caves.chamber
	for _, spawn in spawning.bosses(zone.id) do
		if spawn.species.id == chamber.boss then
			-- Le point donné est le sol sous les pieds du boss (WorldService pose le corps dessus).
			WorldService.spawnSpecial(
				spawn,
				spawn.level,
				Vector3.new(chamber.x, chamber.y, chamber.z),
				0,
				parent,
				nil
			)
			return
		end
	end
	warn("[Grottes] boss absent de la zone " .. REGION .. " : " .. chamber.boss)
end

function CaveService.start()
	local folder = Instance.new("Folder")
	folder.Name = "Caves"
	folder.Parent = Workspace
	root = folder
	local ok, err = (pcall :: any)(spawnChamberBoss, folder)
	if not ok then
		warn("[Grottes] boss de la chambre impossible : " .. tostring(err))
	end

	local elapsed = TICK_SECONDS
	RunService.Heartbeat:Connect(function(dt: number)
		elapsed += dt
		if elapsed < TICK_SECONDS then
			return
		end
		elapsed = 0
		local positions = playerPositions()
		-- Sans joueur, rien n'est retiré : les lumières restent prêtes au retour.
		if #positions == 0 then
			return
		end
		for id, chunk in loaded do
			local x = (chunk:GetAttribute("X") :: number) + CHUNK / 2
			local z = (chunk:GetAttribute("Z") :: number) + CHUNK / 2
			if not near(x, z, positions, UNLOAD_RADIUS) then
				loaded[id] = nil
				chunk:Destroy()
			end
		end
		local reach = math.ceil(LOAD_RADIUS / CHUNK)
		for _, p in positions do
			local bx, bz = math.floor(p.X / CHUNK), math.floor(p.Z / CHUNK)
			for i = -reach, reach do
				for k = -reach, reach do
					local cx, cz = (bx + i) * CHUNK, (bz + k) * CHUNK
					local centreX, centreZ = cx + CHUNK / 2, cz + CHUNK / 2
					if
						not loaded[key(cx, cz)]
						and (p.X - centreX) ^ 2 + (p.Z - centreZ) ^ 2 <= LOAD_RADIUS ^ 2
					then
						loadChunk(cx, cz)
					end
				end
			end
		end
	end)
end

return CaveService
