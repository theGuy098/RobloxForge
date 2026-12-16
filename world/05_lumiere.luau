--@file world/05_lumiere.luau
local L = game:GetService("Lighting")
local function get(class)
	local x = L:FindFirstChildOfClass(class)
	if not x then x = Instance.new(class); x.Parent = L end
	return x
end
L.ClockTime = 15.6
L.GeographicLatitude = 38
L.Brightness = 2.6
L.Ambient = Color3.fromRGB(70, 72, 80)
L.OutdoorAmbient = Color3.fromRGB(128, 132, 142)
L.EnvironmentDiffuseScale = 1
L.EnvironmentSpecularScale = 1
L.GlobalShadows = true
pcall(function() L.Technology = Enum.Technology.Future end)
local a = get("Atmosphere")
a.Density, a.Offset, a.Haze, a.Glare = 0.27, 0.25, 1.4, 0.15
a.Color = Color3.fromRGB(196, 207, 216)
a.Decay = Color3.fromRGB(120, 132, 140)
local b = get("BloomEffect"); b.Intensity, b.Size, b.Threshold = 0.35, 20, 1.6
local cc = get("ColorCorrectionEffect"); cc.Contrast, cc.Saturation, cc.TintColor = 0.08, 0.04, Color3.fromRGB(255, 247, 236)
local s = get("SunRaysEffect"); s.Intensity = 0.07
local d = L:FindFirstChildOfClass("DepthOfFieldEffect"); if d then d.Enabled = false end
if not workspace.Terrain:FindFirstChildOfClass("Clouds") then
	local c = Instance.new("Clouds"); c.Cover, c.Density = 0.56, 0.32; c.Parent = workspace.Terrain
end
workspace.GlobalWind = Vector3.new(7, 0, 3)
return "ok"
