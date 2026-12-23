--!strict
-- Style commun de l'interface : livre d'ivoire, bois et encre, filets d'or mat (plan directeur, §20.2).
-- Les couleurs viennent de Palette.lua (triplets testés) ; aucune page n'écrit une couleur en chiffres.
--   Theme.colors : ce qui se lit sur ivoire (pages, cartes, boutons) ;
--   Theme.night  : ce qui se pose sur le monde ou sur un voile sombre (barres, bandeaux, menu en rond) ;
--   Theme.gold   : or vivant, réservé à la marque, à la voix, aux secrets et aux légendaires.
-- Les textes viennent de Strings. Les noms des fonctions ne changent pas.

local Palette = require(script.Parent.Palette)

local Theme = {}

-- Triplet RVB (données) vers Color3.
function Theme.rgb(triplet: { number }): Color3
	return Color3.fromRGB(triplet[1], triplet[2], triplet[3])
end
local rgb = Theme.rgb

local function group(source: { [string]: { number } }): { [string]: Color3 }
	local result: { [string]: Color3 } = {}
	for name, triplet in source do
		result[name] = rgb(triplet)
	end
	return result
end

local function rarityColors(face: string): { [string]: Color3 }
	local result: { [string]: Color3 } = {}
	for id, entry in Palette.rarity do
		result[id] = rgb((entry :: any)[face])
	end
	-- Les classes disent « commune », les objets « commun ».
	result.commune = result.commun
	return result
end

local day, night = Palette.day, Palette.night
local rarityDay, rarityNight = rarityColors("day"), rarityColors("night")

Theme.colors = {
	backdrop = rgb(night.paper), -- voile derrière une page
	panel = rgb(day.paper),
	panelAlt = rgb(day.paperDeep),
	stroke = rgb(day.wood),
	trim = rgb(day.trim), -- filet d'or mat, jamais du texte
	text = rgb(day.ink),
	cream = rgb(day.onDark), -- texte sur bois ou sur une couleur d'usage
	muted = rgb(day.inkSoft),
	accent = rgb(day.wood),
	accentDeep = rgb(day.woodDeep),
	good = rgb(day.good),
	bad = rgb(day.bad),
	warn = rgb(day.warn),
	select = rgb(day.select),
	rarity = rarityDay,
	rarityItem = rarityDay,
}

Theme.night = {
	panel = rgb(night.paper),
	panelAlt = rgb(night.paperDeep),
	stroke = rgb(night.trim),
	trim = rgb(night.trim),
	text = rgb(night.ink),
	muted = rgb(night.inkSoft),
	accent = rgb(night.wood),
	accentDeep = rgb(night.woodDeep),
	good = rgb(night.good),
	bad = rgb(night.bad),
	warn = rgb(night.warn),
	select = rgb(night.select),
	shade = rgb(night.shade),
	rarity = rarityNight,
}

Theme.gold = group(Palette.gold)
Theme.gauge = group(Palette.gauge)
Theme.destiny = group(Palette.destiny)
Theme.armorSkill = group(Palette.armorSkill)
Theme.map = group(Palette.map)
Theme.showcase = group(Palette.showcase)
Theme.diagnostic = group(Palette.diagnostic)
Theme.family = group(Palette.family)
Theme.object = group(Palette.object)
Theme.parry = rgb(Palette.parry)
Theme.titleScreen = {
	cream = rgb(Palette.title.cream),
	ember = rgb(Palette.title.ember),
	grey = rgb(Palette.title.grey),
	shadow = rgb(Palette.title.shadow),
	veil = rgb(Palette.title.veil),
	gradient = {
		rgb(Palette.title.gradient[1]),
		rgb(Palette.title.gradient[2]),
		rgb(Palette.title.gradient[3]),
	},
}

-- Texte lisible sur un fond donné : crème sur une couleur sombre, encre sur une couleur claire.
function Theme.textOn(background: Color3): Color3
	local triplet = { background.R * 255, background.G * 255, background.B * 255 }
	local light = Palette.contrast(day.onDark, triplet)
	local dark = Palette.contrast(day.ink, triplet)
	return if light >= dark then Theme.colors.cream else Theme.colors.text
end

-- Forme du cadre d'une rareté (voir Palette.rarity) : reconnaissable sans la couleur.
function Theme.rarityShape(rarity: string): string
	local entry = Palette.rarity[rarity]
	return if entry then entry.shape else "simple"
end

Theme.fonts = {
	title = Enum.Font.Fondamento,
	body = Enum.Font.SourceSansSemibold,
	light = Enum.Font.Fondamento,
}

-- Taille minimale d'une zone tactile (pixels).
Theme.touchSize = 44
-- Écart minimal entre deux cibles voisines (pixels) : en dessous, le doigt se trompe.
Theme.gap = 8

function Theme.corner(parent: Instance, radius: number?)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius or 8)
	corner.Parent = parent
end

function Theme.stroke(parent: Instance, color: Color3?, thickness: number?)
	local stroke = Instance.new("UIStroke")
	stroke.Color = color or Theme.colors.stroke
	stroke.Thickness = thickness or 2
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = parent
end

-- Carte d'ivoire avec bordure de bois.
function Theme.parchment(parent: Instance, size: UDim2?): Frame
	local frame = Theme.frame(parent, Theme.colors.panel, size)
	Theme.corner(frame, 10)
	Theme.stroke(frame, Theme.colors.stroke, 3)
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
	frame.BackgroundColor3 = color or Theme.colors.panel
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
	label.TextColor3 = color or Theme.colors.text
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

-- Bouton en bois ; le texte est crème ou encre selon le fond. Survol : un ton plus clair.
function Theme.button(parent: Instance, caption: string, color: Color3?, size: UDim2?): TextButton
	local base = color or Theme.colors.accent
	local button = Instance.new("TextButton")
	button.Text = caption
	button.Font = Theme.fonts.title
	button.TextSize = 17
	button.TextColor3 = Theme.textOn(base)
	button.BackgroundColor3 = base
	button.AutoButtonColor = false
	button.Size = size or UDim2.new(1, 0, 0, 38)
	button.Parent = parent
	Theme.corner(button, 6)
	Theme.stroke(button, Theme.colors.accentDeep, 1.5)
	button.MouseEnter:Connect(function()
		button.BackgroundColor3 = base:Lerp(Theme.colors.select, 0.08)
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
	local back = Theme.frame(parent, Theme.colors.panelAlt, UDim2.new(1, 0, 0, height))
	Theme.corner(back, height / 2)
	Theme.stroke(back, Theme.colors.stroke, 1)
	local fill = Theme.frame(back, color, UDim2.fromScale(0, 1))
	Theme.corner(fill, height / 2)
	return back,
		function(ratio: number)
			fill.Size = UDim2.fromScale(math.clamp(ratio, 0, 1), 1)
		end
end

return Theme
