--!strict
-- Modèle de page unique (GUIDE_INTERFACES_ET_JEU §4.3) : aide et argent en haut, liste à gauche, fiche à
-- droite, UNE action en bas à droite avec la raison du blocage et le moyen. Sous 700 px de large, la liste puis
-- la fiche. Ce module ne sait rien des objets : la page lui donne des lignes et une fiche.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local PageListe = require(Shared.logic.PageListe)
local Strings = require(Shared.data.Strings)
local Texts = require(Shared.data.textes.PageUnique)
local PageTexts = require(Shared.data.textes.Pages)
local ItemCompareBadge = require(script.Parent.ItemCompareBadge)
local PageManager = require(script.Parent.PageManager)
local Theme = require(script.Parent.Theme)

local PageListeFiche = {}

export type Row = {
	id: string,
	title: string,
	note: string?, -- une ligne d'état (« Porté », « Niveau 40 requis »...)
	tone: string?, -- "positif" | "negatif" | nil
	filter: string,
	icon: ((parent: Instance, size: number) -> GuiObject)?,
}

export type Action = {
	caption: string,
	blocked: boolean?,
	how: string?, -- le moyen de lever le blocage, ou le refus du serveur
	hold: boolean?, -- appui maintenu : ce qui détruit ou vend
	run: () -> (),
}

export type Fiche = {
	title: string,
	subtitle: string?,
	icon: ((parent: Instance, size: number) -> GuiObject)?,
	verdict: { text: string, tone: string }?,
	changes: { { text: string, tone: string } }?, -- avant et après
	notes: { string }?,
	more: ((parent: Instance) -> ())?,
	-- Petits choix qui règlent l'action (« ×1 » ou « ×5 »), et liens secondaires en bas de fiche.
	choices: { { label: string, selected: boolean, run: () -> () } }?,
	links: { { caption: string, run: () -> () } }?,
	action: Action?,
}

export type Spec = {
	help: string,
	money: string,
	empty: string,
	filters: { { id: string, label: string } }, -- sans « tout », ajouté ici
	-- Sous-pages en ruban (5 au plus) : remplacent le tiroir ; `view.filter` est l'identifiant choisi.
	tabs: { { id: string, label: string } }?,
	rows: { Row },
	fiche: (id: string) -> Fiche?,
	extra: { caption: string, run: () -> () }?, -- bouton en fin de liste (outils d'essai)
}

-- Ce que la page garde d'un dessin à l'autre.
export type View = {
	selected: string?,
	filter: string,
	drawer: boolean,
	more: boolean,
	scroll: number,
}

local ROW_MIN = 52
local ROW_ICON = 40
local FICHE_ICON = 64
local ACTION_HEIGHT = 48
local HOW_HEIGHT = 36
local TOP_HEIGHT = 20
local BACK_WIDTH = 110
local ACTION_WIDTH = 280
local LIST_SHARE = 0.4

-- Texte de la page, même avant que le module soit inscrit dans StringsExtra.
function PageListeFiche.text(key: string, ...: any): string
	if Strings.has(key) then
		return Strings.get(key, ...)
	end
	local english = Strings.getLanguage() == "en"
	local pack: { [string]: string } = if english then Texts.en else Texts.fr
	local extra: { [string]: string } = if english then PageTexts.en else PageTexts.fr
	local template = pack[key] or extra[key]
	if template == nil then
		return key
	end
	return if select("#", ...) == 0 then template else string.format(template, ...)
end

function PageListeFiche.newView(): View
	return { selected = nil, filter = "all", drawer = false, more = false, scroll = 0 }
end

local function toneColor(tone: string?): Color3
	return if tone == "positif"
		then Theme.colors.good
		elseif tone == "negatif" then Theme.colors.bad
		else Theme.colors.text
end

local function holder(parent: Instance, size: UDim2, position: UDim2?): Frame
	local frame = Theme.frame(parent, nil, size)
	frame.BackgroundTransparency = 1
	if position then
		frame.Position = position
	end
	return frame
end

local function scroller(parent: Instance, size: UDim2, position: UDim2): ScrollingFrame
	local scroll = Instance.new("ScrollingFrame")
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.Size = size
	scroll.Position = position
	scroll.CanvasSize = UDim2.new()
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.ScrollingDirection = Enum.ScrollingDirection.Y
	scroll.ScrollBarThickness = 6
	scroll.Parent = parent
	Theme.listLayout(scroll, Theme.gap)
	-- Marge : la barre de défilement et les cadres ne passent sur aucun contenu.
	local padding = Instance.new("UIPadding")
	padding.PaddingLeft = UDim.new(0, 4)
	padding.PaddingRight = UDim.new(0, 10)
	padding.PaddingTop = UDim.new(0, 2)
	padding.PaddingBottom = UDim.new(0, 2)
	padding.Parent = scroll
	return scroll
end

local function line(
	parent: Instance,
	text: string,
	size: number,
	color: Color3?,
	order: number
): TextLabel
	local label = Theme.label(parent, text, size, color)
	label.TextSize = size -- Theme.label impose 15 au moins ; les lignes secondaires restent à 13
	label.LayoutOrder = order
	return label
end

local function wideButton(
	parent: Instance,
	caption: string,
	order: number,
	run: () -> ()
): TextButton
	local button =
		Theme.button(parent, caption, Theme.colors.accent, UDim2.new(1, 0, 0, Theme.touchSize))
	button.LayoutOrder = order
	button.TextWrapped = true
	button.Activated:Connect(run)
	return button
end

local function rowButton(parent: Instance, row: Row, selected: boolean, order: number): TextButton
	local button = Instance.new("TextButton")
	button.Name = "Row"
	button.Text = ""
	button.AutoButtonColor = false
	button.BackgroundColor3 = if selected then Theme.colors.panelAlt else Theme.colors.panel
	button.BorderSizePixel = 0
	button.Size = UDim2.new(1, 0, 0, ROW_MIN)
	button.AutomaticSize = Enum.AutomaticSize.Y
	button.LayoutOrder = order
	button.Parent = parent
	Theme.corner(button, 8)
	Theme.stroke(
		button,
		if selected then Theme.colors.select else Theme.colors.trim,
		if selected then 3 else 1
	)
	local left = 8
	if row.icon then
		local icon = row.icon(button, ROW_ICON)
		icon.Position = UDim2.fromOffset(6, 6)
		left = ROW_ICON + 16
	end
	local column = holder(button, UDim2.new(1, -left - 8, 0, 0), UDim2.fromOffset(left, 0))
	column.AutomaticSize = Enum.AutomaticSize.Y
	Theme.listLayout(column, 0)
	local padding = Instance.new("UIPadding")
	padding.PaddingTop = UDim.new(0, 6)
	padding.PaddingBottom = UDim.new(0, 6)
	padding.Parent = column
	line(column, row.title, 15, Theme.colors.text, 1)
	if row.note then
		line(column, row.note, 13, toneColor(row.tone), 2)
	end
	return button
end

local function list(spec: Spec, view: View, shownId: string?, frame: Frame)
	local scroll = scroller(frame, UDim2.fromScale(1, 1), UDim2.new())
	scroll.Name = "List"
	local text = PageListeFiche.text
	local tabs = spec.tabs
	if tabs then
		local ribbon = holder(scroll, UDim2.new(1, 0, 0, Theme.touchSize))
		ribbon.Name = "Tabs"
		ribbon.LayoutOrder = -1
		for index, tab in tabs do
			local active = tab.id == view.filter
			local button = Theme.button(
				ribbon,
				tab.label,
				if active then Theme.colors.accent else Theme.colors.panelAlt,
				UDim2.new(1 / #tabs, -Theme.gap, 1, 0)
			)
			button.Name = "Tab_" .. tab.id
			button.Position = UDim2.fromScale((index - 1) / #tabs, 0)
			button.TextSize = 13
			button.TextWrapped = true
			if not active then
				button.TextColor3 = Theme.colors.text
			end
			button.Activated:Connect(function()
				view.filter, view.selected, view.scroll, view.more = tab.id, nil, 0, false
				PageManager.refresh()
			end)
		end
	end
	local filters = { { id = "all", label = text("pageunique_tout") } }
	for _, filter in spec.filters do
		table.insert(filters, filter)
	end
	local current = filters[1].label
	for _, filter in filters do
		if filter.id == view.filter then
			current = filter.label
		end
	end
	-- Le tiroir des filtres : un bouton, les choix seulement quand il est ouvert.
	if #spec.filters > 1 then
		wideButton(scroll, text("pageunique_filtre", current), 0, function()
			view.drawer = not view.drawer
			PageManager.refresh()
		end)
	end
	if view.drawer then
		for index, filter in filters do
			wideButton(scroll, filter.label, index, function()
				view.filter, view.drawer, view.selected, view.scroll = filter.id, false, nil, 0
				PageManager.refresh()
			end)
		end
		return
	end
	local count = 0
	for index, row in spec.rows do
		if view.filter == "all" or row.filter == view.filter then
			count += 1
			rowButton(scroll, row, row.id == shownId, index).Activated:Connect(function()
				view.selected, view.more = row.id, false
				view.scroll = scroll.CanvasPosition.Y
				PageManager.refresh()
			end)
		end
	end
	if count == 0 then
		line(scroll, spec.empty, 15, Theme.colors.text, 1)
	end
	local extra = spec.extra
	if extra then
		wideButton(scroll, extra.caption, 10000, extra.run)
	end
	scroll.CanvasPosition = Vector2.new(0, view.scroll)
end

-- Bouton d'action. Bloqué : grisé et sans effet. Maintenu : une jauge se remplit pendant HOLD_SECONDS.
function PageListeFiche.actionButton(parent: Instance, action: Action): TextButton
	local color = if action.blocked
		then Theme.colors.panelAlt
		elseif action.hold then Theme.colors.bad
		else Theme.colors.good
	local caption = if action.hold and not action.blocked
		then PageListeFiche.text("pageunique_maintenir", action.caption)
		else action.caption
	local button = Theme.button(parent, caption, color, UDim2.fromScale(1, 1))
	button.Name = "Action"
	button.TextWrapped = true
	if action.blocked then
		PageManager.setInactive(button, true)
		return button
	end
	if not action.hold then
		button.Activated:Connect(action.run)
		return button
	end
	local gauge = Theme.frame(button, Theme.colors.cream, UDim2.fromOffset(0, 5))
	gauge.Name = "Hold"
	gauge.Position = UDim2.new(0, 0, 1, -5)
	local token = 0
	local function pointer(input: InputObject): boolean
		return input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch
	end
	button.InputBegan:Connect(function(input: InputObject)
		if not pointer(input) then
			return
		end
		token += 1
		local mine = token
		TweenService:Create(
			gauge,
			TweenInfo.new(PageListe.HOLD_SECONDS, Enum.EasingStyle.Linear),
			{ Size = UDim2.new(1, 0, 0, 5) }
		):Play()
		task.delay(PageListe.HOLD_SECONDS, function()
			if token == mine and button.Parent ~= nil then
				token += 1
				action.run()
			end
		end)
	end)
	button.InputEnded:Connect(function(input: InputObject)
		if pointer(input) then
			token += 1
			gauge.Size = UDim2.fromOffset(0, 5)
		end
	end)
	return button
end

local function sheet(frame: Frame, fiche: Fiche, view: View, back: (() -> ())?)
	local action = fiche.action
	local how = if action then action.how else nil
	local footer = if action or back then ACTION_HEIGHT + (if how then HOW_HEIGHT else 0) else 0
	local scroll = scroller(
		frame,
		UDim2.new(1, 0, 1, -(if footer > 0 then footer + Theme.gap else 0)),
		UDim2.new()
	)
	scroll.Name = "Sheet"

	local text = PageListeFiche.text
	if view.more and fiche.more then
		local function less()
			view.more = false
			PageManager.refresh()
		end
		wideButton(scroll, text("pageunique_voir_moins"), 0, less)
		local host = holder(scroll, UDim2.fromScale(1, 0))
		host.AutomaticSize = Enum.AutomaticSize.Y
		host.LayoutOrder = 1
		Theme.listLayout(host, Theme.gap)
		fiche.more(host)
	else
		local head = holder(scroll, UDim2.new(1, 0, 0, FICHE_ICON + 4))
		head.AutomaticSize = Enum.AutomaticSize.Y
		head.LayoutOrder = 1
		local left = 0
		if fiche.icon then
			local icon = fiche.icon(head, FICHE_ICON)
			icon.Position = UDim2.fromOffset(2, 2)
			left = FICHE_ICON + 12
		end
		local column = holder(head, UDim2.new(1, -left, 0, 0), UDim2.fromOffset(left, 0))
		column.AutomaticSize = Enum.AutomaticSize.Y
		Theme.listLayout(column, 0)
		line(column, fiche.title, 18, Theme.colors.text, 1).Font = Theme.fonts.title
		if fiche.subtitle then
			line(column, fiche.subtitle, 13, Theme.colors.text, 2)
		end
		if fiche.verdict then
			line(column, fiche.verdict.text, 16, toneColor(fiche.verdict.tone), 3)
		end
		local changes: { { text: string, tone: string } } = fiche.changes or {}
		for index, change in changes do
			ItemCompareBadge.build(scroll, change, 1 + index)
		end
		local notes: { string } = fiche.notes or {}
		for index, note in notes do
			line(scroll, note, 15, Theme.colors.text, 10 + index)
		end
		local choices = fiche.choices
		if choices then
			local row = holder(scroll, UDim2.new(1, 0, 0, Theme.touchSize))
			row.Name = "Choices"
			row.LayoutOrder = 20
			for index, choice in choices do
				local button = Theme.button(
					row,
					choice.label,
					if choice.selected then Theme.colors.accent else Theme.colors.panelAlt,
					UDim2.new(1 / #choices, -Theme.gap, 1, 0)
				)
				button.Name = "Choice"
				button.Position = UDim2.fromScale((index - 1) / #choices, 0)
				if not choice.selected then
					button.TextColor3 = Theme.colors.text
				end
				button.Activated:Connect(choice.run)
			end
		end
		local links = fiche.links
		if links then
			for index, link in links do
				wideButton(scroll, link.caption, 30 + index, link.run)
			end
		end
		if fiche.more then
			wideButton(scroll, text("pageunique_voir_plus"), 50, function()
				view.more = true
				PageManager.refresh()
			end)
		end
	end

	if footer == 0 then
		return
	end
	local bottom = holder(frame, UDim2.new(1, 0, 0, footer), UDim2.new(0, 0, 1, -footer))
	bottom.Name = "Footer"
	if back then
		local button = Theme.button(
			bottom,
			text("commun_retour"),
			Theme.colors.accent,
			UDim2.fromOffset(BACK_WIDTH, ACTION_HEIGHT)
		)
		button.Name = "Back"
		button.Position = UDim2.new(0, 2, 1, -ACTION_HEIGHT)
		button.Activated:Connect(back)
	end
	if action then
		local room = frame.Size.X.Offset - (if back then BACK_WIDTH + Theme.gap + 4 else 4)
		local width = math.min(ACTION_WIDTH, room)
		if how then
			local label = line(bottom, how, 13, Theme.colors.bad, 0)
			label.AutomaticSize = Enum.AutomaticSize.None
			label.Size = UDim2.new(1, -4, 0, HOW_HEIGHT - 2)
			label.Position = UDim2.fromOffset(2, 0)
			label.TextXAlignment = Enum.TextXAlignment.Right
			label.TextYAlignment = Enum.TextYAlignment.Bottom
		end
		local slot = holder(
			bottom,
			UDim2.fromOffset(width, ACTION_HEIGHT),
			UDim2.new(1, -width - 2, 1, -ACTION_HEIGHT)
		)
		PageListeFiche.actionButton(slot, action)
	end
end

-- Renvoie la ligne d'aide (la boutique y fait tourner son compte à rebours).
function PageListeFiche.build(content: ScrollingFrame, spec: Spec, view: View): TextLabel
	local width, height = PageManager.contentWidth(), PageManager.contentHeight()
	content.ScrollingEnabled = false
	local root = holder(content, UDim2.new(1, 0, 0, height))
	root.Name = "PageListeFiche"
	root.LayoutOrder = 1

	-- Titre : dans l'en-tête de la fenêtre. Ici, l'aide à gauche et l'argent à droite.
	local money = line(root, spec.money, 15, Theme.colors.text, 0)
	money.Font = Theme.fonts.title
	money.AutomaticSize = Enum.AutomaticSize.None
	money.Size = UDim2.new(0.4, -4, 0, TOP_HEIGHT)
	money.Position = UDim2.fromScale(0.6, 0)
	money.TextXAlignment = Enum.TextXAlignment.Right
	local help = line(root, spec.help, 13, Theme.colors.text, 0)
	help.AutomaticSize = Enum.AutomaticSize.None
	help.Size = UDim2.new(0.6, -8, 0, TOP_HEIGHT)
	help.Position = UDim2.fromOffset(4, 0)
	help.TextTruncate = Enum.TextTruncate.AtEnd
	help.Name = "Help"

	-- L'objet choisi a pu disparaître (vendu, bu, empilé ailleurs).
	local found = false
	for _, row in spec.rows do
		found = found or row.id == view.selected
	end
	if not found then
		view.selected, view.more = nil, false
	end

	local top = TOP_HEIGHT + 4
	local bodyHeight = height - top
	local function column(x: number, w: number): Frame
		return holder(root, UDim2.fromOffset(w, bodyHeight), UDim2.fromOffset(x, top))
	end
	if PageListe.twoStep(width) then
		local fiche = if view.selected then spec.fiche(view.selected) else nil
		if fiche then
			sheet(column(0, width), fiche, view, function()
				view.selected, view.more = nil, false
				PageManager.refresh()
			end)
		else
			list(spec, view, nil, column(0, width))
		end
		return help
	end
	local listWidth = math.floor(width * LIST_SHARE)
	local shown = view.selected
	if shown == nil then
		for _, row in spec.rows do
			if view.filter == "all" or row.filter == view.filter then
				shown = row.id
				break
			end
		end
	end
	list(spec, view, shown, column(0, listWidth))
	local fiche = if shown then spec.fiche(shown) else nil
	if fiche then
		sheet(column(listWidth + 12, width - listWidth - 12), fiche, view, nil)
	end
	return help
end

return PageListeFiche
