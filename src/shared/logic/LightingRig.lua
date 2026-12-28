--!strict
-- Application du réglage de lumière (LightingData + DayNight) au monde Roblox.
-- Un seul chemin pour le serveur (SceneryStyle, au démarrage), le client (AtmosphereController, en continu)
-- et le script Studio tools/monde_gen/05_lumiere.lua : le réglage vu dans Studio est celui du jeu.
--
-- Le calcul des valeurs cibles (`goals`, `tierOf`) est pur et testé sous Lune : les couleurs y sont des
-- tableaux RGB. Seules `ensure`, `applyStatic`, `apply`, `applyTerrain` touchent à l'API Roblox.

local LightingData = (require :: any)(
	if game ~= nil
		then game:GetService("ReplicatedStorage")
			:WaitForChild("Shared")
			:WaitForChild("data")
			:WaitForChild("LightingData")
		else "../data/LightingData"
)

local LightingMoods = require("./LightingMoods")

export type RGB = { number }
-- Une valeur cible : un nombre, ou une couleur RGB (0 à 255) convertie à l'application.
export type Value = number | RGB

export type Goals = {
	lighting: { [string]: Value },
	atmosphere: { [string]: Value },
	grade: { [string]: Value },
	bloom: { [string]: Value },
	rays: { [string]: Value },
	clouds: { [string]: Value },
	water: { [string]: Value },
	sky: { [string]: Value },
}

-- Ce que chaque palier de qualité autorise (QualityPresets : tres_bas, bas, moyen, haut).
export type Tier = {
	-- Intensité du bloom relative à la qualité haute.
	bloomScale: number,
	-- Rayons de soleil.
	rays: boolean,
	-- Flou de profondeur léger : qualité haute seulement.
	dof: boolean,
	-- Nuages volumétriques : coupés sur les téléphones les plus modestes.
	clouds: boolean,
	-- Ombres globales. Sans elles, Roblox ignore OutdoorAmbient et n'éclaire le monde qu'avec Ambient.
	shadows: boolean,
}

export type Options = {
	-- Visibilité météo (1 = clair) : réduit la portée du brouillard et alourdit la brume.
	visibility: number?,
	-- Facteurs publiés par CaveAmbienceController (1 = hors grotte).
	caveAmbient: number?,
	caveFog: number?,
	-- Couvert forestier autour du joueur, 0 à 1 (attribut publié par LightShaftsController).
	forest: number?,
	-- Ambiances à poser sur l'heure, dans l'ordre : région, météo, après-pluie, intérieur (LightingMoods).
	moods: { LightingMoods.Weighted }?,
	tier: Tier?,
}

export type Rig = {
	lighting: Lighting,
	atmosphere: Atmosphere,
	grade: ColorCorrectionEffect,
	bloom: BloomEffect,
	rays: SunRaysEffect,
	dof: DepthOfFieldEffect,
	tonemapper: ColorGradingEffect,
	clouds: Clouds?,
	sky: Sky?,
	terrain: Terrain?,
}

local LightingRig = {}

-- Effets qui ne sont pas ceux du monde : le menu d'accueil, le flash de combat, l'ambiance des grottes.
local FOREIGN_PREFIX = "Menu"
local FOREIGN_NAMES: { [string]: boolean } = { CombatTint = true, AmbianceGrotte = true }
-- Nom donné au flou de profondeur du monde quand il faut le créer.
local DOF_NAME = "MondeProfondeur"
-- Effets de la météo à pleine perte de visibilité : la météo s'ajoute au réglage de l'heure.
local HAZE_DENSITY_BOOST = 0.35 -- densité d'atmosphère ajoutée
local HAZE_WEATHER_BOOST = 2 -- brume ajoutée
local WEATHER_DIM = 0.4 -- part de luminosité perdue : le ciel couvert assombrit
local WEATHER_DESATURATE = 0.18 -- saturation retirée à l'étalonnage : le gris de la pluie
local WEATHER_CLOUD_COVER = 0.8 -- part de ciel gagnée par les nuages
local WEATHER_CLOUD_DARKEN = 0.35 -- part de clarté perdue par les nuages

-- Palier d'un préréglage de qualité. Un préréglage inconnu (nil) donne le palier le plus sobre.
function LightingRig.tierOf(preset: {
	id: string,
	sunRays: boolean,
	bloomScale: number,
	shadows: boolean,
}?): Tier
	if preset == nil then
		return { bloomScale = 0.5, rays = false, dof = false, clouds = true, shadows = true }
	end
	return {
		bloomScale = preset.bloomScale,
		rays = preset.sunRays,
		dof = preset.id == "haut",
		clouds = preset.id ~= "tres_bas",
		shadows = preset.shadows,
	}
end

local function scaleColor(c: RGB, factor: number): RGB
	return { c[1] * factor, c[2] * factor, c[3] * factor }
end

-- Mélange le réglage de l'heure avec la brume de sous-bois (LightingData.woodsFog). Rend `light` tel quel en terrain
-- ouvert ou de jour.
function LightingRig.withWoods(light: any, forest: number?): any
	local weight = math.clamp(forest or 0, 0, 1) * math.clamp(light.woods or 0, 0, 1)
	if weight <= 0 then
		return light
	end
	local out = table.clone(light)
	for key, target in LightingData.woodsFog :: { [string]: Value } do
		local from = light[key]
		if type(target) == "table" then
			local c, t = from :: RGB, target :: RGB
			out[key] = {
				c[1] + (t[1] - c[1]) * weight,
				c[2] + (t[2] - c[2]) * weight,
				c[3] + (t[3] - c[3]) * weight,
			}
		else
			out[key] = from + (target :: number - from) * weight
		end
	end
	return out
end

-- Applique la saturation du monde à une saturation d'étalonnage. L'effet de Roblox multiplie l'écart au gris par
-- (1 + Saturation) : on multiplie ce facteur, pas la valeur, pour gagner autant de jour, de nuit et sous la pluie.
function LightingRig.worldSaturation(saturation: number, factor: number?): number
	local world: number = factor or LightingData.saturationMonde
	return math.clamp((1 + saturation) * world - 1, -1, 1)
end

-- Valeurs cibles de chaque objet pour un éclairage donné (sortie de DayNight.lighting).
function LightingRig.goals(hourly: any, options: Options?): Goals
	local opts: Options = options or {}
	local light = LightingMoods.applyAll(LightingRig.withWoods(hourly, opts.forest), opts.moods)
	local visibility = math.clamp(opts.visibility or 1, 0, 1)
	local caveAmbient = opts.caveAmbient or 1
	local caveFog = opts.caveFog or 1
	local tier: Tier = opts.tier or LightingRig.tierOf(nil)
	local lost = 1 - visibility
	return {
		lighting = {
			Ambient = scaleColor(
				if tier.shadows then light.ambient else light.outdoorAmbient,
				caveAmbient
			),
			OutdoorAmbient = scaleColor(light.outdoorAmbient, caveAmbient),
			Brightness = light.brightness * LightingData.blancMax * (1 - WEATHER_DIM * lost),
			ColorShift_Top = light.colorShift,
			ExposureCompensation = light.exposure,
			EnvironmentDiffuseScale = light.environmentDiffuse,
			EnvironmentSpecularScale = light.environmentSpecular,
			FogColor = light.fogColor,
			FogEnd = light.fogEnd * visibility * caveFog,
		},
		atmosphere = {
			Density = math.clamp(light.atmosphereDensity + lost * HAZE_DENSITY_BOOST, 0, 1),
			Offset = light.atmosphereOffset,
			Haze = light.atmosphereHaze + lost * HAZE_WEATHER_BOOST,
			Glare = light.atmosphereGlare * visibility,
			StartDistance = light.atmosphereStart * visibility,
			Color = light.atmosphereColor,
			Decay = light.atmosphereDecay,
		},
		grade = {
			Saturation = LightingRig.worldSaturation(
				light.gradeSaturation - WEATHER_DESATURATE * lost
			),
			Contrast = light.gradeContrast,
			Brightness = light.gradeBrightness,
			TintColor = scaleColor(light.gradeTint, LightingData.blancMax),
		},
		bloom = { Intensity = light.bloomIntensity * tier.bloomScale },
		-- Les rayons s'estompent avec la météo : pas de rayons sous la pluie.
		rays = {
			Intensity = if tier.rays then light.raysIntensity * visibility * visibility else 0,
		},
		clouds = {
			Cover = light.cloudCover + (1 - light.cloudCover) * WEATHER_CLOUD_COVER * lost,
			Density = light.cloudDensity,
			Color = scaleColor(light.cloudColor, 1 - WEATHER_CLOUD_DARKEN * lost),
		},
		water = {
			WaterColor = light.waterColor,
			WaterReflectance = light.waterReflectance,
			WaterWaveSize = light.waterWaves,
		},
		-- StarCount ne varie jamais : le changer redessine toutes les étoiles, elles sauteraient.
		sky = { SunAngularSize = light.sunSize },
	}
end

local function toColor(c: RGB): Color3
	return Color3.fromRGB(
		math.clamp(math.floor(c[1] + 0.5), 0, 255),
		math.clamp(math.floor(c[2] + 0.5), 0, 255),
		math.clamp(math.floor(c[3] + 0.5), 0, 255)
	)
end

-- Convertit les couleurs RGB d'une table de valeurs en Color3, prête à être écrite ou tweenée.
function LightingRig.resolve(values: { [string]: Value }): { [string]: any }
	local out: { [string]: any } = {}
	for key, value in values do
		out[key] = if type(value) == "table" then toColor(value :: RGB) else value
	end
	return out
end

-- Premier effet du monde d'une classe : ni celui du menu, ni un effet temporaire (combat, grotte).
function LightingRig.findWorld(parent: Instance, className: string): Instance?
	for _, child in parent:GetChildren() do
		if
			child:IsA(className)
			and string.sub(child.Name, 1, #FOREIGN_PREFIX) ~= FOREIGN_PREFIX
			and not FOREIGN_NAMES[child.Name]
		then
			return child
		end
	end
	return nil
end

local function ensureIn(
	parent: Instance,
	className: string,
	name: string?,
	created: { Instance }
): any
	local found = LightingRig.findWorld(parent, className)
	if found then
		return found
	end
	local instance = Instance.new(className)
	if name then
		instance.Name = name
	end
	instance.Parent = parent
	table.insert(created, instance)
	return instance
end

-- Retrouve ou crée les objets de rendu du monde. Rien n'est dupliqué : relançable à volonté.
-- Renvoie aussi la liste des objets créés ici, pour que l'appelant puisse les détruire (côté client).
function LightingRig.ensure(): (Rig, { Instance })
	local lighting = game:GetService("Lighting")
	local terrain = workspace:FindFirstChildOfClass("Terrain")
	local created: { Instance } = {}
	local rig: Rig = {
		lighting = lighting,
		atmosphere = ensureIn(lighting, "Atmosphere", nil, created),
		grade = ensureIn(lighting, "ColorCorrectionEffect", nil, created),
		bloom = ensureIn(lighting, "BloomEffect", nil, created),
		rays = ensureIn(lighting, "SunRaysEffect", nil, created),
		dof = ensureIn(lighting, "DepthOfFieldEffect", DOF_NAME, created),
		tonemapper = ensureIn(lighting, "ColorGradingEffect", nil, created),
		clouds = if terrain then ensureIn(terrain, "Clouds", nil, created) else nil,
		sky = lighting:FindFirstChildOfClass("Sky"),
		terrain = terrain,
	}
	return rig, created
end

-- Vrai tant que tous les objets du rig sont encore dans le jeu (le menu en retire temporairement).
function LightingRig.isAlive(rig: Rig): boolean
	return rig.atmosphere.Parent ~= nil
		and rig.grade.Parent ~= nil
		and rig.bloom.Parent ~= nil
		and rig.rays.Parent ~= nil
		and rig.dof.Parent ~= nil
		and rig.tonemapper.Parent ~= nil
end

-- Réglages qui ne dépendent pas de l'heure : tailles du soleil et de la lune, échelles d'environnement,
-- style d'éclairage et rendu des couleurs, paramètres des effets, flou de profondeur (laissé éteint ici : le palier de qualité l'allume).
function LightingRig.applyStatic(rig: Rig)
	local s = LightingData.static
	local lighting = rig.lighting
	lighting.LightingStyle = (Enum.LightingStyle :: any)[s.lightingStyle]
	lighting.PrioritizeLightingQuality = s.prioritizeLightingQuality
	rig.tonemapper.TonemapperPreset = (Enum.TonemapperPreset :: any)[s.tonemapper]
	lighting.GeographicLatitude = s.geographicLatitude
	lighting.EnvironmentDiffuseScale = s.environmentDiffuseScale
	lighting.EnvironmentSpecularScale = s.environmentSpecularScale
	lighting.ShadowSoftness = s.shadowSoftness
	local existing = lighting:FindFirstChildOfClass("Sky")
	local sky: Sky = existing or Instance.new("Sky")
	if existing == nil then
		sky.Parent = lighting
	end
	rig.sky = sky
	sky.SunAngularSize = s.sunAngularSize
	sky.MoonAngularSize = s.moonAngularSize
	sky.CelestialBodiesShown = true
	sky.StarCount = s.starCount
	rig.bloom.Size = s.bloomSize
	rig.bloom.Threshold = s.bloomThreshold
	rig.rays.Spread = s.raysSpread
	rig.dof.FarIntensity = s.dof.farIntensity
	rig.dof.FocusDistance = s.dof.focusDistance
	rig.dof.InFocusRadius = s.dof.inFocusRadius
	rig.dof.NearIntensity = s.dof.nearIntensity
	rig.dof.Enabled = false
	local wind = s.wind
	workspace.GlobalWind = Vector3.new(wind[1], wind[2], wind[3])
end

-- Active ou coupe les effets selon le palier (le flou et les rayons ne sont jamais allumés sur mobile).
function LightingRig.applyTier(rig: Rig, tier: Tier)
	rig.rays.Enabled = tier.rays
	rig.dof.Enabled = tier.dof
	if rig.clouds then
		rig.clouds.Enabled = tier.clouds
	end
end

-- Cibles à tweener, objet par objet. Le serveur et Studio écrivent d'un coup avec `apply`.
function LightingRig.targets(
	rig: Rig,
	goals: Goals
): { { object: Instance, goals: { [string]: any } } }
	local list = {
		{ object = rig.lighting :: Instance, goals = LightingRig.resolve(goals.lighting) },
		{ object = rig.atmosphere :: Instance, goals = LightingRig.resolve(goals.atmosphere) },
		{ object = rig.grade :: Instance, goals = LightingRig.resolve(goals.grade) },
		{ object = rig.bloom :: Instance, goals = LightingRig.resolve(goals.bloom) },
		{ object = rig.rays :: Instance, goals = LightingRig.resolve(goals.rays) },
	}
	if rig.clouds then
		table.insert(
			list,
			{ object = rig.clouds :: Instance, goals = LightingRig.resolve(goals.clouds) }
		)
	end
	if rig.sky then
		table.insert(list, { object = rig.sky :: Instance, goals = LightingRig.resolve(goals.sky) })
	end
	if rig.terrain then
		table.insert(
			list,
			{ object = rig.terrain :: Instance, goals = LightingRig.resolve(goals.water) }
		)
	end
	return list
end

-- Écrit un éclairage d'un coup : heure, couleurs, atmosphère, effets, nuages.
function LightingRig.apply(rig: Rig, light: any, options: Options?)
	rig.lighting.ClockTime = light.sunClock
	for _, target in LightingRig.targets(rig, LightingRig.goals(light, options)) do
		local object: any = target.object
		for key, value in target.goals do
			object[key] = value
		end
	end
	if options and options.tier then
		LightingRig.applyTier(rig, options.tier)
	end
end

-- Couleurs des matériaux du terrain et de l'eau (Terrain:SetMaterialColor ne sert qu'aux matériaux
-- hors slots ; les slots reçoivent la même teinte par SceneryStyle).
function LightingRig.applyTerrain(terrain: Terrain)
	for name, color in LightingData.terrain.materials :: { [string]: RGB } do
		local material = (Enum.Material :: any)[name]
		if material ~= nil then
			terrain:SetMaterialColor(material, toColor(color))
		end
	end
	LightingRig.applyWater(terrain)
end

-- Eau du terrain : teinte, transparence, reflets, vaguelettes. Appelée aussi par le client.
function LightingRig.applyWater(terrain: Terrain)
	local water = LightingData.terrain.water
	terrain.WaterColor = toColor(water.color)
	terrain.WaterTransparency = water.transparency
	terrain.WaterReflectance = water.reflectance
	terrain.WaterWaveSize = water.waveSize
	terrain.WaterWaveSpeed = water.waveSpeed
end

-- Teinte d'un matériau (Color3) : la palette de LightingData, blanc (neutre) si le matériau n'y figure pas.
function LightingRig.materialTint(material: string): Color3
	local color = (LightingData.terrain.materials :: { [string]: RGB })[material]
	if color then
		return toColor(color)
	end
	return Color3.new(1, 1, 1)
end

return LightingRig
