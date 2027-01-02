--!strict
-- Page Cuisine : quatre choix au doigt (le fond, la garniture, la cuisson, la touche finale), la fourchette du
-- résultat qui se resserre, les plats prêts à poser, la table (s'asseoir, manger ensemble) et le carnet des plats
-- découverts. Le serveur décide de tout ; la page n'envoie que des intentions.
--
-- Branchement : une entrée dans PLACE_PAGES de Hud (voir docs/reprise/branchement/recolte.md) ; `start` fait le reste.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CuisineData = require(Shared.data.CuisineData)
local Cuisine = require(Shared.logic.Cuisine)
local CuisineController = require(script.Parent.Parent.Parent.controllers.CuisineController)
local ItemIcon = require(script.Parent.Parent.ItemIcon)
local PageManager = require(script.Parent.Parent.PageManager)
local Theme = require(script.Parent.Parent.Theme)

local CuisinePage = {}

CuisinePage.id = CuisineController.pageId
CuisinePage.titleKey = CuisineController.titleKey

local T = CuisineController.text

-- Hauteur d'un bouton de choix et d'action : zone tactile minimale du thème.
local BUTTON_HEIGHT = Theme.touchSize
local CHOICE_WIDTH = 120
local BAR_HEIGHT = 12
local PROGRESS_STEP = 0.25

local hooked = false
local progressFill: ((ratio: number) -> ())? = nil
local progressActive = false

local function percent(fraction: number): number
	return math.floor(fraction * 100 + 0.5)
end

local function minutes(seconds: number): number
	return math.floor(seconds / 60 + 0.5)
end

local function ingredientName(id: string): string
	local ok, name = pcall(ItemIcon.materialName, id)
	if ok and type(name) == "string" and name ~= "" then
		return name
	end
	return id
end

local function text(
	parent: Instance,
	order: number,
	value: string,
	size: number?,
	color: Color3?
): TextLabel
	local label = Theme.label(parent, value, size or 15, color)
	label.LayoutOrder = order
	return label
end

local function heading(parent: Instance, order: number, value: string)
	local label = Theme.title(parent, value)
	label.LayoutOrder = order
	return label
end

local function action(
	parent: Instance,
	order: number,
	caption: string,
	enabled: boolean,
	run: () -> ()
): TextButton
	local button =
		Theme.button(parent, caption, Theme.colors.accent, UDim2.new(1, 0, 0, BUTTON_HEIGHT))
	button.LayoutOrder = order
	PageManager.setInactive(button, not enabled)
	if not enabled then
		button.BackgroundColor3 = Theme.colors.muted
		button.TextColor3 = Theme.textOn(Theme.colors.muted)
	end
	button.Activated:Connect(function()
		if enabled then
			run()
		end
	end)
	return button
end

-- Une étape : une rangée de gros boutons qui passent à la ligne, le choix actuel en couleur pleine.
local function stepRow(content: ScrollingFrame, order: number, step: string)
	heading(content, order, T("cuisine_etape_" .. step))
	local row = Instance.new("Frame")
	row.BackgroundTransparency = 1
	row.Size = UDim2.fromScale(1, 0)
	row.AutomaticSize = Enum.AutomaticSize.Y
	row.LayoutOrder = order + 1
	row.Parent = content
	local layout = Theme.listLayout(row, Theme.gap, true)
	layout.Wraps = true
	local chosen = CuisineController.selection()[step]
	for _, choice in CuisineData.choices[step] do
		local picked = choice.id == chosen
		local button = Theme.button(
			row,
			T(`cuisine_{step}_{choice.id}`),
			if picked then Theme.colors.accentDeep else Theme.colors.panelAlt,
			UDim2.fromOffset(CHOICE_WIDTH, BUTTON_HEIGHT)
		)
		button.TextSize = 16
		button.TextWrapped = true
		if not picked then
			button.TextColor3 = Theme.colors.text
		end
		button.Activated:Connect(function()
			CuisineController.choose(step, choice.id)
		end)
	end
end

local function costLine(): string
	local needs = Cuisine.inputs(CuisineController.selection())
	if #needs == 0 then
		return T("cuisine_cout_rien")
	end
	local parts = {}
	for _, need in needs do
		table.insert(parts, string.format("%s x%d", ingredientName(need.id), need.count))
	end
	return T("cuisine_cout", table.concat(parts, ", "))
end

-- Les effets en clair : ce que le serveur appliquera vraiment (Cuisine.effects).
local function effectsLine(stats: { Cuisine.Stat }): string
	local parts = {}
	for _, entry in Cuisine.effects(stats) do
		table.insert(
			parts,
			T(
				"cuisine_effet_" .. entry.stat,
				tostring(percent(entry.amount)),
				tostring(CuisineData.regenPeriod)
			)
		)
	end
	return table.concat(parts, ", ")
end

local function rangeLine(): string
	local selected = CuisineController.selection()
	local range = Cuisine.range(selected)
	if range.dishes == 0 then
		return ""
	end
	local result = Cuisine.result(selected, 1)
	local line = if result ~= nil
		then effectsLine(result.stats) .. " (" .. T(
			"cuisine_duree",
			tostring(minutes(result.duration))
		) .. ")"
		else T(
			"cuisine_fourchette",
			tostring(percent(range.amountMin)),
			tostring(percent(range.amountMax)),
			tostring(minutes(range.durationMin)),
			tostring(minutes(range.durationMax))
		)
	local dish = Cuisine.dishOf(selected.base or "", selected.garniture or "")
	local state = CuisineController.state()
	local known = false
	if dish ~= nil and state ~= nil then
		known = table.find(state.discovered, dish.id) ~= nil
	end
	if range.dishes > 1 then
		return line .. "  -  " .. T("cuisine_plats_possibles", tostring(range.dishes))
	end
	-- Plat connu : on le nomme ; sinon on garde le mystère (à découvrir par essai).
	return line
		.. "  -  "
		.. (
			if known and dish ~= nil
				then T("cuisine_plat_" .. dish.id)
				else T("cuisine_plat_inconnu")
		)
end

local function cookingBlock(content: ScrollingFrame, order: number, state: any): number
	local cooking = state.cooking
	local remaining = CuisineController.cookingUntil() - os.clock()
	if cooking == nil and remaining <= 0 then
		return order
	end
	local total = if cooking ~= nil
		then cooking.seconds
		else CuisineData.choices.cuisson[1].seconds or 10
	local label = text(content, order, T("cuisine_cuisson_en_cours"), 16)
	label.Font = Theme.fonts.title
	local bar, fill = Theme.bar(content, Theme.colors.good, BAR_HEIGHT)
	bar.LayoutOrder = order + 1
	progressFill = fill
	fill(math.clamp(1 - remaining / math.max(total, 1), 0, 1))
	return order + 2
end

-- Met à jour la barre de cuisson sans reconstruire la page.
local function runProgress()
	if progressActive then
		return
	end
	progressActive = true
	task.spawn(function()
		while
			CuisineController.cookingUntil() > os.clock()
			and PageManager.current() == CuisinePage.id
		do
			local state = CuisineController.state()
			local total = if state ~= nil and state.cooking ~= nil
				then state.cooking.seconds
				else 10
			if progressFill ~= nil then
				progressFill(
					math.clamp(
						1 - (CuisineController.cookingUntil() - os.clock()) / math.max(total, 1),
						0,
						1
					)
				)
			end
			task.wait(PROGRESS_STEP)
		end
		progressActive = false
	end)
end

local function readyBlock(content: ScrollingFrame, order: number, state: any): number
	if #state.ready == 0 then
		return order
	end
	heading(content, order, T("cuisine_prets"))
	order += 1
	for _, entry in state.ready do
		order += 1
		action(
			content,
			order,
			(if state.table ~= nil then T("cuisine_poser") .. " : " else "")
				.. T("cuisine_plat_" .. entry.dish),
			state.table ~= nil,
			function()
				CuisineController.place(entry.n)
			end
		)
	end
	return order + 1
end

local function tableBlock(content: ScrollingFrame, order: number, state: any): number
	if state.table == nil and state.seated == nil then
		return order
	end
	local view = CuisineController.table()
	heading(
		content,
		order,
		T("cuisine_table_plats", tostring(if view ~= nil then #view.dishes else 0))
	)
	order += 1
	text(content, order, T("cuisine_repas_vie"), 13, Theme.colors.muted)
	order += 1
	local phase = if view ~= nil then view.phase else "idle"
	if phase == "gathering" then
		text(content, order, T("cuisine_table_attente", tostring(math.ceil(view.left))), 15)
	elseif phase == "eating" then
		text(content, order, T("cuisine_table_mange"), 15)
	else
		text(content, order, T("cuisine_table_vide"), 15, Theme.colors.muted)
	end
	order += 1
	if view ~= nil and #view.dishes > 0 then
		local distinct: { [string]: boolean } = {}
		local count = 0
		for _, dish in view.dishes do
			if not distinct[dish.id] then
				distinct[dish.id] = true
				count += 1
			end
		end
		text(
			content,
			order,
			T("cuisine_convives", tostring(#view.seats), tostring(count)),
			14,
			Theme.colors.muted
		)
		order += 1
	end
	if state.seated ~= nil then
		order += 1
		action(content, order, T("cuisine_lever"), true, function()
			CuisineController.stand()
		end)
		if phase == "gathering" and view ~= nil and #view.seats == 1 then
			order += 1
			action(content, order, T("cuisine_sans_attendre"), true, function()
				CuisineController.serve()
			end)
		end
	else
		order += 1
		action(
			content,
			order,
			T("cuisine_assoir"),
			state.table ~= nil and phase ~= "eating",
			function()
				CuisineController.sit()
			end
		)
	end
	return order + 1
end

local function notebook(content: ScrollingFrame, order: number, state: any): number
	local found: { [string]: boolean } = {}
	for _, id in state.discovered do
		found[id] = true
	end
	heading(
		content,
		order,
		T("cuisine_carnet", tostring(#state.discovered), tostring(#CuisineData.dishes))
	)
	order += 1
	for _, dish in CuisineData.dishes do
		order += 1
		if found[dish.id] then
			text(
				content,
				order,
				T("cuisine_plat_" .. dish.id) .. " : " .. T("cuisine_plat_" .. dish.id .. "_phrase"),
				14
			)
		else
			text(content, order, T("cuisine_inconnu_case"), 14, Theme.colors.muted)
		end
	end
	return order + 1
end

function CuisinePage.build(content: ScrollingFrame)
	progressFill = nil
	local state = CuisineController.state()
	if state == nil then
		text(content, 1, T("cuisine_refus_indisponible"), 15, Theme.colors.muted)
		return
	end
	local order = 1
	local note = CuisineController.message()
	if note ~= "" then
		text(content, order, note, 15, Theme.colors.warn)
		order += 1
	end
	if state.buff ~= nil then
		text(
			content,
			order,
			T("cuisine_buff_actif", T("cuisine_plat_" .. state.buff.dish))
				.. " : "
				.. effectsLine(state.buff.stats)
				.. " ("
				.. T("cuisine_duree", tostring(minutes(state.buff.left)))
				.. ")",
			14,
			Theme.colors.good
		)
		order += 1
	end
	order = cookingBlock(content, order, state)
	if state.feu ~= nil then
		for _, step in CuisineData.steps do
			stepRow(content, order, step)
			order += 2
		end
		text(content, order, rangeLine(), 14, Theme.colors.muted)
		text(content, order + 1, costLine(), 14, Theme.colors.muted)
		order += 2
		if state.basket then
			local on = CuisineController.basket()
			local button = Theme.button(
				content,
				T("cuisine_panier"),
				if on then Theme.colors.accentDeep else Theme.colors.panelAlt,
				UDim2.new(1, 0, 0, BUTTON_HEIGHT)
			)
			if not on then
				button.TextColor3 = Theme.colors.text
			end
			button.LayoutOrder = order
			button.Activated:Connect(function()
				CuisineController.setBasket(not on)
			end)
			order += 1
			text(content, order, T("cuisine_panier_note"), 13, Theme.colors.muted)
			order += 1
		end
		local busy = state.cooking ~= nil or CuisineController.cookingUntil() > os.clock()
		action(content, order, T("cuisine_cuisiner"), not busy, function()
			CuisineController.cook()
		end)
		order += 1
	end
	order = readyBlock(content, order, state)
	order = tableBlock(content, order, state)
	notebook(content, order, state)
	if CuisineController.cookingUntil() > os.clock() then
		runProgress()
	end
end

-- Rafraîchit la page quand le serveur envoie du nouveau (une seule fois).
function CuisinePage.hook()
	if hooked then
		return
	end
	hooked = true
	CuisineController.setOpener(function()
		PageManager.open(CuisinePage.id)
	end)
	CuisineController.onChange(function()
		if PageManager.current() == CuisinePage.id then
			PageManager.refresh()
		end
	end)
end

-- Appelé par Hud quand le drapeau « cuisine » est allumé.
function CuisinePage.start()
	CuisinePage.hook()
	-- Le contrôleur attend les remotes : hors du démarrage du HUD.
	task.spawn(CuisineController.start)
end

return CuisinePage
