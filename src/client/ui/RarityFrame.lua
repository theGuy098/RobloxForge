--!strict
-- Contour de rareté posé sur une icône : rien pour le commun ; bleu pour le rare ; violet orné
-- (dégradé, gemmes aux coins) pour l'épique ; doré texturé et double bordure pour le légendaire.
-- Les contours sont statiques (aucune animation).

local ItemLore = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").data.ItemLore)

local RarityFrame = {}

local function rgb(t: { number }): Color3
	return Color3.fromRGB(t[1], t[2], t[3])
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
	local def = ItemLore.rarities[rarity] or ItemLore.rarities.commun
	return rgb(def.color)
end

return RarityFrame
