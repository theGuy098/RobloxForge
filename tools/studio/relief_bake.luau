-- CUIT le relief du monde local dans ReplicatedStorage.MapRelief (StringValue, JSON de LocalMapBake). Rejouable :
-- l'objet existant est remplacé. À lancer en Edit avec execute_luau, après toute retouche du terrain ; la carte
-- cliente lit ce relevé au lieu de lancer 9 216 rayons (impossible sous StreamingEnabled : un rayon client ne
-- voit que le terrain reçu). Même échantillonnage que client/ui/LocalTerrainSampler.lua (mêmes constantes).
-- Ne touche ni la caméra ni la scène. Renvoie un résumé en une ligne.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LocalMapBake = require(Shared.logic.LocalMapBake)
local LocalWorldData = require(Shared.data.LocalWorldData)

local CELLS = 96 -- cases par côté (identique à LocalTerrainSampler.CELLS)
local RAY_TOP = 320 -- studs : départ des rayons
local RAY_LENGTH = 400 -- studs : longueur des rayons
local MIN_DEPTH = 0.5 -- studs : profondeur minimale affichée sous l'eau
local LEVEL_PROBE_STEP = 64 -- studs : espacement des rayons de repérage du niveau de l'eau
local SEA_FLOOR = -34 -- altitude d'une case sans terrain (pleine mer), comme LocalMapGrid.SEA_FLOOR
local SEA_MATERIAL = "Water"
local BATCH = 400 -- rayons entre deux pauses
local SPAN = LocalWorldData.span

local terrain = Workspace.Terrain
local withWater = RaycastParams.new()
withWater.FilterType = Enum.RaycastFilterType.Include
withWater.FilterDescendantsInstances = { terrain }
withWater.IgnoreWater = false
local noWater = RaycastParams.new()
noWater.FilterType = Enum.RaycastFilterType.Include
noWater.FilterDescendantsInstances = { terrain }
noWater.IgnoreWater = true

local function castAt(x: number, z: number, params: RaycastParams): RaycastResult?
	return Workspace:Raycast(Vector3.new(x, RAY_TOP, z), Vector3.new(0, -RAY_LENGTH, 0), params)
end

-- Niveau de l'eau : première surface d'eau le long des bords du carré.
local level = 0
local half = SPAN / 2
local perSide = math.floor(SPAN / LEVEL_PROBE_STEP) + 1
local found = false
for probe = 0, perSide * 4 - 1 do
	local side = probe // perSide
	local offset = -half + (probe % perSide) * LEVEL_PROBE_STEP
	local x, z = offset, -half
	if side == 1 then
		x, z = offset, half
	elseif side == 2 then
		x, z = -half, offset
	elseif side == 3 then
		x, z = half, offset
	end
	local hit = castAt(x, z, withWater)
	if hit ~= nil and hit.Material == Enum.Material.Water then
		level = hit.Position.Y
		found = true
		break
	end
end

local cell = SPAN / CELLS
local samples = table.create(CELLS * CELLS)
local colors: { [string]: { number } } = {}
local count = 0
for iz = 0, CELLS - 1 do
	for ix = 0, CELLS - 1 do
		local x = -half + (ix + 0.5) * cell
		local z = -half + (iz + 0.5) * cell
		local hit = castAt(x, z, withWater)
		local sample
		if hit == nil then
			sample = { height = SEA_FLOOR, material = SEA_MATERIAL }
		elseif hit.Material == Enum.Material.Water then
			local bed = castAt(x, z, noWater)
			local depth = if bed ~= nil then math.max(hit.Position.Y - bed.Position.Y, MIN_DEPTH) else -SEA_FLOOR
			sample = { height = -depth, material = SEA_MATERIAL }
		else
			local name = hit.Material.Name
			if colors[name] == nil then
				local color = terrain:GetMaterialColor(hit.Material)
				colors[name] = {
					math.floor(color.R * 255 + 0.5),
					math.floor(color.G * 255 + 0.5),
					math.floor(color.B * 255 + 0.5),
				}
			end
			sample = { height = math.max(hit.Position.Y - level, MIN_DEPTH), material = name }
		end
		samples[iz * CELLS + ix + 1] = sample
		count += 1
		if count % BATCH == 0 then
			task.wait()
		end
	end
end

local water = terrain.WaterColor
local payload = LocalMapBake.encode(
	CELLS,
	SPAN,
	samples,
	colors,
	{ math.floor(water.R * 255 + 0.5), math.floor(water.G * 255 + 0.5), math.floor(water.B * 255 + 0.5) }
)
if payload == nil then
	return "ECHEC : trop de matériaux"
end
local json = HttpService:JSONEncode(payload)
local existing = ReplicatedStorage:FindFirstChild("MapRelief")
if existing ~= nil then
	existing:Destroy()
end
local value = Instance.new("StringValue")
value.Name = "MapRelief"
value.Value = json
value.Parent = ReplicatedStorage
return string.format(
	"MapRelief : %d cases, niveau d'eau %.2f (%s), %d matériaux, %d octets de JSON",
	count, level, if found then "mesuré" else "défaut", #payload.palette, #json
)
