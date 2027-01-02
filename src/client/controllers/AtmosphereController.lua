--!strict
-- Ambiance du monde côté client : cycle jour/nuit, brouillard et météo par région.
-- Le calcul vit dans src/shared/logic (DayNight, Weather, LightingRig, données dans LightingData) ;
-- ce contrôleur ne fait que l'appliquer à Lighting, Atmosphere, effets d'écran, nuages et particules.
-- Le réglage statique (SceneryStyle au démarrage, tools/monde_gen/05_lumiere.lua) vient de la même source.
--
-- Règles de cohabitation :
--   - tant que le menu d'accueil est ouvert (effets nommés « Menu… » dans Lighting), on ne touche à rien :
--     MenuLighting règle l'éclairage et le restaure à la fermeture ;
--   - les valeurs d'origine sont mémorisées avant la première application, et rétablies par setEnabled(false) ;
--   - l'heure est lue sur l'heure serveur : tous les joueurs d'un serveur voient le même ciel ;
--   - le palier de qualité (LightQualityController) décide des rayons, du bloom, du flou et des nuages ;
--   - en grotte, les facteurs « GrotteFacteurAmbiance » et « GrotteFacteurBrouillard » (CaveAmbienceController)
--     assombrissent l'ambiance et raccourcissent le brouillard ;
--   - la région, la météo et l'intérieur teintent la lumière de l'heure (LightingMoods) avec un fondu à chaque passage ;
--   - essai : l'attribut de Lighting « EssaiRegion » (ou EssaiMeteo, EssaiInterieur, EssaiHeure) force une ambiance sans
--     se déplacer ; retirer l'attribut rend la main au jeu ;
--   - en qualité « basse » (QualiteEffets), la météo n'émet aucune particule, le ciel reste appliqué.

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Bestiary = require(Shared.data.Bestiary)
local ContinentData = require(Shared.data.ContinentData)
local DayNight = require(Shared.logic.DayNight)
local LightingMoods = require(Shared.logic.LightingMoods)
local LightingMoodsData = require(Shared.data.LightingMoodsData)
local LightingRig = require(Shared.logic.LightingRig)
local MusicDirector = require(Shared.logic.MusicDirector)
local Spawning = require(Shared.logic.Spawning)
local Weather = require(Shared.logic.Weather)
local ServerConfig = require(Shared.data.ServerConfig)
local WorldPlaces = require(Shared.logic.WorldPlaces)
local WeatherData = require(Shared.data.WeatherData)
local VfxTexture = require(Shared.logic.VfxTexture)
local VfxPool = require(script.Parent.VfxPool)
local LightQualityController = require(script.Parent.LightQualityController)
local ForestGlowsController = require(script.Parent.ForestGlowsController)
local AmbianceRegions = require(Shared.logic.AmbianceRegions)
local AmbianceRegionsData = require(Shared.data.AmbianceRegionsData)
local AmbianceRegionsSense = require(script.Parent.AmbianceRegionsSense)

-- Mise à jour à 4 Hz : assez fluide pour un cycle de 40 minutes (un pas change une couleur de moins d'une
-- unité), sans coût visible sur mobile.
local UPDATE_INTERVAL = 0.25
-- Attributs de Lighting publiés par CaveAmbienceController (1 = hors grotte).
local CAVE_AMBIENT_ATTRIBUTE = "GrotteFacteurAmbiance"
local CAVE_FOG_ATTRIBUTE = "GrotteFacteurBrouillard"
-- Couvert forestier publié par LightShaftsController (0 = terrain ouvert, 1 = sous-bois dense).
local FOREST_ATTRIBUTE = "SousBoisFacteur"
-- Région posée par la carte (identifiant de LightingMoodsData.regions). Absente : la région par défaut si la nouvelle
-- carte est là (Workspace.Carte), sinon celle de l'ancien continent.
local REGION_ATTRIBUTE = "RegionLumiere"
local MAP_FOLDER = "Carte"
-- Attributs d'essai, sur Lighting.
local TRY_REGION, TRY_WEATHER, TRY_INTERIOR, TRY_HOUR =
	"EssaiRegion", "EssaiMeteo", "EssaiInterieur", "EssaiHeure"
-- Volume d'un intérieur : pièce étiquetée, attribut « Preset » (identifiant de LightingMoodsData.interiors).
local INTERIOR_TAG = "OrreLumiereZone"
local INTERIOR_PRESET = "Preset"
-- Taille et hauteur de la zone d'émission des particules : elle suit le joueur et couvre son champ de vue.
local HOST_SIZE = 70
local HOST_HEIGHT = 30
-- Forme des effets calculés par Weather (les types exportés ne sont pas accessibles ici).
type Effects = { visibility: number, moveSpeed: number, particle: string? }

local spawning = Spawning.new(Bestiary :: any, ContinentData :: any)

local AtmosphereController = {}

local started = false
local enabled = true
local accumulator = 0
local hasSaved = false
local rig: LightingRig.Rig? = nil
local createdByUs: { Instance } = {}
local emitterHost: Part? = nil
local emitter: ParticleEmitter? = nil
local currentKind: string? = nil
local lastState = "clair"
local lastIntensity = 0
local lastEffects: Effects = { visibility = 1, moveSpeed = 1, particle = nil }
local heartbeat: RBXScriptConnection? = nil
-- Poids des ambiances en cours de fondu, et reste de lumière d'après la pluie (secondes).
local regionWeights: LightingMoods.Weights = {}
local weatherWeights: LightingMoods.Weights = {}
local interiorWeights: LightingMoods.Weights = {}
local townWeights: LightingMoods.Weights = {}
local afterRain = 0
local lastStepAt: number? = nil

-- Valeurs d'origine de chaque objet réglé, rétablies quand l'ambiance est désactivée.
local savedValues: { { object: Instance, values: { [string]: any } } } = {}
local savedClockTime = 0
local savedEnabled: { [Instance]: boolean } = {}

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

-- Objets de rendu du monde : retrouvés ou créés ; recréés si le menu les a retirés puis détruits.
local function worldRig(): LightingRig.Rig
	if rig ~= nil and LightingRig.isAlive(rig) then
		return rig
	end
	local found, created = LightingRig.ensure()
	for _, instance in created do
		table.insert(createdByUs, instance)
	end
	-- Style d'éclairage, rendu des couleurs, soleil et eau : posés ici aussi, car SceneryStyle ne tourne pas dans le
	-- monde local et une place non réenregistrée garderait l'ancien rendu délavé.
	LightingRig.applyStatic(found)
	local terrain = Workspace:FindFirstChildOfClass("Terrain")
	if terrain then
		LightingRig.applyWater(terrain)
	end
	rig = found
	return found
end

local function toggleable(current: LightingRig.Rig): { Instance }
	local list: { Instance } = { current.rays, current.dof }
	if current.clouds then
		table.insert(list, current.clouds)
	end
	return list
end

local function saveOriginals(current: LightingRig.Rig, goals: LightingRig.Goals)
	savedValues = {}
	for _, target in LightingRig.targets(current, goals) do
		local values: { [string]: any } = {}
		local object: any = target.object
		for key in target.goals do
			values[key] = object[key]
		end
		table.insert(savedValues, { object = target.object, values = values })
	end
	savedClockTime = current.lighting.ClockTime
	savedEnabled = {}
	for _, instance in toggleable(current) do
		savedEnabled[instance] = (instance :: any).Enabled
	end
	hasSaved = true
end

local function restoreOriginals()
	if not hasSaved then
		return
	end
	for _, saved in savedValues do
		local object: any = saved.object
		if object.Parent ~= nil then
			for key, value in saved.values do
				object[key] = value
			end
		end
	end
	for instance, value in savedEnabled do
		if instance.Parent ~= nil then
			(instance :: any).Enabled = value
		end
	end
	Lighting.ClockTime = savedClockTime
	-- Objets créés ici (aucun n'existait dans le lieu) : détruits, rien ne reste.
	for _, instance in createdByUs do
		instance:Destroy()
	end
	table.clear(createdByUs)
	rig = nil
	hasSaved = false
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

-- Cadence de la météo : bornée par le plafond de particules vivantes du préréglage (VfxPool), dont la
-- météo ne peut occuper qu'une part (WeatherData.PARTICLE_SHARE).
local function rateFor(kind: string, intensity: number): number
	return Weather.particleRate(kind, intensity, VfxPool.particleCap())
end

-- Applique le réglage d'un type de particules (ou coupe l'émetteur si la météo n'en a pas).
local function setParticles(kind: string?, intensity: number)
	if kind == currentKind and emitter ~= nil then
		if kind ~= nil then
			emitter.Rate = rateFor(kind, intensity)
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
	local preset = WeatherData.particles[kind]
	local particles = ensureEmitter()
	-- La texture dessinée dès qu'elle a son numéro, sinon les étincelles du moteur comme avant.
	particles.Texture =
		VfxTexture.forSlot("weather", kind, "rbxasset://textures/particles/sparkles_main.dds")
	particles.Rate = rateFor(kind, intensity)
	particles.Lifetime = NumberRange.new(preset.lifeMin, preset.lifeMax)
	particles.Speed = NumberRange.new(preset.speedMin, preset.speedMax)
	particles.Size = NumberSequence.new(preset.size)
	particles.Transparency = NumberSequence.new(preset.transparency)
	particles.Color = ColorSequence.new(toColor(preset.color))
	local acceleration = preset.acceleration
	particles.Acceleration = Vector3.new(acceleration[1], acceleration[2], acceleration[3])
	particles.SpreadAngle = Vector2.new(preset.spread, preset.spread)
end

-- Région du joueur (même logique que ZoneTitle et MusicController) ; nil en mer ou sans personnage.
-- Le monde local de la place est le coin de départ du continent, décalé de ContinentData.start : sans ce
-- décalage (MusicDirector.regionPoint), la région trouvée serait celle du centre du continent.
local function playerRegion(): (string?, Vector3?)
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root == nil or not root:IsA("BasePart") then
		return nil, nil
	end
	if Workspace:FindFirstChild(MAP_FOLDER) ~= nil then
		local placed = Lighting:GetAttribute(REGION_ATTRIBUTE)
		local id = LightingMoods.regionId(if type(placed) == "string" then placed else nil)
		return LightingMoodsData.climates[id], root.Position
	end
	local continent = WorldPlaces.isContinent(Workspace:FindFirstChild("World"))
	local x, z =
		MusicDirector.regionPoint(continent, root.Position.X, root.Position.Z, ContinentData.start)
	local zone = spawning.zoneAt(x, z)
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

-- Facteur de grotte publié sur Lighting, ou 1 s'il est absent ou invalide.
local function caveFactor(name: string): number
	local value = Lighting:GetAttribute(name)
	if type(value) == "number" and value > 0 then
		return value
	end
	return 1
end

-- Couvert forestier autour du joueur, 0 si personne ne le publie.
local function forestFactor(): number
	local value = Lighting:GetAttribute(FOREST_ATTRIBUTE)
	return if type(value) == "number" then math.clamp(value, 0, 1) else 0
end

local function textAttribute(name: string): string?
	local value = Lighting:GetAttribute(name)
	return if type(value) == "string" and value ~= "" then value else nil
end

-- Préréglage de l'intérieur où se trouve `position` ; nil dehors. Quelques volumes par lieu, lus à 4 Hz.
local function interiorAt(position: Vector3?): string?
	if position == nil then
		return nil
	end
	for _, zone in CollectionService:GetTagged(INTERIOR_TAG) do
		if zone:IsA("BasePart") then
			local here = zone.CFrame:PointToObjectSpace(position)
			local half = zone.Size / 2
			if
				math.abs(here.X) <= half.X
				and math.abs(here.Y) <= half.Y
				and math.abs(here.Z) <= half.Z
			then
				local preset = zone:GetAttribute(INTERIOR_PRESET)
				return if type(preset) == "string" then preset else nil
			end
		end
	end
	return nil
end

-- Ambiances du moment, dans l'ordre : région, météo, après-pluie, intérieur. À la première image, pas de fondu.
local function currentMoods(
	region: string,
	state: string,
	intensity: number,
	interior: string?,
	delta: number?
): { LightingMoods.Weighted }
	local d = LightingMoodsData
	local dt = delta or math.huge
	LightingMoods.approach(regionWeights, region, 1, dt, d.FADE_REGION)
	local weather: string? = if d.weather[state] then state else nil
	LightingMoods.approach(weatherWeights, weather, intensity, dt, d.FADE_WEATHER)
	local inside: string? = if interior ~= nil and d.interiors[interior] then interior else nil
	LightingMoods.approach(interiorWeights, inside, 1, dt, d.FADE_INTERIOR)
	-- L'averse recharge la lumière d'après la pluie ; elle ne se montre que quand la pluie s'en va.
	local rain = 0
	for id, weight in weatherWeights do
		if d.RAINY[id] then
			rain = math.max(rain, weight)
		end
	end
	if weather ~= nil and d.RAINY[weather] then
		afterRain = d.AFTER_RAIN_SECONDS
	elseif delta ~= nil then
		afterRain = math.max(0, afterRain - delta)
	end
	local moods = LightingMoods.weighted(d.regions, regionWeights)
	for _, entry in LightingMoods.weighted(d.weather, weatherWeights) do
		table.insert(moods, entry)
	end
	local glow = afterRain / d.AFTER_RAIN_SECONDS * (1 - math.min(1, rain))
	if glow > 0 then
		table.insert(moods, { mood = d.afterRain, weight = glow })
	end
	for _, entry in LightingMoods.weighted(d.interiors, interiorWeights) do
		table.insert(moods, entry)
	end
	return moods
end

local function step()
	if not enabled or menuActive() then
		return
	end

	-- Une seule lecture de l'heure serveur par image : l'heure de jeu et la météo restent cohérentes.
	local now = serverNow()
	local tryHour = Lighting:GetAttribute(TRY_HOUR)
	local light =
		DayNight.lighting(if type(tryHour) == "number" then tryHour else DayNight.clockTime(now))
	local region, position = playerRegion()
	-- Drapeau `ambianceRegions` : la région et la ville viennent de la carte, le donjon a sa lumière. Une région
	-- posée à la main (attribut « RegionLumiere ») garde la priorité.
	local place = if AmbianceRegionsSense.enabled() then AmbianceRegionsSense.read() else nil
	local placeId: string? = nil
	if place and place.mapped and textAttribute(REGION_ATTRIBUTE) == nil then
		local id: string = AmbianceRegions.placeId(place.region, place.town)
		placeId = id
		region = LightingMoodsData.climates[id]
	end
	local weather = if region
		then Weather.at(region, now, serverSeed())
		else { state = "clair", intensity = 0 }
	local tryWeather = textAttribute(TRY_WEATHER)
	if tryWeather ~= nil then
		weather = { state = tryWeather, intensity = 1 }
	end
	if place then
		if place.dungeon and tryWeather == nil then
			weather = { state = "clair", intensity = 0 }
		end
		AmbianceRegionsSense.setWeather(weather.state, weather.intensity)
	elseif (ServerConfig.features :: any).sonVivant == true then
		-- Son vivant : la pluie et l'orage s'entendent ; la lumière, elle, ne change pas.
		AmbianceRegionsSense.setWeather(weather.state, weather.intensity)
	end
	local moodRegion = LightingMoods.regionId(
		textAttribute(TRY_REGION) or textAttribute(REGION_ATTRIBUTE) or placeId or region
	)
	local elapsed: number? = nil
	if lastStepAt ~= nil then
		elapsed = math.max(0, now - lastStepAt)
	end
	lastStepAt = now
	ForestGlowsController.setPalette(LightingMoodsData.regions[moodRegion].glow)
	local effects = Weather.effects(weather.state, weather.intensity)
	lastState, lastIntensity, lastEffects = weather.state, weather.intensity, effects

	local interior = textAttribute(TRY_INTERIOR) or interiorAt(position)
	if interior == nil and place and place.dungeon then
		interior = AmbianceRegions.interior(place.dungeon)
	end

	local options: LightingRig.Options = {
		visibility = effects.visibility,
		caveAmbient = caveFactor(CAVE_AMBIENT_ATTRIBUTE),
		caveFog = caveFactor(CAVE_FOG_ATTRIBUTE),
		forest = forestFactor(),
		moods = currentMoods(moodRegion, weather.state, weather.intensity, interior, elapsed),
		tier = LightQualityController.tier(),
	}
	if place then
		local town: string? = if place.town then "ville" else nil
		LightingMoods.approach(
			townWeights,
			town,
			1,
			elapsed or math.huge,
			LightingMoodsData.FADE_REGION
		)
		if townWeights.ville then
			table.insert(
				options.moods :: { LightingMoods.Weighted },
				1,
				{ mood = AmbianceRegionsData.townMood :: any, weight = townWeights.ville }
			)
		end
	end
	local current = worldRig()
	if not hasSaved then
		saveOriginals(current, LightingRig.goals(light, options))
	end
	LightingRig.apply(current, light, options)

	-- Particules : jamais en qualité « basse » (mobile), et rien sans position connue.
	local low = Players.LocalPlayer:GetAttribute("QualiteEffets") == "basse"
	local kind = if low then nil else effects.particle
	setParticles(kind, weather.intensity)
	if emitterHost and position then
		emitterHost.CFrame = CFrame.new(position + Vector3.new(0, HOST_HEIGHT, 0))
	end
end

-- Désactive l'ambiance : coupe les particules et rétablit l'éclairage d'origine.
local function disable()
	if emitter then
		emitter.Rate = 0
	end
	currentKind = nil
	lastStepAt = nil
	table.clear(regionWeights)
	table.clear(weatherWeights)
	table.clear(interiorWeights)
	table.clear(townWeights)
	afterRain = 0
	restoreOriginals()
end

-- Démarre la boucle (une seule fois). Sans effet si déjà démarrée.
function AtmosphereController.start()
	if started then
		return
	end
	started = true
	-- Le cycle prend la main sur les intensités : LightQualityController ne fournit plus que le palier.
	LightQualityController.setDriven(true)
	heartbeat = RunService.Heartbeat:Connect(function(delta: number)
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

-- Arrête la boucle et rétablit l'éclairage d'origine (tests, rechargement).
function AtmosphereController.stop()
	if not started then
		return
	end
	started = false
	if heartbeat then
		heartbeat:Disconnect()
		heartbeat = nil
	end
	disable()
	if emitterHost then
		emitterHost:Destroy()
		emitterHost = nil
		emitter = nil
	end
	LightQualityController.setDriven(false)
end

-- Active ou désactive l'ambiance. Désactiver rend l'éclairage et l'Atmosphere d'origine.
function AtmosphereController.setEnabled(value: boolean)
	if value == enabled then
		return
	end
	enabled = value
	LightQualityController.setDriven(value and started)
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

-- Particules de météo vivantes (estimation) : à ajouter au compte de VfxPool pour le budget mobile.
function AtmosphereController.liveParticles(): number
	if emitter == nil or currentKind == nil then
		return 0
	end
	return Weather.liveParticles(currentKind, emitter.Rate)
end

-- Effets de la météo courante (visibilité, vitesse). La vitesse n'est qu'indicative côté client :
-- le déplacement reste calculé par le serveur.
function AtmosphereController.weatherEffects(): Effects
	return lastEffects
end

return AtmosphereController
