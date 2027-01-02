--!strict
-- Page Atelier : choisir un objet, voir le prix, le risque et le résultat annoncés par le serveur, réparer,
-- améliorer, fondre, nommer, lire son histoire. Fondre et parier demandent une confirmation.
--
-- Branchement : une ligne dans Hud.PLACE_PAGES (drapeau « atelier ») ; Hud enregistre la page puis appelle start.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ArmorData = require(Shared.data.ArmorData)
local AtelierData = require(Shared.data.AtelierData)
local Strings = require(Shared.data.Strings)
local Noms = require(Shared.data.noms.Noms)
local WeaponCatalog = require(Shared.data.WeaponCatalog)
local ItemHistory = require(Shared.logic.ItemHistory)
local ItemStats = require(Shared.logic.ItemStats)
local AtelierController = require(script.Parent.Parent.Parent.controllers.AtelierController)
local State = require(script.Parent.Parent.Parent.controllers.State)
local PageManager = require(script.Parent.Parent.PageManager)
local Theme = require(script.Parent.Parent.Theme)

local AtelierPage = {}

AtelierPage.id = AtelierController.pageId
AtelierPage.titleKey = AtelierController.titleKey

local T = AtelierController.text

-- Objets montrés par écran de la liste.
local PER_PAGE = 12

local weaponNames: { [string]: string } = {}
for _, weapon in WeaponCatalog.weapons do
	weaponNames[weapon.id] = weapon.name
end

local hooked = false
local listPage = 1
-- Objet et message déjà montrés : un nouveau remonte la page, sinon la réponse reste hors de l'écran.
local shown = ""

local function itemName(item: any): string
	local piece = ArmorData.byId[item.defId]
	local base = Noms.dire(if piece then piece.name else weaponNames[item.defId] or item.defId)
	return if item.givenName then `{item.givenName} ({base})` else base
end

local function upgraded(item: any): string
	return if (item.upgrade or 0) > 0 then ` +{item.upgrade}` else ""
end

local function worn(item: any): boolean
	local forge = State.forge
	if forge.equippedWeaponId == item.id then
		return true
	end
	for _, uid in forge.equipment or {} do
		if uid == item.id then
			return true
		end
	end
	return false
end

local function condition(item: any): string
	local parts = { T("atelier_etat", item.durability or 100) }
	if item.durability == 0 then
		table.insert(parts, T("atelier_brise"))
	end
	if item.damaged then
		table.insert(parts, T("atelier_fele"))
	end
	return table.concat(parts, " - ")
end

local function materialName(id: string): string
	return Noms.dire(Strings.get("material_" .. id))
end

local function owned(id: string): number
	for _, entry in State.forge.materials do
		if entry.id == id then
			return entry.count
		end
	end
	return 0
end

-- Une écriture à la suite : chaque élément prend le numéro suivant.
local function writer(content: ScrollingFrame)
	local order = 0
	local function place<T>(object: T): T
		order += 1
		(object :: any).LayoutOrder = order
		return object
	end
	local write = {}
	function write.text(value: string, color: Color3?, size: number?): TextLabel
		return place(Theme.label(content, value, size or 16, color))
	end
	function write.heading(value: string)
		place(Theme.title(content, value))
	end
	function write.button(caption: string, color: Color3?, run: () -> ()): TextButton
		local button = Theme.button(content, caption, color, UDim2.new(1, 0, 0, Theme.touchSize))
		button.TextWrapped = true
		button.Activated:Connect(run)
		return place(button)
	end
	function write.add(object: GuiObject)
		place(object).Parent = content
	end
	return write
end

local function requestBlock(write: any)
	local request = AtelierController.request()
	if request == nil then
		return
	end
	write.text(T("atelier_demande", request.name), Theme.colors.warn)
	write.text(
		T("atelier_demande_detail", itemName(request), request.itemLevel, request.price),
		Theme.colors.muted
	)
	write.button(T("atelier_accepter"), Theme.colors.good, AtelierController.accept)
	write.button(T("atelier_refuser"), Theme.colors.panelAlt, AtelierController.decline)
end

local function list(write: any)
	local items = table.clone(State.forge.items)
	table.sort(items, function(a, b)
		local first, second = worn(a), worn(b)
		if first ~= second then
			return first
		end
		if a.itemLevel ~= b.itemLevel then
			return a.itemLevel > b.itemLevel
		end
		return a.id < b.id
	end)
	if #items == 0 then
		write.text(T("atelier_vide"), Theme.colors.muted)
		return
	end
	write.text(T("atelier_choisir"))
	local pages = math.ceil(#items / PER_PAGE)
	listPage = math.clamp(listPage, 1, pages)
	for index = (listPage - 1) * PER_PAGE + 1, math.min(#items, listPage * PER_PAGE) do
		local item = items[index]
		local caption = `{itemName(item)}{upgraded(item)} - {T("atelier_niveau", item.itemLevel)}`
		if worn(item) then
			caption ..= ` - {T("atelier_porte")}`
		end
		if item.damaged or (item.durability or 100) < 100 then
			caption ..= ` - {condition(item)}`
		end
		write.button(caption, Theme.colors.panelAlt, function()
			AtelierController.select(item.id)
		end).TextColor3 =
			Theme.colors.text
	end
	if pages > 1 then
		write.button(T("atelier_suite", listPage, pages), nil, function()
			listPage = listPage % pages + 1
			PageManager.refresh()
		end)
	end
end

local function historyLines(item: any): { string }
	local lines = {}
	for _, raw in item.history or {} do
		local line = ItemHistory.decode(raw)
		if line ~= nil then
			local args = table.clone(line.args)
			if line.code == "boss" and args[1] and Strings.has("monster_" .. args[1]) then
				args[1] = Strings.get("monster_" .. args[1])
			elseif line.code == "grave" and args[1] and Strings.has("gravure_" .. args[1]) then
				args[1] = Strings.get("gravure_" .. args[1])
			end
			table.insert(lines, T("atelier_histoire_" .. line.code, table.unpack(args)))
		end
	end
	return lines
end

-- Trop cher : bouton grisé, ce qui manque et comment l'obtenir.
local function payButton(write: any, caption: string, price: number, run: () -> ())
	local missing = price - State.forge.ecus
	if missing <= 0 then
		write.button(caption, nil, run)
		return
	end
	write.text(T("atelier_manque_ecus", missing), Theme.colors.bad)
	local button = write.button(caption, Theme.colors.muted, run)
	PageManager.setInactive(button, true)
end

local function repairBlock(write: any, item: any, quote: any)
	write.heading(T("atelier_reparer"))
	local npc, mine, other = quote.repairNpc, quote.repairSelf, quote.repairArtisan
	if npc == nil and mine == nil and other == nil then
		write.text(T("atelier_refus_nothing_to_repair"), Theme.colors.muted)
		return
	end
	if npc == nil and mine == nil then
		local cap = AtelierData.repair.npcCap[item.rarity]
		if cap ~= nil and cap < 100 and (item.durability or 100) >= cap then
			write.text(T("atelier_marchand_plafond", cap), Theme.colors.muted)
		end
	end
	if npc ~= nil then
		write.text(T("atelier_marchand", npc.from, npc.to, npc.price))
		if item.damaged then
			write.text(T("atelier_marchand_felure"), Theme.colors.warn)
		end
		payButton(write, T("atelier_bouton_marchand", npc.price), npc.price, function()
			AtelierController.repair("npc")
		end)
	end
	if mine ~= nil then
		write.text(T("atelier_soi", mine.from, mine.to, mine.price))
		payButton(write, T("atelier_bouton_soi", mine.price), mine.price, function()
			AtelierController.repair("artisan")
		end)
	elseif other ~= nil then
		write.text(
			T("atelier_soi_faible", item.itemLevel, State.forge.forgeLevel),
			Theme.colors.muted
		)
	end
	if mine == nil and other ~= nil then
		local near = AtelierController.neighbours()
		if #near == 0 then
			write.text(T("atelier_artisan_personne", other.price), Theme.colors.muted)
		end
		for index = 1, math.min(#near, 4) do
			local neighbour = near[index]
			write.button(T("atelier_demander", neighbour.name, other.price), nil, function()
				AtelierController.askArtisan(neighbour.userId, neighbour.name)
			end)
		end
	end
end

local function costLines(write: any, upgrade: any): boolean
	local enough = State.forge.ecus >= upgrade.price
	write.text(T("atelier_prix", upgrade.price), if enough then nil else Theme.colors.bad)
	if not enough then
		write.text(T("atelier_manque_ecus", upgrade.price - State.forge.ecus), Theme.colors.bad)
	end
	local names = {}
	for material in upgrade.materials do
		table.insert(names, material)
	end
	table.sort(names)
	for _, material in names do
		local need, have = upgrade.materials[material], owned(material)
		enough = enough and have >= need
		write.text(
			T("atelier_materiau", materialName(material), need, have),
			if have >= need then nil else Theme.colors.bad
		)
		local how = "atelier_moyen_" .. material
		if have < need and Strings.has(how) then
			write.text(T(how), Theme.colors.muted)
		end
	end
	return enough
end

local function upgradeBlock(write: any, item: any, quote: any)
	write.heading(T("atelier_ameliorer"))
	local upgrade = quote.upgrade
	if upgrade == nil then
		local key = "atelier_refus_" .. tostring(quote.upgradeReason)
		write.text(if Strings.has(key) then T(key) else "", Theme.colors.muted)
		return
	end
	local after = table.clone(item)
	after.upgrade = upgrade.target
	local power = item.power * ItemStats.itemBonus(after) / ItemStats.itemBonus(item)
	write.text(
		T("atelier_resultat", upgrade.target, math.floor(item.power + 0.5), math.floor(power + 0.5))
	)
	write.text(T("atelier_chance", math.floor(upgrade.chance * 100 + 0.5)))
	if upgrade.gamble then
		write.text(T("atelier_pari"), Theme.colors.warn)
	end
	local enough = costLines(write, upgrade)
	local button = write.button(T("atelier_bouton_ameliorer", upgrade.target), nil, function()
		if upgrade.gamble then
			AtelierController.ask("upgrade", upgrade.target)
		else
			AtelierController.upgrade(upgrade.target)
		end
	end)
	PageManager.setInactive(button, not enough)
	if not enough then
		button.BackgroundColor3 = Theme.colors.muted
		button.TextColor3 = Theme.textOn(Theme.colors.muted)
	end
end

local function yieldLines(write: any, yields: any)
	for _, entry in yields do
		write.text(T("atelier_rend_materiau", entry.min, entry.max, materialName(entry.material)))
	end
end

local function meltBlock(write: any, quote: any)
	write.heading(T("atelier_fondre"))
	if quote.melt == nil then
		write.text(T("atelier_refus_" .. tostring(quote.meltReason)), Theme.colors.muted)
		return
	end
	write.text(T("atelier_fondre_perte"), Theme.colors.warn)
	yieldLines(write, quote.melt)
	write.button(T("atelier_bouton_fondre"), Theme.colors.panelAlt, function()
		AtelierController.ask("melt")
	end).TextColor3 =
		Theme.colors.text
end

-- Second temps : rien d'autre à l'écran, et « Annuler » en premier pour qu'un double appui ne valide pas.
local function confirmation(write: any, item: any, quote: any, action: string)
	write.heading(T(if action == "melt" then "atelier_sur_fondre" else "atelier_sur_pari"))
	write.text(`{itemName(item)}{upgraded(item)}`, nil, 18)
	if action == "melt" then
		write.text(T("atelier_fondre_perte"), Theme.colors.bad)
		local memories = #historyLines(item)
		if memories > 0 then
			write.text(T("atelier_perte_histoire", memories), Theme.colors.bad)
		end
		if quote.melt ~= nil then
			yieldLines(write, quote.melt)
		end
	elseif quote.upgrade ~= nil then
		write.text(T("atelier_chance", math.floor(quote.upgrade.chance * 100 + 0.5)))
		write.text(T("atelier_pari"), Theme.colors.bad)
		costLines(write, quote.upgrade)
	end
	write.button(T("atelier_annuler"), Theme.colors.good, AtelierController.cancel)
	write.button(
		T(if action == "melt" then "atelier_oui_fondre" else "atelier_oui_parier"),
		Theme.colors.bad,
		AtelierController.confirm
	)
end

local function nameBlock(write: any)
	write.heading(T("atelier_nommer"))
	local box = Instance.new("TextBox")
	box.Name = "Nom"
	box.Size = UDim2.new(1, 0, 0, Theme.touchSize)
	box.BackgroundColor3 = Theme.colors.panelAlt
	box.TextColor3 = Theme.colors.text
	box.Font = Theme.fonts.body
	box.TextSize = 17
	box.ClearTextOnFocus = false
	box.PlaceholderText = T("atelier_nom_exemple")
	box.Text = AtelierController.draft()
	Theme.corner(box, 6)
	box:GetPropertyChangedSignal("Text"):Connect(function()
		AtelierController.setDraft(box.Text)
	end)
	write.add(box)
	write.button(T("atelier_bouton_nommer"), nil, AtelierController.rename)
end

function AtelierPage.build(content: ScrollingFrame)
	local write = writer(content)
	local note = AtelierController.message()
	local now = `{AtelierController.selected() or ""}|{note}`
	if now ~= shown then
		shown = now
		content.CanvasPosition = Vector2.zero
	end
	if note ~= "" then
		write.text(note, Theme.colors.warn)
	end
	if State.forge == nil then
		write.text(T("atelier_refus_indisponible"), Theme.colors.muted)
		return
	end
	requestBlock(write)
	local item = AtelierController.item(AtelierController.selected())
	if item == nil then
		list(write)
		return
	end
	local quote, refusal = AtelierController.quote()
	local pending = AtelierController.confirmation()
	if pending ~= nil and pending.itemId == item.id and quote ~= nil then
		confirmation(write, item, quote, pending.action)
		return
	end
	write.button(T("atelier_autre"), Theme.colors.panelAlt, function()
		AtelierController.select(nil)
	end).TextColor3 =
		Theme.colors.text
	write.heading(`{itemName(item)}{upgraded(item)}`)
	write.text(
		`{Strings.get("item_rarity_" .. item.rarity)} - {T("atelier_niveau", item.itemLevel)} - {condition(
			item
		)}`
	)
	if quote == nil then
		write.text(refusal or T("atelier_attente"), Theme.colors.muted)
	else
		repairBlock(write, item, quote)
		upgradeBlock(write, item, quote)
		meltBlock(write, quote)
		nameBlock(write)
	end
	write.heading(T("atelier_histoire"))
	local lines = historyLines(item)
	if #lines == 0 then
		write.text(T("atelier_sans_histoire"), Theme.colors.muted)
	end
	for _, line in lines do
		write.text(line)
	end
end

-- Rafraîchit la page quand l'atelier ou le sac changent (une seule fois).
function AtelierPage.hook()
	if hooked then
		return
	end
	hooked = true
	local function redraw()
		if PageManager.page() == AtelierPage.id then
			PageManager.refresh()
		end
	end
	AtelierController.setOpener(function()
		PageManager.open(AtelierPage.id)
	end)
	AtelierController.onChange(redraw)
	-- Le sac arrive par ForgeChanged : le devis de l'objet choisi est redemandé s'il a changé.
	local seen = ""
	State.onChange(function()
		if PageManager.page() ~= AtelierPage.id then
			return
		end
		local item = AtelierController.item(AtelierController.selected())
		local now = if item
			then table.concat(
				{ item.id, item.durability or 100, item.upgrade or 0, tostring(item.damaged) },
				"|"
			)
			else ""
		if item ~= nil and now ~= seen then
			seen = now
			AtelierController.refresh()
		else
			redraw()
		end
	end)
end

function AtelierPage.start()
	AtelierPage.hook()
	AtelierController.start()
end

return AtelierPage
