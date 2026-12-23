--!strict
-- Contour de rareté posé sur une icône. La forme suffit à le reconnaître, sans la couleur (joueurs daltoniens) :
--   commun : un trait fin ; rare : deux traits ; épique : un losange à chaque coin ;
--   légendaire : or vivant, et une fêlure qui traverse un coin.

local Fissure = require(script.Parent.Fissure)
local LivingGold = require(script.Parent.LivingGold)
local Theme = require(script.Parent.Theme)

local RarityFrame = {}

local CORNERS = { Vector2.new(0, 0), Vector2.new(1, 0), Vector2.new(0, 1), Vector2.new(1, 1) }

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
	local color = Theme.colors.rarity[rarity] or Theme.colors.rarity.commun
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

-- Couleur d'une rareté sur ivoire.
function RarityFrame.color(rarity: string): Color3
	return Theme.colors.rarity[rarity] or Theme.colors.rarity.commun
end

return RarityFrame
