--!strict
-- Relevé du relief du monde local pour la carte : lit Workspace.Terrain par des rayons verticaux, répartis
-- sur plusieurs images (budget de temps par image), et range le résultat dans une LocalMapGrid gardée en
-- mémoire pour toute la session.
-- L'eau est repérée par la surface hit par le rayon ; la profondeur vient d'un second rayon qui l'ignore.

local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LocalMapBake = require(Shared.logic.LocalMapBake)
local LocalMapGrid = require(Shared.logic.LocalMapGrid)

export type Sampler = {
	grid: LocalMapGrid.Grid,
	start: () -> (),
	cancel: () -> (),
	isReady: () -> boolean,
	progress: () -> number,
	-- Couleur (RVB 0-255) de chaque matériau rencontré, lue sur le terrain lui-même.
	palette: () -> { [string]: { number } },
	-- Couleur de l'eau (RVB 0-255).
	water: () -> { number },
}

-- Cases par côté : 96 cases sur 3072 studs, soit 32 studs par case (9 216 rayons au plus). Mesuré dans Studio
-- (mode édition) : environ 0,8 ms par rayon, d'où une grille modeste et un budget de temps par image.
local CELLS = 96
-- Temps de calcul accordé à l'échantillonnage à chaque image (secondes) : léger, pour ne pas peser sur mobile.
local FRAME_BUDGET = 0.0025
-- Les rayons partent de RAY_TOP et descendent de RAY_LENGTH studs. Relief mesuré : de -3 à 250 studs ; des rayons
-- courts coûtent moins cher que sur toute la hauteur du terrain.
local RAY_TOP = 320
local RAY_LENGTH = 400
-- Profondeur minimale affichée sous l'eau (studs) : un fond à fleur d'eau reste de l'eau.
local MIN_DEPTH = 0.5
-- Espacement des rayons de repérage du niveau de l'eau, le long des bords (studs).
local LEVEL_PROBE_STEP = 64

-- Relevé cuit dans Studio (tools/studio/relief_bake.luau) : StringValue JSON posé dans ReplicatedStorage. Sous
-- StreamingEnabled un rayon client ne touche que le terrain reçu, la carte entière ne peut donc pas se relever en jeu.
local BAKE_NAME = "MapRelief"

local cache: { [number]: Sampler } = {}

-- Remplit `grid` d'un coup depuis le relevé cuit. Renvoie (réussi, couleurs, couleur de l'eau) ; faux si le relevé
-- manque ou ne correspond pas à la grille (le relevé par rayons sert alors de repli).
local function readBake(grid: LocalMapGrid.Grid): (boolean, { [string]: { number } }, { number })
	local holder = ReplicatedStorage:FindFirstChild(BAKE_NAME)
	if holder == nil or not holder:IsA("StringValue") then
		return false, {}, {}
	end
	local ok, payload = pcall(function()
		return HttpService:JSONDecode(holder.Value)
	end)
	if not ok or not LocalMapBake.decode(payload, grid) then
		return false, {}, {}
	end
	return true, payload.colors, payload.water
end

local function rgb(color: Color3): { number }
	return {
		math.floor(color.R * 255 + 0.5),
		math.floor(color.G * 255 + 0.5),
		math.floor(color.B * 255 + 0.5),
	}
end

local function newSampler(span: number): Sampler
	local grid = LocalMapGrid.new(CELLS, span)
	local terrain = Workspace.Terrain
	local connection: RBXScriptConnection? = nil
	local finished = false
	local step = 0
	local level = 0
	local levelKnown = false
	local probeStep = 0
	local waterColor = { 70, 196, 202 }
	local colors: { [string]: { number } } = {}
	local baked, bakedColors, bakedWater = readBake(grid)
	if baked then
		finished = true -- start() sort aussitôt ; isReady() et progress() disent « prêt »
		colors = bakedColors
		waterColor = bakedWater
	end

	local withWater = RaycastParams.new()
	withWater.FilterType = Enum.RaycastFilterType.Include
	withWater.FilterDescendantsInstances = { terrain }
	withWater.IgnoreWater = false
	local noWater = RaycastParams.new()
	noWater.FilterType = Enum.RaycastFilterType.Include
	noWater.FilterDescendantsInstances = { terrain }
	noWater.IgnoreWater = true

	local function castAt(x: number, z: number): RaycastResult?
		return Workspace:Raycast(
			Vector3.new(x, RAY_TOP, z),
			Vector3.new(0, -RAY_LENGTH, 0),
			withWater
		)
	end

	-- Niveau de l'eau : surface de la première étendue d'eau rencontrée le long des bords du carré, un rayon par
	-- appel (un rayon coûte cher : le repérage ne pèse jamais sur une seule image). Sans eau sur les bords, le
	-- niveau reste à zéro.
	local probesPerSide = math.floor(span / LEVEL_PROBE_STEP) + 1
	local function probeLevel()
		local half = span / 2
		local side = probeStep // probesPerSide
		local offset = -half + (probeStep % probesPerSide) * LEVEL_PROBE_STEP
		local x, z = offset, -half
		if side == 1 then
			x, z = offset, half
		elseif side == 2 then
			x, z = -half, offset
		elseif side == 3 then
			x, z = half, offset
		end
		probeStep += 1
		local hit = castAt(x, z)
		if hit ~= nil and hit.Material == Enum.Material.Water then
			level = hit.Position.Y
			levelKnown = true
		elseif probeStep >= probesPerSide * 4 then
			levelKnown = true
		end
	end

	local function sampleCell(ix: number, iz: number)
		local x, z = LocalMapGrid.cellCenter(grid, ix, iz)
		local hit = castAt(x, z)
		if hit == nil then
			LocalMapGrid.set(grid, ix, iz, LocalMapGrid.SEA_FLOOR, LocalMapGrid.SEA_MATERIAL)
		elseif hit.Material == Enum.Material.Water then
			local surface = hit.Position.Y
			local bed = Workspace:Raycast(
				Vector3.new(x, RAY_TOP, z),
				Vector3.new(0, -RAY_LENGTH, 0),
				noWater
			)
			local depth = if bed ~= nil
				then math.max(surface - bed.Position.Y, MIN_DEPTH)
				else -LocalMapGrid.SEA_FLOOR
			LocalMapGrid.set(grid, ix, iz, -depth, LocalMapGrid.SEA_MATERIAL)
		else
			local name = hit.Material.Name
			if colors[name] == nil then
				local ok, color = pcall(function()
					return terrain:GetMaterialColor(hit.Material)
				end)
				colors[name] = if ok then rgb(color) else { 150, 148, 160 }
			end
			-- Le sol ne descend jamais sous l'eau : au moins un demi-stud au-dessus du niveau.
			LocalMapGrid.set(grid, ix, iz, math.max(hit.Position.Y - level, MIN_DEPTH), name)
		end
	end

	local total = CELLS * CELLS

	-- Une case par appel, ligne après ligne ; renvoie faux quand toute la grille est remplie.
	local function advance(): boolean
		if not levelKnown then
			probeLevel()
			return true
		end
		if step >= total then
			return false
		end
		sampleCell(step % CELLS, step // CELLS)
		step += 1
		return true
	end

	local sampler = {} :: Sampler
	sampler.grid = grid

	function sampler.start()
		if connection ~= nil or finished then
			return
		end
		local c = terrain.WaterColor
		waterColor = rgb(c)
		connection = RunService.Heartbeat:Connect(function()
			local began = os.clock()
			while os.clock() - began < FRAME_BUDGET do
				if not advance() then
					finished = true
					if connection ~= nil then
						connection:Disconnect()
						connection = nil
					end
					return
				end
			end
		end)
	end

	function sampler.cancel()
		if connection ~= nil then
			connection:Disconnect()
			connection = nil
		end
	end

	function sampler.isReady(): boolean
		return finished
	end

	function sampler.progress(): number
		if finished then
			return 1
		end
		return step / total
	end

	function sampler.palette()
		return colors
	end

	function sampler.water()
		return waterColor
	end

	return sampler
end

local LocalTerrainSampler = {}

-- Échantillonneur du monde local de `span` studs de côté : un seul par session, gardé en mémoire.
function LocalTerrainSampler.get(span: number): Sampler
	local existing = cache[span]
	if existing ~= nil then
		return existing
	end
	local created = newSampler(span)
	cache[span] = created
	return created
end

return LocalTerrainSampler
