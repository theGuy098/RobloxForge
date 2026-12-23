--!strict
-- Page Atelier : métiers, recettes d'artisanat et consommables (utiliser). La boutique des marchands est dans la page Boutique.
-- Le serveur décide de tout ; la page n'envoie que des intentions.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Strings = require(Shared.data.Strings)
local RemoteClient = require(script.Parent.Parent.Parent.controllers.RemoteClient)
local State = require(script.Parent.Parent.Parent.controllers.State)
local ItemIcon = require(script.Parent.Parent.ItemIcon)
local PageManager = require(script.Parent.Parent.PageManager)
local Theme = require(script.Parent.Parent.Theme)

local WorkshopPage = {}

local message = ""

local function nameOf(kind: string, id: string): string
	return Strings.get(kind .. "_" .. id)
end

-- Ligne avec un libellé à gauche et un bouton d'action à droite.
local function row(
	content: ScrollingFrame,
	order: number,
	text: string,
	caption: string,
	action: () -> (),
	icon: ItemIcon.Spec?
)
	local line = Theme.frame(
		content,
		Theme.colors.panelAlt,
		UDim2.new(1, 0, 0, if PageManager.touch then 60 else 52)
	)
	line.LayoutOrder = order
	Theme.corner(line)
	local indent = 12
	if icon then
		ItemIcon.create(line, icon, 44).Position = UDim2.fromOffset(4, 4)
		indent = 54
	end
	local label = Theme.label(line, text, 13)
	label.Position = UDim2.fromOffset(indent, 0)
	label.Size = UDim2.new(1, -128 - indent, 1, 0)
	label.AutomaticSize = Enum.AutomaticSize.None
	label.TextWrapped = true
	local button = Theme.button(
		line,
		caption,
		Theme.colors.accent,
		UDim2.fromOffset(110, if PageManager.touch then Theme.touchSize else 30)
	)
	button.AnchorPoint = Vector2.new(1, 0.5)
	button.Position = UDim2.new(1, -8, 0.5, 0)
	button.Activated:Connect(action)
	-- Au doigt, le texte (15 px minimum) peut passer sur 4 lignes : la ligne grandit avec lui.
	PageManager.growRow(line, label)
end

local function call(remote: string, ...: any)
	local ok, result = RemoteClient.invoke(remote, ...)
	if not ok or result == nil then
		return
	end
	if result.ok then
		local xp = if result.extra and result.extra.xpGained then result.extra.xpGained else 0
		message = Strings.get("workshop_done", xp)
	else
		message = Strings.get("craft_err_" .. tostring(result.reason))
	end
	PageManager.refresh()
end

function WorkshopPage.build(content: ScrollingFrame)
	local state = State.crafting
	if state == nil then
		return
	end
	local order = 0
	local function nextOrder(): number
		order += 1
		return order
	end
	local function section(title: string)
		local header = Theme.title(content, title)
		header.LayoutOrder = nextOrder()
	end

	section(Strings.get("workshop_skills"))
	local activities = {}
	for activity in state.skills do
		table.insert(activities, activity)
	end
	table.sort(activities)
	for _, activity in activities do
		local skill = state.skills[activity]
		local line = Theme.label(
			content,
			Strings.get(
				"workshop_skill_line",
				nameOf("station", activity),
				skill.level,
				skill.xp,
				skill.xpToNext
			),
			13,
			Theme.colors.muted
		)
		line.LayoutOrder = nextOrder()
	end
	if message ~= "" then
		local note = Theme.label(content, message, 14, Theme.colors.warn)
		note.LayoutOrder = nextOrder()
	end

	section(Strings.get("workshop_recipes"))
	for _, recipe in state.recipes do
		local costs = {}
		for _, input in recipe.inputs do
			table.insert(
				costs,
				string.format("%s x%d", nameOf("material", input.material), input.count)
			)
		end
		row(
			content,
			nextOrder(),
			Strings.get(
				"workshop_recipe_line",
				nameOf(
					if recipe.output.kind == "material" then "material" else "consumable",
					recipe.output.id
				),
				recipe.level,
				table.concat(costs, ", ")
			),
			Strings.get("workshop_craft"),
			function()
				call("CraftRecipe", recipe.id)
			end,
			{ kind = recipe.output.kind, id = recipe.output.id }
		)
	end

	section(Strings.get("workshop_consumables"))
	if #state.consumables == 0 then
		local empty = Theme.label(content, Strings.get("workshop_empty"), 13, Theme.colors.muted)
		empty.LayoutOrder = nextOrder()
	end
	for _, owned in state.consumables do
		row(
			content,
			nextOrder(),
			string.format("%s x%d", nameOf("consumable", owned.id), owned.count),
			Strings.get("workshop_use"),
			function()
				call("UseConsumable", owned.id)
			end,
			{ kind = "consumable", id = owned.id, count = owned.count }
		)
	end
end

return WorkshopPage
