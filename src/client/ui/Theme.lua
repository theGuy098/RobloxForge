--!strict
-- Style commun de l'interface : le livre d'ivoire (plan directeur §20). Page claire, encre, filets d'or mat.
-- Les couleurs viennent de shared/logic/UiPalette, sous des noms d'usage : aucune page n'en écrit en direct
-- (tests/UiPalette.spec.lua le contrôle). Les textes viennent de Strings. Les noms des fonctions ne changent pas.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UiPalette = require(ReplicatedStorage:WaitForChild("Shared").logic.UiPalette)

local Theme = {}

-- Convertit un triplet RVB 0-255 (données partagées) en couleur.
function Theme.rgb(value: { number }): Color3
	return Color3.fromRGB(value[1], value[2], value[3])
end

local rgb = Theme.rgb

local PAPER = rgb(UiPalette.paper)
local PAPER_SHADE = rgb(UiPalette.paperShade)
local INK = rgb(UiPalette.day.text)
local SOFT = rgb(UiPalette.day.soft)
local CREAM = rgb(UiPalette.dark.text)
local FILET = rgb(UiPalette.filet)

local function rarityTable(source: { [string]: { number } }): { [string]: Color3 }
	local out: { [string]: Color3 } = {}
	for id, value in source do
		out[id] = rgb(value)
	end
	-- Les classes disent « commune », les objets « commun ».
	out.commune = out.commun
	return out
end

Theme.colors = {
	backdrop = rgb(UiPalette.night),
	-- Fonds clairs : la page, puis les cartes et en-têtes, puis les champs et la carte choisie.
	panel = PAPER,
	panelAlt = PAPER_SHADE,
	panelLight = rgb(UiPalette.paperLight),
	-- Fond sombre posé sur la scène (bandeaux, écran de jeu).
	night = rgb(UiPalette.night),
	-- Filets et bordures : or mat, du décor, jamais du texte.
	stroke = FILET,
	-- Fêlure, marques, voix, secrets, légendaires. Rien d'autre.
	goldAlive = rgb(UiPalette.goldAlive),
	text = INK,
	muted = SOFT,
	-- Textes sur fond sombre.
	cream = CREAM,
	creamSoft = rgb(UiPalette.dark.soft),
	goodNight = rgb(UiPalette.dark.good),
	badNight = rgb(UiPalette.dark.bad),
	-- Boutons courants.
	accent = SOFT,
	good = rgb(UiPalette.day.good),
	bad = rgb(UiPalette.day.bad),
	warn = rgb(UiPalette.day.warn),
	life = rgb(UiPalette.life),
	energy = rgb(UiPalette.energy),
	-- Raretés : sur ivoire (`rarity`), sur la nuit (`rarityNight`).
	rarity = rarityTable(UiPalette.rarityDay),
	rarityItem = rarityTable(UiPalette.rarityDay),
	rarityNight = rarityTable(UiPalette.rarityNight),
}

Theme.fonts = {
	title = Enum.Font.Fondamento,
	body = Enum.Font.SourceSansSemibold,
	light = Enum.Font.Fondamento,
}

-- Taille minimale d'une zone tactile (pixels).
Theme.touchSize = 44

local BLACK = rgb({ 0, 0, 0 })
local WHITE = rgb({ 255, 255, 255 })

-- Lumière des aperçus 3D dans les pages (fenêtres de rendu).
Theme.scene = { ambient = rgb({ 170, 165, 160 }), light = WHITE }

function Theme.darken(color: Color3, amount: number): Color3
	return color:Lerp(BLACK, amount)
end

function Theme.lighten(color: Color3, amount: number): Color3
	return color:Lerp(WHITE, amount)
end

local function triplet(color: Color3): { number }
	return { color.R * 255, color.G * 255, color.B * 255 }
end

-- Rapport de contraste WCAG entre deux couleurs.
function Theme.contrast(a: Color3, b: Color3): number
	return UiPalette.contrast(triplet(a), triplet(b))
end

-- Encre ou crème, selon le fond : un bouton clair ne garde pas un texte crème illisible.
function Theme.textOn(background: Color3): Color3
	return rgb(UiPalette.textOn(triplet(background)))
end

function Theme.corner(parent: Instance, radius: number?)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius or 8)
	corner.Parent = parent
end

function Theme.stroke(parent: Instance, color: Color3?, thickness: number?)
	local stroke = Instance.new("UIStroke")
	stroke.Color = color or FILET
	stroke.Thickness = thickness or 1.5
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = parent
end

-- Page d'ivoire bordée d'un filet d'or mat.
function Theme.parchment(parent: Instance, size: UDim2?): Frame
	local frame = Theme.frame(parent, PAPER, size)
	Theme.corner(frame, 10)
	Theme.stroke(frame, FILET, 2)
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
	frame.BackgroundColor3 = color or PAPER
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

-- Bouton plein, sans or : le texte prend l'encre ou la crème selon le fond. Survol plus clair.
function Theme.button(parent: Instance, caption: string, color: Color3?, size: UDim2?): TextButton
	local base = color or SOFT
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
	Theme.stroke(button, Theme.darken(base, 0.22), 1)
	button.MouseEnter:Connect(function()
		button.BackgroundColor3 = Theme.lighten(base, 0.12)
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
	local back = Theme.frame(parent, Theme.darken(PAPER_SHADE, 0.1), UDim2.new(1, 0, 0, height))
	Theme.corner(back, height / 2)
	local fill = Theme.frame(back, color, UDim2.fromScale(0, 1))
	Theme.corner(fill, height / 2)
	return back,
		function(ratio: number)
			fill.Size = UDim2.fromScale(math.clamp(ratio, 0, 1), 1)
		end
end

return Theme
