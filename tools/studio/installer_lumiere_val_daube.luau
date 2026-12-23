--!nocheck
-- Éclairage par défaut du Val d'Aube (16 h 36, fin d'après-midi dorée), eau et teintes de terrain. À lancer en Edit
-- (execute_luau), jamais en Play ; n'enregistre rien. Relançable : retrouve ou crée chaque objet, sans doublon.
-- GÉNÉRÉ depuis src/shared/data/LightingData.lua (tools/lumiere/exporter_moments.luau 16.6) : ne pas régler ici.
local M = {
	L = {
		Ambient = { 88, 78, 80 },
		Brightness = 3.2,
		ClockTime = 16.57,
		ColorShift_Top = { 255, 198, 134 },
		EnvironmentDiffuseScale = 0.3,
		ExposureCompensation = 0.02,
		OutdoorAmbient = { 148, 132, 132 },
	},
	A = {
		Color = { 255, 214, 160 },
		Decay = { 158, 168, 220 },
		Density = 0.3,
		Glare = 0.35,
		Haze = 2.1,
		Offset = 0.25,
		StartDistance = 80,
	},
	G = { Brightness = 0, Contrast = 0.08, Saturation = 0.04, TintColor = { 255, 246, 234 } },
	B = { Intensity = 0.5 },
	R = { Intensity = 0.22 },
	N = { Color = { 255, 222, 188 }, Cover = 0.5, Density = 0.3 },
	E = { WaterColor = { 18, 58, 70 }, WaterReflectance = 1, WaterWaveSize = 0.06 },
}
local TERRAIN = {
	Grass = { 78, 114, 60 },
	LeafyGrass = { 60, 98, 56 },
	Ground = { 114, 102, 74 },
	Mud = { 92, 78, 62 },
	Rock = { 122, 126, 116 },
	Slate = { 106, 112, 104 },
	Snow = { 232, 240, 248 },
	Sand = { 188, 164, 126 },
	Cobblestone = { 156, 148, 134 },
	Sandstone = { 196, 162, 122 },
	Basalt = { 88, 84, 82 },
	Glacier = { 190, 220, 236 },
}
local Lighting, Terrain = game:GetService("Lighting"), workspace.Terrain
local function couleur(c)
	return Color3.fromRGB(c[1], c[2], c[3])
end
local function ecrire(objet, valeurs)
	for cle, v in valeurs do
		objet[cle] = if type(v) == "table" then couleur(v) else v
	end
end
local function effet(classe, parent)
	local e = parent:FindFirstChildOfClass(classe) or Instance.new(classe)
	e.Parent = parent
	return e
end
Lighting.LightingStyle, Lighting.PrioritizeLightingQuality = Enum.LightingStyle.Realistic, true
Lighting.GeographicLatitude, Lighting.EnvironmentSpecularScale, Lighting.ShadowSoftness =
	38, 1, 0.25
Lighting.GlobalShadows = true
ecrire(Lighting, M.L)
ecrire(effet("Atmosphere", Lighting), M.A)
ecrire(effet("ColorCorrectionEffect", Lighting), M.G)
ecrire(effet("BloomEffect", Lighting), M.B)
ecrire(effet("BloomEffect", Lighting), { Size = 28, Threshold = 1.3 })
ecrire(effet("SunRaysEffect", Lighting), { Intensity = M.R.Intensity, Spread = 1 })
ecrire(
	effet("Sky", Lighting),
	{ SunAngularSize = 12, MoonAngularSize = 15, StarCount = 5000, CelestialBodiesShown = true }
)
effet("ColorGradingEffect", Lighting).TonemapperPreset = Enum.TonemapperPreset.Default
ecrire(effet("Clouds", Terrain), M.N)
ecrire(Terrain, M.E)
Terrain.WaterTransparency, Terrain.WaterWaveSpeed = 0, 6
workspace.GlobalWind = Vector3.new(7, 0, 3)
for nom, c in TERRAIN do
	Terrain:SetMaterialColor(Enum.Material[nom], couleur(c))
end
return "éclairage du Val d'Aube installé"
