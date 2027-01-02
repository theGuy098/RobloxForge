--!strict
-- Ambiance sonore du Val d'Aube pour le profil « balade » : vent (accordé à Wind), rivière, forge, nuit,
-- Colosse et cloche du village. Audio API : AudioPlayer -> Wire -> AudioDeviceOutput (lit) ou AudioEmitter
-- (cloche). Ne dépend ni de Workspace.World ni de WorldPlaces ni de l'ancien monde.
-- Les niveaux viennent de shared/logic/AudioAmbiance (pur, testé). Tant que AudioAssets.ids est vide,
-- aucune couche n'a de fichier : le contrôleur ne crée rien et reste silencieux.
-- Réglage respecté : attribut « VolumeEffets » du joueur (0 à 1), comme SfxController.

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AudioAmbiance = require(Shared.logic.AudioAmbiance)
local AudioAmbianceData = require(Shared.data.AudioAmbianceData)
local AudioAssets = require(Shared.data.AudioAssets)
local AudioEvents = require(Shared.logic.AudioEvents)
local SfxData = require(Shared.data.SfxData)
local Wind = require(Shared.logic.Wind)
local AmbianceRegions = require(Shared.logic.AmbianceRegions)
local AmbianceRegionsData = require(Shared.data.AmbianceRegionsData)
local AmbianceRegionsSense = require(script.Parent.AmbianceRegionsSense)
local SonMixage = require(script.Parent.SonMixage)

local AudioBaladeController = {}

local TICK = 0.1
local SENSE_EVERY = 1.5
local WATER_RADII = { 0, 20, 45, 90, 140 }
local WATER_DIRECTIONS = 6
local BELL_LIFETIME = 12
local MIN_VOLUME = 0.001

local localPlayer = Players.LocalPlayer
local running = false
local folder: Folder? = nil
local output: AudioDeviceOutput? = nil

type Layer = { player: AudioPlayer, level: number }

local waterParams = RaycastParams.new()
waterParams.FilterType = Enum.RaycastFilterType.Include
waterParams.FilterDescendantsInstances = { Workspace.Terrain }
waterParams.IgnoreWater = false

local function effectsVolume(): number
	return SfxData.volume(localPlayer:GetAttribute("VolumeEffets"), SfxData.defaults.VolumeEffets)
end

local function wire(source: Instance, target: Instance)
	local link = Instance.new("Wire")
	link.SourceInstance = source
	link.TargetInstance = target
	link.Parent = target
end

local function serverNow(): number
	local ok, now = pcall(function()
		return Workspace:GetServerTimeNow()
	end)
	return if ok and typeof(now) == "number" then now else os.clock()
end

-- Distance à l'eau du terrain la plus proche (studs), nil si rien à moins de 140 studs.
local function nearestWater(position: Vector3): number?
	for _, radius in WATER_RADII do
		for step = 0, if radius == 0 then 0 else WATER_DIRECTIONS - 1 do
			local angle = step * 2 * math.pi / WATER_DIRECTIONS
			local from = position
				+ Vector3.new(math.cos(angle) * radius, 25, math.sin(angle) * radius)
			local hit = Workspace:Raycast(from, Vector3.new(0, -120, 0), waterParams)
			if hit and hit.Material == Enum.Material.Water then
				return radius
			end
		end
	end
	return nil
end

local function root(): BasePart?
	local character = localPlayer.Character
	local part = character and character:FindFirstChild("HumanoidRootPart")
	return if part and part:IsA("BasePart") then part else nil
end

local function makeLayers(): { [string]: Layer }
	local layers: { [string]: Layer } = {}
	for name, def in AudioAmbianceData.layers do
		local asset = AudioAssets.asset(def.file)
		if asset and folder and output then
			local player = Instance.new("AudioPlayer")
			player.Name = def.file
			player.Asset = asset
			player.Looping = true
			player.Volume = 0
			player.Parent = folder
			wire(player, output)
			layers[name] = { player = player, level = 0 }
		end
	end
	return layers
end

-- Une sonnerie de cloche en 3D à la tour du village (version lointaine au-delà de 260 studs).
local function ringBell(from: Vector3)
	if folder == nil then
		return
	end
	local place = AudioAmbianceData.places.cloche
	local at = Vector3.new(place.x, from.Y + 20, place.z)
	local file = AudioAmbiance.bellFile((from - at).Magnitude)
	local asset = if file then AudioAssets.asset(file) else nil
	if file == nil or asset == nil then
		return
	end
	local attachment = Instance.new("Attachment")
	attachment.Name = "Cloche"
	attachment.Parent = Workspace.Terrain
	attachment.WorldPosition = at
	local emitter = Instance.new("AudioEmitter")
	emitter:SetDistanceAttenuation({
		[0] = 1,
		[60] = 0.7,
		[260] = 0.35,
		[AudioAmbianceData.bell.maxDistance] = 0,
	})
	emitter.Parent = attachment
	local player = Instance.new("AudioPlayer")
	player.Asset = asset
	local region = AudioAssets.region(file)
	if region then
		player.PlaybackRegion = NumberRange.new(region.from, region.to)
	end
	player.Volume = AudioAmbianceData.bell.volume * effectsVolume() * SonMixage.factor("ambience")
	player.Parent = attachment
	wire(player, emitter)
	player.Ended:Once(function()
		attachment:Destroy()
	end)
	task.delay(BELL_LIFETIME, function()
		attachment:Destroy()
	end)
	player:Play()
end

local function loop()
	local mobile = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
	local layers = makeLayers()
	local targets: { [string]: number } = {}
	local sinceSense = SENSE_EVERY
	local lastClock = Lighting.ClockTime
	while running do
		local part = root()
		sinceSense += TICK
		if part and sinceSense >= SENSE_EVERY then
			sinceSense = 0
			local _, _, gust = Wind.breath(serverNow())
			local calm = Wind.calm(serverNow())
			targets = AudioAmbiance.levels({
				night = AudioAmbiance.isNight(Lighting.ClockTime),
				x = part.Position.X,
				z = part.Position.Z,
				water = nearestWater(part.Position),
				calm = calm,
				gust = gust,
			}, mobile)
		end
		local goals = targets
		if AmbianceRegionsSense.enabled() or SonMixage.enabled() then
			-- Drapeau `ambianceRegions` : vent et grillons suivent la région ; moins de boucles en même temps.
			local place = AmbianceRegionsSense.read()
			local weather = AmbianceRegionsSense.weather()
			local context = {
				region = place.region,
				town = place.town,
				night = AudioAmbiance.isNight(Lighting.ClockTime),
				weather = weather,
				combat = place.combat,
				indoors = place.indoors,
				dungeon = place.dungeon,
			}
			local scaled: { [string]: number } = {}
			for name, level in targets do
				scaled[name] = level * AmbianceRegions.baladeGain(context, name)
			end
			local max = AmbianceRegionsData.maxLayers
			goals = AudioAmbiance.budget(scaled, if mobile then max.mobile else max.pc)
		end
		local effects = effectsVolume() * SonMixage.factor("ambience") * SonMixage.duck()
		local count = 0
		for name, layer in layers do
			layer.level = AudioAmbiance.fade(layer.level, goals[name] or 0, TICK)
			local volume = layer.level * AudioAmbianceData.layers[name].volume * effects
			layer.player.Volume = volume
			local audible = volume > MIN_VOLUME
			if audible and not layer.player.IsPlaying then
				layer.player:Play()
			elseif not audible and layer.player.IsPlaying then
				layer.player:Stop()
			end
			count += if audible then 1 else 0
		end
		SonMixage.report("balade", count)
		local clock = Lighting.ClockTime
		if part and AudioAmbiance.bellHour(lastClock, clock) then
			ringBell(part.Position)
		end
		lastClock = clock
		task.wait(TICK)
	end
	for _, layer in layers do
		layer.player:Destroy()
	end
end

function AudioBaladeController.start()
	if running then
		return
	end
	running = true
	local group = Instance.new("Folder")
	group.Name = "AudioBalade"
	group.Parent = game:GetService("SoundService")
	local device = Instance.new("AudioDeviceOutput")
	device.Player = localPlayer
	device.Parent = group
	folder, output = group, device
	task.spawn(loop)
end

function AudioBaladeController.stop()
	running = false
	if folder then
		folder:Destroy()
		folder = nil
		output = nil
	end
end

-- Pour les autres agents et le pilote : sonnerie immédiate (essai).
function AudioBaladeController.ringBell()
	local part = root()
	if part then
		ringBell(part.Position)
	end
end

local EVENT_VOICES = { pc = 8, mobile = 5 }
local EVENT_MAX_SECONDS = 8
local activeEvents = 0
local lastEvent: { [string]: number } = {}

-- Joue un événement nommé (AudioEventsData). `position` nil : son à plat (joueur, interface).
-- Fichier envoyé s'il existe, sinon son officiel de repli, sinon rien (pas natifs du moteur).
function AudioBaladeController.event(name: string, position: Vector3?)
	local group = folder
	local device = output
	if not running or group == nil or device == nil then
		return
	end
	local resolved = AudioEvents.resolve(name, math.random())
	local now = os.clock()
	local mobile = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
	if
		resolved.kind == "none"
		or resolved.kind == "native"
		or now - (lastEvent[name] or -math.huge) < resolved.cooldown
		or activeEvents >= (if mobile then EVENT_VOICES.mobile else EVENT_VOICES.pc)
	then
		return
	end
	local asset: string? = nil
	local region: { from: number, to: number }? = nil
	if resolved.kind == "file" and resolved.file then
		asset = AudioAssets.asset(resolved.file)
		region = AudioAssets.region(resolved.file)
	elseif resolved.sound then
		local entry = SfxData.sounds[resolved.sound]
		asset = if entry then entry.asset else nil
	end
	local volume = resolved.volume * effectsVolume() * SonMixage.factor("effects")
	if asset == nil or volume <= MIN_VOLUME then
		return
	end
	lastEvent[name] = now
	activeEvents += 1
	local holder: Instance? = nil
	local target: Instance = device
	if position then
		local attachment = Instance.new("Attachment")
		attachment.Parent = Workspace.Terrain
		attachment.WorldPosition = position
		local emitter = Instance.new("AudioEmitter")
		emitter.Parent = attachment
		holder, target = attachment, emitter
	end
	local player = Instance.new("AudioPlayer")
	player.Asset = asset
	player.Volume = volume
	player.PlaybackSpeed = resolved.pitch or 1
	if region then
		player.PlaybackRegion = NumberRange.new(region.from, region.to)
	end
	player.Parent = holder or group
	wire(player, target)
	local done = false
	local function finish()
		if done then
			return
		end
		done = true
		activeEvents -= 1
		(holder or player):Destroy()
	end
	player.Ended:Once(finish)
	task.delay(if region then region.to - region.from + 0.2 else EVENT_MAX_SECONDS, finish)
	player:Play()
end

return AudioBaladeController
