--!strict
-- Page Inventaire : poupée d'équipement + sac à dos (InventoryDoll), consommables, stockage, livres.
-- Le stockage (matériaux, armes forgées) compte pour le prix des trajets. Le serveur décide de tout ;
-- la page n'envoie que des intentions.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ArmorData = require(Shared.data.ArmorData)
local ClassData = require(Shared.data.ClassData)
local ItemCompare = require(Shared.logic.ItemCompare)
local PageListe = require(Shared.logic.PageListe)
local ServerConfig = require(Shared.data.ServerConfig)
local WeaponCatalog = require(Shared.data.WeaponCatalog)
local Strings = require(Shared.data.Strings)
local Noms = require(Shared.data.noms.Noms)
local RemoteClient = require(script.Parent.Parent.Parent.controllers.RemoteClient)
local State = require(script.Parent.Parent.Parent.controllers.State)
local InventoryDoll = require(script.Parent.Parent.InventoryDoll)
local ItemDetail = require(script.Parent.Parent.ItemDetail)
local ItemIcon = require(script.Parent.Parent.ItemIcon)
local ItemStats = require(Shared.logic.ItemStats)
local PageListeFiche = require(script.Parent.Parent.PageListeFiche)
local PageManager = require(script.Parent.Parent.PageManager)
local Theme = require(script.Parent.Parent.Theme)

local InventoryPage = {}

local rarityById: { [string]: string } = {}
for _, def in ClassData.classes do
	rarityById[def.id] = def.rarity
end

local message = ""
local pickedMaterial: string? = nil
local pickedConsumable: string? = nil

local function note(parent: Instance, text: string, size: number?, color: Color3?): TextLabel
	local label = Theme.label(parent, text, size or 15, color or Theme.colors.muted)
	label.Font = Theme.fonts.body
	return label
end

-- Carte de zone : parchemin plus foncé, bordure de cuir, titre en tête.
local function zone(parent: Instance, title: string, order: number): Frame
	local box = Theme.frame(parent, Theme.colors.panelAlt, UDim2.fromScale(1, 0))
	box.AutomaticSize = Enum.AutomaticSize.Y
	box.LayoutOrder = order
	Theme.corner(box, 10)
	Theme.stroke(box, Theme.colors.accent, 2)
	Theme.padding(box, 12)
	Theme.listLayout(box, 6)
	local head = Theme.title(box, title)
	head.TextSize = 20
	head.LayoutOrder = 0
	return box
end

-- Ligne : texte à gauche, bouton optionnel à droite.
local function row(
	parent: Instance,
	text: string,
	caption: string?,
	color: Color3?,
	action: (() -> ())?
)
	local line = Theme.frame(parent, Theme.colors.panel, UDim2.new(1, 0, 0, 54))
	Theme.corner(line, 8)
	Theme.stroke(line, Theme.colors.accent, 1)
	local label = Theme.label(line, text, 16, Theme.colors.text)
	label.Font = Theme.fonts.body
	label.Position = UDim2.fromOffset(10, 0)
	label.Size = UDim2.new(1, if caption then -130 else -20, 1, 0)
	label.AutomaticSize = Enum.AutomaticSize.None
	label.TextYAlignment = Enum.TextYAlignment.Center
	if caption ~= nil and action ~= nil then
		local button = Theme.button(
			line,
			caption,
			color or Theme.colors.accent,
			UDim2.fromOffset(112, if PageManager.touch then Theme.touchSize else 36)
		)
		button.AnchorPoint = Vector2.new(1, 0.5)
		button.Position = UDim2.new(1, -6, 0.5, 0)
		button.Activated:Connect(action)
	end
	return line
end

local function use(id: string)
	local ok, result = RemoteClient.invoke("UseConsumable", id)
	if ok and result ~= nil and result.ok == false then
		message = Strings.get("hud_error_" .. tostring(result.reason))
	else
		message = ""
	end
	PageManager.refresh()
end

-- Grille d'icônes : une pile par tranche de 1000 exemplaires.
local function stackGrid(
	parent: Instance,
	entries: { any },
	kind: string,
	picked: string?,
	onPick: (string) -> ()
)
	local grid = Theme.frame(parent, nil, UDim2.fromScale(1, 0))
	grid.BackgroundTransparency = 1
	grid.AutomaticSize = Enum.AutomaticSize.Y
	grid.LayoutOrder = 5
	local layout = Instance.new("UIGridLayout")
	layout.CellSize = UDim2.fromOffset(68, 68)
	layout.CellPadding = UDim2.fromOffset(Theme.gap, Theme.gap)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = grid
	for index, entry in entries do
		for _, size in ItemStats.splitStacks(entry.count, ItemStats.OTHER_STACK) do
			local cell = Instance.new("TextButton")
			cell.Text = ""
			cell.BackgroundTransparency = 1
			cell.LayoutOrder = index
			cell.Parent = grid
			ItemIcon.create(cell, { kind = kind, id = entry.id, count = size }, 68)
			if picked == entry.id then
				Theme.stroke(cell, Theme.colors.select, 3)
			end
			cell.Activated:Connect(function()
				onPick(entry.id)
			end)
		end
	end
end

local function consumablesZone(parent: Instance, order: number)
	local box = zone(parent, Strings.get("ui_inv_consommables"), order)
	local list = {}
	for _, item in if State.crafting then State.crafting.consumables else {} do
		if (item.count or 0) > 0 then
			table.insert(list, item)
		end
	end
	if #list == 0 then
		note(box, Strings.get("ui_inv_aucun_consommable"))
		return
	end
	stackGrid(box, list, "consumable", pickedConsumable, function(id: string)
		pickedConsumable = if pickedConsumable == id then nil else id
		PageManager.refresh()
	end)
	if pickedConsumable then
		local id = pickedConsumable
		local detail = ItemDetail.build(box, {
			kind = "consumable",
			id = id,
			actions = {
				{
					caption = Strings.get("ui_inv_utiliser"),
					color = Theme.colors.good,
					onClick = function()
						use(id)
					end,
				},
			},
		})
		detail.LayoutOrder = 6
	end
end

local function storageZone(parent: Instance, order: number)
	local box = zone(parent, Strings.get("ui_inv_materiaux"), order)
	note(box, Strings.get("ui_inv_stockage_indice"), 13, Theme.colors.muted).LayoutOrder = 1
	local materials = if State.crafting then State.crafting.materials else {}
	if #materials == 0 then
		note(box, Strings.get("ui_inv_aucun_materiau")).LayoutOrder = 3
		return
	end
	stackGrid(box, materials, "material", pickedMaterial, function(id: string)
		pickedMaterial = if pickedMaterial == id then nil else id
		PageManager.refresh()
	end)
	if pickedMaterial then
		local count = 0
		for _, material in materials do
			if material.id == pickedMaterial then
				count = material.count
			end
		end
		local detail = ItemDetail.build(box, {
			kind = "material",
			id = pickedMaterial,
			count = count,
		})
		detail.LayoutOrder = 6
	end
end

local function booksZone(parent: Instance, order: number)
	local box = zone(parent, Strings.get("inv_books"), order)
	local classes = State.classes
	if #classes.books == 0 then
		note(box, Strings.get("inv_empty"))
		return
	end
	for index, book in classes.books do
		local rarity = rarityById[book.classId] or "commune"
		local text = Strings.get("class_" .. book.classId)
			.. "  ·  "
			.. Strings.get("rarity_" .. rarity)
		if book.state == "equipped" then
			local line = row(box, text .. "  ·  " .. Strings.get("inv_equipped_tag"))
			line.LayoutOrder = index
		else
			local line = row(box, text, Strings.get("inv_equip"), Theme.colors.accent, function()
				local ok, result = RemoteClient.invoke("UseBook", book.id)
				if ok and result ~= nil and result.ok == false then
					message = Strings.get("hud_error_" .. tostring(result.reason))
				else
					message = ""
				end
				PageManager.refresh()
			end)
			line.LayoutOrder = index
		end
	end
end

-- ───── Page unique (drapeau pageUnique) : liste à gauche, fiche à droite, un seul bouton ─────

local view = PageListeFiche.newView()
-- Refus du serveur, affiché au-dessus du bouton de l'objet concerné.
local refusal: { id: string, text: string }? = nil

local weaponName: { [string]: string } = {}
for _, weapon in WeaponCatalog.weapons do
	weaponName[weapon.id] = weapon.name
end

local VERDICT = {
	better = { "pageunique_meilleur", "positif" },
	worse = { "pageunique_moins_bon", "negatif" },
	same = { "pageunique_pareil", "neutre" },
	mixed = { "pageunique_mitige", "neutre" },
	empty = { "pageunique_libre", "positif" },
}

local function send(rowId: string, remote: string, arg: string, errorPrefix: string)
	local ok, result = RemoteClient.invoke(remote, arg)
	refusal = nil
	if not ok or (result ~= nil and result.ok == false) then
		local key = errorPrefix .. tostring(if ok then result.reason else "generic")
		refusal = {
			id = rowId,
			text = Strings.get(if Strings.has(key) then key else "hud_error_generic"),
		}
	end
	PageManager.refresh()
end

local function refusalFor(rowId: string): string?
	return if refusal and refusal.id == rowId then refusal.text else nil
end

local function number(value: number): string
	local out = ItemCompare.formatNumber(value)
	if Strings.getLanguage() == "en" then
		out = (string.gsub(out, ",", "."))
	end
	return out
end

local function changeText(change: ItemCompare.Line, worn: boolean): { text: string, tone: string }
	local name = PageListeFiche.text("pageunique_stat_" .. change.stat)
	if worn then
		return { text = `{name} : {number(change.to)}`, tone = "neutre" }
	end
	local tone = ItemCompare.format(change).tone
	return { text = `{name} : {number(change.from)} → {number(change.to)}`, tone = tone }
end

local function iconOf(spec: ItemIcon.Spec): (Instance, number) -> GuiObject
	return function(parent: Instance, size: number): GuiObject
		local icon = ItemIcon.create(parent, spec, size)
		-- L'icône ne prend pas l'appui : c'est la ligne qui répond.
		icon.Active = false
		return icon
	end
end

-- « Qualité 72 : soigné ».
local function qualityText(quality: number): string
	local texte = require(script.Parent.Parent.ForgeAtelier).texte
	return texte(
		"forge_qualite",
		tostring(quality),
		texte("forge_qualite_" .. ItemStats.qualityWord(quality))
	)
end

local function gearEntries(
	forge: any,
	rows: { PageListeFiche.Row },
	fiches: { [string]: () -> any }
)
	local text = PageListeFiche.text
	local level: number = forge.playerLevel or 1
	local items: { [string]: any } = {}
	for _, item in forge.items do
		items[item.id] = item
	end
	local equipment: { [string]: string } = forge.equipment or {}
	local wornIds: { [string]: boolean } = {}
	for _, uid in equipment do
		wornIds[uid] = true
	end
	if forge.equippedWeaponId then
		wornIds[forge.equippedWeaponId] = true
	end
	local function gear(item: any): PageListe.Gear
		return {
			kind = if ArmorData.byId[item.defId] then "armor" else "weapon",
			id = item.defId,
			itemLevel = item.itemLevel,
			rarity = item.rarity,
			damaged = item.damaged,
			upgrade = item.upgrade,
			smithName = item.smithName,
			quality = item.quality,
		}
	end

	local entries: { any } = {}
	local bag = {}
	for _, item in forge.items do
		if wornIds[item.id] then
			table.insert(entries, { item = item, count = 1, ids = { item.id }, worn = true })
		else
			table.insert(bag, item)
		end
	end
	for _, stack in ItemStats.groupItems(bag :: any) do
		table.insert(
			entries,
			{ item = items[stack.ids[1]], count = stack.count, ids = stack.ids, worn = false }
		)
	end
	for _, entry in entries do
		local item = entry.item
		local candidate = gear(item)
		local piece = ArmorData.byId[item.defId]
		local wornId = if piece then equipment[piece.slot] else forge.equippedWeaponId
		local other = if not entry.worn
				and wornId
				and items[wornId]
			then gear(items[wornId])
			else nil
		-- L'objet porté se lit seul : on le compare à lui-même.
		entry.comparison =
			PageListe.compare(if entry.worn then candidate else other, candidate, level)
		entry.state = PageListe.equipState(item.itemLevel, level, entry.worn)
		entry.gear = candidate
		entry.piece = piece
		entry.blocked = entry.state.blocked ~= nil
		local judged = if entry.comparison then entry.comparison.verdict else nil
		entry.better = judged == "better" or judged == "empty"
		entry.score = if entry.comparison then entry.comparison.score else 0
		entry.key = item.id
	end
	table.sort(entries, PageListe.before)

	for _, entry in entries do
		local item, state, comparison = entry.item, entry.state, entry.comparison
		-- Un objet d'une pile reste choisi même si la pile change de tête.
		local id = "item:" .. entry.ids[1]
		for _, uid in entry.ids do
			if view.selected == "item:" .. uid then
				id = view.selected :: string
			end
		end
		local name = item.givenName
			or Noms.dire(
				if entry.piece then entry.piece.name else weaponName[item.defId] or item.defId
			)
		local verdict = if entry.worn or comparison == nil then nil else VERDICT[comparison.verdict]
		local status: string?, tone: string? = nil, nil
		if entry.worn then
			status = text("pageunique_porte")
		elseif state.blocked then
			status, tone = text("pageunique_niveau_requis", state.need), "negatif"
		elseif verdict then
			status, tone = text(verdict[1]), verdict[2]
		end
		local icon = iconOf({ kind = entry.gear.kind, id = item.defId, rarity = item.rarity })
		table.insert(rows, {
			id = id,
			title = if entry.count > 1 then `{name} ×{entry.count}` else name,
			note = status,
			tone = tone,
			filter = "gear",
			icon = icon,
		})
		fiches[id] = function(): PageListeFiche.Fiche
			local changes = {}
			for _, change in if comparison then comparison.lines else {} do
				table.insert(changes, changeText(change, entry.worn))
			end
			local uid = string.sub(id, #"item:" + 1)
			local remove = state.action == "remove"
			local notes = {}
			if item.quality ~= nil then
				table.insert(notes, qualityText(item.quality))
			end
			if item.damaged then
				table.insert(notes, text("pageunique_abime"))
			end
			return {
				title = name,
				-- Chef-d'œuvre : le rang (et le numéro de série) en tête de fiche, sans avoir à défiler.
				subtitle = if item.chef == nil
					then `{Strings.get("item_rarity_" .. item.rarity)} · {Strings.get(
						"interfaces_objet_niveau",
						item.itemLevel
					)}`
					elseif (item.serie or 0) > 0 then Strings.get(
						"chef_sac_serie",
						item.chef,
						item.serie
					)
					else Strings.get("chef_sac_rang", item.chef),
				icon = icon,
				verdict = if entry.worn
					then { text = text("pageunique_porte"), tone = "neutre" }
					elseif verdict then { text = text(verdict[1]), tone = verdict[2] }
					else nil,
				changes = changes,
				notes = notes,
				more = function(parent: Instance)
					ItemDetail.build(parent, {
						kind = entry.gear.kind,
						id = item.defId,
						rarity = item.rarity,
						itemLevel = item.itemLevel,
						damaged = item.damaged,
						playerLevel = level,
					})
				end,
				action = {
					caption = if state.blocked
						then text("pageunique_niveau_requis", state.need)
						elseif remove then text("pageunique_retirer")
						else text("pageunique_equiper"),
					blocked = state.blocked ~= nil,
					how = if state.blocked
						then text("pageunique_niveau_moyen", level, state.missing)
						else refusalFor(id),
					run = function()
						if entry.piece then
							if remove then
								send(id, "UnequipArmor", entry.piece.slot, "equip_err_")
							else
								send(id, "EquipArmor", uid, "equip_err_")
							end
						else
							send(id, "EquipWeapon", if remove then "none" else uid, "equip_err_")
						end
					end,
				},
			}
		end
	end
end

local function otherEntries(rows: { PageListeFiche.Row }, fiches: { [string]: () -> any })
	local text = PageListeFiche.text
	local crafting = State.crafting
	for _, item in if crafting then crafting.consumables else {} do
		if (item.count or 0) > 0 then
			local id = "conso:" .. item.id
			local name = Noms.dire(Strings.get("consumable_" .. item.id))
			local icon = iconOf({ kind = "consumable", id = item.id })
			table.insert(rows, {
				id = id,
				title = name,
				note = text("pageunique_quantite", item.count),
				filter = "conso",
				icon = icon,
			})
			fiches[id] = function(): PageListeFiche.Fiche
				return {
					title = name,
					subtitle = text("pageunique_quantite", item.count),
					icon = icon,
					more = function(parent: Instance)
						ItemDetail.build(parent, { kind = "consumable", id = item.id })
					end,
					action = {
						caption = Strings.get("ui_inv_utiliser"),
						how = refusalFor(id),
						run = function()
							send(id, "UseConsumable", item.id, "hud_error_")
						end,
					},
				}
			end
		end
	end
	local classes = State.classes
	for _, book in classes.books do
		local id = "book:" .. book.id
		local name = Strings.get("class_" .. book.classId)
		local rarity = Strings.get("rarity_" .. (rarityById[book.classId] or "commune"))
		local equipped = book.state == "equipped"
		table.insert(rows, {
			id = id,
			title = name,
			note = if equipped then text("pageunique_deja") else rarity,
			filter = "books",
		})
		fiches[id] = function(): PageListeFiche.Fiche
			local wait = math.ceil((classes.cooldown or 0) / 60)
			local blocked = equipped or wait > 0
			return {
				title = name,
				subtitle = rarity,
				action = {
					caption = if equipped
						then text("pageunique_deja")
						elseif wait > 0 then text("pageunique_attendre", wait)
						else Strings.get("inv_equip"),
					blocked = blocked,
					how = if not equipped and wait > 0
						then text("pageunique_attendre_moyen")
						else refusalFor(id),
					run = function()
						send(id, "UseBook", book.id, "hud_error_")
					end,
				},
			}
		end
	end
	for _, material in if crafting then crafting.materials else {} do
		local id = "mat:" .. material.id
		local name = ItemIcon.materialName(material.id)
		local icon = iconOf({ kind = "material", id = material.id })
		table.insert(rows, {
			id = id,
			title = name,
			note = text("pageunique_quantite", material.count),
			filter = "mat",
			icon = icon,
		})
		fiches[id] = function(): PageListeFiche.Fiche
			return {
				title = name,
				subtitle = text("pageunique_quantite", material.count),
				icon = icon,
				notes = { text("pageunique_materiau_usage") },
				more = function(parent: Instance)
					ItemDetail.build(parent, {
						kind = "material",
						id = material.id,
						count = material.count,
					})
				end,
			}
		end
	end
end

local function buildUnique(content: ScrollingFrame)
	local text = PageListeFiche.text
	local forge = State.forge
	local rows: { PageListeFiche.Row } = {}
	local fiches: { [string]: () -> any } = {}
	gearEntries(forge, rows, fiches)
	otherEntries(rows, fiches)
	local present: { [string]: boolean } = {}
	for _, entry in rows do
		present[entry.filter] = true
	end
	local filters = {}
	for _, filter in
		{
			{ id = "gear", label = text("pageunique_equipement") },
			{ id = "conso", label = text("pageunique_consommables") },
			{ id = "mat", label = text("pageunique_materiaux") },
			{ id = "books", label = text("pageunique_livres") },
		}
	do
		if present[filter.id] then
			table.insert(filters, filter)
		end
	end
	if not present[view.filter] then
		view.filter = "all"
	end
	-- Pièces d'essai (créateur / Studio) : le serveur refuse tout autre joueur.
	local player = game:GetService("Players").LocalPlayer
	PageListeFiche.build(content, {
		help = text("pageunique_aide"),
		money = Strings.get("hud_ecus_short", State.player.ecus),
		empty = text("pageunique_vide"),
		filters = filters,
		rows = rows,
		fiche = function(id: string)
			local make = fiches[id]
			return if make then make() else nil
		end,
		extra = if player:GetAttribute("ArsenalAccess") == true
			then {
				caption = Strings.get("interfaces_inv_essai"),
				run = function()
					RemoteClient.invoke("DebugGrantArmor")
					PageManager.refresh()
				end,
			}
			else nil,
	}, view)
end

function InventoryPage.build(content: ScrollingFrame)
	Theme.clear(content)
	-- Page en parchemin : le cadre prend la couleur, le contenu reste transparent.
	local window = content.Parent
	if window ~= nil and window:IsA("Frame") then
		window.BackgroundColor3 = Theme.colors.panel
	end
	content.BackgroundTransparency = 1
	if content:FindFirstChildOfClass("UIListLayout") == nil then
		Theme.listLayout(content, 10)
	end
	local classes = State.classes
	local player = State.player
	if classes == nil or player == nil then
		PageManager.stateCard(
			content,
			"loading",
			Strings.get("ui_etat_chargement"),
			Strings.get("ui_etat_chargement_indice")
		)
		return
	end
	if (ServerConfig.features :: any).pageUnique == true and State.forge ~= nil then
		buildUnique(content)
		return
	end
	local head = Theme.title(
		content,
		Strings.get("ui_inv_titre_ecus", Strings.get("hud_ecus_short", player.ecus))
	)
	head.TextSize = 24
	head.LayoutOrder = 0
	if message ~= "" then
		note(content, message, 15, Theme.colors.bad).LayoutOrder = 1
	end
	InventoryDoll.build(content, 2)
	consumablesZone(content, 3)
	storageZone(content, 4)
	booksZone(content, 5)
end

return InventoryPage
