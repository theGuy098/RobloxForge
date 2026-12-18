--!strict
-- Parois de roche du plateau central : dalles verticales posées par-dessus la pente de la falaise
-- (plan calculé par CliffWall). Construites par case de 128 studs à l'approche des joueurs, dans
-- Workspace.CliffWalls, et retirées quand personne n'est plus à portée. Les Parts sont créées au plus
-- PARTS_PER_FRAME par image pour ne pas faire chuter le framerate. Le terrain n'est jamais écrit ici.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local PlateauData = require(Shared.data.PlateauData)
local CliffWall = require(Shared.logic.CliffWall)

local CliffWallService = {}

local CHUNK = 128
local LOAD_RADIUS = 420 -- case construite si un joueur est à moins de ce rayon de son centre
local UNLOAD_RADIUS = 560 -- au-delà, la case est retirée (marge pour éviter les allers-retours)
local PARTS_PER_FRAME = 40 -- budget de création par image
local TICK_SECONDS = 1
-- Densité pour mobile : serveur commun à tous les appareils, donc une valeur prudente. Le plafond
-- de blocs reste sous le plafond `plateauPartCap` des préréglages les plus légers (600).
local QUALITY = 0.5
local MAX_PARTS = 600
local SEED = "antique_couronne:falaise"
local SLATE_DARK = Color3.fromRGB(78, 74, 70)
local SLATE_LIGHT = Color3.fromRGB(150, 142, 130)

local root: Folder? = nil
local plan: any = nil
local loaded: { [string]: Folder } = {}
-- File d'attente : { parent = dossier de la case, segment = bloc }. Un dossier détruit fait sauter ses blocs.
local pending: { { parent: Folder, segment: any } } = {}

local function key(cx: number, cz: number): string
	return cx .. ":" .. cz
end

-- Crée une dalle ancrée. Repère comme CliffLedges : taille x tangentielle, z radiale, yaw en degrés.
local function makeBlock(parent: Folder, segment: any)
	local part = Instance.new("Part")
	part.Name = "ParoiFalaise"
	part.Anchored = true
	part.CanCollide = true
	part.CanTouch = false
	part.Size = Vector3.new(segment.size.x, segment.size.y, segment.size.z)
	-- Axe radial local = z : même correspondance que CliffLedges (pi/2 - yaw), puis basculement léger.
	part.CFrame = CFrame.new(segment.cx, segment.cy, segment.cz)
		* CFrame.Angles(0, math.pi / 2 - math.rad(segment.yaw), 0)
		* CFrame.Angles(math.rad(segment.tilt), 0, 0)
	part.Color = SLATE_DARK:Lerp(SLATE_LIGHT, segment.tone)
	part.Material = if segment.kind == "eboulis" then Enum.Material.Rock else Enum.Material.Slate
	-- Ombres seulement en densité élevée : elles coûtent cher sur mobile.
	part.CastShadow = QUALITY >= 0.75
	part.Parent = parent
end

local function drainQueue()
	local made = 0
	while made < PARTS_PER_FRAME and #pending > 0 do
		local job = table.remove(pending, 1)
		if job and job.parent.Parent ~= nil then
			pcall(makeBlock, job.parent, job.segment)
		end
		made += 1
	end
end

local function loadChunk(cx: number, cz: number)
	local folder = Instance.new("Folder")
	folder.Name = key(cx, cz)
	folder:SetAttribute("X", cx)
	folder:SetAttribute("Z", cz)
	folder.Parent = root
	loaded[key(cx, cz)] = folder
	for _, segment in CliffWall.chunkSegments(plan, cx, cz, cx + CHUNK, cz + CHUNK) do
		table.insert(pending, { parent = folder, segment = segment })
	end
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

local function near(x: number, z: number, positions: { Vector3 }, radius: number): boolean
	for _, p in positions do
		if (p.X - x) ^ 2 + (p.Z - z) ^ 2 < radius ^ 2 then
			return true
		end
	end
	return false
end

-- Charge les cases proches des joueurs et retire celles qui ne le sont plus. Sans joueur, rien ne
-- bouge : les cases restent prêtes au retour.
local function refresh()
	local positions = playerPositions()
	if #positions == 0 then
		return
	end
	for id, folder in loaded do
		local x = (folder:GetAttribute("X") :: number) + CHUNK / 2
		local z = (folder:GetAttribute("Z") :: number) + CHUNK / 2
		if not near(x, z, positions, UNLOAD_RADIUS) then
			loaded[id] = nil
			folder:Destroy()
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
end

function CliffWallService.start()
	local folder = Instance.new("Folder")
	folder.Name = "CliffWalls"
	folder.Parent = Workspace
	root = folder

	local ok, result =
		pcall(CliffWall.plan, PlateauData, SEED, { quality = QUALITY, maxParts = MAX_PARTS })
	if not ok then
		warn("[Falaise] plan des parois impossible : " .. tostring(result))
		return
	end
	plan = result

	local elapsed = TICK_SECONDS
	RunService.Heartbeat:Connect(function(dt: number)
		drainQueue()
		elapsed += dt
		if elapsed < TICK_SECONDS then
			return
		end
		elapsed = 0
		if not pcall(refresh) then
			warn("[Falaise] mise à jour des parois impossible ce tick")
		end
	end)
end

return CliffWallService
