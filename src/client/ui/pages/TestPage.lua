--!strict
-- Page Test (temporaire, Studio uniquement) : modifier chaque variable du joueur, tirer ou donner des
-- livres. Disparaîtra avant la mise en ligne (voir docs/plan_ajouts.md).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ClassData = require(Shared.data.ClassData)
local FinisherData = require(Shared.data.FinisherData)
local SkillData = require(Shared.data.SkillData)
local Strings = require(Shared.data.Strings)
local FinisherPlayer = require(script.Parent.Parent.Parent.controllers.FinisherPlayer)
local RemoteClient = require(script.Parent.Parent.Parent.controllers.RemoteClient)
local State = require(script.Parent.Parent.Parent.controllers.State)
local Cinematic = require(script.Parent.Parent.Cinematic)
local PageManager = require(script.Parent.Parent.PageManager)
local Theme = require(script.Parent.Parent.Theme)
local VfxPreview = require(script.Parent.Parent.VfxPreview)

local TestPage = {}

-- Champs, boutons et cases : 32-36 px à la souris, 44 px (Theme.touchSize) au doigt.
local CONTROL_HEIGHT = if PageManager.touch then Theme.touchSize else 32

local message = ""
local refreshPage: (() -> ())? = nil

function TestPage.setRefresh(callback: () -> ())
	refreshPage = callback
end

local function say(text: string)
	message = text
	if refreshPage ~= nil then
		refreshPage()
	end
end

local VARIABLES = {
	{ id = "level", key = "test_var_level" },
	{ id = "xp", key = "test_var_xp" },
	{ id = "ecus", key = "test_var_ecus" },
	{ id = "points", key = "test_var_points" },
	{ id = "cooldown", key = "test_var_cooldown" },
}

-- Niveau qui débloque les quatre compétences.
local ALL_SKILLS_LEVEL = SkillData.unlockLevels[#SkillData.unlockLevels]

-- Classe suivante (dans l'ordre de ClassData) qui possède des compétences.
local function nextSkillClass(): string?
	local list: { string } = {}
	for _, def in ClassData.classes do
		if SkillData.classes[def.id] then
			table.insert(list, def.id)
		end
	end
	local current = if State.classes then State.classes.classId else nil
	local index = table.find(list, current) or 0
	return list[index % #list + 1]
end

local function currentValue(id: string): number
	local player = State.player
	local classes = State.classes
	if player == nil then
		return 0
	end
	if id == "level" then
		return player.level
	elseif id == "xp" then
		return player.xp
	elseif id == "ecus" then
		return player.ecus
	elseif id == "points" then
		return player.unspentPoints
	end
	return if classes then classes.cooldown else 0
end

-- Une ligne par finition : le nom l'équipe, « Voir » la joue sur un mannequin devant soi.
local function buildFinishers(content: ScrollingFrame, nextOrder: () -> number)
	local title = Theme.title(content, FinisherData.ui.title)
	title.LayoutOrder = nextOrder()
	local equipped = Players.LocalPlayer:GetAttribute(FinisherData.attribute)
	for _, entry in FinisherData.list do
		local row = Theme.frame(content, Theme.colors.panel, UDim2.new(1, 0, 0, Theme.touchSize))
		row.BackgroundTransparency = 1
		row.LayoutOrder = nextOrder()
		local choose = Theme.button(
			row,
			if entry.id == equipped
				then string.format(FinisherData.ui.equipped, entry.name)
				else entry.name,
			Theme.colors.panelAlt,
			UDim2.new(1, -98, 1, 0)
		)
		choose.TextColor3 = Theme.colors.rarity[entry.rarity]
		choose.Activated:Connect(function()
			local ok, result = RemoteClient.invoke("SetFinisher", entry.id)
			say(
				if ok and result.ok
					then string.format(FinisherData.ui.chosen, entry.name)
					else FinisherData.ui.refused
			)
		end)
		local see =
			Theme.button(row, FinisherData.ui.preview, Theme.colors.accent, UDim2.new(0, 92, 1, 0))
		see.AnchorPoint = Vector2.new(1, 0)
		see.Position = UDim2.fromScale(1, 0)
		see.Activated:Connect(function()
			PageManager.close()
			FinisherPlayer.preview(entry.id)
		end)
	end
end

function TestPage.build(content: ScrollingFrame)
	local order = 0
	local function nextOrder(): number
		order += 1
		return order
	end

	if message ~= "" then
		local note = Theme.label(content, message, 14, Theme.colors.warn)
		note.LayoutOrder = nextOrder()
	end

	local preview = Theme.button(content, Strings.get("test_vfx"), Theme.colors.good)
	preview.LayoutOrder = nextOrder()
	preview.Activated:Connect(function()
		PageManager.close()
		VfxPreview.open()
	end)

	local skillClass = Theme.button(content, Strings.get("test_skill_class"), Theme.colors.good)
	skillClass.LayoutOrder = nextOrder()
	skillClass.Activated:Connect(function()
		local classId = nextSkillClass()
		if classId == nil then
			return
		end
		local ok, result = RemoteClient.invoke("DebugEquipClass", classId)
		if not ok or not result.ok then
			say(if ok then Strings.get("hud_error_" .. tostring(result.reason)) else "")
			return
		end
		if State.player and State.player.level < ALL_SKILLS_LEVEL then
			RemoteClient.invoke("DebugSetVar", "level", ALL_SKILLS_LEVEL)
		end
		State.refreshClasses()
		say(Strings.get("test_skill_class_done", Strings.get("class_" .. classId)))
	end)

	buildFinishers(content, nextOrder)

	local varsTitle = Theme.title(content, Strings.get("test_vars"))
	varsTitle.LayoutOrder = nextOrder()
	for _, variable in VARIABLES do
		local row = Theme.frame(
			content,
			Theme.colors.panelAlt,
			UDim2.new(1, 0, 0, math.max(46, CONTROL_HEIGHT + 6))
		)
		row.LayoutOrder = nextOrder()
		Theme.corner(row)
		local name = Theme.label(row, Strings.get(variable.key), 14)
		name.Position = UDim2.fromOffset(12, 0)
		name.Size = UDim2.fromScale(0.45, 1)
		name.AutomaticSize = Enum.AutomaticSize.None
		name.TextYAlignment = Enum.TextYAlignment.Center
		local box = Instance.new("TextBox")
		box.Text = tostring(currentValue(variable.id))
		box.Font = Theme.fonts.body
		box.TextSize = if PageManager.touch then 16 else 14
		box.TextColor3 = Theme.colors.text
		box.BackgroundColor3 = Theme.colors.panel
		box.ClearTextOnFocus = false
		box.AnchorPoint = Vector2.new(1, 0.5)
		box.Position = UDim2.new(1, -108, 0.5, 0)
		box.Size = UDim2.fromOffset(110, CONTROL_HEIGHT)
		box.Parent = row
		Theme.corner(box, 6)
		local apply = Theme.button(
			row,
			Strings.get("test_apply"),
			Theme.colors.accent,
			UDim2.fromOffset(92, CONTROL_HEIGHT)
		)
		apply.AnchorPoint = Vector2.new(1, 0.5)
		apply.Position = UDim2.new(1, -8, 0.5, 0)
		apply.Activated:Connect(function()
			local value = tonumber(box.Text)
			if value == nil then
				return
			end
			value = math.clamp(math.floor(value), 0, 1000000000)
			local ok = RemoteClient.invoke("DebugSetVar", variable.id, value)
			State.refreshClasses()
			say(if ok then Strings.get("test_ok") else "")
		end)
	end

	local replay = Theme.button(content, Strings.get("test_replay_intro"), Theme.colors.accent)
	replay.LayoutOrder = nextOrder()
	replay.Activated:Connect(function()
		PageManager.close()
		task.spawn(Cinematic.play)
	end)

	local grantMaterials =
		Theme.button(content, Strings.get("test_grant_materials"), Theme.colors.accent)
	grantMaterials.LayoutOrder = nextOrder()
	grantMaterials.Activated:Connect(function()
		RemoteClient.invoke("DebugGrantMaterials")
	end)

	local rollTitle = Theme.title(content, Strings.get("test_roll"))
	rollTitle.LayoutOrder = nextOrder()
	local rollRow =
		Theme.frame(content, Theme.colors.panel, UDim2.new(1, 0, 0, math.max(36, CONTROL_HEIGHT)))
	rollRow.BackgroundTransparency = 1
	rollRow.LayoutOrder = nextOrder()
	Theme.listLayout(rollRow, 8, true)
	local function rollButton(caption: string, count: number)
		local button =
			Theme.button(rollRow, caption, Theme.colors.accent, UDim2.new(0.33, -6, 1, 0))
		button.Activated:Connect(function()
			local ok, result = RemoteClient.invoke("DebugRollBook", count)
			if not ok or result == nil then
				return
			end
			if count == 1 then
				say(
					if result.ok
						then Strings.get(
							"test_granted",
							Strings.get("class_" .. result.classId),
							result.classId
						)
						else Strings.get("hud_error_" .. tostring(result.reason))
				)
			else
				local t = result.tally
				say(
					Strings.get(
						"test_roll_result",
						count,
						t.commune,
						t.rare,
						t.epique,
						t.legendaire
					)
				)
			end
		end)
	end
	rollButton(Strings.get("test_roll_one"), 1)
	rollButton(Strings.get("test_roll_many", 1000), 1000)
	rollButton(Strings.get("test_roll_many", 100000), 100000)

	local quest = Theme.button(content, Strings.get("test_quest"), Theme.colors.accent)
	quest.LayoutOrder = nextOrder()
	quest.Activated:Connect(function()
		local ok, result = RemoteClient.invoke("DebugGrantNonCommon")
		if ok and result ~= nil then
			say(
				if result.ok
					then Strings.get(
						"test_granted",
						Strings.get("class_" .. result.classId),
						result.classId
					)
					else Strings.get("hud_error_" .. tostring(result.reason))
			)
		end
	end)

	local arsenal = Theme.button(content, Strings.get("test_arsenal"), Theme.colors.good)
	arsenal.LayoutOrder = nextOrder()
	arsenal.Activated:Connect(function()
		PageManager.open("arsenal")
	end)

	local giveTitle = Theme.title(content, Strings.get("test_give"))
	giveTitle.LayoutOrder = nextOrder()
	local grid = Theme.frame(content, Theme.colors.panel, UDim2.fromScale(1, 0))
	grid.BackgroundTransparency = 1
	grid.AutomaticSize = Enum.AutomaticSize.Y
	grid.LayoutOrder = nextOrder()
	local layout = Instance.new("UIGridLayout")
	layout.CellSize = UDim2.new(0.5, -4, 0, math.max(30, CONTROL_HEIGHT))
	layout.CellPadding = UDim2.fromOffset(6, 6)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = grid
	for index, def in ClassData.classes do
		local give = Theme.button(grid, Strings.get("class_" .. def.id), Theme.colors.panelAlt)
		give.TextColor3 = Theme.colors.rarity[def.rarity]
		give.TextSize = if PageManager.touch then 14 else 12
		give.LayoutOrder = index
		give.Activated:Connect(function()
			local ok, result = RemoteClient.invoke("DebugGrantClass", def.id)
			if ok and result ~= nil then
				say(
					if result.ok
						then Strings.get("test_granted", Strings.get("class_" .. def.id), def.id)
						else Strings.get("hud_error_" .. tostring(result.reason))
				)
			end
		end)
	end
end

return TestPage
