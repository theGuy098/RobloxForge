--!strict
-- Ambiance « anime paisible » appliquée par code : couleurs pastel, eau turquoise, ciel chaud.

local Lighting = game:GetService("Lighting")
local MaterialService = game:GetService("MaterialService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local TerrainStyle = require(Shared.data.TerrainStyle)

local SceneryStyle = {}

local function rgb(c: { number }): Color3
	return Color3.fromRGB(c[1], c[2], c[3])
end

local function ensure(parent: Instance, class: string): any
	local found = parent:FindFirstChildOfClass(class)
	if found then
		return found
	end
	local created = Instance.new(class)
	created.Parent = parent
	return created
end

function SceneryStyle.apply(style: any)
	local terrain = Workspace.Terrain
	for name, color in style.materials do
		terrain:SetMaterialColor((Enum.Material :: any)[name], rgb(color))
	end
	-- Slots de matériau du terrain : le relief est écrit par index de slot (voir TerrainService).
	-- Chaque slot porte la palette douce et, quand elle existe, la variante stylisée.
	for _, entry in TerrainStyle.slots do
		local material = (Enum.Material :: any)[entry.material]
		local variant = entry.variant
		if variant ~= "" and not MaterialService:FindFirstChild(variant) then
			warn("MaterialVariant introuvable : " .. variant)
			variant = ""
		end
		terrain:SetMaterialSlot(entry.slot, material, variant, TerrainStyle.tint(entry.material))
	end
	terrain.WaterColor = rgb(style.water)
	terrain.WaterTransparency = 0.72
	terrain.WaterReflectance = 0.45
	terrain.WaterWaveSize = 0.1
	terrain.WaterWaveSpeed = 7
	-- Herbe animée : la propriété n'est pas toujours modifiable par un script.
	pcall(function()
		(terrain :: any).Decoration = true
	end)
	Workspace.GlobalWind = Vector3.new(6, 0, 3)

	Lighting.ClockTime = style.clockTime
	Lighting.Brightness = 2.5
	Lighting.Ambient = Color3.fromRGB(118, 116, 134)
	Lighting.OutdoorAmbient = Color3.fromRGB(168, 172, 190)
	Lighting.ColorShift_Top = Color3.fromRGB(255, 240, 214)
	Lighting.ExposureCompensation = 0.08
	Lighting.EnvironmentDiffuseScale = 0.65
	Lighting.EnvironmentSpecularScale = 0.35
	Lighting.ShadowSoftness = 0.55

	-- Ciel doux : soleil un peu large, corps célestes visibles.
	local sky = ensure(Lighting, "Sky")
	sky.SunAngularSize = 24
	sky.MoonAngularSize = 11
	sky.CelestialBodiesShown = true

	-- Lointain légèrement voilé : brume légère teintée de bleu.
	local atmosphere = ensure(Lighting, "Atmosphere")
	atmosphere.Density = 0.3
	atmosphere.Offset = 0.25
	atmosphere.Color = Color3.fromRGB(199, 216, 238)
	atmosphere.Decay = Color3.fromRGB(255, 210, 178)
	atmosphere.Glare = 0.18
	atmosphere.Haze = 1.55

	local clouds = ensure(terrain, "Clouds")
	clouds.Cover = 0.52
	clouds.Density = 0.28
	clouds.Color = Color3.fromRGB(255, 251, 245)

	local correction = ensure(Lighting, "ColorCorrectionEffect")
	correction.Saturation = 0.14
	correction.Contrast = 0.03
	correction.Brightness = 0.03
	correction.TintColor = Color3.fromRGB(255, 249, 240)

	-- Bloom et rayons de soleil légers.
	local bloom = ensure(Lighting, "BloomEffect")
	bloom.Intensity = 0.35
	bloom.Size = 24
	bloom.Threshold = 1.7

	local rays = ensure(Lighting, "SunRaysEffect")
	rays.Intensity = 0.1
	rays.Spread = 0.8

	-- Le flou de profondeur reste réservé au menu : le voile du lointain vient de l'atmosphère.
	local depth = Lighting:FindFirstChildOfClass("DepthOfFieldEffect")
	if depth then
		depth.Enabled = false
	end
end

return SceneryStyle
