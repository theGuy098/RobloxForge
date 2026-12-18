--!strict
-- Ambiance du monde côté client : cycle jour/nuit, brouillard et météo par région.
-- Le calcul vit dans src/shared/logic (DayNight, Weather) ; ce contrôleur ne fait que l'appliquer à
-- Lighting, à une Atmosphere et à un émetteur de particules.
--
-- Règles de cohabitation :
--   - tant que le menu d'accueil est ouvert (effets nommés « Menu… » dans Lighting), on ne touche à rien :
--     MenuLighting règle l'éclairage et le restaure à la fermeture ;
--   - les valeurs d'origine sont mémorisées avant la première application, et rétablies par setEnabled(false) ;
--   - l'heure est lue sur l'heure serveur : tous les joueurs d'un serveur voient le même ciel ;
--   - en qualité « basse » (QualiteEffets), la météo n'émet aucune particule, le ciel reste appliqué.

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Bestiary = require(Shared.data.Bestiary)
local ContinentData = require(Shared.data.ContinentData)
local DayNight = require(Shared.logic.DayNight)
local Spawning = require(Shared.logic.Spawning)
local Weather = require(Shared.logic.Weather)

-- Mise à jour à 4 Hz : assez fluide pour un cycle de 40 minutes, sans coût visible sur mobile.
local UPDATE_INTERVAL = 0.25
-- Les propriétés glissent vers leur nouvelle valeur pendant un intervalle : pas de palier visible.
local TWEEN_INFO = TweenInfo.new(UPDATE_INTERVAL, Enum.EasingStyle.Linear)
-- Brume ajoutée à pleine intensité de visibilité réduite : ne remplace pas la brume de base, elle s'y ajoute.
local HAZE_DENSITY_BOOST = 0.35
local HAZE_BASE = 1.2
local HAZE_WEATHER_BOOST = 2
-- Taille et hauteur de la zone d'émission des particules : elle suit le joueur et couvre son champ de vue.
local HOST_SIZE = 70
local HOST_HEIGHT = 30
-- Réglages des particules par type de météo (couleurs RGB, durées en secondes).
local PARTICLES: {
	[string]: {
		rate: number,
		lifeMin: number,
		lifeMax: number,
		speedMin: number,
		speedMax: number,
		size: number,
		transparency: number,
		color: { number },
		acceleration: Vector3,
		spread: number,
	},
} =
	{
		pluie = {
			rate = 140,
			lifeMin = 0.7,
			lifeMax = 0.9,
			speedMin = 55,
			speedMax = 65,
			size = 0.15,
			transparency = 0.5,
			color = { 170, 190, 220 },
			acceleration = Vector3.new(0, -30, 0),
			spread = 2,
		},
		neige = {
			rate = 60,
			lifeMin = 6,
			lifeMax = 8,
			speedMin = 4,
			speedMax = 6,
			size = 0.35,
			transparency = 0.2,
			color = { 245, 250, 255 },
			acceleration = Vector3.new(2, -1, 0),
			spread = 25,
		},
		cendres = {
			rate = 50,
			lifeMin = 5,
			lifeMax = 7,
			speedMin = 3,
			speedMax = 5,
			size = 0.5,
			transparency = 0.4,
			color = { 150, 120, 100 },
			acceleration = Vector3.new(1, -1, 0),
			spread = 25,
		},
		sable = {
			rate = 220,
			lifeMin = 1.6,
			lifeMax = 2.2,
			speedMin = 28,
			speedMax = 36,
			size = 0.25,
			transparency = 0.35,
			color = { 214, 186, 130 },
			acceleration = Vector3.new(35, 0, 0),
			spread = 8,
		},
	}

-- Formes des données calculées par la logique partagée (les types exportés ne sont pas accessibles ici).
type Light = {
	clock: number,
	ambient: { number },
	outdoorAmbient: { number },
	colorShift: { number },
	brightness: number,
	fogColor: { number },
	fogEnd: number,
	atmosphereDensity: number,
}
type Effects = { visibility: number, moveSpeed: number, particle: string? }

local spawning = Spawning.new(Bestiary :: any, ContinentData :: any)

local AtmosphereController = {}

local started = false
local enabled = true
local accumulator = 0
local hasSaved = false
local ownAtmosphere: Atmosphere? = nil
local emitterHost: Part? = nil
local emitter: ParticleEmitter? = nil
local currentKind: string? = nil
local lastState = "clair"
local lastIntensity = 0
local lastEffects: Effects = { visibility = 1, moveSpeed = 1, particle = nil }
local activeTweens: { [Instance]: Tween } = {}

-- Valeurs d'origine de Lighting et de l'Atmosphere, rétablies quand l'ambiance est désactivée.
local savedLighting: { [string]: any } = {}
local savedAtmosphere: { [string]: any } = {}

local LIGHTING_KEYS = {
	"ClockTime",
	"Ambient",
	"OutdoorAmbient",
	"Brightness",
	"ColorShift_Top",
	"FogColor",
	"FogEnd",
}
local ATMOSPHERE_KEYS = { "Density", "Color", "Haze" }

local function toColor(c: { number }): Color3
	return Color3.fromRGB(math.floor(c[1] + 0.5), math.floor(c[2] + 0.5), math.floor(c[3] + 0.5))
end

-- Vrai tant qu'un effet du menu d'accueil est présent : on ne se bat pas avec MenuLighting.
local function menuActive(): boolean
	for _, child in Lighting:GetChildren() do
		if string.sub(child.Name, 1, 4) == "Menu" then
			return true
		end
	end
	return false
end

-- Atmosphere du monde : celle que SceneryStyle a créée, sinon une nouvelle que ce contrôleur possède.
local function worldAtmosphere(): Atmosphere
	for _, child in Lighting:GetChildren() do
		if child:IsA("Atmosphere") and string.sub(child.Name, 1, 4) ~= "Menu" then
			return child
		end
	end
	local created = Instance.new("Atmosphere")
	created.Name = "MondeAtmosphere"
	created.Parent = Lighting
	ownAtmosphere = created
	return created
end

local function saveOriginals()
	local lighting = Lighting :: any
	for _, key in LIGHTING_KEYS do
		savedLighting[key] = lighting[key]
	end
	local atmosphere = worldAtmosphere() :: any
	for _, key in ATMOSPHERE_KEYS do
		savedAtmosphere[key] = atmosphere[key]
	end
	hasSaved = true
end

local function restoreOriginals()
	if not hasSaved then
		return
	end
	local lighting = Lighting :: any
	for key, value in savedLighting do
		lighting[key] = value
	end
	if ownAtmosphere then
		ownAtmosphere:Destroy()
		ownAtmosphere = nil
	else
		local atmosphere = worldAtmosphere() :: any
		for key, value in savedAtmosphere do
			atmosphere[key] = value
		end
	end
	hasSaved = false
end

-- Lance un tween sur un objet en annulant le précédent : deux tweens sur la même propriété se battraient.
local function tweenTo(object: Instance, goals: { [string]: any })
	local previous = activeTweens[object]
	if previous then
		previous:Cancel()
	end
	local tween = TweenService:Create(object, TWEEN_INFO, goals)
	activeTweens[object] = tween
	tween:Play()
end

-- Crée l'émetteur une seule fois ; il est réutilisé pour toutes les météos (un pool de un).
local function ensureEmitter(): ParticleEmitter
	if emitter ~= nil then
		return emitter
	end
	local host = Instance.new("Part")
	host.Name = "MondeMeteo"
	host.Anchored = true
	host.CanCollide = false
	host.CanQuery = false
	host.CanTouch = false
	host.CastShadow = false
	host.Transparency = 1
	host.Size = Vector3.new(HOST_SIZE, 1, HOST_SIZE)
	host.Parent = Workspace

	local particles = Instance.new("ParticleEmitter")
	particles.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	particles.EmissionDirection = Enum.NormalId.Bottom
	particles.Rate = 0
	-- La forme « boîte » répartit les gouttes sur toute la surface de la part : ces propriétés
	-- n'existent pas sur tous les clients, d'où le pcall. Sans elles, les particules sortent d'un point.
	pcall(function()
		particles.Shape = Enum.ParticleEmitterShape.Box
		particles.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
		particles.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
	end)
	particles.Parent = host

	emitterHost = host
	emitter = particles
	return particles
end

-- Applique le réglage d'un type de particules (ou coupe l'émetteur si la météo n'en a pas).
local function setParticles(kind: string?, intensity: number)
	if kind == currentKind and emitter ~= nil then
		if kind ~= nil then
			emitter.Rate = PARTICLES[kind].rate * intensity
		end
		return
	end
	currentKind = kind
	if kind == nil then
		if emitter ~= nil then
			emitter.Rate = 0
		end
		return
	end
	local preset = PARTICLES[kind]
	local particles = ensureEmitter()
	particles.Rate = preset.rate * intensity
	particles.Lifetime = NumberRange.new(preset.lifeMin, preset.lifeMax)
	particles.Speed = NumberRange.new(preset.speedMin, preset.speedMax)
	particles.Size = NumberSequence.new(preset.size)
	particles.Transparency = NumberSequence.new(preset.transparency)
	particles.Color = ColorSequence.new(toColor(preset.color))
	particles.Acceleration = preset.acceleration
	particles.SpreadAngle = Vector2.new(preset.spread, preset.spread)
end

-- Région du joueur (même logique que ZoneTitle) ; nil en mer ou sans personnage.
local function playerRegion(): (string?, Vector3?)
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root == nil or not root:IsA("BasePart") then
		return nil, nil
	end
	local zone = spawning.zoneAt(root.Position.X, root.Position.Z)
	return (if zone then zone.region else nil), root.Position
end

-- Heure serveur, ou heure locale si l'API n'est pas disponible (Studio hors ligne, par exemple).
local function serverNow(): number
	local ok, now = pcall(function()
		return Workspace:GetServerTimeNow()
	end)
	if ok and typeof(now) == "number" then
		return now
	end
	return os.clock()
end

-- Graine du serveur : chaque serveur (« Éclat ») a sa propre météo, tous ses joueurs voient la même.
local function serverSeed(): string
	local ok, jobId = pcall(function()
		return game.JobId
	end)
	if ok and typeof(jobId) == "string" and jobId ~= "" then
		return jobId
	end
	return "local"
end

local function applyLighting(light: Light, visibility: number)
	local lighting = Lighting :: any
	-- ClockTime n'est pas tweené : il avance de 0,0025 h par intervalle et son retour à 0 h ne doit pas
	-- faire reculer le soleil de 24 heures.
	lighting.ClockTime = light.clock
	tweenTo(Lighting, {
		Ambient = toColor(light.ambient),
		OutdoorAmbient = toColor(light.outdoorAmbient),
		Brightness = light.brightness,
		ColorShift_Top = toColor(light.colorShift),
		FogColor = toColor(light.fogColor),
		FogEnd = light.fogEnd * visibility,
	})
end

local function applyAtmosphere(light: Light, effects: Effects)
	local atmosphere = worldAtmosphere()
	local lost = 1 - effects.visibility
	tweenTo(atmosphere, {
		Density = math.clamp(light.atmosphereDensity + lost * HAZE_DENSITY_BOOST, 0, 1),
		Color = toColor(light.fogColor),
		Haze = HAZE_BASE + lost * HAZE_WEATHER_BOOST,
	})
end

local function step()
	if not enabled or menuActive() then
		return
	end
	if not hasSaved then
		saveOriginals()
	end

	-- Une seule lecture de l'heure serveur par image : l'heure de jeu et la météo restent cohérentes.
	local now = serverNow()
	local light = DayNight.lighting(DayNight.clockTime(now))
	local region, position = playerRegion()
	local weather = if region
		then Weather.at(region, now, serverSeed())
		else { state = "clair", intensity = 0 }
	local effects = Weather.effects(weather.state, weather.intensity)

	lastState, lastIntensity, lastEffects = weather.state, weather.intensity, effects
	applyLighting(light, effects.visibility)
	applyAtmosphere(light, effects)

	-- Particules : jamais en qualité « basse » (mobile), et rien sans position connue.
	local low = Players.LocalPlayer:GetAttribute("QualiteEffets") == "basse"
	local kind = if low then nil else effects.particle
	setParticles(kind, weather.intensity)
	if emitterHost and position then
		emitterHost.CFrame = CFrame.new(position + Vector3.new(0, HOST_HEIGHT, 0))
	end
end

-- Désactive l'ambiance : coupe les particules, annule les tweens et rétablit l'éclairage d'origine.
local function disable()
	for object, tween in activeTweens do
		tween:Cancel()
		activeTweens[object] = nil
	end
	if emitter then
		emitter.Rate = 0
	end
	currentKind = nil
	restoreOriginals()
end

-- Démarre la boucle (une seule fois). Sans effet si déjà démarrée.
function AtmosphereController.start()
	if started then
		return
	end
	started = true
	RunService.Heartbeat:Connect(function(delta: number)
		accumulator += delta
		if accumulator < UPDATE_INTERVAL then
			return
		end
		accumulator = 0
		local ok, err = pcall(step :: any)
		if not ok then
			-- Une erreur ponctuelle (API Roblox capricieuse) ne doit pas arrêter la boucle.
			warn(`[AtmosphereController] mise à jour ignorée : {err}`)
		end
	end)
end

-- Active ou désactive l'ambiance. Désactiver rend l'éclairage et l'Atmosphere d'origine.
function AtmosphereController.setEnabled(value: boolean)
	if value == enabled then
		return
	end
	enabled = value
	if not value then
		disable()
	end
end

function AtmosphereController.isEnabled(): boolean
	return enabled
end

-- État météo courant du joueur : nom d'état et intensité, pour l'affichage (bandeau, icône).
function AtmosphereController.currentWeather(): (string, number)
	return lastState, lastIntensity
end

-- Effets de la météo courante (visibilité, vitesse). La vitesse n'est qu'indicative côté client :
-- le déplacement reste calculé par le serveur.
function AtmosphereController.weatherEffects(): Effects
	return lastEffects
end

return AtmosphereController
