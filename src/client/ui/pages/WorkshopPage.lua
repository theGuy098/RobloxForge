--!strict
-- Page Atelier : métiers, recettes d'artisanat et consommables (utiliser). La boutique des marchands est dans la page Boutique.
-- Le serveur décide de tout ; la page n'envoie que des intentions.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Strings = require(Shared.data.Strings)
local Noms = require(Shared.data.noms.Noms)
local CraftRecipeData = require(Shared.data.CraftRecipeData)
local MaterialData = require(Shared.data.MaterialData)
local ServerConfig = require(Shared.data.ServerConfig)
local ItemStats = require(Shared.logic.ItemStats)
local RemoteClient = require(script.Parent.Parent.Parent.controllers.RemoteClient)
local State = require(script.Parent.Parent.Parent.controllers.State)
local ItemIcon = require(script.Parent.Parent.ItemIcon)
local PageListeFiche = require(script.Parent.Parent.PageListeFiche)
local PageManager = require(script.Parent.Parent.PageManager)
local Theme = require(script.Parent.Parent.Theme)

local WorkshopPage = {}

local message = ""
local messageIsError = false
-- Page unique : ligne choisie, et la ligne que concerne le dernier message.
local view = PageListeFiche.newView()
view.filter = "recipes"
local messageFor = ""

local function nameOf(kind: string, id: string): string
	return Noms.dire(Strings.get(kind .. "_" .. id))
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
	messageFor = remote .. ":" .. tostring((...))
	local ok, result = RemoteClient.invoke(remote, ...)
	if not ok or result == nil then
		return
	end
	if result.ok then
		local xp = if result.extra and result.extra.xpGained then result.extra.xpGained else 0
		message = Strings.get("workshop_done", xp)
		messageIsError = false
	else
		messageIsError = true
		message = Strings.get("craft_err_" .. tostring(result.reason))
	end
	PageManager.refresh()
end

-- ───── Page unique (drapeau pageUnique) : liste, fiche, un seul bouton ─────

local materialById: { [string]: any } = {}
for _, material in MaterialData.materials do
	materialById[material.id] = material
end

local WHERE_KEY: { [string]: string } = {
	mine = "pages_src_mine",
	coupe = "pages_src_coupe",
	cueillette = "pages_src_cueillette",
	champ = "pages_src_champ",
	boutique = "pages_src_boutique",
	coffre = "pages_src_coffre",
	boss = "pages_src_boss",
	creature = "pages_src_monstre",
	silhouette = "pages_src_monstre",
	essence = "pages_src_monstre",
	monstre = "pages_src_monstre",
	chasse = "pages_src_monstre",
	atelier = "pages_src_atelier",
}

-- Le moyen d'obtenir un matériau : la recette qui le fabrique, sinon sa source et sa provenance.
-- Aucun nom de boss ou de créature : rien de l'histoire n'est annoncé d'avance.
local function whereToFind(materialId: string): string?
	local text = PageListeFiche.text
	for _, recipe in CraftRecipeData.recipes do
		local output = recipe.output
		if not recipe.hidden and output.kind == "material" and output.id == materialId then
			return text("pages_fabriquer_le", nameOf("station", recipe.station))
		end
	end
	local material = materialById[materialId]
	if material == nil then
		return nil
	end
	local codes = {}
	if material.source then
		table.insert(codes, material.source)
	end
	for _, code in material.provenance or {} do
		table.insert(codes, code)
	end
	local places, seen = {}, {}
	for _, code in codes do
		local key = WHERE_KEY[string.match(code, "^%a+") or ""]
		if key and not seen[key] and #places < 2 then
			seen[key] = true
			table.insert(places, text(key))
		end
	end
	if #places == 0 then
		return nil
	end
	return text("pages_trouve", table.concat(places, ", "))
end

-- Toutes les raretés d'un matériau comptent (Crafting.ownedWithRarities).
local function ownedMaterials(state: any): { [string]: number }
	local owned: { [string]: number } = {}
	for _, material in state.materials do
		local base = ItemStats.parseMaterialKey(material.id)
		owned[base] = (owned[base] or 0) + material.count
	end
	return owned
end

local function iconOf(spec: ItemIcon.Spec): (Instance, number) -> GuiObject
	return function(parent: Instance, size: number): GuiObject
		local icon = ItemIcon.create(parent, spec, size)
		icon.Active = false
		return icon
	end
end

local function recipeEntry(
	state: any,
	owned: { [string]: number },
	recipe: any
): (PageListeFiche.Row, () -> PageListeFiche.Fiche)
	local text = PageListeFiche.text
	local output = recipe.output
	local kind = if output.kind == "material" then "material" else "consumable"
	local name = nameOf(kind, output.id)
	local icon = iconOf({ kind = output.kind, id = output.id })
	local skill = state.skills[recipe.station]
	local station = nameOf("station", recipe.station)
	local missingId: string?, missing = nil, 0
	for _, input in recipe.inputs do
		local short = input.count - (owned[input.material] or 0)
		if short > 0 and missingId == nil then
			missingId, missing = input.material, short
		end
	end
	local reason: string?, how: string? = nil, nil
	if skill and skill.level < recipe.level then
		reason = text("pages_metier_requis", station, recipe.level)
		how = text("pages_metier_monter")
	elseif missingId then
		reason = text("pages_il_manque", missing, ItemIcon.materialName(missingId))
		how = whereToFind(missingId)
	end
	local id = "CraftRecipe:" .. recipe.id
	local entry: PageListeFiche.Row = {
		id = id,
		title = name,
		note = reason or text("pages_pret"),
		tone = if reason then "negatif" else "positif",
		filter = "recipes",
		icon = icon,
	}
	return entry,
		function(): PageListeFiche.Fiche
			local notes = { text("pages_donne", output.count, name) }
			for _, input in recipe.inputs do
				table.insert(
					notes,
					text(
						"pages_ingredient",
						ItemIcon.materialName(input.material),
						owned[input.material] or 0,
						input.count
					)
				)
			end
			return {
				title = name,
				subtitle = text("pages_station", station, recipe.level),
				icon = icon,
				notes = notes,
				action = {
					caption = reason or text("pages_fabriquer"),
					blocked = reason ~= nil,
					how = if reason
						then how
						elseif messageIsError and messageFor == id then message
						else nil,
					run = function()
						call("CraftRecipe", recipe.id)
					end,
				},
			}
		end
end

local function buildUnique(content: ScrollingFrame)
	local text = PageListeFiche.text
	local state = State.crafting
	local rows: { PageListeFiche.Row } = {}
	local fiches: { [string]: () -> PageListeFiche.Fiche } = {}
	local empty = text("pages_recettes_vide")
	if view.filter == "conso" then
		empty = Strings.get("workshop_empty")
		for _, owned in state.consumables do
			local id = "UseConsumable:" .. owned.id
			local name = nameOf("consumable", owned.id)
			local icon = iconOf({ kind = "consumable", id = owned.id, count = owned.count })
			table.insert(rows, {
				id = id,
				title = `{name} ×{owned.count}`,
				filter = "conso",
				icon = icon,
			})
			fiches[id] = function(): PageListeFiche.Fiche
				return {
					title = name,
					icon = icon,
					notes = { text("pages_tu_en_as", owned.count) },
					action = {
						caption = text("pages_utiliser"),
						how = if messageIsError and messageFor == id then message else nil,
						run = function()
							call("UseConsumable", owned.id)
						end,
					},
				}
			end
		end
	elseif view.filter == "skills" then
		local activities = {}
		for activity in state.skills do
			table.insert(activities, activity)
		end
		table.sort(activities)
		for _, activity in activities do
			local skill = state.skills[activity]
			local id = "skill:" .. activity
			local name = nameOf("station", activity)
			table.insert(rows, {
				id = id,
				title = name,
				note = text("pages_metier_niveau", skill.level),
				filter = "skills",
			})
			fiches[id] = function(): PageListeFiche.Fiche
				return {
					title = name,
					subtitle = text("pages_metier_niveau", skill.level),
					notes = { text("pages_metier_xp", skill.xp, skill.xpToNext) },
				}
			end
		end
	else
		view.filter = "recipes"
		local owned = ownedMaterials(state)
		local ready, blocked = {}, {}
		for _, recipe in state.recipes do
			local entry, fiche = recipeEntry(state, owned, recipe)
			table.insert(if entry.tone == "positif" then ready else blocked, entry)
			fiches[entry.id] = fiche
		end
		-- Ce qui est prêt d'abord.
		rows = ready
		table.move(blocked, 1, #blocked, #rows + 1, rows)
	end
	local ecus = if State.player then State.player.ecus else state.ecus
	PageListeFiche.build(content, {
		help = if message ~= "" and not messageIsError then message else text("pages_atelier_aide"),
		money = Strings.get("hud_ecus_short", ecus),
		empty = empty,
		filters = {},
		tabs = {
			{ id = "recipes", label = text("pages_recettes") },
			{ id = "conso", label = text("pages_consommables") },
			{ id = "skills", label = text("pages_metiers") },
		},
		rows = rows,
		fiche = function(id: string)
			local make = fiches[id]
			return if make then make() else nil
		end,
	}, view)
end

function WorkshopPage.build(content: ScrollingFrame)
	local state = State.crafting
	if state == nil then
		return
	end
	if (ServerConfig.features :: any).pageUnique == true then
		if content:FindFirstChildOfClass("UIListLayout") == nil then
			Theme.listLayout(content, 8)
		end
		buildUnique(content)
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
