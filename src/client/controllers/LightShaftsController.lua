--!strict
-- Rayons de soleil entre les arbres : de longs faisceaux dorés (deux Beam par rayon, cœur et halo)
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
-- choix des trouées 1 fois/s, leur recensement seulement tous les RESCAN_DISTANCE studs ; mise à jour à ~8 Hz de
-- 12 rayons au plus (24 Beam), jamais de GetDescendants() par image. Les arbres sont reconnus par le nom du
-- modèle (préfixe « Arbre ») et par leur boîte englobante : aucune dépendance aux noms de leurs pièces.
--
-- Le recensement des arbres sert aussi à deux voisins, pour ne pas le refaire :
--   - le couvert forestier autour du joueur, publié dans l'attribut « SousBoisFacteur » de Lighting
--     (AtmosphereController y ajoute la brume grise des nuits de sous-bois) ;
--   - les lueurs ambrées du feuillage, la nuit (ForestGlowsController).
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
local ForestGlowsController = require(script.Parent.ForestGlowsController)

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
-- Nouvelle carte : Workspace.Carte.<région>.Arbres (modèles « Arbre… ») et Workspace.Carte.<région>.Village (bâtiments).
local MAP_FOLDER, MAP_TREES, MAP_VILLAGE = "Carte", "Arbres", "Village"
-- Attente du monde au démarrage (secondes) et taille d'une tranche de recensement.
local WORLD_WAIT_SECONDS = 60
local SCAN_CHUNK = 40
-- Rien n'est émis loin sous la carte.
local OFFSCREEN = Vector3.new(0, -10000, 0)
-- Sous cette opacité de crête le rayon est éteint (inutile à dessiner).
local MIN_ALPHA = 0.004
-- Couvert forestier publié sur Lighting, et plus petit écart qui vaut une écriture.
local FOREST_ATTRIBUTE = "SousBoisFacteur"
local FOREST_STEP = 0.004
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
local forestTarget = 0
local forest = 0
-- Trouées en mémoire : elles ne dépendent que des arbres, recalculées quand le joueur s'éloigne ou qu'un arbre change.
local cachedCandidates: { LightShafts.Candidate } = {}
local cachedAt: Vector3? = nil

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
	cachedAt = nil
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
		radius = math.max(box.X, box.Z) / 2,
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
				cachedAt = nil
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

local function scanMap(token: number)
	local map = Workspace:WaitForChild(MAP_FOLDER, WORLD_WAIT_SECONDS)
	if map == nil or token ~= scanToken then
		return
	end
	local function watchRegion(region: Instance)
		local folder = region:WaitForChild(MAP_TREES, WORLD_WAIT_SECONDS)
		if folder ~= nil and token == scanToken then
			watchFolder(folder, token)
		end
	end
	table.insert(
		treeConnections,
		map.ChildAdded:Connect(function(region: Instance)
			if token == scanToken then
				watchRegion(region)
			end
		end)
	)
	for _, region in map:GetChildren() do
		task.spawn(watchRegion, region)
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
	local points: { NumberSequenceKeypoint } = {}
	for _, point in Data.profile do
		table.insert(points, NumberSequenceKeypoint.new(point[1], 1 - alpha * point[2]))
	end
	return NumberSequence.new(points)
end

local function makeBeam(name: string, top: Attachment, base: Attachment, layer: Data.Layer): Beam
	local beam = Instance.new("Beam")
	beam.Name = name
	beam.Attachment0 = top
	beam.Attachment1 = base
	beam.FaceCamera = true
	beam.LightEmission = Data.LIGHT_EMISSION
	beam.LightInfluence = 0
	beam.Brightness = Data.BRIGHTNESS
	beam.Segments = Data.SEGMENTS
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

-- Villages de la carte : un lieu sans rayon par bâtiment, CITY_MARGIN suffit à écarter les rayons des façades.
local function mapPlaces(map: Instance): { LightShafts.Place }
	local places: { LightShafts.Place } = {}
	for _, region in map:GetChildren() do
		local village = region:FindFirstChild(MAP_VILLAGE)
		local houses: { Instance } = if village then village:GetChildren() else {}
		for _, house in houses do
			if house:IsA("Model") then
				local position = house:GetPivot().Position
				table.insert(
					places,
					{ id = house.Name, x = position.X, z = position.Z, radius = 0 }
				)
			end
		end
	end
	return places
end

local function cityPlaces(): { LightShafts.Place }
	local map = Workspace:FindFirstChild(MAP_FOLDER)
	if map ~= nil then
		return mapPlaces(map)
	end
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
	local preset = presetId()
	local tier = LightShafts.tier(preset)
	local sun = sunVector()
	local elevation = LightShafts.elevation(toVec(sun))
	strength = LightShafts.sunStrength(elevation)
	if root == nil or not allowed() then
		forestTarget = 0
		ForestGlowsController.refresh({}, 0, 0, elevation, preset)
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
	forestTarget = LightShafts.forestCover(near, position.X, position.Z)
	ForestGlowsController.refresh(near, position.X, position.Z, elevation, preset)
	if tier.shafts <= 0 or strength <= 0 then
		releaseAll()
		return
	end
	if cachedAt == nil or (cachedAt - position).Magnitude > Data.RESCAN_DISTANCE then
		cachedCandidates = LightShafts.candidates(near, cityPlaces())
		cachedAt = position
	end
	local chosen = LightShafts.select(
		cachedCandidates,
		position.X,
		position.Z,
		math.min(tier.shafts, #shafts),
		lastIds,
		toVec(sun)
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

-- Entre dans la brume du sous-bois et en sort en douceur.
local function easeForest()
	local before = forest
	forest += (forestTarget - forest) * Data.FOREST_EASE
	if math.abs(forestTarget - forest) < FOREST_STEP then
		forest = forestTarget
	end
	if forest ~= before then
		Lighting:SetAttribute(FOREST_ATTRIBUTE, forest)
	end
end

local function update()
	local camera = Workspace.CurrentCamera
	local root = characterRoot()
	if camera == nil or root == nil or strength <= 0 then
		return
	end
	local sun = sunVector()
	local sunVec = toVec(sun)
	-- Le soleil de Roblox se lève vers +X : le matin, il est de ce côté.
	local color = LightShafts.sunColor(LightShafts.elevation(sunVec), sun.X > 0)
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
		easeForest()
		ForestGlowsController.update(clock, VfxPool.reducedMotion())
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
	task.spawn(scanMap, token)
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
	ForestGlowsController.stop()
	forest, forestTarget = 0, 0
	Lighting:SetAttribute(FOREST_ATTRIBUTE, nil)
	local tag = glowTag()
	for model in trees do
		if tag ~= nil then
			CollectionService:RemoveTag(model, tag)
		end
	end
	table.clear(trees)
	table.clear(lastIds)
	cachedCandidates = {}
	cachedAt = nil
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
