--!strict
-- Bandeau de butin : liste ce qu'on vient de recevoir (boss, coffre), puis s'efface.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ArmorData = require(Shared.data.ArmorData)
local HudCurtain = require(script.Parent.HudCurtain)
local HudLayout = require(Shared.logic.HudLayout)
local ItemIcon = require(script.Parent.ItemIcon)
local RetoursCombat = require(Shared.logic.RetoursCombat)
local RetoursTextes = require(Shared.data.textes.RetoursCombat)
local Strings = require(Shared.data.Strings)
local Noms = require(Shared.data.textes.Noms)
local WeaponCatalog = require(Shared.data.WeaponCatalog)
local RemoteClient = require(script.Parent.Parent.controllers.RemoteClient)
local Texte = require(script.Parent.Texte)
local Theme = require(script.Parent.Theme)
local TouchMode = require(script.Parent.TouchMode)

local LootToast = {}

-- Écart entre deux lignes de butin au doigt (s) : on les lit une à une.
local LINE_DELAY = 0.35

local COLORS = Theme.night.rarity

-- Comme ui/Texte : tant que textes/RetoursCombat n'est pas inscrit dans StringsExtra, lecture directe.
local function retoursText(key: string, ...: any): string
	if Strings.has(key) then
		return Strings.get(key, ...)
	end
	local pack: { [string]: string } = if Strings.getLanguage() == "en"
		then RetoursTextes.en
		else RetoursTextes.fr
	return string.format(pack[key] or key, ...)
end

local function itemName(defId: string): string
	local piece = ArmorData.byId[defId]
	if piece then
		return Noms.dire(piece.name)
	end
	for _, weapon in WeaponCatalog.weapons do
		if weapon.id == defId then
			return Noms.dire(weapon.name)
		end
	end
	return defId
end

local function materialName(id: string): string
	local ok, text = pcall(ItemIcon.materialName, id)
	return if ok then text else id
end

local announceLine: ((text: string, color: Color3) -> ())? = nil

local announceGroup: ((key: string, amount: number, textKey: string) -> ())? = nil

-- Ligne groupée (« +12 expérience ») : les gains proches s'ajoutent à la même ligne. `textKey` est une clé
-- de textes/RetoursCombat. Sans effet avant le démarrage.
function LootToast.group(key: string, amount: number, textKey: string)
	if announceGroup ~= nil and amount > 0 then
		announceGroup(key, amount, textKey)
	end
end

-- Annonce d'une ligne (passeur, quête...) dans la même file que le butin. Sans effet avant le démarrage.
function LootToast.announce(text: string)
	if announceLine ~= nil then
		announceLine(text, Theme.night.text)
	end
end

function LootToast.start()
	local touch = TouchMode.isTouch()
	local player = Players.LocalPlayer
	local gui = Instance.new("ScreenGui")
	gui.Name = "LootToast"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 20
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	HudCurtain.add(gui)
	local list = Instance.new("Frame")
	list.AnchorPoint = Vector2.new(0.5, 1)
	list.Position = UDim2.fromScale(0.5, 0.82)
	list.Size = UDim2.fromOffset(420, 0)
	if touch then
		-- Tactile : la bande du haut (HudLayout.band), où le guide s'efface. En bas, le joystick et la minimap prennent la
		-- place. Les lignes arrivent l'une après l'autre : la liste ne descend jamais jusqu'aux compétences.
		list.AnchorPoint = Vector2.new(0, 0)
		list.Position = UDim2.fromOffset(HudLayout.band.left, HudLayout.band.top)
		list.Size = UDim2.fromOffset(HudLayout.band.width, 0)
	end
	list.AutomaticSize = Enum.AutomaticSize.Y
	list.BackgroundTransparency = 1
	list.Parent = gui
	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.VerticalAlignment = if touch
		then Enum.VerticalAlignment.Top
		else Enum.VerticalAlignment.Bottom
	layout.Padding = UDim.new(0, 4)
	layout.Parent = list
	local counter = 0

	-- Place libre pour les lignes (px) : sous la barre du boss s'il y en a une, au-dessus des capacités d'armure.
	local function room(): number
		local boss = player:GetAttribute("BossBarVisible") == true
		local top = HudLayout.lootTop(boss)
		list.Position = UDim2.fromOffset(HudLayout.band.left, top)
		return HudLayout.lootRoom(gui.AbsoluteSize.Y, boss)
	end

	local function line(text: string, color: Color3): TextLabel
		counter += 1
		local label = Instance.new("TextLabel")
		label.LayoutOrder = counter
		label.Size = UDim2.new(1, 0, 0, 24)
		label.BackgroundColor3 = Theme.night.panel
		label.BackgroundTransparency = 0.25
		label.TextColor3 = color
		label.Font = Theme.fonts.body
		label.TextSize = if touch then 15 else 17
		label.Text = text
		if touch then
			-- Colonne étroite : la ligne passe à la ligne au lieu de déborder.
			label.TextWrapped = true
			label.AutomaticSize = Enum.AutomaticSize.Y
			local pad = Instance.new("UIPadding")
			pad.PaddingLeft = UDim.new(0, 4)
			pad.PaddingRight = UDim.new(0, 4)
			pad.PaddingTop = UDim.new(0, 2)
			pad.PaddingBottom = UDim.new(0, 2)
			pad.Parent = label
		end
		label.Parent = list
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 6)
		corner.Parent = label
		task.delay(5, function()
			local tween = TweenService:Create(
				label,
				TweenInfo.new(0.6),
				{ TextTransparency = 1, BackgroundTransparency = 1 }
			)
			tween:Play()
			tween.Completed:Wait()
			label:Destroy()
		end)
		return label
	end

	type Group = { total: number, at: number, created: number, label: TextLabel?, entry: any }
	local groups: { [string]: Group } = {}
	local pending: { { text: string, color: Color3, group: Group? } } = {}
	local flowing = false
	local function flow()
		if flowing then
			return
		end
		flowing = true
		player:SetAttribute("LootVisible", true)
		while #pending > 0 do
			-- Une fenêtre ouverte cache le butin : il attend qu'on puisse le lire.
			local free = not touch or layout.AbsoluteContentSize.Y + HudLayout.LOOT_LINE <= room()
			if free and not HudCurtain.covered() then
				local nextLine = table.remove(pending, 1) :: any
				local label = line(nextLine.text, nextLine.color)
				local group: Group? = nextLine.group
				if group then
					group.label, group.entry, group.created = label, nil, os.clock()
				end
			end
			task.wait(if touch or HudCurtain.covered() then LINE_DELAY else 0)
		end
		while list:FindFirstChildOfClass("TextLabel") ~= nil and #pending == 0 do
			task.wait(0.2)
		end
		flowing = false
		if #pending > 0 then
			task.spawn(flow)
		else
			player:SetAttribute("LootVisible", false)
		end
	end
	local function say(text: string, color: Color3)
		table.insert(pending, { text = text, color = color })
	end
	announceGroup = function(key: string, amount: number, textKey: string)
		local now = os.clock()
		local group = groups[key]
		if group then
			local label = group.label
			local alive = group.entry ~= nil
				or (
					label ~= nil
					and label.Parent ~= nil
					and now - group.created < RetoursCombat.GROUP_MAX_AGE
				)
			if alive and now - group.at < RetoursCombat.GROUP_SECONDS then
				group.total += amount
				group.at = now
				local text = retoursText(textKey, group.total)
				if group.entry then
					group.entry.text = text
				elseif label then
					label.Text = text
				end
				return
			end
		end
		local fresh: Group = { total = amount, at = now, created = now, label = nil, entry = nil }
		local entry =
			{ text = retoursText(textKey, amount), color = Theme.night.warn, group = fresh }
		fresh.entry = entry
		groups[key] = fresh
		table.insert(pending, entry)
		task.spawn(flow)
	end
	announceLine = function(text: string, color: Color3)
		say(text, color)
		task.spawn(flow)
	end

	RemoteClient.listen("LootReceived", function(payload: any)
		local title = Texte.get(
			if payload.source == "boss" then "interfaces_butin_boss" else "interfaces_butin_coffre"
		)
		say(title, Theme.night.text)
		if payload.ecus > 0 then
			say(Texte.get("interfaces_butin_ecus", payload.ecus), Theme.night.warn)
		end
		for _, material in payload.materials do
			say(`+{material.count} {materialName(material.id)}`, COLORS.commun)
		end
		for _, item in payload.items do
			say(
				`{itemName(item.defId)} ({Strings.get("item_rarity_" .. item.rarity)})`,
				COLORS[item.rarity] or COLORS.commun
			)
		end
		if payload.full then
			say(Texte.get("interfaces_butin_plein"), Theme.night.bad)
		end
		task.spawn(flow)
	end)
end

return LootToast
