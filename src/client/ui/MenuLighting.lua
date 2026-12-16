--!strict
-- Ambiance temporaire de l'écran d'accueil (fin de journée chaude, flou de profondeur).
-- `apply` renvoie la fonction qui remet l'éclairage du jeu exactement comme avant.

local Lighting = game:GetService("Lighting")

local MenuLighting = {}

export type Handle = {
	-- À appeler chaque image : le serveur peut faire avancer l'heure pendant le menu.
	hold: () -> (),
	setQuality: (low: boolean) -> (),
	restore: () -> (),
}

local SETTINGS: { [string]: any } = {
	ClockTime = 16.9,
	Brightness = 2.1,
	Ambient = Color3.fromRGB(78, 58, 82),
	OutdoorAmbient = Color3.fromRGB(132, 104, 112),
	ColorShift_Top = Color3.fromRGB(255, 188, 120),
	ExposureCompensation = 0.05,
	FogEnd = 100000,
}

function MenuLighting.apply(): Handle
	local lighting = Lighting :: any
	local saved: { [string]: any } = {}
	for name, value in SETTINGS do
		saved[name] = lighting[name]
		lighting[name] = value
	end

	-- Les effets du jeu sont mis de côté le temps du menu.
	local disabled: { PostEffect } = {}
	local removed: { Instance } = {}
	for _, child in Lighting:GetChildren() do
		if child:IsA("PostEffect") and child.Enabled then
			child.Enabled = false
			table.insert(disabled, child)
		elseif child:IsA("Atmosphere") then
			child.Parent = nil
			table.insert(removed, child)
		end
	end

	local added: { Instance } = {}
	local function add<T>(object: T): T
		local instance = object :: any
		instance.Name = "Menu" .. instance.ClassName
		instance.Parent = Lighting
		table.insert(added, instance)
		return object
	end

	local atmosphere = Instance.new("Atmosphere")
	atmosphere.Density = 0.27
	atmosphere.Offset = 0.2
	atmosphere.Color = Color3.fromRGB(222, 186, 164)
	atmosphere.Decay = Color3.fromRGB(110, 88, 120)
	atmosphere.Glare = 0.2
	atmosphere.Haze = 1.2
	add(atmosphere)

	local color = Instance.new("ColorCorrectionEffect")
	color.Contrast = 0.12
	color.Saturation = 0.18
	color.TintColor = Color3.fromRGB(255, 238, 222)
	add(color)

	local bloom = Instance.new("BloomEffect")
	bloom.Intensity = 0.55
	bloom.Size = 22
	bloom.Threshold = 1.15
	add(bloom)

	local rays = Instance.new("SunRaysEffect")
	rays.Intensity = 0.08
	rays.Spread = 0.7
	add(rays)

	local depth = Instance.new("DepthOfFieldEffect")
	depth.FocusDistance = 23
	depth.InFocusRadius = 9
	depth.NearIntensity = 0.7
	depth.FarIntensity = 0.18
	add(depth)

	local restored = false
	return {
		hold = function()
			if not restored then
				lighting.ClockTime = SETTINGS.ClockTime
			end
		end,
		setQuality = function(low: boolean)
			depth.Enabled = not low
			rays.Enabled = not low
		end,
		restore = function()
			if restored then
				return
			end
			restored = true
			for _, object in added do
				object:Destroy()
			end
			for name, value in saved do
				lighting[name] = value
			end
			for _, effect in disabled do
				effect.Enabled = true
			end
			for _, object in removed do
				object.Parent = Lighting
			end
		end,
	}
end

return MenuLighting
