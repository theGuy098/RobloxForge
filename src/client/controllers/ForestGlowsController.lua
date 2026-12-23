--!strict
-- Lueurs ambrées suspendues dans le feuillage, la nuit : pose et anime les grappes choisies par logic/ForestGlows.
-- Aucun recensement ni connexion ici : LightShaftsController, qui connaît déjà les arbres, appelle
-- `refresh` (1 fois/s), `update` (~8 Hz) et `stop`.
--
-- Coût : une réserve de grappes créée une fois, à la taille du palier (26 grappes, 78 brins et 1 lumière en qualité
-- basse ; 150, 900 et 6 en haute), sans ombre ni collision. De jour, tout est hors du monde : rien n'est dessiné.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Data = require(Shared.data.ForestGlowsData)
local ForestGlows = require(Shared.logic.ForestGlows)

type Slot = {
	id: string?,
	model: Model,
	strands: { BasePart },
	top: Attachment,
	base: Attachment,
	halo: Beam,
	light: PointLight,
	phase: number,
}

local ForestGlowsController = {}

local FOLDER_NAME = "OrreLueursFeuillage"
-- Période (secondes) de respiration d'un halo, et pas de lecture : une grappe sur UPDATE_SHARE est rafraîchie à la fois.
local BREATH_PERIOD = 6
local UPDATE_SHARE = 4
local PHASES = 61

local folder: Folder? = nil
local slots: { Slot } = {}
local level = 0
local turn = 0
-- Brins montrés par grappe au palier courant.
local shown = Data.STRANDS

local function rgb(c: { number }): Color3
	return Color3.fromRGB(c[1], c[2], c[3])
end

-- Accent de la région (LightingMoodsData, champ glow) : { r, g, b } ; nil = ambre d'origine. Posé par AtmosphereController.
local palette: { number }? = nil

-- Teinte des brins (sombres : le Neon éclaircit) et du halo pour l'accent courant.
local function strandColor(): Color3
	local accent = palette
	if accent == nil then
		return rgb(Data.COLOR)
	end
	return Color3.fromRGB(
		accent[1] * Data.ACCENT_SHADE,
		accent[2] * Data.ACCENT_SHADE,
		accent[3] * Data.ACCENT_SHADE
	)
end

local function paint(slot: Slot)
	local color = strandColor()
	for _, strand in slot.strands do
		strand.Color = color
	end
	slot.halo.Color = ColorSequence.new(rgb(palette or Data.HALO_COLOR))
	slot.light.Color = rgb(palette or Data.LIGHT_COLOR)
end

function ForestGlowsController.setPalette(accent: { number }?)
	if accent == palette then
		return
	end
	palette = accent
	for _, slot in slots do
		paint(slot)
	end
end

local function makeSlot(): Slot
	local model = Instance.new("Model")
	model.Name = "Grappe"
	local strands: { BasePart } = {}
	for _ = 1, Data.STRANDS do
		local part = Instance.new("Part")
		part.Name = "Brin"
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = false
		part.Material = Enum.Material.Neon
		part.Color = rgb(Data.COLOR)
		part.Parent = model
		table.insert(strands, part)
	end
	local host = strands[1]
	local top = Instance.new("Attachment")
	top.Parent = host
	local base = Instance.new("Attachment")
	base.Parent = host
	-- Un Beam vertical face à la caméra, orbe répétée : une guirlande de halos, sans particule à compter dans le budget.
	local halo = Instance.new("Beam")
	halo.Attachment0 = top
	halo.Attachment1 = base
	halo.FaceCamera = true
	halo.Segments = 1
	halo.Width0 = Data.HALO_SIZE
	halo.Width1 = Data.HALO_SIZE
	halo.LightEmission = 1
	halo.LightInfluence = 0
	halo.Texture = Data.HALO_TEXTURE
	halo.TextureMode = Enum.TextureMode.Wrap
	halo.TextureLength = Data.HALO_SIZE
	halo.TextureSpeed = 0
	halo.Color = ColorSequence.new(rgb(Data.HALO_COLOR))
	halo.Transparency = NumberSequence.new(1)
	halo.Parent = host
	local light = Instance.new("PointLight")
	light.Range = Data.LIGHT_RANGE
	light.Color = rgb(Data.LIGHT_COLOR)
	light.Shadows = false
	light.Enabled = false
	light.Parent = host
	local slot: Slot = {
		id = nil,
		model = model,
		strands = strands,
		top = top,
		base = base,
		halo = halo,
		light = light,
		phase = 0,
	}
	paint(slot)
	return slot
end

local function release(slot: Slot)
	slot.id = nil
	slot.light.Enabled = false
	slot.model.Parent = nil
end

local function place(slot: Slot, cluster: ForestGlows.Cluster, parent: Instance)
	local origin = Vector3.new(cluster.x, cluster.y, cluster.z)
	for index, strand in ForestGlows.strands(cluster.seed) do
		local part = slot.strands[index]
		part.Parent = if index <= shown then slot.model else nil
		part.Size = Vector3.new(strand.length, Data.THICKNESS, Data.THICKNESS)
		part.CFrame = CFrame.new(origin + Vector3.new(strand.x, strand.y, strand.z))
			* CFrame.Angles(0, strand.yaw, strand.roll)
	end
	local middle = origin - Vector3.yAxis * (shown * (Data.DROP_MIN + Data.DROP_MAX) / 4)
	slot.model.Parent = parent
	-- Longueur en nombre entier d'orbes : aucune n'est coupée au bout.
	local drop = shown * (Data.DROP_MIN + Data.DROP_MAX) / 2
	local reach = math.max(1, math.round(drop / Data.HALO_SIZE)) * Data.HALO_SIZE / 2
	slot.top.WorldPosition = middle + Vector3.yAxis * reach
	slot.base.WorldPosition = middle - Vector3.yAxis * reach
	slot.id = cluster.id
	slot.phase = (cluster.seed % PHASES) / PHASES
end

-- Choisit et pose les grappes autour de (px, pz). `sunElevation` en degrés : tout se retire de jour.
function ForestGlowsController.refresh(
	trees: { ForestGlows.Tree },
	px: number,
	pz: number,
	sunElevation: number,
	presetId: string?
)
	level = ForestGlows.level(sunElevation)
	local tier = ForestGlows.tier(presetId)
	if tier.strands ~= shown then
		-- Changement de palier : tout est reposé avec le nouveau nombre de brins.
		shown = tier.strands
		for _, slot in slots do
			release(slot)
		end
	end
	local clusters: { ForestGlows.Cluster } = if level > 0
		then ForestGlows.clusters(trees, px, pz, tier)
		else {}
	if #clusters == 0 then
		for _, slot in slots do
			if slot.id ~= nil then
				release(slot)
			end
		end
		return
	end
	local parent: Folder = folder or Instance.new("Folder")
	if folder == nil then
		parent.Name = FOLDER_NAME
		parent.Parent = Workspace
		folder = parent
	end
	while #slots < #clusters do
		table.insert(slots, makeSlot())
	end
	local wanted: { [string]: boolean } = {}
	for _, cluster in clusters do
		wanted[cluster.id] = true
	end
	local kept: { [string]: Slot } = {}
	local free: { Slot } = {}
	for _, slot in slots do
		local id = slot.id
		if id ~= nil and wanted[id] then
			kept[id] = slot
		else
			if id ~= nil then
				release(slot)
			end
			table.insert(free, slot)
		end
	end
	for _, cluster in clusters do
		local slot = kept[cluster.id]
		if slot == nil then
			local spare = table.remove(free)
			if spare == nil then
				continue
			end
			place(spare, cluster, parent)
			slot = spare
		end
		slot.light.Enabled = cluster.lit
	end
end

-- Allumage et respiration des halos ; `calm` : réduire les mouvements, halos fixes.
function ForestGlowsController.update(time: number, calm: boolean)
	if level <= 0 then
		return
	end
	turn = (turn + 1) % UPDATE_SHARE
	for index, slot in slots do
		if slot.id == nil or index % UPDATE_SHARE ~= turn then
			continue
		end
		local breath = if calm
			then 1
			else 0.5 + 0.5 * math.sin((time / BREATH_PERIOD + slot.phase) * math.pi * 2)
		slot.halo.Transparency = NumberSequence.new(1 - ForestGlows.haloAlpha(level, breath))
		slot.light.Brightness = Data.LIGHT_BRIGHTNESS * level
		for _, strand in slot.strands do
			strand.Transparency = 1 - level
		end
	end
end

-- Arrêt propre : plus aucune grappe ni dossier.
function ForestGlowsController.stop()
	for _, slot in slots do
		slot.model:Destroy()
	end
	table.clear(slots)
	if folder ~= nil then
		folder:Destroy()
		folder = nil
	end
	level = 0
end

-- État pour les diagnostics : grappes posées, réserve, allumage.
function ForestGlowsController.status(): { placed: number, pool: number, level: number }
	local placed = 0
	for _, slot in slots do
		if slot.id ~= nil then
			placed += 1
		end
	end
	return { placed = placed, pool = #slots, level = level }
end

return ForestGlowsController
