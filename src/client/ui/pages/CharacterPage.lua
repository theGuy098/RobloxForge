--!strict
-- Page Statistiques : niveau et expérience, points disponibles, et pour chaque stat une zone de saisie
-- (nombre de points à attribuer) et un bouton « Attribuer ». Le serveur décide de tout : une demande
-- refusée (points insuffisants, plafond de 60 %) n'attribue rien et n'en débite aucun.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ProgressionData = require(Shared.data.ProgressionData)
local ServerConfig = require(Shared.data.ServerConfig)
local Strings = require(Shared.data.Strings)
local RemoteClient = require(script.Parent.Parent.Parent.controllers.RemoteClient)
local State = require(script.Parent.Parent.Parent.controllers.State)
local PageManager = require(script.Parent.Parent.PageManager)
local Theme = require(script.Parent.Parent.Theme)

local CharacterPage = {}

-- Champ et bouton : 36 px à la souris, 44 px (Theme.touchSize) au doigt ; la ligne en tient 44.
local FIELD_HEIGHT = if PageManager.touch then Theme.touchSize else 36

local message = ""
local messageIsError = true

-- Demande d'attribution : le message vient du serveur, qui n'a rien changé en cas de refus.
local function allocate(stat: string, amount: number)
	local ok, result = RemoteClient.invoke("AllocatePoint", stat, amount)
	if not ok or result == nil then
		message = Strings.get("hud_error_generic")
		messageIsError = true
	elseif result.ok == false then
		message = Strings.get("hud_error_" .. tostring(result.reason))
		messageIsError = true
	else
		message = Strings.get("stats_allocated", amount)
		messageIsError = false
	end
	PageManager.refresh()
end

local function note(parent: Instance, text: string, size: number, color: Color3): TextLabel
	local label = Theme.label(parent, text, size, color)
	label.Font = Theme.fonts.body
	return label
end

local function card(parent: Instance, order: number): Frame
	local box = Theme.frame(parent, Theme.colors.panelAlt, UDim2.fromScale(1, 0))
	box.AutomaticSize = Enum.AutomaticSize.Y
	box.LayoutOrder = order
	Theme.corner(box, 10)
	Theme.stroke(box, Theme.colors.accent, 2)
	Theme.padding(box, 12)
	Theme.listLayout(box, 6)
	return box
end

local function gauge(parent: Instance, ratio: number, color: Color3, order: number)
	local back, set = Theme.bar(parent, color, 10)
	back.LayoutOrder = order
	set(ratio)
end

function CharacterPage.build(content: ScrollingFrame)
	Theme.clear(content)
	local window = content.Parent
	if window ~= nil and window:IsA("Frame") then
		window.BackgroundColor3 = Theme.colors.panel
	end
	content.BackgroundTransparency = 1
	if content:FindFirstChildOfClass("UIListLayout") == nil then
		Theme.listLayout(content, 10)
	end
	local state = State.player
	if state == nil then
		PageManager.stateCard(
			content,
			"loading",
			Strings.get("ui_etat_chargement"),
			Strings.get("ui_etat_chargement_indice")
		)
		return
	end

	local title = Theme.title(content, Strings.get("stats_title"))
	title.TextSize = 26
	title.LayoutOrder = 0

	local head = card(content, 1)
	local level = Theme.title(head, Strings.get("hud_level", state.level))
	level.TextSize = 22
	level.LayoutOrder = 1
	-- Arbre de la marque : plus de répartition à la main, ni de réattribution ici.
	local arbre = (ServerConfig.features :: any).arbreMarque == true and state.converti == true
	gauge(head, state.xp / math.max(1, state.xpRequired), Theme.colors.trim, 2)
	note(head, Strings.get("hud_xp", state.xp, state.xpRequired), 15, Theme.colors.muted).LayoutOrder =
		3
	if arbre then
		note(head, Strings.get("arbre_renvoi"), 16, Theme.colors.text).LayoutOrder = 4
		local open = Theme.button(
			head,
			Strings.get("arbre_ouvrir"),
			Theme.colors.good,
			UDim2.new(1, 0, 0, math.max(38, FIELD_HEIGHT))
		)
		open.LayoutOrder = 5
		open.Activated:Connect(function()
			PageManager.open("arbre")
		end)
	else
		note(
			head,
			Strings.get("char_points", state.unspentPoints, state.maxPointsPerStat),
			18,
			if state.unspentPoints > 0 then Theme.colors.good else Theme.colors.text
		).LayoutOrder =
			4
	end

	if message ~= "" then
		local feedback = note(
			content,
			message,
			16,
			if messageIsError then Theme.colors.bad else Theme.colors.good
		)
		feedback.LayoutOrder = 2
	end

	for index, name in ProgressionData.stats.names do
		local spent = state.stats[name] or 0
		local box = card(content, 10 + index)

		local line = Theme.frame(box, nil, UDim2.new(1, 0, 0, 40))
		line.BackgroundTransparency = 1
		line.LayoutOrder = 1
		local label = Theme.title(line, Strings.get("stat_" .. name))
		label.Size = UDim2.new(1, -20, 1, 0)
		label.AutomaticSize = Enum.AutomaticSize.None
		label.TextYAlignment = Enum.TextYAlignment.Center
		label.TextSize = 22

		if arbre then
			note(
				box,
				Strings.get("char_stat_value", state.values[name] or 0),
				16,
				Theme.colors.text
			).LayoutOrder =
				2
			continue
		end

		note(
			box,
			Strings.get("char_stat_line", spent)
				.. "  ·  "
				.. Strings.get("char_stat_value", state.values[name] or 0),
			16,
			Theme.colors.text
		).LayoutOrder =
			2
		gauge(box, spent / math.max(1, state.maxPointsPerStat), Theme.colors.accent, 3)
		note(
			box,
			Strings.get("stats_bar_hint", spent, state.maxPointsPerStat),
			14,
			Theme.colors.muted
		).LayoutOrder =
			4

		-- Saisie : nombre de points à attribuer (1 par défaut), puis bouton.
		local row = Theme.frame(box, nil, UDim2.new(1, 0, 0, 44))
		row.BackgroundTransparency = 1
		row.LayoutOrder = 5
		local amountLabel = note(row, Strings.get("stats_amount_label"), 14, Theme.colors.muted)
		amountLabel.Size = UDim2.fromScale(0.42, 1)
		amountLabel.AutomaticSize = Enum.AutomaticSize.None
		amountLabel.TextXAlignment = Enum.TextXAlignment.Left
		amountLabel.TextYAlignment = Enum.TextYAlignment.Center

		local input = Instance.new("TextBox")
		input.Name = "Amount"
		input.Text = "1"
		input.PlaceholderText = "1"
		input.ClearTextOnFocus = false
		input.TextSize = 20
		input.Font = Theme.fonts.body
		input.TextColor3 = Theme.colors.text
		input.BackgroundColor3 = Theme.colors.panel
		input.BorderSizePixel = 0
		input.AnchorPoint = Vector2.new(1, 0.5)
		input.Position = UDim2.new(1, -116, 0.5, 0)
		input.Size = UDim2.new(0.2, 0, 0, FIELD_HEIGHT)
		input.TextXAlignment = Enum.TextXAlignment.Center
		input.Parent = row
		Theme.corner(input, 8)
		Theme.stroke(input, Theme.colors.accent, 1.5)

		local button = Theme.button(
			row,
			Strings.get("stats_allocate"),
			Theme.colors.good,
			UDim2.fromOffset(104, FIELD_HEIGHT)
		)
		button.AnchorPoint = Vector2.new(1, 0.5)
		button.Position = UDim2.fromScale(1, 0.5)
		button.Activated:Connect(function()
			local amount = tonumber(input.Text)
			if
				amount == nil
				or amount ~= amount
				or amount ~= math.floor(amount)
				or amount < 1
				or amount > 1000
			then
				message = Strings.get("hud_error_invalid_amount")
				messageIsError = true
				PageManager.refresh()
				return
			end
			allocate(name, math.floor(amount))
		end)
	end

	if arbre then
		return
	end

	local respec =
		Theme.button(content, Strings.get("char_respec", state.respecAllCost), Theme.colors.bad)
	respec.LayoutOrder = 99
	respec.Size = UDim2.new(1, 0, 0, math.max(38, FIELD_HEIGHT))
	respec.TextWrapped = true
	respec.Activated:Connect(function()
		local ok, result = RemoteClient.invoke("RespecAll")
		if not ok or result == nil or result.ok == false then
			message =
				Strings.get("hud_error_" .. tostring(ok and result and result.reason or "generic"))
			messageIsError = true
		else
			message = ""
		end
		PageManager.refresh()
	end)
end

return CharacterPage
