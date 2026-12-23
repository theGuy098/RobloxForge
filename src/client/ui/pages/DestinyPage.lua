--!strict
-- Panneau du destin : roue de spécialisations (anneau intérieur = équipement, extérieur = activités).
-- Chaque branche montre son niveau et son bonus ; toucher une branche en affiche le détail.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Strings = require(Shared.data.Strings)
local DestinyData = require(Shared.data.DestinyData)
local State = require(script.Parent.Parent.Parent.controllers.State)
local PageManager = require(script.Parent.Parent.PageManager)
local Theme = require(script.Parent.Parent.Theme)

local DestinyPage = {}

-- Noms de branche et libellés de bonus : clés « ui_destin_nom_<branche> » et « ui_destin_bonus_<bonus> ».
local function branchName(id: string): string
	local key = "ui_destin_nom_" .. id
	return if Strings.has(key) then Strings.get(key) else id
end

local function bonusName(kind: string): string
	return Strings.get("ui_destin_bonus_" .. kind)
end
local COLORS: { [string]: Color3 } = {
	degats = Color3.fromRGB(196, 84, 56),
	defense = Color3.fromRGB(70, 120, 176),
	xp = Color3.fromRGB(96, 150, 84),
	ecus = Color3.fromRGB(206, 166, 64),
}

local selected = "chasse"
local RADIUS = { 118, 205, 292 }
local SIZE = 700

-- Au doigt, la roue (700 px) est remplacée par une liste de cartes groupées par anneau : une roue plus large
-- que la page obligeait à la faire défiler dans la page qui défile (deux défilements imbriqués, où le doigt
-- reste piégé dans la roue). La liste n'a qu'un seul défilement, celui de la page.
local TOUCH = PageManager.touch

-- Sections de la liste tactile, dans l'ordre d'affichage : anneau de la roue et clé du titre.
local SECTIONS = {
	{ ring = 2, titleKey = "ui_destin_section_activites" },
	{ ring = 1, titleKey = "ui_destin_section_equipement" },
	{ ring = 3, titleKey = "ui_destin_section_armes" },
}

local CARD_MIN_HEIGHT = 56 -- px : cible tactile (44) plus marges
local CARD_PADDING = 8 -- px
local CARD_BAND = 6 -- px : bande de la couleur du bonus, à gauche de la carte
local BAR_HEIGHT = 8 -- px
local LEVEL_WIDTH = 120 -- px : « Niv. 10 / 10 » en 16 px

local function percent(value: number): string
	return string.format("%.1f %%", value * 100)
end

local function trackById(id: string): DestinyData.Track?
	for _, candidate in DestinyData.tracks do
		if candidate.id == id then
			return candidate
		end
	end
	return nil
end

-- Texte de détail d'une branche (même texte sur la roue et dans la liste).
local function detailText(destiny: any, id: string): string?
	local info = destiny.branches[id]
	local track = trackById(id)
	if info == nil or track == nil then
		return nil
	end
	return string.format(
		Strings.get("ui_destin_detail"),
		branchName(id),
		info.level,
		DestinyData.maxLevel,
		percent(track.perLevel),
		bonusName(track.bonus)
			.. (if track.category then Strings.get("ui_destin_bonus_arme_suffixe") else ""),
		percent(info.level * track.perLevel),
		if info.need > 0
			then Strings.get("ui_destin_xp_branche", info.xp, info.need)
			else Strings.get("ui_destin_niveau_max")
	)
end

-- Carte d'une branche (liste tactile) : nom, niveau, barre d'XP ; la branche choisie montre son détail.
local function branchCard(parent: Instance, destiny: any, track: DestinyData.Track, order: number)
	local info = destiny.branches[track.id]
	local chosen = track.id == selected
	local card = Instance.new("TextButton")
	card.Text = ""
	card.AutoButtonColor = false
	card.BackgroundColor3 = if chosen then Theme.colors.panelAlt else Theme.colors.cream
	card.BorderSizePixel = 0
	card.Size = UDim2.new(1, 0, 0, CARD_MIN_HEIGHT)
	card.AutomaticSize = Enum.AutomaticSize.Y
	card.LayoutOrder = order
	card.Parent = parent
	Theme.corner(card, 8)
	Theme.stroke(
		card,
		if chosen then COLORS[track.bonus] else Theme.colors.stroke,
		if chosen then 3 else 1
	)
	local band =
		Theme.frame(card, COLORS[track.bonus], UDim2.new(0, CARD_BAND, 1, -CARD_PADDING * 2))
	band.Position = UDim2.fromOffset(CARD_PADDING, CARD_PADDING)
	Theme.corner(band, 3)
	-- Le contenu est dans un cadre à part : la bande de couleur reste hors de la liste verticale.
	local inner = Theme.frame(card, Theme.colors.panel, UDim2.fromScale(1, 0))
	inner.BackgroundTransparency = 1
	inner.AutomaticSize = Enum.AutomaticSize.Y
	local padding = Instance.new("UIPadding")
	padding.PaddingTop = UDim.new(0, CARD_PADDING)
	padding.PaddingBottom = UDim.new(0, CARD_PADDING)
	padding.PaddingLeft = UDim.new(0, CARD_PADDING * 2 + CARD_BAND)
	padding.PaddingRight = UDim.new(0, CARD_PADDING)
	padding.Parent = inner
	Theme.listLayout(inner, 4)

	local row = Theme.frame(inner, Theme.colors.panel, UDim2.new(1, 0, 0, 26))
	row.BackgroundTransparency = 1
	row.LayoutOrder = 1
	local name = Theme.label(row, branchName(track.id), 17, Theme.colors.text)
	name.Size = UDim2.new(1, -LEVEL_WIDTH, 1, 0)
	name.AutomaticSize = Enum.AutomaticSize.None
	name.TextYAlignment = Enum.TextYAlignment.Center
	name.TextTruncate = Enum.TextTruncate.AtEnd
	local level = Theme.label(
		row,
		Strings.get("ui_destin_niv", info.level, DestinyData.maxLevel),
		16,
		Theme.colors.text
	)
	level.AnchorPoint = Vector2.new(1, 0)
	level.Position = UDim2.fromScale(1, 0)
	level.Size = UDim2.new(0, LEVEL_WIDTH, 1, 0)
	level.AutomaticSize = Enum.AutomaticSize.None
	level.TextXAlignment = Enum.TextXAlignment.Right
	level.TextYAlignment = Enum.TextYAlignment.Center

	local bar, setBar = Theme.bar(inner, COLORS[track.bonus], BAR_HEIGHT)
	bar.LayoutOrder = 2
	setBar(if info.need > 0 then info.xp / info.need else 1)

	if chosen then
		local text = detailText(destiny, track.id)
		if text ~= nil then
			local detail = Theme.label(inner, text, 16, Theme.colors.text)
			detail.LayoutOrder = 3
		end
	end
	card.Activated:Connect(function()
		selected = track.id
		PageManager.refresh()
	end)
end

local function buildList(content: ScrollingFrame, destiny: any, firstOrder: number)
	local order = firstOrder
	for _, section in SECTIONS do
		local title = Theme.label(content, Strings.get(section.titleKey), 18, Theme.colors.text)
		title.Font = Theme.fonts.title
		order += 1
		title.LayoutOrder = order
		for _, track in DestinyData.tracks do
			if track.ring == section.ring and destiny.branches[track.id] ~= nil then
				order += 1
				branchCard(content, destiny, track, order)
			end
		end
	end
end

local function buildWheel(content: ScrollingFrame, destiny: any, order: number)
	-- Sur un petit écran d'ordinateur, la roue est réduite plutôt que coupée.
	local factor = math.min(1, PageManager.contentWidth() / SIZE)
	local holder = Instance.new("Frame")
	holder.BackgroundTransparency = 1
	holder.Size = UDim2.fromOffset(SIZE * factor, SIZE * factor)
	holder.LayoutOrder = order
	holder.Parent = content
	local wheel = Instance.new("Frame")
	wheel.BackgroundTransparency = 1
	wheel.Size = UDim2.fromOffset(SIZE, SIZE)
	wheel.Parent = holder
	local scale = Instance.new("UIScale")
	scale.Scale = factor
	scale.Parent = wheel
	local center = SIZE / 2

	-- Anneaux de fond et rayons.
	for _, radius in RADIUS do
		local ring = Instance.new("Frame")
		ring.AnchorPoint = Vector2.new(0.5, 0.5)
		ring.Position = UDim2.fromOffset(center, center)
		ring.Size = UDim2.fromOffset(radius * 2, radius * 2)
		ring.BackgroundTransparency = 1
		ring.Parent = wheel
		Theme.corner(ring, radius)
		Theme.stroke(ring, Theme.colors.muted, 1.5)
	end
	for _, track in DestinyData.tracks do
		local rad = math.rad(track.angle)
		local radius = RADIUS[track.ring]
		local spoke = Instance.new("Frame")
		spoke.AnchorPoint = Vector2.new(0.5, 0.5)
		spoke.BackgroundColor3 = Theme.colors.muted
		spoke.BackgroundTransparency = 0.5
		spoke.BorderSizePixel = 0
		spoke.Size = UDim2.fromOffset(2, radius)
		spoke.Position = UDim2.fromOffset(
			center + math.sin(rad) * radius / 2,
			center - math.cos(rad) * radius / 2
		)
		spoke.Rotation = track.angle
		spoke.Parent = wheel
	end

	local detail = Theme.label(content, "", 17, Theme.colors.text)
	detail.LayoutOrder = order + 1
	local function describe()
		detail.Text = detailText(destiny, selected) or ""
	end

	for _, track in DestinyData.tracks do
		local info = destiny.branches[track.id]
		local rad = math.rad(track.angle)
		local radius = RADIUS[track.ring]
		local node = Theme.button(
			wheel,
			`{branchName(track.id)}\n{info.level}`,
			COLORS[track.bonus],
			UDim2.fromOffset(86, 62)
		)
		node.AnchorPoint = Vector2.new(0.5, 0.5)
		node.Position =
			UDim2.fromOffset(center + math.sin(rad) * radius, center - math.cos(rad) * radius)
		node.TextSize = 15
		node.TextWrapped = true
		node.Activated:Connect(function()
			selected = track.id
			describe()
		end)
	end

	local core = Theme.label(wheel, Strings.get("ui_destin_centre"), 22, Theme.colors.text)
	core.Font = Theme.fonts.title
	core.AnchorPoint = Vector2.new(0.5, 0.5)
	core.Position = UDim2.fromOffset(center, center)
	core.Size = UDim2.fromOffset(80, 30)
	core.TextXAlignment = Enum.TextXAlignment.Center
	describe()
end

function DestinyPage.build(content: ScrollingFrame)
	local destiny = State.destiny
	local intro = Theme.label(content, Strings.get("ui_destin_intro"), 15, Theme.colors.text)
	intro.LayoutOrder = 1
	if destiny == nil then
		PageManager.stateCard(
			content,
			"loading",
			Strings.get("ui_etat_chargement"),
			Strings.get("ui_destin_chargement_indice"),
			2
		)
		return
	end

	-- Bonus actuels en tête sur tactile (le plus utile), en bas sur ordinateur sous la roue.
	local totals = {}
	for _, kind in DestinyData.bonusKinds do
		table.insert(totals, `+{percent(destiny.bonuses[kind])} {bonusName(kind)}`)
	end
	local summary = Theme.frame(content, Theme.colors.panelAlt, UDim2.fromScale(1, 0))
	summary.AutomaticSize = Enum.AutomaticSize.Y
	summary.LayoutOrder = if TOUCH then 2 else 4
	Theme.corner(summary, 8)
	Theme.padding(summary, 10)
	Theme.label(
		summary,
		Strings.get("ui_destin_bonus_actuels", table.concat(totals, "  ·  ")),
		16,
		Theme.colors.text
	)

	if TOUCH then
		buildList(content, destiny, 2)
	else
		buildWheel(content, destiny, 2)
	end
end

function DestinyPage.refresh()
	PageManager.refresh()
end

return DestinyPage
