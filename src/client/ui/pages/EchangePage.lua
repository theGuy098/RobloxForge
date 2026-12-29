--!strict
-- Page Échange : demander ou accepter un échange, composer son offre (objets, matériaux, écus), voir celle
-- de l'autre, verrouiller, confirmer, annuler. Le serveur décide de tout et revérifie tout : la page
-- n'envoie que des intentions et affiche le dernier état reçu.
--
-- Branchement : PageManager.register(gui, EchangePage.id, EchangePage.titleKey, EchangePage.build), puis
-- EchangePage.start() une fois (drapeau « trade »).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ArmorData = require(Shared.data.ArmorData)
local Strings = require(Shared.data.Strings)
local Noms = require(Shared.data.textes.Noms)
local TradeController = require(script.Parent.Parent.Parent.controllers.TradeController)
local ItemIcon = require(script.Parent.Parent.ItemIcon)
local PageManager = require(script.Parent.Parent.PageManager)
local Theme = require(script.Parent.Parent.Theme)

local EchangePage = {}

EchangePage.id = "echange"
EchangePage.titleKey = "echange_titre"

local ROW_HEIGHT = Theme.touchSize + 8
local BUTTON_WIDTH = 92
local ECU_STEPS = { -100, -10, -1, 1, 10, 100 }
local PAGE_SIZE = 8
local MAX_LINES = 12

local hooked = false
local busy = false
local message = ""
local bagPage = 1

local function refresh()
	if PageManager.current() == EchangePage.id then
		PageManager.refresh()
	end
end

local function refusal(reason: string?): string
	local key = "echange_refus_" .. tostring(reason)
	return Strings.get(if Strings.has(key) then key else "echange_refus")
end

-- Envoie une intention, une seule à la fois ; `success` est le message à montrer si elle passe.
local function send(run: () -> (boolean, string?), success: string?)
	if busy then
		return
	end
	busy = true
	task.spawn(function()
		local ok, reason = run()
		busy = false
		message = if ok then success or "" else refusal(reason)
		refresh()
	end)
end

local function known(key: string, fallback: string): string
	return if Strings.has(key) then Strings.get(key) else fallback
end

local function lineName(line: any): string
	local kind, id = string.match(line.key, "^(%a+):(.+)$")
	local detail = line.detail
	if kind == "material" then
		return ItemIcon.materialName(id :: string)
	elseif kind == "consumable" then
		return Noms.dire(known("consumable_" .. (id :: string), id :: string))
	elseif kind == "book" and detail ~= nil then
		return Strings.get("echange_livre", known("class_" .. detail.classId, detail.classId))
	elseif kind == "item" and detail ~= nil then
		local piece = ArmorData.byId[detail.defId]
		local name = Noms.dire(
			known(
				"weapon_" .. detail.defId,
				if piece ~= nil then (piece :: any).name or detail.defId else detail.defId
			)
		)
		local marks = {
			known("item_rarity_" .. detail.rarity, detail.rarity),
			Strings.get("echange_niveau", detail.itemLevel),
		}
		if (detail.upgrade or 0) > 0 then
			name ..= " +" .. tostring(detail.upgrade)
		end
		if detail.damaged then
			table.insert(marks, Strings.get("echange_fele"))
		end
		if (detail.durability or 100) < 100 then
			table.insert(marks, Strings.get("echange_usure", detail.durability))
		end
		return name .. " (" .. table.concat(marks, ", ") .. ")"
	end
	return line.key
end

local function note(parent: Instance, order: number, text: string): TextLabel
	local label = Theme.label(parent, text, 16, Theme.colors.text)
	label.LayoutOrder = order
	return label
end

local function heading(parent: Instance, order: number, text: string)
	local label = Theme.title(parent, text)
	label.LayoutOrder = order
end

local function box(parent: Instance, order: number, height: number): Frame
	local frame = Theme.frame(parent, Theme.colors.panelAlt, UDim2.new(1, 0, 0, height))
	frame.LayoutOrder = order
	Theme.corner(frame, 8)
	return frame
end

local function rowText(frame: Frame, text: string, reserved: number)
	local label = Theme.label(frame, text, 15, Theme.colors.text)
	label.Position = UDim2.fromOffset(8, 0)
	label.Size = UDim2.new(1, -reserved - 16, 1, 0)
	label.AutomaticSize = Enum.AutomaticSize.None
	label.TextYAlignment = Enum.TextYAlignment.Center
	label.TextWrapped = true
end

local function rowButton(frame: Frame, slot: number, caption: string, color: Color3, run: () -> ())
	local button =
		Theme.button(frame, caption, color, UDim2.fromOffset(BUTTON_WIDTH, Theme.touchSize))
	button.AnchorPoint = Vector2.new(1, 0.5)
	button.Position = UDim2.new(1, -4 - (slot - 1) * (BUTTON_WIDTH + Theme.gap), 0.5, 0)
	button.TextSize = 16
	button.Activated:Connect(run)
end

local function wideRow(parent: Instance, order: number): Frame
	local row = Theme.frame(parent, Theme.colors.panel, UDim2.new(1, 0, 0, Theme.touchSize))
	row.BackgroundTransparency = 1
	row.LayoutOrder = order
	Theme.listLayout(row, Theme.gap, true)
	return row
end

-- Remplace son offre : la ligne `key` passe à `quantity` (0 la retire).
local function setLine(state: any, key: string, quantity: number)
	local items = {}
	for _, line in state.you.items do
		if line.key ~= key then
			table.insert(items, { key = line.key, quantity = line.quantity })
		end
	end
	if quantity > 0 then
		table.insert(items, { key = key, quantity = math.min(quantity, 9999) })
	end
	if #items > MAX_LINES then
		message = Strings.get("echange_refus")
		refresh()
		return
	end
	send(function()
		return TradeController.setOffer(items, state.you.ecus)
	end)
end

local function setEcus(state: any, ecus: number)
	local items = {}
	for _, line in state.you.items do
		table.insert(items, { key = line.key, quantity = line.quantity })
	end
	send(function()
		return TradeController.setOffer(items, math.clamp(ecus, 0, state.ecus))
	end)
end

local function buildLobby(content: ScrollingFrame, state: any)
	local order = 10
	local function nextOrder(): number
		order += 1
		return order
	end
	for _, incoming in state.incoming do
		local line = box(content, nextOrder(), ROW_HEIGHT)
		local text = Strings.get("echange_demande", incoming.fromName)
		rowText(line, text, 2 * (BUTTON_WIDTH + Theme.gap))
		rowButton(line, 2, Strings.get("commun_accepter"), Theme.colors.accent, function()
			send(function()
				return TradeController.respond(incoming.requestId, true)
			end)
		end)
		rowButton(line, 1, Strings.get("commun_refuser"), Theme.colors.bad, function()
			send(function()
				return TradeController.respond(incoming.requestId, false)
			end)
		end)
	end
	heading(content, nextOrder(), Strings.get("echange_proposer"))
	note(content, nextOrder(), Strings.get("echange_approche"))
	local shown = 0
	for _, player in Players:GetPlayers() do
		if player ~= Players.LocalPlayer then
			shown += 1
			local line = box(content, nextOrder(), ROW_HEIGHT)
			rowText(line, player.DisplayName, BUTTON_WIDTH)
			rowButton(line, 1, Strings.get("echange_titre"), Theme.colors.accent, function()
				send(function()
					return TradeController.requestTrade(player.UserId)
				end, Strings.get("echange_envoye", player.DisplayName))
			end)
		end
	end
	if shown == 0 then
		note(content, nextOrder(), Strings.get("echange_personne"))
	end
end

-- Une colonne d'offre : la sienne (avec « Retirer ») ou celle de l'autre.
local function offerColumn(
	parent: Frame,
	order: number,
	title: string,
	side: any,
	remove: ((line: any) -> ())?
)
	local column = Theme.frame(parent, Theme.colors.panelAlt, UDim2.new(0.5, -Theme.gap / 2, 0, 0))
	column.AutomaticSize = Enum.AutomaticSize.Y
	column.LayoutOrder = order
	Theme.corner(column, 8)
	Theme.padding(column, 6)
	Theme.listLayout(column, 4)
	if side.locked then
		title ..= " (" .. Strings.get("echange_pret") .. ")"
	end
	heading(column, 1, title)
	local position = 1
	for _, line in side.items do
		position += 1
		local row = Theme.frame(column, Theme.colors.panel, UDim2.new(1, 0, 0, ROW_HEIGHT))
		row.LayoutOrder = position
		rowText(
			row,
			lineName(line) .. " x" .. tostring(line.quantity),
			if remove then BUTTON_WIDTH else 0
		)
		if remove ~= nil then
			rowButton(row, 1, Strings.get("echange_retirer"), Theme.colors.bad, function()
				remove(line)
			end)
		end
	end
	if side.ecus > 0 then
		note(column, position + 1, Strings.get("echange_ecus", side.ecus))
	elseif #side.items == 0 then
		note(column, position + 1, Strings.get("echange_rien"))
	end
end

local function stepText(state: any): string
	local partner = state.other.name or ""
	if state.you.confirmed then
		return Strings.get("echange_etape_confirme", partner)
	elseif state.state == "locked" then
		return Strings.get("echange_etape_confirmer")
	elseif state.you.locked then
		return Strings.get("echange_etape_attente", partner)
	end
	return Strings.get("echange_etape_offre")
end

local function buildTrade(content: ScrollingFrame, state: any)
	note(content, 2, stepText(state))

	-- Actions en haut : toujours visibles sur un petit écran.
	local actions = wideRow(content, 3)
	local function action(order: number, key: string, color: Color3, run: () -> (boolean, string?))
		local button = Theme.button(
			actions,
			Strings.get(key),
			color,
			UDim2.new(1 / 3, -Theme.gap, 0, Theme.touchSize)
		)
		button.LayoutOrder = order
		button.Activated:Connect(function()
			send(run)
		end)
	end
	if state.you.locked then
		action(1, "echange_deverrouiller", Theme.colors.accentDeep, TradeController.unlock)
	else
		action(1, "echange_verrouiller", Theme.colors.accentDeep, TradeController.lock)
	end
	if state.state == "locked" and not state.you.confirmed then
		action(2, "echange_confirmer", Theme.colors.accent, TradeController.confirm)
	end
	action(3, "echange_annuler", Theme.colors.bad, TradeController.cancel)

	local columns = Theme.frame(content, Theme.colors.panel, UDim2.fromScale(1, 0))
	columns.BackgroundTransparency = 1
	columns.AutomaticSize = Enum.AutomaticSize.Y
	columns.LayoutOrder = 4
	Theme.listLayout(columns, Theme.gap, true)
	offerColumn(columns, 1, Strings.get("echange_toi"), state.you, function(line: any)
		setLine(state, line.key, 0)
	end)
	offerColumn(columns, 2, Strings.get("echange_autre", state.other.name or ""), state.other, nil)

	-- Offre verrouillée : on ne montre plus le sac, il faut « Modifier » d'abord.
	if state.you.locked then
		return
	end

	note(content, 5, Strings.get("echange_tes_ecus", state.you.ecus, state.ecus))
	local steps = wideRow(content, 6)
	for index, step in ECU_STEPS do
		local button = Theme.button(
			steps,
			if step > 0 then "+" .. tostring(step) else tostring(step),
			Theme.colors.accent,
			UDim2.new(1 / #ECU_STEPS, -Theme.gap, 0, Theme.touchSize)
		)
		button.LayoutOrder = index
		button.Activated:Connect(function()
			setEcus(state, state.you.ecus + step)
		end)
	end

	heading(content, 7, Strings.get("echange_sac"))
	local offered: { [string]: number } = {}
	for _, line in state.you.items do
		offered[line.key] = line.quantity
	end
	local pages = math.max(1, math.ceil(#state.bag / PAGE_SIZE))
	bagPage = math.clamp(bagPage, 1, pages)
	local first = (bagPage - 1) * PAGE_SIZE + 1
	local order = 7
	for index = first, math.min(#state.bag, first + PAGE_SIZE - 1) do
		local line = state.bag[index]
		local already = offered[line.key] or 0
		order += 1
		local row = box(content, order, ROW_HEIGHT)
		rowText(
			row,
			lineName(line) .. " : " .. tostring(line.quantity - already),
			2 * (BUTTON_WIDTH + Theme.gap)
		)
		if already < line.quantity then
			rowButton(row, 2, Strings.get("echange_ajouter"), Theme.colors.accent, function()
				setLine(state, line.key, already + 1)
			end)
			if line.quantity > 1 then
				rowButton(row, 1, Strings.get("echange_tout"), Theme.colors.accent, function()
					setLine(state, line.key, line.quantity)
				end)
			end
		end
	end
	if #state.bag == 0 then
		note(content, order + 1, Strings.get("echange_sac_vide"))
	end
	if pages > 1 then
		local pager = wideRow(content, order + 2)
		local function turn(rank: number, key: string, step: number)
			local button = Theme.button(
				pager,
				Strings.get(key),
				Theme.colors.accent,
				UDim2.new(0.5, -Theme.gap, 0, Theme.touchSize)
			)
			button.LayoutOrder = rank
			button.Activated:Connect(function()
				bagPage += step
				refresh()
			end)
		end
		turn(1, "echange_precedent", -1)
		turn(2, "echange_suivant", 1)
	end
end

function EchangePage.build(content: ScrollingFrame)
	local state: any = TradeController.state()
	if message ~= "" then
		note(content, 1, message)
	end
	if state.inTrade and state.you ~= nil and state.other ~= nil then
		buildTrade(content, state)
	else
		buildLobby(content, state)
	end
end

function EchangePage.start()
	if hooked then
		return
	end
	hooked = true
	TradeController.onChanged(function(state)
		if state.last == "done" then
			message = Strings.get("echange_fait")
			bagPage = 1
		elseif state.last == "cancelled" then
			message = Strings.get("echange_abandon")
			bagPage = 1
		end
		refresh()
	end)
	Players.PlayerAdded:Connect(refresh)
	Players.PlayerRemoving:Connect(function()
		task.defer(refresh)
	end)
end

return EchangePage
