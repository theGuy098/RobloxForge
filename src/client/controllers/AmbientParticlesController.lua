--!strict
-- Particules d'ambiance du monde : braises de forge, poussière des chemins, feuilles et pollen,
-- embruns du port, brume de l'aube (et, si on les active dans les données, fumée de cheminée et
-- lucioles). Un petit groupe d'émetteurs, réutilisés, suit le joueur : à chaque rafraîchissement
-- (0,5 s) la logique (shared/logic/AmbientParticles) choisit les sources à moins de 80 studs, dans la part
-- du plafond de particules (VfxPool) laissée à l'ambiance. Aucun parcours du monde : les objets
-- étiquetés sont suivis par signaux et rangés dans une grille ; le sol se lit par un seul rayon.
--
-- Branchement : `require(script.controllers.AmbientParticlesController).start()` (voir le rapport).

local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Data = require(Shared.data.AmbientParticlesData)
local AmbientParticles = require(Shared.logic.AmbientParticles)
local WorldPlaces = require(Shared.logic.WorldPlaces)
local QualityController = require(script.Parent.QualitySafe)
local VfxPool = require(script.Parent.VfxPool)

type Kind = Data.Kind
type Emitter = Data.Emitter

-- Un émetteur posé : son point d'ancrage et la définition qui l'a créé.
type Piece = { attachment: Attachment, emitter: ParticleEmitter, def: Emitter }

type Slot = {
	-- Source servie (identifiant de candidat) et type, nil si l'émetteur est libre.
	id: string?,
	kind: string?,
	-- Pièces déjà créées, par type : un émetteur change de type sans être détruit.
	pieces: { [string]: { Piece } },
	-- Point d'ancrage courant (sans décalage d'émetteur).
	position: Vector3,
	-- Suit le joueur à chaque image (poussière sous les pieds).
	follow: boolean,
}

type TagTracker = {
	grid: AmbientParticles.Grid,
	keys: { [Instance]: string },
	connections: { RBXScriptConnection },
}

local AmbientParticlesController = {}

-- Cellule (studs) de la grille des objets étiquetés : un peu moins que la portée.
local TAG_CELL = 48
-- Les particules d'une source sont comptées comme vivantes pendant cette durée (le rafraîchissement).
local RESERVE_LIFE = Data.REFRESH
-- Rien n'est émis loin sous la carte ou sans personnage.
local OFFSCREEN = Vector3.new(0, -10000, 0)
-- Vitesse (studs/s) sous laquelle le joueur est considéré à l'arrêt.
local STILL_SPEED = 0.5

local running = false
local slots: { Slot } = {}
local trackers: { [string]: TagTracker } = {}
local connections: { RBXScriptConnection } = {}
local unsubscribeQuality: (() -> ())? = nil
local elapsed = 0
local lastIds: { [string]: boolean } = {}
local groundY = 0
local groundMaterial: string? = nil
local lastStatus = { active = 0, requested = 0, granted = 0 }
local excluded: { Instance } = {}
local keyCounter = 0
local forceRefresh = false

---------------------------------------------------------------------------------------------------
-- Construction des émetteurs (une seule fois par type et par émetteur)

local function sequence(curve: Data.Curve): NumberSequence
	local keypoints: { NumberSequenceKeypoint } = {}
	for _, point in curve do
		table.insert(keypoints, NumberSequenceKeypoint.new(point[1], point[2]))
	end
	return NumberSequence.new(keypoints)
end

local function colors(curve: Data.ColorCurve): ColorSequence
	local keypoints: { ColorSequenceKeypoint } = {}
	for _, point in curve do
		table.insert(
			keypoints,
			ColorSequenceKeypoint.new(point[1], Color3.fromRGB(point[2], point[3], point[4]))
		)
	end
	return ColorSequence.new(keypoints)
end

-- Crée l'émetteur de `def` sous `attachment`, éteint. Exposé pour les essais en Studio.
function AmbientParticlesController.buildEmitter(
	def: Emitter,
	attachment: Attachment
): ParticleEmitter
	local particles = Instance.new("ParticleEmitter")
	particles.Name = def.name
	particles.Texture = def.texture
	particles.Rate = def.rate
	particles.Lifetime = NumberRange.new(def.lifetime[1], def.lifetime[2])
	particles.Speed = NumberRange.new(def.speed[1], def.speed[2])
	particles.SpreadAngle = Vector2.new(def.spread, def.spread)
	particles.Size = sequence(def.size)
	particles.Transparency = sequence(def.transparency)
	particles.Color = colors(def.color)
	particles.Acceleration =
		Vector3.new(def.acceleration[1], def.acceleration[2], def.acceleration[3])
	particles.LightEmission = def.lightEmission
	particles.RotSpeed = NumberRange.new(def.rotSpeed[1], def.rotSpeed[2])
	particles.Rotation = NumberRange.new(0, 360)
	-- Les particules restent dans le monde quand l'ancrage bouge : pas de traîne collée au joueur.
	particles.LockedToPart = false
	particles.Enabled = false
	particles.Parent = attachment
	return particles
end

local function container(): Instance
	return Workspace.Terrain
end

local function piecesFor(slot: Slot, kind: Kind): { Piece }
	local existing = slot.pieces[kind.id]
	if existing ~= nil then
		return existing
	end
	local list: { Piece } = {}
	for _, def in kind.emitters do
		local attachment = Instance.new("Attachment")
		attachment.Name = "OrreAmbiance_" .. kind.id .. "_" .. def.name
		-- Parent d'abord : WorldPosition ne vaut la position du monde qu'une fois l'attachement posé.
		attachment.Parent = container()
		attachment.WorldPosition = OFFSCREEN
		table.insert(list, {
			attachment = attachment,
			emitter = AmbientParticlesController.buildEmitter(def, attachment),
			def = def,
		})
	end
	slot.pieces[kind.id] = list
	return list
end

---------------------------------------------------------------------------------------------------
-- Objets étiquetés

-- Centre et demi-hauteur de l'objet étiqueté (pièce ou modèle).
local function extentOf(instance: Instance): { position: Vector3, half: number }?
	if instance:IsA("BasePart") then
		return { position = instance.Position, half = instance.Size.Y / 2 }
	elseif instance:IsA("Model") then
		local ok, frame, size = pcall(function()
			return instance:GetBoundingBox()
		end)
		if ok then
			return { position = (frame :: CFrame).Position, half = (size :: Vector3).Y / 2 }
		end
	end
	return nil
end

local function track(tracker: TagTracker, instance: Instance)
	if not instance:IsDescendantOf(Workspace) then
		return
	end
	local extent = extentOf(instance)
	if extent == nil then
		return
	end
	local position, half = extent.position, extent.half
	local key = tracker.keys[instance]
	if key == nil then
		keyCounter += 1
		key = "t" .. keyCounter
		tracker.keys[instance] = key
	end
	AmbientParticles.gridAdd(tracker.grid, {
		key = key,
		x = position.X,
		y = position.Y - half,
		z = position.Z,
		top = position.Y + half,
	})
end

local function untrack(tracker: TagTracker, instance: Instance)
	local key = tracker.keys[instance]
	if key ~= nil then
		AmbientParticles.gridRemove(tracker.grid, key)
		tracker.keys[instance] = nil
	end
end

local function watch(tag: string)
	if trackers[tag] ~= nil then
		return
	end
	local tracker: TagTracker = {
		grid = AmbientParticles.newGrid(TAG_CELL),
		keys = {},
		connections = {},
	}
	trackers[tag] = tracker
	-- Une seule lecture initiale ; ensuite les signaux tiennent la grille à jour.
	for _, instance in CollectionService:GetTagged(tag) do
		track(tracker, instance)
	end
	table.insert(
		tracker.connections,
		CollectionService:GetInstanceAddedSignal(tag):Connect(function(instance: Instance)
			track(tracker, instance)
		end)
	)
	table.insert(
		tracker.connections,
		CollectionService:GetInstanceRemovedSignal(tag):Connect(function(instance: Instance)
			untrack(tracker, instance)
		end)
	)
end

---------------------------------------------------------------------------------------------------
-- Lecture du monde (une fois par rafraîchissement)

local function characterRoot(): BasePart?
	local player = Players.LocalPlayer
	local character = if player then player.Character else nil
	return if character then character:FindFirstChild("HumanoidRootPart") :: BasePart? else nil
end

local function readGround(root: BasePart)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	excluded[1] = root.Parent :: Instance
	excluded[2] = VfxPool.folder()
	params.FilterDescendantsInstances = excluded
	local origin = root.Position + Vector3.new(0, Data.GROUND_RAY_UP, 0)
	local hit = Workspace:Raycast(
		origin,
		Vector3.new(0, -(Data.GROUND_RAY_UP + Data.GROUND_RAY_DOWN), 0),
		params
	)
	if hit ~= nil then
		groundY = hit.Position.Y
		groundMaterial = hit.Material.Name
	else
		groundMaterial = nil
	end
end

local function isContinent(): boolean
	return WorldPlaces.isContinent(Workspace:FindFirstChild("World"))
end

local function presetId(): string?
	local current = (QualityController :: any).current
	if type(current) ~= "function" then
		return nil
	end
	local ok, id = pcall(current)
	return if ok and type(id) == "string" then id else nil
end

---------------------------------------------------------------------------------------------------
-- Pose des émetteurs

local function silence(slot: Slot)
	local kindId = slot.kind
	if kindId ~= nil then
		local list: { Piece } = slot.pieces[kindId] or {}
		for _, piece in list do
			piece.emitter.Enabled = false
		end
	end
	slot.id = nil
	slot.kind = nil
	slot.follow = false
end

local function place(slot: Slot, kind: Kind, position: Vector3)
	slot.position = position
	for _, piece in piecesFor(slot, kind) do
		local o = piece.def.offset
		piece.attachment.WorldPosition = position + Vector3.new(o[1], o[2], o[3])
	end
end

local function assign(slot: Slot, choice: AmbientParticles.Choice, rateScale: number)
	local kind = AmbientParticles.kind(choice.kind)
	if kind == nil then
		return
	end
	if slot.kind ~= nil and slot.kind ~= choice.kind then
		silence(slot)
	end
	local candidate = choice.candidate
	-- Particules attendues pour cette source : on les réserve dans le plafond commun.
	local requested = candidate.demand * choice.grant
	local granted = if requested > 0
		then VfxPool.reserveParticles(requested, RESERVE_LIFE, false)
		else 0
	lastStatus.requested += requested
	lastStatus.granted += granted
	local share = if requested > 0 then granted / requested else 0
	if share < Data.MIN_GRANT then
		silence(slot)
		return
	end
	slot.id = choice.id
	slot.kind = choice.kind
	slot.follow = kind.anchor == "feet"
	local y = candidate.y or groundY
	place(slot, kind, Vector3.new(candidate.x, y, candidate.z))
	local scale = AmbientParticles.slotRate(choice, rateScale) * math.min(1, share)
	for _, piece in piecesFor(slot, kind) do
		piece.emitter.Rate = piece.def.rate * scale
		piece.emitter.Enabled = scale > 0
	end
	lastStatus.active += 1
end

local function silenceAll()
	for _, slot in slots do
		silence(slot)
	end
	table.clear(lastIds)
end

local function refresh()
	table.clear(excluded)
	lastStatus.active, lastStatus.requested, lastStatus.granted = 0, 0, 0
	local root = characterRoot()
	if root == nil then
		silenceAll()
		return
	end
	readGround(root)
	local position = root.Position
	local tier = AmbientParticles.tier(presetId())
	local velocity = root.AssemblyLinearVelocity
	local speed = Vector3.new(velocity.X, 0, velocity.Z).Magnitude
	if speed < STILL_SPEED then
		speed = 0
	end

	local tagged: { [string]: { AmbientParticles.TaggedHit } } = {}
	for tag, tracker in trackers do
		tagged[tag] = AmbientParticles.gridNear(tracker.grid, position.X, position.Z, Data.RANGE)
	end
	local places = WorldPlaces.cities(isContinent())
	local context: AmbientParticles.Context = {
		x = position.X,
		z = position.Z,
		groundY = groundY,
		hour = Lighting.ClockTime,
		material = groundMaterial,
		speed = speed,
		reducedMotion = VfxPool.reducedMotion(),
		placeId = AmbientParticles.placeAt(places :: any, position.X, position.Z),
		tagged = tagged,
		rateScale = tier.rateScale,
	}
	local allowance = AmbientParticles.allowance(VfxPool.particleCap())
	local chosen = AmbientParticles.select(AmbientParticles.candidates(context), {
		slots = math.min(tier.slots, #slots),
		allowance = allowance,
		previous = lastIds,
	})

	-- Les sources déjà servies gardent leur émetteur ; les nouvelles prennent un émetteur libre.
	local keep: { [string]: Slot } = {}
	local wanted: { [string]: boolean } = {}
	for _, choice in chosen do
		wanted[choice.id] = true
	end
	local free: { Slot } = {}
	for _, slot in slots do
		local id = slot.id
		if id ~= nil and wanted[id] then
			keep[id] = slot
		else
			silence(slot)
			table.insert(free, slot)
		end
	end
	table.clear(lastIds)
	for _, choice in chosen do
		local slot = keep[choice.id] or table.remove(free)
		if slot ~= nil then
			assign(slot, choice, tier.rateScale)
			if slot.id ~= nil then
				lastIds[choice.id] = true
			end
		end
	end
end

---------------------------------------------------------------------------------------------------
-- Cycle de vie

local function createSlots(count: number)
	for _ = 1, count do
		table.insert(
			slots,
			{ id = nil, kind = nil, pieces = {}, position = OFFSCREEN, follow = false }
		)
	end
end

local function onFrame(delta: number)
	elapsed += delta
	if elapsed >= Data.REFRESH or forceRefresh then
		elapsed = 0
		forceRefresh = false
		local ok, err = pcall(refresh :: any)
		if not ok then
			warn(`[RobloxForge] particules d'ambiance : {err}`)
		end
	end
	-- La poussière suit les pieds à chaque image ; le reste est posé au rafraîchissement.
	local root = nil
	for _, slot in slots do
		if slot.follow and slot.kind ~= nil then
			root = root or characterRoot()
			if root ~= nil then
				local kind = AmbientParticles.kind(slot.kind)
				if kind ~= nil then
					place(slot, kind, Vector3.new(root.Position.X, groundY, root.Position.Z))
				end
			end
		end
	end
end

function AmbientParticlesController.start()
	if running then
		return
	end
	running = true
	elapsed = Data.REFRESH
	local maxSlots = 0
	for _, tier in Data.tiers do
		maxSlots = math.max(maxSlots, tier.slots)
	end
	createSlots(maxSlots)
	for _, kind in Data.kinds do
		if kind.enabled and kind.anchor == "tag" and kind.tag ~= nil then
			watch(kind.tag)
		end
	end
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

-- Arrêt propre : plus de connexion, plus d'émetteur, plus d'instance.
function AmbientParticlesController.stop()
	if not running then
		return
	end
	running = false
	for _, connection in connections do
		connection:Disconnect()
	end
	table.clear(connections)
	if unsubscribeQuality ~= nil then
		unsubscribeQuality()
		unsubscribeQuality = nil
	end
	for _, tracker in trackers do
		for _, connection in tracker.connections do
			connection:Disconnect()
		end
	end
	table.clear(trackers)
	for _, slot in slots do
		for _, list in slot.pieces do
			for _, piece in list do
				piece.emitter:Destroy()
				piece.attachment:Destroy()
			end
		end
	end
	table.clear(slots)
	table.clear(lastIds)
end

-- État courant, pour les diagnostics et les essais : sources servies, particules demandées/accordées,
-- et nombre de connexions encore vivantes (0 après stop()).
function AmbientParticlesController.status(): {
	running: boolean,
	active: number,
	requested: number,
	granted: number,
	connections: number,
}
	local alive = if unsubscribeQuality ~= nil then 1 else 0
	for _, connection in connections do
		if connection.Connected then
			alive += 1
		end
	end
	for _, tracker in trackers do
		for _, connection in tracker.connections do
			if connection.Connected then
				alive += 1
			end
		end
	end
	return {
		running = running,
		active = lastStatus.active,
		requested = lastStatus.requested,
		granted = lastStatus.granted,
		connections = alive,
	}
end

return AmbientParticlesController
