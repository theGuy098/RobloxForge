--!strict
-- Contour de rareté posé sur une icône. La forme suffit à le reconnaître, sans la couleur (joueurs daltoniens) :
--   commun : un trait fin ; rare : deux traits ; épique : un losange à chaque coin ;
--   légendaire : or vivant, et une fêlure qui traverse un coin.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local RarityMark = require(Shared.logic.RarityMark)
local ServerConfig = require(Shared.data.ServerConfig)
local Fissure = require(script.Parent.Fissure)
local LivingGold = require(script.Parent.LivingGold)
local Theme = require(script.Parent.Theme)

local RarityFrame = {}

-- Contraste minimal d'un texte normal (WCAG AA) et pas d'assombrissement pour y arriver.
local TEXT_CONTRAST = 4.5
local DARKEN_STEP = 0.05
local DARKEN_MAX = 0.8

local ACCESS_ATTRIBUTE = "Acces_colorblind" -- posé sur le joueur par les réglages (SettingsScreen)
local BAND_WIDTH = 6 -- px
local BAND_SEGMENT_GAP = 2 -- px entre deux segments de la bande de rang
local CORNERS = { Vector2.new(0, 0), Vector2.new(1, 0), Vector2.new(0, 1), Vector2.new(1, 1) }

-- Mode daltonien choisi dans les réglages (« none » par défaut, ou hors jeu).
local function colorblindMode(): string
	-- Drapeau « confortLecture » : ui/ConfortLecture recolore tout, en direct ; ici on garde les couleurs d'origine.
	if (ServerConfig.features :: any).confortLecture == true then
		return "none"
	end
	local player = Players.LocalPlayer
	if player == nil then
		return "none"
	end
	local mode = player:GetAttribute(ACCESS_ATTRIBUTE)
	return if type(mode) == "string" then mode else "none"
end

-- Teinte de la palette daltonienne pour `rarity`, ou nil si le mode est « none ».
local function paletteColor(rarity: string): Color3?
	local entry = RarityMark.paletteColor(colorblindMode(), rarity)
	return if entry then Theme.rgb(entry) else nil
end

local function stroke(host: GuiObject, color: Color3, thickness: number): UIStroke
	local s = Instance.new("UIStroke")
	s.Color = color
	s.Thickness = thickness
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = host
	return s
end

-- Cadre intérieur transparent, décalé de `inset` pixels, avec sa propre bordure.
local function inner(
	host: GuiObject,
	inset: number,
	color: Color3,
	thickness: number,
	radius: number
)
	local frame = Instance.new("Frame")
	frame.Name = "RarityInner"
	frame.BackgroundTransparency = 1
	frame.BorderSizePixel = 0
	frame.Position = UDim2.fromOffset(inset, inset)
	frame.Size = UDim2.new(1, -inset * 2, 1, -inset * 2)
	frame.ZIndex = host.ZIndex + 3
	frame.Parent = host
	Theme.corner(frame, math.max(2, radius - inset))
	stroke(frame, color, thickness)
end

-- Petite gemme losange posée sur un coin.
local function gem(host: GuiObject, anchor: Vector2, color: Color3, size: number)
	local g = Instance.new("Frame")
	g.Name = "RarityGem"
	g.AnchorPoint = Vector2.new(0.5, 0.5)
	g.Position = UDim2.fromScale(anchor.X, anchor.Y)
	g.Size = UDim2.fromOffset(size, size)
	g.Rotation = 45
	g.BackgroundColor3 = color
	g.BorderSizePixel = 0
	g.ZIndex = host.ZIndex + 5
	g.Parent = host
	stroke(g, Theme.colors.panel, 1)
end

-- Pose le contour de `rarity` autour de `host` (qui garde sa taille).
function RarityFrame.apply(host: GuiObject, rarity: string, radius: number?)
	local r = radius or 8
	local shape = Theme.rarityShape(rarity)
	-- Mode daltonien : la teinte de la palette choisie remplace celle de la rareté ; la forme dit déjà le rang.
	local color = RarityFrame.color(rarity)
	if shape == "simple" then
		if host:FindFirstChildOfClass("UIStroke") == nil then
			stroke(host, color, 1).Transparency = 0.45
		end
	elseif shape == "double" then
		stroke(host, color, 2.5)
		inner(host, 5, color, 1, r)
	elseif shape == "gemmes" then
		stroke(host, color, 2.5)
		inner(host, 5, color, 1, r)
		for _, anchor in CORNERS do
			gem(host, anchor, color, 9)
		end
	else
		-- Le contour est blanc : c'est le dégradé d'or vivant qui le teinte.
		LivingGold.apply(stroke(host, Theme.colors.select, 4))
		inner(host, 6, Theme.gold.core, 1.5, r)
		local side = math.max(host.Size.X.Offset, 32)
		local crack = Fissure.build(
			side * 0.62,
			-2,
			side + 1,
			side * 0.46,
			{ seed = 7, steps = 5, spread = 0.12, width = 2.5, branches = 2 }
		)
		LivingGold.crack(host, crack, Theme.gold.core, host.ZIndex + 5)
	end
end

-- Couleur d'une rareté sur ivoire (teinte de la palette daltonienne si le joueur en a choisi une).
function RarityFrame.color(rarity: string): Color3
	return paletteColor(rarity) or Theme.colors.rarity[rarity] or Theme.colors.rarity.commun
end

-- Luminance relative WCAG d'une couleur.
local function luminance(color: Color3): number
	local function channel(value: number): number
		return if value <= 0.03928 then value / 12.92 else ((value + 0.055) / 1.055) ^ 2.4
	end
	return 0.2126 * channel(color.R) + 0.7152 * channel(color.G) + 0.0722 * channel(color.B)
end

local function contrast(a: Color3, b: Color3): number
	local la, lb = luminance(a), luminance(b)
	return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05)
end

local textColors: { [string]: Color3? } = {}

-- Couleur de rareté pour un TEXTE sur papier : la teinte de Theme.colors.rarity, assombrie jusqu'à un contraste
-- de 4,5 : 1 sur `background` (le papier par défaut). Le légendaire orangé de Theme (2,6 : 1) devient ainsi lisible.
-- Pour un contour, une bande ou une pastille, utiliser RarityFrame.color (même famille de teintes, plus vive).
function RarityFrame.textColor(rarity: string, background: Color3?): Color3
	local back = background or Theme.colors.panel
	local key = `{rarity}:{back:ToHex()}:{colorblindMode()}`
	local cached = textColors[key]
	if cached ~= nil then
		return cached
	end
	local base = paletteColor(rarity) or Theme.colors.rarity[rarity] or Theme.colors.rarity.commun
	local amount = 0
	local color = base
	while contrast(color, back) < TEXT_CONTRAST and amount < DARKEN_MAX do
		amount += DARKEN_STEP
		color = base:Lerp(Theme.night.shade, amount)
	end
	textColors[key] = color
	return color
end

-- Bande verticale de rareté au bord d'une ligne ou d'une carte. Le RANG se lit sans la couleur : la bande est
-- découpée en autant de segments que le rang (commun 1, rare 2, épique 3, légendaire 4).
function RarityFrame.band(host: GuiObject, rarity: string, inset: number?): Frame
	local gap = inset or 6
	local rank = RarityMark.rank(rarity)
	local band = Instance.new("Frame")
	band.Name = "RarityBand"
	band:SetAttribute("Rank", rank)
	band.BackgroundTransparency = 1
	band.BorderSizePixel = 0
	band.Position = UDim2.fromOffset(gap, gap)
	band.Size = UDim2.new(0, BAND_WIDTH, 1, -gap * 2)
	band.Parent = host
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Vertical
	layout.Padding = UDim.new(0, BAND_SEGMENT_GAP)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = band
	local color = RarityFrame.color(rarity)
	for index = 1, rank do
		local segment = Instance.new("Frame")
		segment.Name = `Segment{index}`
		segment.LayoutOrder = index
		segment.BackgroundColor3 = color
		segment.BorderSizePixel = 0
		segment.Size = UDim2.new(1, 0, 1 / rank, -BAND_SEGMENT_GAP * (rank - 1) / rank)
		segment.Parent = band
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 3)
		corner.Parent = segment
	end
	return band
end

return RarityFrame
