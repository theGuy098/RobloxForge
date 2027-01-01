--!strict
-- La fenêtre d'un donjon (nom, niveau, groupe, récompenses, entrée) et le bouton pour en sortir. Elle affiche et
-- demande : le serveur décide de tout, et son refus s'écrit sur le bouton d'entrée.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Strings = require(Shared.data.Strings)
local Reglages = require(Shared.data.donjons.Reglages)
local HudLayout = require(Shared.logic.HudLayout)
local HudCurtain = require(script.Parent.HudCurtain)
local PageManager = require(script.Parent.PageManager)
local Theme = require(script.Parent.Theme)

export type Model = {
	nameKey: string,
	levelMin: number,
	materials: { [string]: { string } },
	party: number, -- taille du groupe du joueur, 0 s'il est seul
	blocked: () -> string?, -- raison connue du client, déjà traduite
	enter: (difficulty: string) -> string?, -- demande au serveur ; rend la raison du refus, traduite
}

local FenetreDonjon = {}

local CAPTURE, CONFIRM = "fenetreDonjon", "sortieDonjon"
local WIDTH, PADDING = 520, 14

local window: ScreenGui? = nil
local exitGui: ScreenGui? = nil
local confirmGui: ScreenGui? = nil

local function screen(name: string, order: number): ScreenGui
	local gui = Instance.new("ScreenGui")
	gui.Name = name
	gui.ResetOnSpawn = false
	gui.DisplayOrder = order
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	return gui
end

-- Carte centrée, colonne qui s'ajuste à son contenu.
local function card(gui: ScreenGui): Frame
	local frame = Theme.parchment(gui, UDim2.fromScale(0.92, 0))
	frame.Name = "Carte"
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = UDim2.fromScale(0.5, 0.5)
	frame.AutomaticSize = Enum.AutomaticSize.Y
	local limit = Instance.new("UISizeConstraint")
	limit.MaxSize = Vector2.new(WIDTH, math.huge)
	limit.Parent = frame
	local content = Instance.new("Frame")
	content.Name = "Contenu"
	content.BackgroundTransparency = 1
	content.Size = UDim2.fromScale(1, 0)
	content.AutomaticSize = Enum.AutomaticSize.Y
	content.Parent = frame
	Theme.padding(content, PADDING)
	Theme.listLayout(content, Theme.gap)
	return content
end

local function button(parent: Instance, name: string, text: string, order: number): TextButton
	local item = Theme.button(parent, text, nil, UDim2.new(1, 0, 0, Theme.touchSize))
	item.Name = name
	item.LayoutOrder = order
	item.TextWrapped = true
	return item
end

local function row(parent: Instance, order: number): Frame
	local frame = Instance.new("Frame")
	frame.BackgroundTransparency = 1
	frame.Size = UDim2.new(1, 0, 0, Theme.touchSize)
	frame.LayoutOrder = order
	frame.Parent = parent
	Theme.listLayout(frame, Theme.gap, true)
	return frame
end

function FenetreDonjon.isOpen(): boolean
	return window ~= nil
end

function FenetreDonjon.close()
	local gui = window
	window = nil
	PageManager.release(CAPTURE)
	HudCurtain.cover(CAPTURE, false)
	if gui ~= nil then
		gui:Destroy()
	end
end

local function rewards(model: Model, difficulty: string): string
	local names = {}
	local ids: { string } = model.materials[difficulty] or {}
	for _, id in ids do
		table.insert(names, Strings.get("material_" .. id))
	end
	return Strings.get("fdonjon_recompenses", table.concat(names, ", "))
end

function FenetreDonjon.open(model: Model)
	FenetreDonjon.close()
	PageManager.dismiss()
	local gui = screen("FenetreDonjon", 15)
	window = gui
	HudCurtain.cover(CAPTURE, true)
	PageManager.capture(CAPTURE, FenetreDonjon.close)
	local content = card(gui)

	local head = row(content, 1)
	local title = Theme.title(head, Strings.get(model.nameKey))
	title.Name = "Nom"
	title.AutomaticSize = Enum.AutomaticSize.None
	title.Size = UDim2.new(1, -(Theme.touchSize + Theme.gap), 1, 0)
	title.LayoutOrder = 1
	local close = Theme.button(
		head,
		"X",
		Theme.colors.accentDeep,
		UDim2.fromOffset(Theme.touchSize, Theme.touchSize)
	)
	close.Name = "Fermer"
	close.LayoutOrder = 2
	close.Activated:Connect(FenetreDonjon.close)

	local facts = {
		Strings.get("fdonjon_niveau", model.levelMin),
		Strings.get("fdonjon_groupe", 1, Reglages.maxPlayers),
	}
	if model.party > 0 then
		table.insert(facts, Strings.get("fdonjon_groupe_toi", model.party))
	end
	local info = Theme.label(content, table.concat(facts, "  ·  "), 16, Theme.colors.muted)
	info.Name = "Infos"
	info.LayoutOrder = 2

	local choices = row(content, 3)
	local reward = Theme.label(content, "", 16)
	reward.Name = "Recompenses"
	reward.LayoutOrder = 4
	local enter = button(content, "Entrer", "", 5)

	local difficulty = Reglages.difficultyOrder[1]
	local refused: { [string]: string } = {}
	local pending = false
	local tabs: { [string]: TextButton } = {}

	local function refresh()
		for id, tab in tabs do
			tab.BackgroundColor3 = if id == difficulty
				then Theme.colors.accentDeep
				else Theme.colors.accent
			tab.TextColor3 = Theme.textOn(tab.BackgroundColor3)
		end
		reward.Text = rewards(model, difficulty)
		local reason = model.blocked() or refused[difficulty]
		enter.Text = if pending
			then Strings.get("fdonjon_entree")
			else reason or Strings.get("fdonjon_entrer")
		PageManager.setInactive(enter, pending or reason ~= nil)
	end

	local count = #Reglages.difficultyOrder
	for index, id in Reglages.difficultyOrder do
		local tab = Theme.button(
			choices,
			Strings.get("donjon_" .. id),
			nil,
			UDim2.new(1 / count, -math.ceil(Theme.gap * (count - 1) / count), 1, 0)
		)
		tab.Name = id
		tab.LayoutOrder = index
		tabs[id] = tab
		tab.Activated:Connect(function()
			difficulty = id
			refresh()
		end)
	end

	enter.Activated:Connect(function()
		if pending or model.blocked() ~= nil then
			return
		end
		pending = true
		-- Le même choix peut avoir changé côté serveur (potion achetée, difficulté finie) : on redemande.
		refused[difficulty] = nil
		refresh()
		local asked = difficulty
		task.spawn(function()
			local reason = model.enter(asked)
			if window ~= gui then
				return
			end
			pending = false
			if reason == nil then
				FenetreDonjon.close()
			else
				refused[asked] = reason
				refresh()
			end
		end)
	end)
	refresh()
end

local function closeConfirm()
	local gui = confirmGui
	confirmGui = nil
	PageManager.release(CONFIRM)
	HudCurtain.cover(CONFIRM, false)
	if gui ~= nil then
		gui:Destroy()
	end
end

local function confirm(leave: (reason: string) -> boolean)
	closeConfirm()
	PageManager.dismiss()
	local gui = screen("SortieDonjon", 15)
	confirmGui = gui
	HudCurtain.cover(CONFIRM, true)
	PageManager.capture(CONFIRM, closeConfirm)
	local content = card(gui)
	local title = Theme.title(content, Strings.get("fdonjon_quitter_titre"))
	title.LayoutOrder = 1
	local busy = false
	for index, choice in
		{
			{ name = "Sortir", key = "fdonjon_sortir", reason = "sortie" },
			{ name = "Abandonner", key = "fdonjon_abandonner", reason = "abandon" },
		}
	do
		local item = button(content, choice.name, Strings.get(choice.key), 1 + index)
		item.Activated:Connect(function()
			if busy then
				return
			end
			busy = true
			task.spawn(function()
				local ok = leave(choice.reason)
				busy = false
				if confirmGui ~= gui then
					return
				end
				if ok then
					closeConfirm()
					FenetreDonjon.setInside(false, leave)
				else
					item.Text = Strings.get("fdonjon_echec")
				end
			end)
		end)
	end
	button(content, "Rester", Strings.get("fdonjon_rester"), 4).Activated:Connect(closeConfirm)
end

-- Affiche ou retire le bouton « Quitter » (dedans ou non).
function FenetreDonjon.setInside(inside: boolean, leave: (reason: string) -> boolean)
	if not inside then
		closeConfirm()
		if exitGui ~= nil then
			exitGui:Destroy()
			exitGui = nil
		end
		return
	end
	if exitGui ~= nil then
		return
	end
	local gui = screen("BoutonSortieDonjon", 6)
	exitGui = gui
	HudCurtain.add(gui)
	local item = Theme.button(
		gui,
		Strings.get("fdonjon_quitter"),
		Theme.colors.accentDeep,
		UDim2.fromOffset(96, Theme.touchSize)
	)
	item.Name = "Quitter"
	item.AnchorPoint = Vector2.new(0.5, 0)
	-- En haut au milieu ; sous la barre du boss quand elle est là.
	local function place()
		local boss = Players.LocalPlayer:GetAttribute("BossBarVisible") == true
		item.Position = UDim2.new(0.5, 0, 0, if boss then HudLayout.lootTop(true) else 4)
	end
	local watch = Players.LocalPlayer:GetAttributeChangedSignal("BossBarVisible"):Connect(place)
	item.Destroying:Once(function()
		watch:Disconnect()
	end)
	place()
	item.Activated:Connect(function()
		confirm(leave)
	end)
end

return FenetreDonjon
