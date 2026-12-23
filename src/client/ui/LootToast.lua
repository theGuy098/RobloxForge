--!strict
-- Bandeau de butin : liste ce qu'on vient de recevoir (boss, coffre), puis s'efface.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ArmorData = require(Shared.data.ArmorData)
local ItemIcon = require(script.Parent.ItemIcon)
local Strings = require(Shared.data.Strings)
local WeaponCatalog = require(Shared.data.WeaponCatalog)
local RemoteClient = require(script.Parent.Parent.controllers.RemoteClient)
local Theme = require(script.Parent.Theme)
local TouchMode = require(script.Parent.TouchMode)

local LootToast = {}

local COLORS: { [string]: Color3 } = {
	commun = Theme.colors.rarityNight.commun,
	rare = Theme.colors.rarityNight.rare,
	epique = Theme.colors.rarityNight.epique,
	legendaire = Theme.colors.rarityNight.legendaire,
}

local function itemName(defId: string): string
	local piece = ArmorData.byId[defId]
	if piece then
		return piece.name
	end
	for _, weapon in WeaponCatalog.weapons do
		if weapon.id == defId then
			return weapon.name
		end
	end
	return defId
end

local function materialName(id: string): string
	local ok, text = pcall(ItemIcon.materialName, id)
	return if ok then text else id
end

function LootToast.start()
	local touch = TouchMode.isTouch()
	local gui = Instance.new("ScreenGui")
	gui.Name = "LootToast"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 20
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	local list = Instance.new("Frame")
	list.AnchorPoint = Vector2.new(0.5, 1)
	list.Position = UDim2.fromScale(0.5, 0.82)
	list.Size = UDim2.fromOffset(420, 0)
	if touch then
		-- Tactile : coin bas gauche, au bord de la barre d'état (la zone centrale est prise par les
		-- compétences et les boutons de combat). 22 % de la largeur, entre 120 et 220 px.
		list.AnchorPoint = Vector2.new(0, 1)
		list.Position = UDim2.new(0, 12, 1, -12)
		list.Size = UDim2.fromScale(0.22, 0)
		local limit = Instance.new("UISizeConstraint")
		limit.MinSize = Vector2.new(120, 0)
		limit.MaxSize = Vector2.new(220, 10000)
		limit.Parent = list
	end
	list.AutomaticSize = Enum.AutomaticSize.Y
	list.BackgroundTransparency = 1
	list.Parent = gui
	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.VerticalAlignment = Enum.VerticalAlignment.Bottom
	layout.Padding = UDim.new(0, 4)
	layout.Parent = list
	local counter = 0

	local function line(text: string, color: Color3)
		counter += 1
		local label = Instance.new("TextLabel")
		label.LayoutOrder = counter
		label.Size = UDim2.new(1, 0, 0, 24)
		label.BackgroundColor3 = Theme.colors.night
		label.BackgroundTransparency = 0.25
		label.TextColor3 = color
		label.Font = Enum.Font.GothamBold
		label.TextSize = if touch then 14 else 17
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
	end

	RemoteClient.listen("LootReceived", function(payload: any)
		local title = if payload.source == "boss" then "Butin du boss" else "Coffre ouvert"
		line(title, Theme.colors.cream)
		if payload.ecus > 0 then
			line(`+{payload.ecus} écus`, Theme.colors.cream)
		end
		for _, material in payload.materials do
			line(`+{material.count} {materialName(material.id)}`, COLORS.commun)
		end
		for _, item in payload.items do
			line(
				`{itemName(item.defId)} ({Strings.get("item_rarity_" .. item.rarity)})`,
				COLORS[item.rarity] or COLORS.commun
			)
		end
		if payload.full then
			line("Sac plein : certains équipements sont perdus.", Theme.colors.badNight)
		end
	end)
end

return LootToast
