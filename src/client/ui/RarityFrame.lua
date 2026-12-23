--!strict
-- Contour de rareté posé sur une icône. Chaque rang a sa FORME (RarityMark.shape), pour se reconnaître sans
-- la couleur : commun, un filet ; rare, deux filets ; épique, deux filets et un losange à chaque coin ;
-- légendaire, bord plein d'or vivant, deux filets, losanges aux coins et au milieu des côtés.
-- Contours fixes, sans animation. Les couleurs viennent de Theme (ou de la palette daltonienne choisie).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local RarityMark = require(Shared.logic.RarityMark)
local Theme = require(script.Parent.Theme)

local RarityFrame = {}

-- Contraste minimal d'un texte normal (WCAG AA) et pas d'assombrissement pour y arriver.
local TEXT_CONTRAST = 4.5
local DARKEN_STEP = 0.05
local DARKEN_MAX = 0.8

local ACCESS_ATTRIBUTE = "Acces_colorblind" -- posé sur le joueur par les réglages
local BAND_WIDTH = 6 -- px
local BAND_SEGMENT_GAP = 2 -- px entre deux segments de la bande de rang
local LINE_GAP = 4 -- px entre deux filets
local GEM_SIZE = 8 -- px

local CORNERS = { Vector2.new(0, 0), Vector2.new(1, 0), Vector2.new(0, 1), Vector2.new(1, 1) }
local MIDDLES =
	{ Vector2.new(0.5, 0), Vector2.new(0.5, 1), Vector2.new(0, 0.5), Vector2.new(1, 0.5) }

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
	return if entry then Theme.rgb(entry) else nil
end

-- Filet décalé de `inset` pixels vers l'intérieur de l'icône.
local function line(
	host: GuiObject,
	inset: number,
	color: Color3,
	thickness: number,
	radius: number
)
	local frame = Instance.new("Frame")
	frame.Name = "RarityLine"
	frame.BackgroundTransparency = 1
	frame.BorderSizePixel = 0
	frame.Position = UDim2.fromOffset(inset, inset)
	frame.Size = UDim2.new(1, -inset * 2, 1, -inset * 2)
	frame.ZIndex = host.ZIndex + 3
	frame.Parent = host
	Theme.corner(frame, math.max(2, radius - inset))
	Theme.stroke(frame, color, thickness)
end

-- Losange posé sur un coin ou au milieu d'un côté.
local function gem(host: GuiObject, anchor: Vector2, color: Color3, size: number)
	local mark = Theme.frame(host, color, UDim2.fromOffset(size, size))
	mark.Name = "RarityGem"
	mark.AnchorPoint = Vector2.new(0.5, 0.5)
	mark.Position = UDim2.fromScale(anchor.X, anchor.Y)
	mark.Rotation = 45
	mark.ZIndex = host.ZIndex + 5
	Theme.stroke(mark, Theme.colors.panelLight, 1)
end

-- Pose le contour de `rarity` autour de `host` (qui garde sa taille).
function RarityFrame.apply(host: GuiObject, rarity: string, radius: number?)
	local corner = radius or 8
	local shape = RarityMark.shape(rarity)
	local color = RarityFrame.color(rarity)
	line(host, 0, color, shape.thickness, corner)
	for index = 2, shape.lines do
		line(host, (index - 1) * LINE_GAP, color, 1, corner)
	end
	if shape.corners then
		for _, anchor in CORNERS do
			gem(host, anchor, color, GEM_SIZE)
		end
	end
	if shape.middles then
		for _, anchor in MIDDLES do
			gem(host, anchor, color, GEM_SIZE - 2)
		end
	end
end

-- Teinte d'un contour, d'une bande ou d'une pastille. Le légendaire est le seul à porter l'or vivant.
function RarityFrame.color(rarity: string): Color3
	local palette = paletteColor(rarity)
	if palette ~= nil then
		return palette
	end
	if rarity == "legendaire" then
		return Theme.colors.goldAlive
	end
	return Theme.colors.rarity[rarity] or Theme.colors.rarity.commun
end

local textColors: { [string]: Color3? } = {}

-- Couleur de rareté pour un TEXTE sur papier. Le légendaire s'écrit à l'encre (sur ivoire, l'or ne se lit
-- pas) : la bande ou le contour d'or vivant à côté dit le rang. En palette daltonienne, la teinte est
-- assombrie jusqu'à 4,5 : 1.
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
	while Theme.contrast(color, back) < TEXT_CONTRAST and amount < DARKEN_MAX do
		amount += DARKEN_STEP
		color = Theme.darken(base, amount)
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
	local layout = Theme.listLayout(band, BAND_SEGMENT_GAP)
	layout.FillDirection = Enum.FillDirection.Vertical
	local color = RarityFrame.color(rarity)
	for index = 1, rank do
		local segment = Theme.frame(
			band,
			color,
			UDim2.new(1, 0, 1 / rank, -BAND_SEGMENT_GAP * (rank - 1) / rank)
		)
		segment.Name = `Segment{index}`
		segment.LayoutOrder = index
		Theme.corner(segment, 3)
	end
	return band
end

return RarityFrame
