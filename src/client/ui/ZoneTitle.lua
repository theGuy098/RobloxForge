--!strict
-- Nom du lieu : petit intitulé sous la minimap en permanence, et grand bandeau qui s'efface quand on
-- entre dans une nouvelle ville ou une nouvelle zone de chasse (comme dans Albion Online).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Bestiary = require(Shared.data.Bestiary)
local ContinentData = require(Shared.data.ContinentData)
local NpcData = require(Shared.data.NpcData)
local HudLayout = require(Shared.logic.HudLayout)
local Spawning = require(Shared.logic.Spawning)
local Strings = require(Shared.data.Strings)
local WorldPlaces = require(Shared.logic.WorldPlaces)
local HudCurtain = require(script.Parent.HudCurtain)
local Texte = require(script.Parent.Texte)
local Theme = require(script.Parent.Theme)
local TouchMode = require(script.Parent.TouchMode)
local WorldMode = require(script.Parent.WorldMode)

local ZoneTitle = {}

local spawning = Spawning.new(Bestiary :: any, ContinentData :: any)

local function prettify(id: string): string
	local words = string.gsub(id, "_", " ")
	return (string.gsub(words, "^%l", string.upper))
end

-- Nom du lieu et mention (ville, zone de chasse) à une position.
local function placeAt(x: number, z: number): (string, string)
	if not WorldMode.isContinent() then
		-- Monde local : les trois villes de la place, sinon les terres sauvages. Les villages, les zones de
		-- chasse et la « haute mer » du continent n'existent pas ici.
		for _, city in WorldPlaces.cities(false) do
			local dx, dz = x - city.x, z - city.z
			if dx * dx + dz * dz < (city.radius + 40) ^ 2 then
				return (NpcData.placeNames :: any)[city.id] or prettify(city.id),
					Texte.get("interfaces_zone_sure")
			end
		end
		return Strings.get("map_zone_wild"), Strings.get("map_zone_wild_sub")
	end
	local start = ContinentData.start
	for index, town in ContinentData.startZone.towns do
		local dx, dz = x - (start.x + town[1]), z - (start.z + town[2])
		if dx * dx + dz * dz < town[3] ^ 2 then
			return Strings.get("interfaces_zone_village", index), Texte.get("interfaces_zone_sure")
		end
	end
	for _, city in ContinentData.cities do
		local dx, dz = x - city.x, z - city.z
		if dx * dx + dz * dz < (city.radius + 40) ^ 2 then
			return (NpcData.placeNames :: any)[city.id] or prettify(city.id),
				Texte.get("interfaces_zone_sure")
		end
	end
	local zone = spawning.zoneAt(x, z)
	if zone then
		return zone.name, Strings.get("interfaces_zone_niveaux", zone.minLevel, zone.maxLevel)
	end
	return Strings.get("interfaces_zone_mer"), Strings.get("interfaces_zone_inconnu")
end

function ZoneTitle.start()
	local touch = TouchMode.isTouch()
	local gui = Instance.new("ScreenGui")
	gui.Name = "ZoneTitle"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 4
	-- Même origine que la minimap (sous la barre Roblox, CoreUISafeInsets) pour s'y accrocher.
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	HudCurtain.add(gui)

	-- Petit intitulé sous la minimap.
	local small = Theme.label(gui, "", if touch then 12 else 15, Theme.night.text)
	small.Font = Theme.fonts.title
	small.AnchorPoint = Vector2.new(1, 0)
	-- Tactile : sous la pastille de la minimap, même largeur qu'elle ; position et taille lues dans HudLayout.
	small.Position = UDim2.new(1, -14, 0, 250)
	small.Size = UDim2.fromOffset(230, 20)
	if touch then
		TouchMode.place(small, "zone_label")
		small.Size = TouchMode.size("zone_label")
		-- Pastille sombre : le nom reste lisible sur un ciel clair ou de l'herbe claire.
		small.BackgroundColor3 = Theme.night.panel
		small.BackgroundTransparency = 0.35
		Theme.corner(small, 6)
		local player = Players.LocalPlayer
		local function syncDrawer()
			small.Visible = player:GetAttribute(HudLayout.DRAWER_ATTRIBUTE) ~= true
		end
		player:GetAttributeChangedSignal(HudLayout.DRAWER_ATTRIBUTE):Connect(syncDrawer)
		syncDrawer()
	end
	small.AutomaticSize = Enum.AutomaticSize.None
	small.TextXAlignment = Enum.TextXAlignment.Center
	small.TextStrokeTransparency = 0.2
	if touch then
		-- Un nom long se réduit pour tenir sur une ligne, sans passer sous 12 px.
		small.TextWrapped = false
		small.TextScaled = true
		local limit = Instance.new("UITextSizeConstraint")
		limit.MinTextSize = 12
		limit.MaxTextSize = 15
		limit.Parent = small
	end

	-- Grand bandeau d'arrivée.
	local banner = Instance.new("Frame")
	banner.BackgroundTransparency = 1
	banner.AnchorPoint = Vector2.new(0.5, 0)
	banner.Position = UDim2.fromScale(0.5, 0.14)
	banner.Size = UDim2.fromOffset(520, 90)
	banner.Parent = gui
	local title = Theme.label(banner, "", if touch then 30 else 40, Theme.night.text)
	title.Font = Enum.Font.Fondamento
	title.AutomaticSize = Enum.AutomaticSize.None
	title.Size = UDim2.new(1, 0, 0, 52)
	title.TextXAlignment = Enum.TextXAlignment.Center
	title.TextStrokeTransparency = 0.1
	title.TextTransparency = 1
	local sub = Theme.label(banner, "", 16, Theme.night.muted)
	sub.Font = Theme.fonts.title
	sub.AutomaticSize = Enum.AutomaticSize.None
	sub.Size = UDim2.new(1, 0, 0, 22)
	sub.Position = UDim2.fromOffset(0, 54)
	sub.TextXAlignment = Enum.TextXAlignment.Center
	sub.TextStrokeTransparency = 0.2
	sub.TextTransparency = 1
	local line = Theme.frame(banner, Theme.night.trim, UDim2.fromOffset(0, 2))
	line.AnchorPoint = Vector2.new(0.5, 0)
	line.Position = UDim2.new(0.5, 0, 0, 50)
	line.BackgroundTransparency = 1

	local current = ""
	local function announce(name: string, mention: string)
		title.Text, sub.Text = name, mention
		title.TextTransparency, sub.TextTransparency, line.BackgroundTransparency = 1, 1, 1
		line.Size = UDim2.fromOffset(0, 2)
		local fade = TweenInfo.new(0.7)
		TweenService:Create(title, fade, { TextTransparency = 0 }):Play()
		TweenService:Create(sub, fade, { TextTransparency = 0 }):Play()
		TweenService
			:Create(line, fade, { BackgroundTransparency = 0.2, Size = UDim2.fromOffset(300, 2) })
			:Play()
		task.delay(3.2, function()
			if title.Text ~= name then
				return
			end
			local out = TweenInfo.new(1.2)
			TweenService:Create(title, out, { TextTransparency = 1 }):Play()
			TweenService:Create(sub, out, { TextTransparency = 1 }):Play()
			TweenService:Create(line, out, { BackgroundTransparency = 1 }):Play()
		end)
	end

	task.spawn(function()
		while true do
			local character = Players.LocalPlayer.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if root and root:IsA("BasePart") then
				local name, mention = placeAt(root.Position.X, root.Position.Z)
				small.Text = name
				if name ~= current then
					current = name
					announce(name, mention)
				end
			end
			task.wait(1)
		end
	end)
end

return ZoneTitle
