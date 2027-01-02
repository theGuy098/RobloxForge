--!strict
-- Page « Ma guilde » : fonder ou rejoindre, membres et rangs, coffre commun, message du jour. La page n'envoie que des
-- intentions ; le serveur décide de tout. Cibles de 44 px au moins, une colonne (lisible sur un petit téléphone).
--
-- Branchement : page optionnelle du menu (drapeau « guildeJoueurs ») ; GuildeJoueursPage.start() une fois.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Strings = require(Shared.data.Strings)
local Textes = require(Shared.data.textes.GuildeJoueurs)
local RemoteClient = require(script.Parent.Parent.Parent.controllers.RemoteClient)
local PageManager = require(script.Parent.Parent.PageManager)
local Theme = require(script.Parent.Parent.Theme)

local GuildeJoueursPage = {}

GuildeJoueursPage.id = "guildeJoueurs"
GuildeJoueursPage.titleKey = "gj_menu"

local TOUCH = Theme.touchSize
local TABS = { "membres", "coffre", "guilde" }

local view: any = nil
local message = ""
local failed = false
local succeeded = false -- le message confirme, il n'avertit pas
local tab = "membres"
local selected: any = nil -- membre ouvert
local armed = "" -- geste qui attend un second toucher
local typed: { [string]: string } = {}
local hooked = false

local function T(key: string, ...: any): string
	local full = "gj_" .. key
	local template: string? = nil
	if Strings.has(full) then
		template = Strings.get(full)
	else
		local pack: { [string]: string } = if Strings.getLanguage() == "en"
			then Textes.en
			else Textes.fr
		template = pack[full]
	end
	if template == nil then
		return full
	end
	if select("#", ...) == 0 then
		return template
	end
	local ok, text = pcall(string.format, template, ...)
	return if ok then text else template
end

local function refresh()
	if PageManager.current() == GuildeJoueursPage.id then
		PageManager.refresh()
	end
end

local function receive(answer: any, done: string?)
	if type(answer) ~= "table" then
		failed, message, succeeded = true, T("indisponible"), false
		return
	end
	view = answer.vue or view
	failed = view == nil
	succeeded = answer.ok == true
	if answer.ok then
		message = done or ""
	else
		local key = "refus_" .. tostring(answer.reason)
		local text = T(key)
		message = if text == "gj_" .. key then T("refus") else text
	end
end

local PREFIX = "GuildeJoueurs" -- début du nom de chaque remote (voir data/remotes/GuildeJoueurs)
local function send(done: string?, remote: string, ...: any)
	local args = table.pack(...)
	task.spawn(function()
		local ok, answer = RemoteClient.invoke(PREFIX .. remote, table.unpack(args, 1, args.n))
		receive(if ok then answer else nil, done)
		refresh()
	end)
end

---------------------------------------------------------------------------------------------- Briques

local function writer(content: ScrollingFrame)
	local order = 0
	local out = {}

	local function place(object: GuiObject, parent: Instance?)
		order += 1
		object.LayoutOrder = order
		object.Parent = parent or content
	end

	function out.title(value: string)
		local label = Theme.title(content, value)
		place(label)
	end

	function out.text(value: string, color: Color3?, parent: Instance?)
		local label = Theme.label(parent or content, value, 15, color)
		place(label, parent)
	end

	-- Bouton pleine largeur, ou plusieurs côte à côte avec `row`.
	function out.button(
		parent: Instance?,
		caption: string,
		color: Color3?,
		run: () -> (),
		width: UDim?
	): TextButton
		local button = Theme.button(
			parent or content,
			caption,
			color or Theme.colors.accent,
			UDim2.new(width or UDim.new(1, 0), UDim.new(0, TOUCH))
		)
		button.TextWrapped = true
		button.TextSize = 15
		place(button, parent)
		button.Activated:Connect(run)
		return button
	end

	function out.row(parent: Instance?): Frame
		local line = Instance.new("Frame")
		line.BackgroundTransparency = 1
		line.Size = UDim2.fromScale(1, 0)
		line.AutomaticSize = Enum.AutomaticSize.Y
		place(line, parent)
		Theme.listLayout(line, Theme.gap, true).Wraps = true
		return line
	end

	function out.card(): Frame
		local frame = Theme.frame(content, Theme.colors.panelAlt, UDim2.fromScale(1, 0))
		frame.AutomaticSize = Enum.AutomaticSize.Y
		place(frame)
		Theme.corner(frame, 10)
		Theme.padding(frame, Theme.gap)
		Theme.listLayout(frame, Theme.gap)
		return frame
	end

	function out.input(slot: string, hint: string, parent: Instance?): TextBox
		local box = Instance.new("TextBox")
		box.Size = UDim2.new(1, 0, 0, TOUCH)
		box.BackgroundColor3 = Theme.colors.panel
		box.BorderSizePixel = 0
		box.ClearTextOnFocus = false
		box.PlaceholderText = hint
		box.Text = typed[slot] or ""
		box.Font = Theme.fonts.body
		box.TextSize = 16
		box.TextColor3 = Theme.colors.text
		box.TextWrapped = true
		place(box, parent)
		Theme.corner(box, 8)
		Theme.stroke(box, Theme.colors.trim, 1)
		box:GetPropertyChangedSignal("Text"):Connect(function()
			typed[slot] = box.Text
		end)
		return box
	end

	return out
end

-- Deux touchers pour ce qui ne se défait pas.
local function confirmed(out: any, parent: Instance?, key: string, caption: string, run: () -> ())
	local sure = armed == key
	out.button(
		parent,
		if sure then T("encore") else caption,
		if sure then Theme.colors.bad else Theme.colors.accentDeep,
		function()
			if armed == key then
				armed = ""
				run()
			else
				armed = key
				refresh()
			end
		end
	)
end

----------------------------------------------------------------------------------------------- Onglets

local function outside(out: any)
	out.text(T("sans"))
	out.title(T("invitations"))
	if #view.invites == 0 then
		out.text(T("aucune_invitation"), Theme.colors.muted)
	end
	for _, offer in view.invites do
		out.text(T("invitation_de", offer.from, offer.name))
		local row = out.row()
		out.button(row, T("rejoindre"), Theme.colors.good, function()
			send(T("fait"), "Repondre", offer.guild, true)
		end, UDim.new(0.48, 0))
		out.button(row, T("refuser"), Theme.colors.accentDeep, function()
			send(nil, "Repondre", offer.guild, false)
		end, UDim.new(0.48, 0))
	end
	out.title(T("fonder_titre"))
	out.input("nom", T("nom"))
	out.button(nil, T("fonder"), nil, function()
		send(T("fait"), "Fonder", typed.nom or "")
	end)
end

local function members(out: any)
	for _, member in view.members do
		local caption = member.name .. " · " .. T("rang_" .. member.rank)
		if member.me then
			caption ..= " · " .. T("moi")
		elseif member.online then
			caption ..= " · " .. T("en_ligne")
		end
		local open = selected == member.userId
		out.button(
			nil,
			caption,
			if open then Theme.colors.accentDeep else Theme.colors.accent,
			function()
				selected, armed = if open then nil else member.userId, ""
				refresh()
			end
		)
		if open and not member.me then
			local row = out.row()
			local half = UDim.new(0.48, 0)
			if view.rights.promote then
				out.button(row, T("promouvoir"), nil, function()
					send(T("fait"), "Membre", "promote", member.userId)
				end, half)
				out.button(row, T("retrograder"), nil, function()
					send(T("fait"), "Membre", "demote", member.userId)
				end, half)
			end
			if view.rights.kick then
				confirmed(out, nil, "kick" .. member.userId, T("exclure"), function()
					send(T("fait"), "Membre", "kick", member.userId)
				end)
			end
			if view.rank == "chef" then
				confirmed(out, nil, "transfer" .. member.userId, T("donner"), function()
					send(T("fait"), "Membre", "transfer", member.userId)
				end)
			end
		end
	end
	if view.rights.invite then
		out.title(T("inviter_titre"))
		if #view.invitable == 0 then
			out.text(T("personne"), Theme.colors.muted)
		end
		for _, other in view.invitable do
			out.button(nil, T("inviter", other.name), nil, function()
				send(T("fait"), "Inviter", other.userId)
			end)
		end
	end
end

local function goodsName(line: any): string
	local kind, id = string.match(line.key, "^(%a+):(.+)$")
	if kind == "item" then
		local defId = line.detail and line.detail.defId
		if defId and Strings.has("item_" .. defId) then
			return Strings.get("item_" .. defId)
		end
		return T("objet_forge")
	end
	local base = string.match(id or "", "^[^@]+") or ""
	local key = (if kind == "consumable" then "consumable_" else "material_") .. base
	return if Strings.has(key) then Strings.get(key) else base
end

local function goods(out: any, line: any, remote: string, one: string, all: string?)
	local card = out.card()
	out.text(T("ligne", goodsName(line), line.count), nil, card)
	if all == nil then
		return
	end
	local row = out.row(card)
	out.button(row, T(one), nil, function()
		send(T("fait"), remote, line.key, 1)
	end, UDim.new(0.48, 0))
	out.button(row, T(all), nil, function()
		send(T("fait"), remote, line.key, math.min(line.count, 999))
	end, UDim.new(0.48, 0))
end

local function amount(): number
	return math.floor(tonumber(typed.ecus or "") or 0)
end

local function chest(out: any)
	if not view.chest then
		out.text(T("loin"), Theme.colors.warn)
	end
	out.title(T("ecus_coffre", view.bankEcus))
	out.text(T("ecus_sac", view.ecus))
	if view.rights.bank then
		out.text(T("reste", view.leftEcus, view.leftItems), Theme.colors.muted)
	end
	if view.chest then
		out.input("ecus", T("montant"))
		local row = out.row()
		out.button(row, T("deposer_ecus"), nil, function()
			if amount() > 0 then
				send(T("fait"), "Deposer", "ecus", amount())
			end
		end, UDim.new(0.48, 0))
		if view.rights.bank then
			out.button(row, T("retirer_ecus"), nil, function()
				if amount() > 0 then
					send(T("fait"), "Retirer", "ecus", amount())
				end
			end, UDim.new(0.48, 0))
		end
	end
	out.title(T("au_coffre"))
	if #view.bank == 0 then
		out.text(T("coffre_vide"), Theme.colors.muted)
	end
	local take = view.chest and view.rights.bank
	for _, line in view.bank do
		goods(out, line, "Retirer", "retirer_1", if take then "retirer_tout" else nil)
	end
	if view.chest then
		out.title(T("dans_sac"))
		if #view.bag == 0 then
			out.text(T("sac_vide"), Theme.colors.muted)
		end
		for _, line in view.bag do
			goods(out, line, "Deposer", "deposer_1", "deposer_tout")
		end
	end
end

local function about(out: any)
	out.title(T("message_titre"))
	out.text(if view.motd == "" then T("message_vide") else view.motd)
	if view.rights.motd then
		out.input("message", T("message_ecrire"))
		out.button(nil, T("message_publier"), nil, function()
			send(T("fait"), "Message", typed.message or "")
		end)
	end
	confirmed(out, nil, "quitter", T("quitter"), function()
		send(T("fait"), "Partir")
	end)
end

function GuildeJoueursPage.build(content: ScrollingFrame)
	local out = writer(content)
	if view == nil then
		if failed then
			out.text(message, Theme.colors.warn)
			out.button(nil, T("reessayer"), nil, function()
				failed = false
				refresh()
			end)
			return
		end
		PageManager.stateCard(content, "loading", T("titre"), T("chargement"), 1)
		send(nil, "Etat")
		return
	end
	if message ~= "" then
		out.text(message, if succeeded then Theme.colors.good else Theme.colors.warn)
	end
	if not view.enGuilde then
		outside(out)
		return
	end
	out.title(view.name)
	out.text(T("entete", view.level, #view.members, view.max, T("rang_" .. view.rank)))
	if view.pending > 0 then
		out.text(T("attente", view.pending), Theme.colors.warn)
	end
	local row = out.row()
	for _, id in TABS do
		out.button(
			row,
			T("onglet_" .. id),
			if tab == id then Theme.colors.accentDeep else Theme.colors.accent,
			function()
				tab, message, armed = id, "", ""
				refresh()
			end,
			UDim.new(0.31, 0)
		)
	end
	if tab == "coffre" then
		chest(out)
	elseif tab == "guilde" then
		about(out)
	else
		members(out)
	end
end

function GuildeJoueursPage.start()
	if hooked then
		return
	end
	hooked = true
	local open = false
	PageManager.onChange(function(id: string?)
		local now = id == GuildeJoueursPage.id
		-- L'état est redemandé à chaque ouverture.
		if now and not open then
			view, message, failed, armed, selected = nil, "", false, "", nil
		end
		open = now
	end)
	local function reload()
		if PageManager.current() == GuildeJoueursPage.id then
			send(nil, "Etat")
		end
	end
	task.spawn(function()
		RemoteClient.listen("GuildeJoueursChanged", reload)
		RemoteClient.listen("GuildeJoueursInvite", reload)
	end)
end

return GuildeJoueursPage
