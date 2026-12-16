--!strict
-- Style commun de l'interface : parchemin, cuir et encre, comme la boîte de dialogue du premier slime.
-- Les textes viennent de Strings. Les noms des fonctions ne changent pas.

local Theme = {}

local PARCHMENT = Color3.fromRGB(233, 220, 190)
local PARCHMENT_DARK = Color3.fromRGB(218, 201, 166)
local LEATHER = Color3.fromRGB(110, 72, 44)
local INK = Color3.fromRGB(38, 26, 16)
local CREAM = Color3.fromRGB(245, 240, 225)

Theme.colors = {
	backdrop = Color3.fromRGB(20, 14, 10),
	panel = PARCHMENT,
	panelAlt = PARCHMENT_DARK,
	stroke = LEATHER,
	text = INK,
	cream = CREAM,
	muted = Color3.fromRGB(128, 102, 78),
	accent = LEATHER,
	good = Color3.fromRGB(88, 128, 70),
	bad = Color3.fromRGB(160, 62, 48),
	warn = Color3.fromRGB(190, 128, 52),
	rarity = {
		commun = Color3.fromRGB(110, 98, 84),
		commune = Color3.fromRGB(110, 98, 84),
		rare = Color3.fromRGB(44, 98, 168),
		epique = Color3.fromRGB(124, 62, 168),
		legendaire = Color3.fromRGB(196, 116, 32),
	} :: { [string]: Color3 },
	rarityItem = {
		commun = Color3.fromRGB(110, 98, 84),
		rare = Color3.fromRGB(44, 98, 168),
		epique = Color3.fromRGB(124, 62, 168),
		legendaire = Color3.fromRGB(196, 116, 32),
	} :: { [string]: Color3 },
}

Theme.fonts = {
	title = Enum.Font.Fondamento,
	body = Enum.Font.SourceSansSemibold,
	light = Enum.Font.Fondamento,
}

-- Taille minimale d'une zone tactile (pixels).
Theme.touchSize = 44

function Theme.corner(parent: Instance, radius: number?)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius or 8)
	corner.Parent = parent
end

function Theme.stroke(parent: Instance, color: Color3?, thickness: number?)
	local stroke = Instance.new("UIStroke")
	stroke.Color = color or LEATHER
	stroke.Thickness = thickness or 2
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = parent
end

-- Carte en parchemin avec bordure de cuir (même style que la boîte de dialogue du slime).
function Theme.parchment(parent: Instance, size: UDim2?): Frame
	local frame = Theme.frame(parent, PARCHMENT, size)
	Theme.corner(frame, 10)
	Theme.stroke(frame, LEATHER, 3)
	return frame
end

function Theme.padding(parent: Instance, amount: number)
	local padding = Instance.new("UIPadding")
	padding.PaddingTop = UDim.new(0, amount)
	padding.PaddingBottom = UDim.new(0, amount)
	padding.PaddingLeft = UDim.new(0, amount)
	padding.PaddingRight = UDim.new(0, amount)
	padding.Parent = parent
end

function Theme.listLayout(parent: Instance, gap: number, horizontal: boolean?): UIListLayout
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, gap)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	if horizontal then
		layout.FillDirection = Enum.FillDirection.Horizontal
	end
	layout.Parent = parent
	return layout
end

function Theme.frame(parent: Instance, color: Color3?, size: UDim2?): Frame
	local frame = Instance.new("Frame")
	frame.BackgroundColor3 = color or PARCHMENT
	frame.BorderSizePixel = 0
	frame.Size = size or UDim2.fromScale(1, 1)
	frame.Parent = parent
	return frame
end

function Theme.label(parent: Instance, text: string, size: number?, color: Color3?): TextLabel
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Text = text
	label.Font = Theme.fonts.body
	label.TextSize = math.max(size or 18, 15)
	label.TextColor3 = color or INK
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.TextWrapped = true
	label.Size = UDim2.fromScale(1, 0)
	label.AutomaticSize = Enum.AutomaticSize.Y
	label.Parent = parent
	return label
end

function Theme.title(parent: Instance, text: string): TextLabel
	local label = Theme.label(parent, text, 22)
	label.Font = Theme.fonts.title
	return label
end

-- Bouton en cuir, texte crème, bordure sombre ; survol plus clair.
function Theme.button(parent: Instance, caption: string, color: Color3?, size: UDim2?): TextButton
	local base = color or LEATHER
	local button = Instance.new("TextButton")
	button.Text = caption
	button.Font = Theme.fonts.title
	button.TextSize = 17
	button.TextColor3 = CREAM
	button.BackgroundColor3 = base
	button.AutoButtonColor = false
	button.Size = size or UDim2.new(1, 0, 0, 38)
	button.Parent = parent
	Theme.corner(button, 6)
	Theme.stroke(button, INK, 1.5)
	button.MouseEnter:Connect(function()
		button.BackgroundColor3 = base:Lerp(Color3.new(1, 1, 1), 0.15)
	end)
	button.MouseLeave:Connect(function()
		button.BackgroundColor3 = base
	end)
	return button
end

-- Supprime les éléments d'interface d'un conteneur (les mises en page restent).
function Theme.clear(container: Instance)
	for _, child in container:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
end

-- Barre de progression ; renvoie le cadre et une fonction de mise à jour (0 à 1).
function Theme.bar(parent: Instance, color: Color3, height: number): (Frame, (ratio: number) -> ())
	local back = Theme.frame(parent, PARCHMENT_DARK, UDim2.new(1, 0, 0, height))
	Theme.corner(back, height / 2)
	Theme.stroke(back, LEATHER, 1)
	local fill = Theme.frame(back, color, UDim2.fromScale(0, 1))
	Theme.corner(fill, height / 2)
	return back,
		function(ratio: number)
			fill.Size = UDim2.fromScale(math.clamp(ratio, 0, 1), 1)
		end
end

return Theme
