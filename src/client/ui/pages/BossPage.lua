--!strict
-- Page Boss (drapeau pageBoss) : le tableau des boss. Le serveur n'envoie que les boss rencontrés ; les autres ne
-- sont que des « ??? ». Les chances viennent du serveur, qui les tire des données du butin.
--
-- Branchement : PageManager.register(gui, BossPage.id, BossPage.titleKey, BossPage.build).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Strings = require(Shared.data.Strings)
local Textes = require(Shared.data.textes.CompetencesBoss)
local RemoteClient = require(script.Parent.Parent.Parent.controllers.RemoteClient)
local ItemIcon = require(script.Parent.Parent.ItemIcon)
local PageListeFiche = require(script.Parent.Parent.PageListeFiche)
local PageManager = require(script.Parent.Parent.PageManager)
local Theme = require(script.Parent.Parent.Theme)

local BossPage = {}

BossPage.id = "boss"
BossPage.titleKey = "boss_titre"

-- On ne redemande pas la liste plus souvent (secondes).
local FRESH_SECONDS = 5
local RARITIES = { "commun", "rare", "epique", "legendaire" }
local DIFFICULTIES = { "histoire", "normale", "heroique" }

local view = PageListeFiche.newView()
local bosses: { any }? = nil
local failed = false
local busy = false
local askedAt = -math.huge

local function text(key: string, ...: any): string
	if Strings.has(key) then
		return Strings.get(key, ...)
	end
	local pack: any = if Strings.getLanguage() == "en" then Textes.en else Textes.fr
	local template = pack[key]
	if template == nil then
		return key
	end
	return if select("#", ...) == 0 then template else string.format(template, ...)
end

-- « 45 », « 7.2 », « 0.3 » : une décimale au plus, sans zéro inutile.
local function percent(chance: number): string
	local value = string.format("%.1f", chance * 100)
	return (string.gsub(value, "%.0$", ""))
end

local function amount(row: any): string
	return if row.min == row.max then tostring(row.min) else `{row.min}-{row.max}`
end

local function fetch()
	if busy or os.clock() - askedAt < FRESH_SECONDS then
		return
	end
	busy = true
	askedAt = os.clock()
	task.spawn(function()
		local sent, result = RemoteClient.invoke("BossListe")
		busy = false
		failed = not (sent and type(result) == "table" and type(result.bosses) == "table")
		if not failed then
			bosses = result.bosses
		end
		if PageManager.current() == BossPage.id then
			PageManager.refresh()
		end
	end)
end

local function name(boss: any): string
	return if boss.nameKey then Strings.get(boss.nameKey) else boss.name
end

local function emblem(known: boolean)
	return function(parent: Instance, size: number): GuiObject
		local tile = Theme.frame(
			parent,
			if known then Theme.colors.accent else Theme.colors.panelAlt,
			UDim2.fromOffset(size, size)
		)
		tile.Name = "BossIcon"
		Theme.corner(tile, 8)
		Theme.stroke(tile, Theme.colors.trim, 2)
		local mark = Theme.label(tile, if known then "!" else "?", math.floor(size * 0.6))
		mark.TextSize = math.floor(size * 0.6)
		mark.TextColor3 = Theme.textOn(tile.BackgroundColor3)
		mark.AutomaticSize = Enum.AutomaticSize.None
		mark.Size = UDim2.fromScale(1, 1)
		mark.Font = Theme.fonts.title
		mark.TextXAlignment = Enum.TextXAlignment.Center
		mark.TextYAlignment = Enum.TextYAlignment.Center
		return tile
	end
end

local function materialLine(row: any): string
	return text("boss_ligne", ItemIcon.materialName(row.id), percent(row.chance), amount(row))
end

local function notes(boss: any): { string }
	local list: { string } = {
		if boss.placeKey or boss.place
			then text("boss_lieu", if boss.placeKey then Strings.get(boss.placeKey) else boss.place)
			else "",
		if boss.kills > 0 then text("boss_battu", boss.kills) else text("boss_jamais_battu"),
		text("boss_butin"),
	}
	if boss.byDifficulty then
		for _, difficulty in DIFFICULTIES do
			table.insert(list, text("boss_difficulte_" .. difficulty))
			for _, row in boss.byDifficulty[difficulty] or {} do
				table.insert(list, materialLine(row))
			end
		end
		table.insert(list, text("boss_delai", math.floor(boss.delaySeconds / 60)))
		return list
	end
	for _, row in boss.drops do
		table.insert(list, materialLine(row))
	end
	local pieces: { string } = {}
	for index, chance in boss.equipment do
		table.insert(pieces, text("boss_equipement_rang", percent(chance), index))
	end
	table.insert(list, text("boss_equipement", table.concat(pieces, " · ")))
	local shares: { string } = {}
	for _, rarity in RARITIES do
		table.insert(
			shares,
			`{Strings.get("item_rarity_" .. rarity)} {percent(boss.rarity[rarity])} %`
		)
	end
	table.insert(list, text("boss_rarete", table.concat(shares, " · ")))
	table.insert(list, text("boss_partage"))
	return list
end

function BossPage.build(content: ScrollingFrame)
	fetch()
	local list = bosses
	if list == nil or #list == 0 then
		content.ScrollingEnabled = true
		if list == nil and not failed then
			PageManager.stateCard(content, "loading", text("boss_chargement"))
			return
		end
		PageManager.stateCard(
			content,
			if failed then "error" else "empty",
			text(if failed then "boss_erreur" else "boss_vide")
		)
		if failed then
			local retry = Theme.button(
				content,
				text("boss_reessayer"),
				Theme.colors.accent,
				UDim2.new(1, -8, 0, Theme.touchSize)
			)
			retry.LayoutOrder = 2
			retry.Activated:Connect(function()
				failed, askedAt = false, -math.huge
				PageManager.refresh()
			end)
		end
		return
	end
	local rows: { PageListeFiche.Row } = {}
	local byId: { [string]: any } = {}
	local count = 0
	for index, boss in list do
		local id = tostring(index)
		byId[id] = boss
		local note = text("boss_inconnu_note")
		if boss.known then
			count += 1
			note = if boss.level
				then text("boss_niveau", boss.level)
				else text("boss_niveau_groupe")
			note ..= " · " .. (if boss.kills > 0
				then text("boss_battu", boss.kills)
				else text("boss_jamais_battu"))
		end
		table.insert(rows, {
			id = id,
			title = if boss.known then name(boss) else text("boss_inconnu"),
			note = note,
			filter = if boss.known then "connus" else "inconnus",
			icon = emblem(boss.known),
		})
	end
	PageListeFiche.build(content, {
		help = text("boss_aide"),
		money = text("boss_compte", count, #list),
		empty = text("boss_vide"),
		filters = {
			{ id = "connus", label = text("boss_connus") },
			{ id = "inconnus", label = text("boss_inconnus") },
		},
		rows = rows,
		fiche = function(id: string): PageListeFiche.Fiche?
			local boss = byId[id]
			if boss == nil then
				return nil
			end
			if not boss.known then
				return {
					title = text("boss_inconnu"),
					icon = emblem(false),
					notes = { text("boss_inconnu_texte") },
				}
			end
			local lines = notes(boss)
			if lines[1] == "" then
				table.remove(lines, 1)
			end
			return {
				title = name(boss),
				subtitle = if boss.level
					then text("boss_niveau", boss.level)
					else text("boss_niveau_groupe"),
				icon = emblem(true),
				notes = lines,
			}
		end,
	}, view)
end

return BossPage
