--!strict
-- Contour de rareté posé sur une icône : rien pour le commun ; bleu pour le rare ; violet orné
-- (dégradé, gemmes aux coins) pour l'épique ; doré texturé et double bordure pour le légendaire.
-- Les contours sont statiques (aucune animation).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ItemLore = require(Shared.data.ItemLore)
local RarityMark = require(Shared.logic.RarityMark)
local Theme = require(script.Parent.Theme)

local RarityFrame = {}

-- Contraste minimal d'un texte normal (WCAG AA) et pas d'assombrissement pour y arriver.
local TEXT_CONTRAST = 4.5
local DARKEN_STEP = 0.05
local DARKEN_MAX = 0.8

local ACCESS_ATTRIBUTE = "Acces_colorblind" -- posé sur le joueur par les réglages (SettingsScreen)
local PALETTE_ACCENT_DARKEN = 0.3 -- l'accent d'un contour en palette daltonienne : la teinte assombrie
local BAND_WIDTH = 6 -- px
local BAND_SEGMENT_GAP = 2 -- px entre deux segments de la bande de rang

local function rgb(t: { number }): Color3
	return Color3.fromRGB(t[1], t[2], t[3])
end

-- Mode daltonien choisi dans les réglages (« none » par défaut, ou hors jeu).
local function colorblindMode(): string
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
	return if entry then rgb(entry) else nil
end

local function stroke(host: GuiObject, color: Color3, thickness: number): UIStroke
	local s = Instance.new("UIStroke")
	s.Color = color
	s.Thickness = thickness
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = host
	return s
end

local function gradient(parent: Instance, colors: { Color3 }, rotation: number)
	local g = Instance.new("UIGradient")
	local keys = {}
	for i, color in colors do
		table.insert(keys, ColorSequenceKeypoint.new((i - 1) / (#colors - 1), color))
	end
	g.Color = ColorSequence.new(keys)
	g.Rotation = rotation
	g.Parent = parent
end

-- Cadre intérieur transparent, décalé de `inset` pixels, avec sa propre bordure.
local function inner(
	host: GuiObject,
	inset: number,
	color: Color3,
	thickness: number,
	radius: number
): Frame
	local frame = Instance.new("Frame")
	frame.Name = "RarityInner"
	frame.BackgroundTransparency = 1
	frame.BorderSizePixel = 0
	frame.Position = UDim2.fromOffset(inset, inset)
	frame.Size = UDim2.new(1, -inset * 2, 1, -inset * 2)
	frame.ZIndex = host.ZIndex + 3
	frame.Parent = host
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, math.max(2, radius - inset))
	corner.Parent = frame
	stroke(frame, color, thickness)
	return frame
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
	stroke(g, Color3.fromRGB(40, 28, 16), 1)
end

-- Pose le contour de `rarity` autour de `host` (qui garde sa taille). Sans effet pour le commun.
function RarityFrame.apply(host: GuiObject, rarity: string, radius: number?)
	local r = radius or 8
	local def = ItemLore.rarities[rarity]
	if def == nil or rarity == "commun" then
		return
	end
	local main, accent = rgb(def.color), rgb(def.accent)
	local palette = paletteColor(rarity)
	if palette ~= nil then
		-- Mode daltonien : les teintes de la palette remplacent le bleu, le violet et l'or ; les formes du contour
		-- (bordure simple, double, gemmes, halo) ne changent pas, elles disent déjà le rang.
		main = palette
		accent = palette:Lerp(Color3.new(0, 0, 0), PALETTE_ACCENT_DARKEN)
	end
	if rarity == "rare" then
		local s = stroke(host, main, 3)
		gradient(s, { main, accent, main }, 90)
		inner(host, 4, accent:Lerp(Color3.new(1, 1, 1), 0.25), 1, r)
	elseif rarity == "epique" then
		local s = stroke(host, main, 3.5)
		gradient(s, { accent, main, Color3.fromRGB(235, 160, 255), main, accent }, 45)
		local i = inner(host, 5, main, 1.5, r)
		gradient(
			i:FindFirstChildOfClass("UIStroke") :: UIStroke,
			{ Color3.fromRGB(250, 200, 255), accent },
			135
		)
		for _, anchor in
			{ Vector2.new(0, 0), Vector2.new(1, 0), Vector2.new(0, 1), Vector2.new(1, 1) }
		do
			gem(host, anchor, main, 8)
		end
	else
		-- Légendaire : or texturé (bandes claires et sombres), double bordure, gemmes et filets.
		local s = stroke(host, main, 4)
		gradient(s, {
			accent,
			Color3.fromRGB(255, 240, 160),
			main,
			accent,
			Color3.fromRGB(255, 240, 160),
			main,
			accent,
		}, 45)
		local i1 = inner(host, 5, Color3.fromRGB(255, 232, 140), 1.5, r)
		gradient(i1:FindFirstChildOfClass("UIStroke") :: UIStroke, { main, accent, main }, 90)
		inner(host, 9, accent, 1, r)
		for _, anchor in
			{ Vector2.new(0, 0), Vector2.new(1, 0), Vector2.new(0, 1), Vector2.new(1, 1) }
		do
			gem(host, anchor, Color3.fromRGB(255, 232, 140), 10)
		end
		for _, anchor in
			{ Vector2.new(0.5, 0), Vector2.new(0.5, 1), Vector2.new(0, 0.5), Vector2.new(1, 0.5) }
		do
			gem(host, anchor, accent, 6)
		end
		-- Halo doré autour de l'icône.
		local halo = Instance.new("Frame")
		halo.Name = "RarityHalo"
		halo.BackgroundTransparency = 1
		halo.Size = UDim2.fromScale(1, 1)
		halo.ZIndex = host.ZIndex
		halo.Parent = host
		local hc = Instance.new("UICorner")
		hc.CornerRadius = UDim.new(0, r)
		hc.Parent = halo
		local hs = stroke(halo, Color3.fromRGB(255, 220, 100), 7)
		hs.Transparency = 0.82
	end
end

function RarityFrame.color(rarity: string): Color3
	local palette = paletteColor(rarity)
	if palette ~= nil then
		return palette
	end
	local def = ItemLore.rarities[rarity] or ItemLore.rarities.commun
	return rgb(def.color)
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
		color = base:Lerp(Color3.new(0, 0, 0), amount)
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
