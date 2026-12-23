--!strict
-- Rayons de soleil entre les arbres : de doux faisceaux (quatre Beam par rayon, du cœur au halo)
-- posés dans les trouées des forêts proches du joueur, alignés sur la vraie direction du soleil
-- (Lighting:GetSunDirection()). Visibles surtout à l'aube et au couchant, ils respirent lentement et
-- s'effacent quand la caméra s'en approche. Rien en ville, rien en plein champ, rien la nuit.
--
-- Côté client seulement, désactivable :
--   LightShaftsController.setEnabled(false)   ou   attribut de joueur « LightShaftsEnabled » = false.
-- Paliers (logic/LightShafts.tier) : complet (haut, moyen), réduit (bas), rien (tres_bas).
-- « Réduire les mouvements » : plus de respiration, intensité fixe.
--
-- Coût : un recensement des arbres au démarrage (par tranches), puis signaux ChildAdded/ChildRemoved ;
-- choix des trouées 1 fois/s sur les seuls arbres à moins de SEARCH_RADIUS ; mise à jour à ~8 Hz de
-- 10 rayons au plus (40 Beam), jamais de GetDescendants() par image. Les arbres sont reconnus par le nom du
-- modèle (préfixe « Arbre ») et par leur boîte englobante : aucune dépendance aux noms de leurs pièces.
--
-- Branchement (voir le rapport) :
--   startOptional("dayNightWeather", "LightShaftsController", function()
--       return require(script.controllers.LightShaftsController)
--   end)

local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AmbientData = require(Shared.data.AmbientParticlesData)
local Data = require(Shared.data.LightShaftsData)
local LightShafts = require(Shared.logic.LightShafts)
local VfxTexture = require(Shared.logic.VfxTexture)
local WorldPlaces = require(Shared.logic.WorldPlaces)
local QualityController = require(script.Parent.QualitySafe)
local VfxPool = require(script.Parent.VfxPool)

type Shaft = {
	id: string?,
	candidate: LightShafts.Candidate?,
	top: Attachment,
	base: Attachment,
	-- Une Beam par couche de Data.layers (du cœur au halo).
	beams: { Beam },
	-- Direction du soleil au dernier placement : on ne replace pas pour un écart minuscule.
	placedSun: Vector3?,
	seed: number,
}

local LightShaftsController = {}

-- Dossiers du monde où vivent les arbres posés dans la place, et préfixe du nom de modèle d'un arbre.
local TREE_FOLDERS = { "Vegetation", "DecorNature" }
local TREE_PREFIX = "Arbre"
-- Attente du monde au démarrage (secondes) et taille d'une tranche de recensement.
local WORLD_WAIT_SECONDS = 60
local SCAN_CHUNK = 40
-- Rien n'est émis loin sous la carte.
local OFFSCREEN = Vector3.new(0, -10000, 0)
-- Sous cette opacité de crête le rayon est éteint (inutile à dessiner).
local MIN_ALPHA = 0.004
-- Forme du rayon le long de sa longueur : fondu dans le feuillage (haut) et dans le sol (bas).
local FADE_IN = 0.35
local FADE_OUT = 0.65
-- Lueurs du soir : part des grands arbres étiquetés pour AmbientParticlesController (type « eveil »).
local GLOW_SHARE = 0.35
local GLOW_KIND = "eveil"
-- Multiplicateurs du tirage par position (arbres voisins sans motif visible).
local GLOW_HASH_X = 73
local GLOW_HASH_Z = 151
local GLOW_HASH_MOD = 100
-- Nom de l'attribut de joueur qui coupe les rayons.
local OFF_ATTRIBUTE = "LightShaftsEnabled"

-- Texture dessinée des rayons (nil tant qu'elle n'est pas envoyée) et couches de Beam qui en découlent.
local textures: { string } = {}
local layers: { Data.Layer } = Data.layers
local running = false
local enabled = true
local trees: { [Model]: LightShafts.Tree } = {}
local treeConnections: { RBXScriptConnection } = {}
local connections: { RBXScriptConnection } = {}
local shafts: { Shaft } = {}
local unsubscribeQuality: (() -> ())? = nil
local scanToken = 0
local refreshClock = 0
local updateClock = 0
local clock = 0
local forceRefresh = false
local keyCounter = 0
local lastIds: { [string]: boolean } = {}
local strength = 0

---------------------------------------------------------------------------------------------------
-- Recensement des arbres

local function isTree(instance: Instance): boolean
	return instance:IsA("Model") and string.sub(instance.Name, 1, #TREE_PREFIX) == TREE_PREFIX
end

-- Étiquette des lueurs du soir (nil si le type est coupé dans les données).
local function glowTag(): string?
	for _, kind in AmbientData.kinds do
		if kind.id == GLOW_KIND and kind.enabled then
			return kind.tag
		end
	end
	return nil
end

local function record(model: Model)
	local ok, frame, size = pcall(function()
		return model:GetBoundingBox()
	end)
	if not ok then
		return
	end
	local center = (frame :: CFrame).Position
	local box = size :: Vector3
	keyCounter += 1
	trees[model] = {
		key = "a" .. keyCounter,
		x = center.X,
		y = center.Y - box.Y / 2,
		z = center.Z,
		height = box.Y,
	}
	-- Une part des grands arbres porte les lueurs du soir : tirage fixe d'après la position.
	local tag = glowTag()
	local hash = (math.floor(center.X) * GLOW_HASH_X + math.floor(center.Z) * GLOW_HASH_Z)
		% GLOW_HASH_MOD
	if tag ~= nil and box.Y >= Data.MIN_TREE_HEIGHT and hash < GLOW_SHARE * GLOW_HASH_MOD then
		CollectionService:AddTag(model, tag)
	end
end

local function watchFolder(folder: Instance, token: number)
	table.insert(
		treeConnections,
		folder.ChildAdded:Connect(function(child: Instance)
			if token == scanToken and isTree(child) then
				record(child :: Model)
			end
		end)
	)
	table.insert(
		treeConnections,
		folder.ChildRemoved:Connect(function(child: Instance)
			if isTree(child) then
				trees[child :: Model] = nil
			end
		end)
	)
	local pending = 0
	for _, child in folder:GetChildren() do
		if token ~= scanToken then
			return
		end
		if isTree(child) then
			record(child :: Model)
			pending += 1
			if pending % SCAN_CHUNK == 0 then
				task.wait()
			end
		end
	end
end

local function scanWorld(token: number)
	local world = Workspace:WaitForChild("World", WORLD_WAIT_SECONDS)
	if world == nil or token ~= scanToken then
		return
	end
	for _, name in TREE_FOLDERS do
		local folder = world:WaitForChild(name, WORLD_WAIT_SECONDS)
		if folder ~= nil and token == scanToken then
			watchFolder(folder, token)
		end
	end
end

---------------------------------------------------------------------------------------------------
-- Faisceaux

local function curve(alpha: number): NumberSequence
	local t = 1 - alpha
	return NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(FADE_IN, t),
		NumberSequenceKeypoint.new(FADE_OUT, t),
		NumberSequenceKeypoint.new(1, 1),
	})
end

local function makeBeam(name: string, top: Attachment, base: Attachment, layer: Data.Layer): Beam
	local beam = Instance.new("Beam")
	beam.Name = name
	beam.Attachment0 = top
	beam.Attachment1 = base
	beam.FaceCamera = true
	beam.LightEmission = 1
	beam.LightInfluence = 0
	beam.Segments = 8
	beam.CurveSize0 = 0
	beam.CurveSize1 = 0
	beam.Width0 = Data.WIDTH_TOP * layer.scale
	beam.Width1 = Data.WIDTH_BASE * layer.scale
	if #textures > 0 then
		beam.Texture = textures[1]
		beam.TextureMode = Enum.TextureMode.Stretch
		beam.TextureLength = 1
		beam.TextureSpeed = 0
	end
	beam.Transparency = curve(0)
	beam.Enabled = false
	beam.Parent = top
	return beam
end

local function makeShaft(): Shaft
	local top = Instance.new("Attachment")
	top.Name = "OrreRayonHaut"
	top.Parent = Workspace.Terrain
	top.WorldPosition = OFFSCREEN
	local base = Instance.new("Attachment")
	base.Name = "OrreRayonPied"
	base.Parent = Workspace.Terrain
	base.WorldPosition = OFFSCREEN
	local beams: { Beam } = {}
	for index, layer in layers do
		table.insert(beams, makeBeam("Couche" .. index, top, base, layer))
	end
	return {
		id = nil,
		candidate = nil,
		top = top,
		base = base,
		beams = beams,
		placedSun = nil,
		seed = 0,
	}
end

local function release(shaft: Shaft)
	shaft.id = nil
	shaft.candidate = nil
	shaft.placedSun = nil
	for _, beam in shaft.beams do
		beam.Enabled = false
	end
	shaft.top.WorldPosition = OFFSCREEN
	shaft.base.WorldPosition = OFFSCREEN
end

local function releaseAll()
	for _, shaft in shafts do
		release(shaft)
	end
	table.clear(lastIds)
end

---------------------------------------------------------------------------------------------------
-- Lecture de l'état du jeu

local function characterRoot(): BasePart?
	local player = Players.LocalPlayer
	local character = if player then player.Character else nil
	return if character then character:FindFirstChild("HumanoidRootPart") :: BasePart? else nil
end

local function presetId(): string?
	local current = (QualityController :: any).current
	if type(current) ~= "function" then
		return nil
	end
	local ok, id = pcall(current)
	return if ok and type(id) == "string" then id else nil
end

local function allowed(): boolean
	if not enabled then
		return false
	end
	local player = Players.LocalPlayer
	return player == nil or player:GetAttribute(OFF_ATTRIBUTE) ~= false
end

local function sunVector(): Vector3
	return Lighting:GetSunDirection()
end

local function toVec(v: Vector3): LightShafts.Vec
	return { x = v.X, y = v.Y, z = v.Z }
end

local function cityPlaces(): { LightShafts.Place }
	local list = WorldPlaces.cities(WorldPlaces.isContinent(Workspace:FindFirstChild("World")))
	local places: { LightShafts.Place } = {}
	for _, place in list do
		table.insert(places, { id = place.id, x = place.x, z = place.z, radius = place.radius })
	end
	return places
end

---------------------------------------------------------------------------------------------------
-- Choix des trouées (1 fois par seconde)

local function refresh()
	local root = characterRoot()
	local tier = LightShafts.tier(presetId())
	local sun = sunVector()
	strength = LightShafts.sunStrength(LightShafts.elevation(toVec(sun)))
	if root == nil or tier.shafts <= 0 or strength <= 0 or not allowed() then
		releaseAll()
		return
	end
	local position = root.Position
	local near: { LightShafts.Tree } = {}
	local limit = Data.SEARCH_RADIUS + Data.DENSITY_RADIUS
	local limitSquared = limit * limit
	for _, tree in trees do
		local dx, dz = tree.x - position.X, tree.z - position.Z
		if dx * dx + dz * dz <= limitSquared then
			table.insert(near, tree)
		end
	end
	local chosen = LightShafts.select(
		LightShafts.candidates(near, cityPlaces()),
		position.X,
		position.Z,
		math.min(tier.shafts, #shafts),
		lastIds
	)
	local wanted: { [string]: boolean } = {}
	for _, choice in chosen do
		wanted[choice.id] = true
	end
	-- Les rayons déjà posés gardent leur trouée ; les autres sont libérés puis réattribués.
	local keep: { [string]: Shaft } = {}
	local free: { Shaft } = {}
	for _, shaft in shafts do
		local id = shaft.id
		if id ~= nil and wanted[id] then
			keep[id] = shaft
		else
			release(shaft)
			table.insert(free, shaft)
		end
	end
	table.clear(lastIds)
	for _, choice in chosen do
		local shaft = keep[choice.id] or table.remove(free)
		if shaft ~= nil then
			shaft.id = choice.id
			shaft.candidate = choice
			shaft.seed = choice.seed
			if #textures > 0 then
				local chosenTexture = textures[choice.seed % #textures + 1]
				for _, beam in shaft.beams do
					beam.Texture = chosenTexture
				end
			end
			lastIds[choice.id] = true
		end
	end
end

---------------------------------------------------------------------------------------------------
-- Mise à jour (~8 Hz) : géométrie sur le soleil, opacité, fondus

local function update()
	local camera = Workspace.CurrentCamera
	local root = characterRoot()
	if camera == nil or root == nil or strength <= 0 then
		return
	end
	local sun = sunVector()
	local sunVec = toVec(sun)
	local color = LightShafts.sunColor(LightShafts.elevation(sunVec))
	local rayColor = Color3.fromRGB(color[1], color[2], color[3])
	local calm = VfxPool.reducedMotion()
	local cameraPoint = toVec(camera.CFrame.Position)
	local player = root.Position
	for _, shaft in shafts do
		local candidate = shaft.candidate
		if shaft.id == nil or candidate == nil then
			continue
		end
		local base, top = LightShafts.geometry(candidate, sunVec)
		local placed = shaft.placedSun
		if placed == nil or placed:Dot(sun) < 1 - Data.SUN_EPSILON then
			shaft.base.WorldPosition = Vector3.new(base.x, base.y, base.z)
			shaft.top.WorldPosition = Vector3.new(top.x, top.y, top.z)
			shaft.placedSun = sun
		end
		local dx, dz = candidate.x - player.X, candidate.z - player.Z
		local fade = LightShafts.distanceFade(
			LightShafts.distanceToSegment(cameraPoint, base, top),
			math.sqrt(dx * dx + dz * dz)
		)
		local breath = LightShafts.breath(clock, shaft.seed, calm)
		for index, beam in shaft.beams do
			local alpha = LightShafts.alpha(strength, breath, fade, layers[index])
			beam.Enabled = alpha >= MIN_ALPHA
			if beam.Enabled then
				beam.Transparency = curve(alpha)
				beam.Color = ColorSequence.new(rayColor)
			end
		end
	end
end

local function onFrame(delta: number)
	clock += delta
	refreshClock += delta
	updateClock += delta
	if refreshClock >= Data.REFRESH or forceRefresh then
		refreshClock = 0
		forceRefresh = false
		local ok, err = pcall(refresh :: any)
		if not ok then
			warn(`[RobloxForge] rayons de soleil : {err}`)
		end
	end
	if updateClock >= Data.UPDATE then
		updateClock = 0
		local ok, err = pcall(update :: any)
		if not ok then
			warn(`[RobloxForge] rayons de soleil : {err}`)
		end
	end
end

---------------------------------------------------------------------------------------------------
-- Cycle de vie

function LightShaftsController.start()
	if running then
		return
	end
	running = true
	table.clear(textures)
	for _, id in { Data.TEXTURE_A, Data.TEXTURE_B } do
		if VfxTexture.isValidId(id) then
			table.insert(textures, id)
		end
	end
	layers = LightShafts.layers(#textures > 0)
	local maxShafts = 0
	for _, tier in Data.tiers do
		maxShafts = math.max(maxShafts, tier.shafts)
	end
	for _ = 1, maxShafts do
		table.insert(shafts, makeShaft())
	end
	scanToken += 1
	local token = scanToken
	task.spawn(scanWorld, token)
	refreshClock = Data.REFRESH
	table.insert(connections, RunService.Heartbeat:Connect(onFrame))
	local changed = (QualityController :: any).onChanged
	if type(changed) == "function" then
		local ok, stop = pcall(changed, function()
			forceRefresh = true
		end)
		if ok and type(stop) == "function" then
			unsubscribeQuality = stop
		end
	end
end

-- Active ou coupe les rayons (réglage joueur ou essai) ; sans effet avant start().
function LightShaftsController.setEnabled(value: boolean)
	enabled = value
	forceRefresh = true
end

-- Arrêt propre : plus de connexion, plus de Beam, plus d'attachement.
function LightShaftsController.stop()
	if not running then
		return
	end
	running = false
	scanToken += 1
	for _, connection in connections do
		connection:Disconnect()
	end
	table.clear(connections)
	for _, connection in treeConnections do
		connection:Disconnect()
	end
	table.clear(treeConnections)
	if unsubscribeQuality ~= nil then
		unsubscribeQuality()
		unsubscribeQuality = nil
	end
	for _, shaft in shafts do
		for _, beam in shaft.beams do
			beam:Destroy()
		end
		shaft.top:Destroy()
		shaft.base:Destroy()
	end
	table.clear(shafts)
	local tag = glowTag()
	for model in trees do
		if tag ~= nil then
			CollectionService:RemoveTag(model, tag)
		end
	end
	table.clear(trees)
	table.clear(lastIds)
end

-- État pour les diagnostics et les essais : arbres recensés, rayons posés, Beam allumés, connexions.
function LightShaftsController.status(): {
	running: boolean,
	trees: number,
	shafts: number,
	beams: number,
	strength: number,
	connections: number,
}
	local count = 0
	for _ in trees do
		count += 1
	end
	local placed, beams = 0, 0
	for _, shaft in shafts do
		if shaft.id ~= nil then
			placed += 1
		end
		for _, beam in shaft.beams do
			if beam.Enabled then
				beams += 1
			end
		end
	end
	local alive = if unsubscribeQuality ~= nil then 1 else 0
	for _, connection in connections do
		if connection.Connected then
			alive += 1
		end
	end
	for _, connection in treeConnections do
		if connection.Connected then
			alive += 1
		end
	end
	return {
		running = running,
		trees = count,
		shafts = placed,
		beams = beams,
		strength = strength,
		connections = alive,
	}
end

return LightShaftsController
