--!strict
-- Page des étals à louer : liste à gauche, fiche à droite (modèle logic/PageListe) ; sur téléphone, l'une après
-- l'autre. La page n'envoie que des identifiants, des quantités et des prix ; le serveur décide de tout.
--
-- Branchement : PageManager.register(gui, Page.id, Page.titleKey, Page.build), puis Page.start() une fois.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ArmorData = require(Shared.data.ArmorData)
local Strings = require(Shared.data.Strings)
local Textes = require(Shared.data.textes.Boutiques)
local PageListe = require(Shared.logic.PageListe)
local RemoteClient = require(script.Parent.Parent.Parent.controllers.RemoteClient)
local ItemIcon = require(script.Parent.Parent.ItemIcon)
local PageManager = require(script.Parent.Parent.PageManager)
local Theme = require(script.Parent.Parent.Theme)

local BoutiqueLoueePage = {}

BoutiqueLoueePage.id = "boutiques"
BoutiqueLoueePage.titleKey = "boutique_titre"

local HEIGHT = Theme.touchSize
local BACK_WIDTH = 110

local view: any = nil
local message = ""
local succeeded = false -- le message confirme, il n'avertit pas
-- nil : la liste ; "depot" ; ou l'identifiant d'un étal.
local selected: string? = nil
local picked: any = nil -- objet du sac choisi pour la vente
local quantity, price = 1, 10
local typedName = ""
local confirmClose = false
local waiting = false
local hooked = false

local function T(key: string, ...: any): string
	if Strings.has(key) then
		return Strings.get(key, ...)
	end
	local pack: { [string]: string } = if Strings.getLanguage() == "en"
		then Textes.en
		else Textes.fr
	local template = pack[key]
	if template == nil then
		return key
	end
	if select("#", ...) == 0 then
		return template
	end
	local ok, text = pcall(string.format, template, ...)
	return if ok then text else template
end

local function nameOf(itemKey: string, detail: any): string
	local kind, id = string.match(itemKey, "^(%a+):(.+)$")
	if kind == "material" then
		return ItemIcon.materialName(id :: string)
	elseif kind == "consumable" then
		return Strings.get("consumable_" .. (id :: string))
	elseif kind == "book" and detail ~= nil then
		return T("boutique_livre", Strings.get("class_" .. detail.classId))
	elseif kind == "item" and detail ~= nil then
		local armor = ArmorData.byId[detail.defId]
		local name = if armor then armor.name else Strings.get("weapon_" .. detail.defId)
		return T("boutique_arme", detail.givenName or name, detail.itemLevel)
	end
	return itemKey
end

local function refresh()
	if PageManager.current() == BoutiqueLoueePage.id then
		PageManager.refresh()
	end
end

local function receive(reply: any, done: string?)
	succeeded = false
	if type(reply) ~= "table" then
		message = T("boutique_err_generic")
		return
	end
	view = reply.vue or view
	if reply.ok then
		message = if done then T(done) else ""
		succeeded = true
	else
		local key = "boutique_err_" .. tostring(reply.reason)
		message = T(if Textes.fr[key] ~= nil then key else "boutique_err_generic")
	end
end

-- Ce que la page dit quand le geste a réussi.
local DONE: { [string]: string } = {
	BoutiqueLouer = "boutique_fait_loue",
	BoutiquePayer = "boutique_fait_paye",
	BoutiqueDeposer = "boutique_fait_depose",
	BoutiqueRetirer = "boutique_fait_retire",
	BoutiqueAcheter = "boutique_fait_achete",
	BoutiqueFermer = "boutique_fait_ferme",
	BoutiqueRenommer = "boutique_fait_renomme",
	BoutiqueReprendre = "boutique_fait_repris",
}

local function send(remote: string, ...: any)
	if waiting then
		return
	end
	waiting = true
	local args = table.pack(...)
	task.spawn(function()
		local ok, reply = RemoteClient.invoke(remote, table.unpack(args, 1, args.n))
		waiting = false
		receive(if ok then reply else nil, DONE[remote])
		refresh()
	end)
end

local function text(parent: Instance, order: number, value: string, size: number?, color: Color3?)
	local label = Theme.label(parent, value, size or 16, color)
	label.LayoutOrder = order
end

local function button(
	parent: Instance,
	order: number,
	caption: string,
	enabled: boolean,
	run: () -> ()
): TextButton
	local made = Theme.button(parent, caption, Theme.colors.accent, UDim2.new(1, 0, 0, HEIGHT))
	made.LayoutOrder = order
	made.TextSize = 16
	made.TextWrapped = true
	PageManager.setInactive(made, not enabled)
	if not enabled then
		made.BackgroundColor3 = Theme.colors.muted
		made.TextColor3 = Theme.textOn(Theme.colors.muted)
	end
	made.Activated:Connect(function()
		if enabled then
			run()
		end
	end)
	return made
end

local function textBox(
	parent: Instance,
	order: number,
	value: string,
	hint: string,
	set: (string) -> ()
)
	local box = Instance.new("TextBox")
	box.LayoutOrder = order
	box.Size = UDim2.new(1, 0, 0, HEIGHT)
	box.BackgroundColor3 = Theme.colors.panelAlt
	box.TextColor3 = Theme.colors.text
	box.Font = Theme.fonts.body
	box.TextSize = 17
	box.ClearTextOnFocus = false
	box.PlaceholderText = hint
	box.Text = value
	box.Parent = parent
	Theme.corner(box, 6)
	Theme.stroke(box, Theme.colors.accent, 1)
	box.FocusLost:Connect(function()
		set(box.Text)
	end)
end

-- Un nombre avec ses boutons : −10, −1, saisie, +1, +10.
local function stepper(
	parent: Instance,
	order: number,
	caption: string,
	value: number,
	max: number,
	set: (number) -> ()
)
	text(parent, order, caption, 15, Theme.colors.muted)
	local line = Instance.new("Frame")
	line.BackgroundTransparency = 1
	line.Size = UDim2.new(1, 0, 0, HEIGHT)
	line.LayoutOrder = order + 1
	line.Parent = parent
	Theme.listLayout(line, 4, true)
	local function clamp(n: number): number
		return math.clamp(math.floor(n), 1, max)
	end
	local function step(index: number, delta: number)
		local label = if delta > 0 then "+" .. delta else tostring(delta)
		local made = Theme.button(line, label, Theme.colors.panel, UDim2.fromScale(0.18, 1))
		made.TextColor3 = Theme.colors.text
		made.LayoutOrder = index
		made.Activated:Connect(function()
			set(clamp(value + delta))
			refresh()
		end)
	end
	step(1, -10)
	step(2, -1)
	textBox(line, 3, tostring(value), "", function(typed)
		local n = tonumber(typed)
		if n ~= nil and n == n then
			set(clamp(n))
		end
		task.delay(0.15, refresh)
	end)
	local box = line:FindFirstChildOfClass("TextBox")
	if box ~= nil then
		box.Size = UDim2.fromScale(0.24, 1)
	end
	step(4, 1)
	step(5, 10)
end

local function go(target: string?)
	selected, picked, typedName, confirmClose, message = target, nil, "", false, ""
	refresh()
end

local function list(parent: Instance)
	text(parent, 1, T("boutique_bourse", view.ecus), 15, Theme.colors.muted)
	for _, stall in view.stalls do
		local caption = if stall.mine
			then T("boutique_mien", stall.index, stall.name)
			elseif stall.taken then T(
				"boutique_autre",
				stall.index,
				stall.name,
				#stall.listings
			)
			else T("boutique_libre", stall.index, stall.rent)
		button(parent, 1 + stall.index, caption, true, function()
			go(stall.id)
		end)
	end
	button(parent, 100, T("boutique_depot_ligne", #view.depot), true, function()
		go("depot")
	end)
end

local function depotSheet(parent: Instance)
	if #view.depot == 0 then
		text(parent, 10, T("boutique_depot_vide"), 16, Theme.colors.muted)
	end
	for index, row in view.depot do
		text(parent, 10 + index * 2, nameOf(row.itemKey, row.detail) .. " ×" .. row.count)
		local caption = if row.acceptable > 0
			then T("boutique_reprendre", row.acceptable)
			else T("boutique_trop_lourd")
		button(parent, 11 + index * 2, caption, row.acceptable > 0, function()
			send("BoutiqueReprendre", row.itemKey, row.acceptable)
		end)
	end
end

local function sellForm(parent: Instance, stall: any, order: number)
	text(parent, order, T("boutique_ajouter"), 18)
	if #view.bag == 0 then
		text(parent, order + 1, T("boutique_sac_vide"), 15, Theme.colors.muted)
		return
	end
	if picked == nil then
		for index, row in view.bag do
			button(
				parent,
				order + index,
				T("boutique_choisir", nameOf(row.itemKey, row.detail), row.count),
				#stall.listings < view.slots,
				function()
					picked, quantity = row, 1
					refresh()
				end
			)
		end
		return
	end
	button(parent, order + 1, T("boutique_retour"), true, function()
		picked = nil
		refresh()
	end)
	text(
		parent,
		order + 2,
		T("boutique_choisir", nameOf(picked.itemKey, picked.detail), picked.count)
	)
	stepper(parent, order + 3, T("boutique_quantite"), quantity, picked.count, function(n)
		quantity = n
	end)
	stepper(parent, order + 5, T("boutique_prix"), price, 100000000, function(n)
		price = n
	end)
	button(parent, order + 7, T("boutique_vendre", quantity, price), true, function()
		send("BoutiqueDeposer", stall.id, picked.itemKey, quantity, price)
		picked = nil
	end)
	text(parent, order + 8, T("boutique_taxe", view.tax), 15, Theme.colors.muted)
end

local function stallSheet(parent: Instance, stall: any)
	if not stall.taken then
		text(parent, 10, T("boutique_libre", stall.index, stall.rent), 18)
		textBox(parent, 11, typedName, T("boutique_nom_aide"), function(value)
			typedName = value
		end)
		button(parent, 12, T("boutique_louer", stall.rent), view.ecus >= stall.rent, function()
			send("BoutiqueLouer", stall.id, typedName)
		end)
		return
	end
	text(parent, 10, stall.name, 20)
	if stall.mine then
		text(parent, 11, T("boutique_jours", stall.days), 15, Theme.colors.warn)
		button(parent, 12, T("boutique_payer", stall.rent), view.ecus >= stall.rent, function()
			send("BoutiquePayer", stall.id)
		end)
	end
	text(parent, 20, T("boutique_lots", #stall.listings, view.slots), 18)
	if #stall.listings == 0 then
		text(parent, 21, T("boutique_vide"), 15, Theme.colors.muted)
	end
	for index, lot in stall.listings do
		local order = 22 + index * 3
		text(
			parent,
			order,
			T("boutique_lot", nameOf(lot.itemKey, lot.detail), lot.quantity, lot.unitPrice)
		)
		if stall.mine then
			button(parent, order + 1, T("boutique_retirer"), true, function()
				send("BoutiqueRetirer", stall.id, lot.id)
			end)
		else
			button(
				parent,
				order + 1,
				T("boutique_acheter", lot.unitPrice),
				view.ecus >= lot.unitPrice,
				function()
					send("BoutiqueAcheter", stall.id, lot.id, 1, lot.unitPrice)
				end
			)
			local total = lot.quantity * lot.unitPrice
			if lot.quantity > 1 then
				local caption = T("boutique_acheter_tout", lot.quantity, total)
				button(parent, order + 2, caption, view.ecus >= total, function()
					send("BoutiqueAcheter", stall.id, lot.id, lot.quantity, lot.unitPrice)
				end)
			end
		end
	end
	if not stall.mine then
		return
	end
	sellForm(parent, stall, 100)
	textBox(parent, 1000, typedName, T("boutique_nom_aide"), function(value)
		typedName = value
	end)
	button(parent, 1001, T("boutique_renommer"), true, function()
		send("BoutiqueRenommer", stall.id, typedName)
	end)
	local caption = T(if confirmClose then "boutique_fermer_confirmer" else "boutique_fermer")
	button(parent, 1002, caption, true, function()
		if confirmClose then
			confirmClose = false
			send("BoutiqueFermer", stall.id)
		else
			confirmClose = true
			refresh()
		end
	end)
end

local function sheet(parent: Instance)
	if selected == "depot" then
		depotSheet(parent)
		return
	end
	for _, stall in view.stalls do
		if stall.id == selected then
			stallSheet(parent, stall)
			return
		end
	end
end

local function column(content: GuiObject, order: number, scale: number): Frame
	local frame = Instance.new("Frame")
	frame.BackgroundTransparency = 1
	frame.Size = UDim2.new(scale, -Theme.gap, 0, 0)
	frame.AutomaticSize = Enum.AutomaticSize.Y
	frame.LayoutOrder = order
	frame.Parent = content
	Theme.listLayout(frame, Theme.gap)
	return frame
end

function BoutiqueLoueePage.build(content: ScrollingFrame)
	if view == nil then
		PageManager.stateCard(
			content,
			"loading",
			T("boutique_titre"),
			message ~= "" and message or T("boutique_chargement"),
			1
		)
		if message == "" then
			send("BoutiqueEtat")
		end
		return
	end
	if message ~= "" then
		text(content, 0, message, 15, if succeeded then Theme.colors.good else Theme.colors.warn)
	end
	if PageListe.twoStep(PageManager.contentWidth()) then
		if selected == nil then
			list(column(content, 1, 1))
		else
			local back = button(content, 1, T("boutique_retour"), true, function()
				go(nil)
			end)
			back.Size = UDim2.fromOffset(BACK_WIDTH, HEIGHT)
			sheet(column(content, 2, 1))
		end
		return
	end
	local row = Instance.new("Frame")
	row.BackgroundTransparency = 1
	row.Size = UDim2.fromScale(1, 0)
	row.AutomaticSize = Enum.AutomaticSize.Y
	row.LayoutOrder = 1
	row.Parent = content
	Theme.listLayout(row, Theme.gap, true)
	local left = column(row, 1, 0.4)
	list(left)
	local right = column(row, 2, 0.6)
	right.Size = UDim2.fromScale(0.6, 0)
	sheet(right)
end

-- Ouvre la page en redemandant l'état : les étals changent d'un serveur à l'autre.
function BoutiqueLoueePage.open()
	view, message, selected, picked, confirmClose = nil, "", nil, nil, false
	PageManager.open(BoutiqueLoueePage.id)
end

function BoutiqueLoueePage.start()
	if hooked then
		return
	end
	hooked = true
	local prompts = game:GetService("ProximityPromptService")
	prompts.PromptTriggered:Connect(function(prompt: ProximityPrompt)
		if prompt.Name == "BoutiqueOuvrir" then
			BoutiqueLoueePage.open()
		end
	end)
	-- L'invite est créée en français par le serveur : chaque joueur la lit dans sa langue.
	prompts.PromptShown:Connect(function(prompt: ProximityPrompt)
		if prompt.Name == "BoutiqueOuvrir" then
			prompt.ActionText = T("boutique_ouvrir")
			prompt.ObjectText = T("boutique_objet")
		end
	end)
end

return BoutiqueLoueePage
