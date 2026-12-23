--!strict
-- Page Classes : catalogue des 63 classes, état de possession, achat des classes communes.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ClassData = require(Shared.data.ClassData)
local Strings = require(Shared.data.Strings)
local RemoteClient = require(script.Parent.Parent.Parent.controllers.RemoteClient)
local State = require(script.Parent.Parent.Parent.controllers.State)
local PageManager = require(script.Parent.Parent.PageManager)
local RarityFrame = require(script.Parent.Parent.RarityFrame)
local Theme = require(script.Parent.Parent.Theme)

local ClassesPage = {}

-- Au doigt : lignes plus hautes, texte du détail sur deux lignes, et le texte s'arrête avant le bouton
-- « Acheter » (130 px) ou l'étiquette de possession (110 px) pour ne jamais passer dessous.
local TOUCH = PageManager.touch
local ROW_HEIGHT = if TOUCH then 76 else 56
local RESERVED = 148

local message = ""

function ClassesPage.build(content: ScrollingFrame)
	local classes = State.classes
	if classes == nil then
		PageManager.stateCard(
			content,
			"loading",
			Strings.get("ui_etat_chargement"),
			Strings.get("ui_etat_chargement_indice")
		)
		return
	end
	local order = 0
	local function nextOrder(): number
		order += 1
		return order
	end

	local current = Theme.title(
		content,
		if classes.classId
			then Strings.get("classes_current", Strings.get("class_" .. classes.classId))
			else Strings.get("classes_none")
	)
	current.LayoutOrder = nextOrder()
	local hint = Theme.label(
		content,
		Strings.get("classes_shop_hint", classes.price),
		13,
		Theme.colors.muted
	)
	hint.LayoutOrder = nextOrder()
	if message ~= "" then
		local note = Theme.label(content, message, 14, Theme.colors.warn)
		note.LayoutOrder = nextOrder()
	end

	local owned: { [string]: string } = {}
	for _, book in classes.books do
		owned[book.classId] = book.state
	end

	for _, rarity in ClassData.rarityOrder do
		local rule = ClassData.rarities[rarity]
		local header = Theme.title(
			content,
			string.format("%s (%d)", Strings.get("rarity_" .. rarity), rule.count)
		)
		header.TextColor3 = RarityFrame.textColor(rarity)
		header.LayoutOrder = nextOrder()
		for _, def in ClassData.classes do
			if def.rarity == rarity then
				local row =
					Theme.frame(content, Theme.colors.panelAlt, UDim2.new(1, 0, 0, ROW_HEIGHT))
				row.LayoutOrder = nextOrder()
				Theme.corner(row)
				if owned[def.id] == "equipped" then
					Theme.stroke(row, Theme.colors.good)
				end
				local name = Theme.label(
					row,
					Strings.get("class_" .. def.id),
					15,
					RarityFrame.textColor(rarity, Theme.colors.panelAlt)
				)
				name.Font = Theme.fonts.title
				name.Position = UDim2.fromOffset(12, 6)
				local reserved = if TOUCH and (owned[def.id] ~= nil or rarity == "commune")
					then RESERVED
					else 0
				name.Size = if TOUCH
					then UDim2.new(1, -(12 + math.max(reserved, 12)), 0, 20)
					else UDim2.new(0.6, 0, 0, 18)
				name.AutomaticSize = Enum.AutomaticSize.None
				local bonuses = {}
				for _, stat in def.stats do
					table.insert(
						bonuses,
						Strings.get(
							"classes_bonus_line",
							math.floor(rule.statBonus * 100 + 0.5),
							Strings.get("stat_" .. stat)
						)
					)
				end
				local detail = Theme.label(
					row,
					Strings.get("classes_domain_" .. def.domain)
						.. "  -  "
						.. table.concat(bonuses, ", "),
					12,
					Theme.colors.muted
				)
				detail.Position = UDim2.fromOffset(12, if TOUCH then 30 else 28)
				detail.Size = if TOUCH
					then UDim2.new(1, -(12 + math.max(reserved, 12)), 0, 40)
					else UDim2.new(0.75, 0, 0, 22)
				if TOUCH then
					detail.TextYAlignment = Enum.TextYAlignment.Top
				end
				detail.AutomaticSize = Enum.AutomaticSize.None
				if owned[def.id] ~= nil then
					local tag = Theme.label(
						row,
						Strings.get(
							if owned[def.id] == "equipped"
								then "inv_equipped_tag"
								else "classes_owned"
						),
						13,
						Theme.colors.good
					)
					tag.TextXAlignment = Enum.TextXAlignment.Right
					tag.AnchorPoint = Vector2.new(1, 0.5)
					tag.Position = UDim2.new(1, -12, 0.5, 0)
					tag.Size = UDim2.fromOffset(110, 20)
					tag.AutomaticSize = Enum.AutomaticSize.None
				elseif rarity == "commune" then
					local buy = Theme.button(
						row,
						Strings.get("classes_buy", classes.price),
						Theme.colors.good,
						UDim2.fromOffset(130, if TOUCH then Theme.touchSize else 36)
					)
					buy.AnchorPoint = Vector2.new(1, 0.5)
					buy.Position = UDim2.new(1, -10, 0.5, 0)
					buy.Activated:Connect(function()
						local ok, result = RemoteClient.invoke("BuyClassBook", def.id)
						if ok and result ~= nil and result.ok == false then
							message = Strings.get("hud_error_" .. tostring(result.reason))
						else
							message = ""
						end
						PageManager.refresh()
					end)
				end
			end
		end
	end
end

return ClassesPage
