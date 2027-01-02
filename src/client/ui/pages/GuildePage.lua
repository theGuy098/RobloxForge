--!strict
-- Page de la Tour de la Guilde : carte (rang, mérites), onglets, tableau de contrats en grandes fiches lisibles au
-- pouce, contrats en cours. La page n'envoie que des identifiants ; le serveur décide de tout.
--
-- Branchement : PageManager.register(gui, GuildePage.id, GuildePage.titleKey, GuildePage.build), puis
-- GuildePage.start() une fois (voir branchement guilde).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ContratsData = require(Shared.data.ContratsData)
local RangsData = require(Shared.data.RangsData)
local Strings = require(Shared.data.Strings)
local Textes = require(Shared.data.textes.Guilde)
local RepereTextes = require(Shared.data.textes.ServicesVille)
local RemoteClient = require(script.Parent.Parent.Parent.controllers.RemoteClient)
local PageManager = require(script.Parent.Parent.PageManager)
local Theme = require(script.Parent.Parent.Theme)

local GuildePage = {}

GuildePage.id = "guilde"
GuildePage.titleKey = "guilde_titre"

local BUTTON_HEIGHT = Theme.touchSize
local TAB_WIDTH = 108
local CURRENT = "cours"

local view: any = nil
local message = ""
local tab: string = CURRENT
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

local function refresh()
	if PageManager.current() == GuildePage.id then
		PageManager.refresh()
	end
end

local function receive(reply: any)
	if type(reply) ~= "table" then
		message = T("guilde_indisponible")
		return
	end
	view = reply.vue or view
	if not reply.ok then
		message = T("guilde_refus_" .. tostring(reply.reason))
	elseif reply.paie ~= nil then
		message = T("guilde_paie", reply.paie.xp, reply.paie.ecus, reply.paie.merites)
	else
		message = ""
	end
end

local function send(remote: string, ...: any)
	local ok, reply = RemoteClient.invoke(remote, ...)
	receive(if ok then reply else nil)
	refresh()
end

local function text(parent: Instance, order: number, value: string, size: number, color: Color3?)
	local label = Theme.label(parent, value, size, color)
	label.LayoutOrder = order
end

local function button(
	parent: Instance,
	order: number,
	caption: string,
	enabled: boolean,
	run: () -> ()
): TextButton
	local made =
		Theme.button(parent, caption, Theme.colors.accent, UDim2.new(1, 0, 0, BUTTON_HEIGHT))
	made.LayoutOrder = order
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

local function goal(row: any): string
	if row.vie == "exploration" then
		local names = {}
		for _, id in row.lieux do
			table.insert(names, T("lieu_" .. id))
		end
		return T("contrat_but_exploration", table.concat(names, ", "))
	end
	local name: string
	if row.vie == "chasse" then
		local known = "monster_" .. row.cible
		name = if Strings.has(known) then Strings.get(known) else T("bete_" .. row.cible)
	else
		name = T("lot_" .. row.cible)
	end
	return T("contrat_but_" .. row.vie, name, row.quantite)
end

local function card(content: ScrollingFrame, order: number, row: any, current: boolean)
	local frame = Theme.frame(content, Theme.colors.panelAlt, UDim2.fromScale(1, 0))
	frame.AutomaticSize = Enum.AutomaticSize.Y
	frame.LayoutOrder = order
	Theme.corner(frame, 10)
	Theme.padding(frame, Theme.gap)
	Theme.listLayout(frame, 4)
	text(frame, 1, T("contrat_" .. row.vie .. "_" .. row.texte), 17)
	text(
		frame,
		2,
		T("role_" .. row.role) .. " : " .. T("contrat_pour_" .. row.vie .. "_" .. row.role),
		14,
		Theme.colors.muted
	)
	text(frame, 3, goal(row), 16)
	if row.heures ~= nil then
		text(frame, 4, T("contrat_heures", row.heures[1], row.heures[2]), 14, Theme.colors.warn)
	end
	if row.debout then
		text(frame, 5, T("contrat_debout"), 14, Theme.colors.warn)
	end
	text(frame, 6, T("guilde_duree", row.minutes, row.xp, row.ecus), 14, Theme.colors.muted)
	if current then
		text(frame, 7, T("guilde_avancee", row.fait, row.quantite), 16, Theme.colors.good)
		button(frame, 8, T("guilde_rendre"), row.pret, function()
			send("GuildeRendre", row.id)
		end)
		button(frame, 9, T("guilde_abandonner"), true, function()
			send("GuildeAbandonner", row.id)
		end)
	elseif row.verrou then
		local rang = RangsData.rangs[row.rangRequis]
		button(frame, 8, T("guilde_rang_requis", T("rang_" .. rang.id)), false, function() end)
	else
		button(frame, 8, T("guilde_prendre"), true, function()
			send("GuildePrendre", row.id)
		end)
	end
end

local function header(content: ScrollingFrame): number
	local rang = RangsData.rangs[view.rang]
	text(content, 2, T("guilde_rang", T("rang_" .. rang.id)), 20)
	local opened = {}
	for _, key in rang.ouvre do
		table.insert(opened, T("rang_ouvre_" .. key))
	end
	text(content, 3, T("guilde_etages", table.concat(opened, ", ")), 14, Theme.colors.muted)
	text(content, 4, T("guilde_merites", view.merites), 15)
	local missing = view.manque
	if view.peutMonter then
		button(content, 5, T("guilde_monter"), true, function()
			send("GuildeMonter")
		end)
	elseif missing ~= nil then
		text(
			content,
			5,
			T("guilde_manque", missing.merites, missing.vies, missing.niveau),
			14,
			Theme.colors.muted
		)
	end
	return 6
end

local function tabs(content: ScrollingFrame, order: number)
	local line = Instance.new("Frame")
	line.BackgroundTransparency = 1
	line.Size = UDim2.fromScale(1, 0)
	line.AutomaticSize = Enum.AutomaticSize.Y
	line.LayoutOrder = order
	line.Parent = content
	Theme.listLayout(line, Theme.gap, true).Wraps = true
	local ids = table.clone(ContratsData.vies)
	table.insert(ids, 1, CURRENT)
	for index, id in ids do
		local caption = if id == CURRENT
			then T("guilde_onglet_cours", #view.enCours)
			else T("guilde_vie_" .. id)
		local made = Theme.button(
			line,
			caption,
			if id == tab then Theme.colors.accentDeep else Theme.colors.panel,
			UDim2.fromOffset(TAB_WIDTH, BUTTON_HEIGHT)
		)
		made.LayoutOrder = index
		made.TextSize = 15
		if id ~= tab then
			made.TextColor3 = Theme.colors.text
		end
		made.Activated:Connect(function()
			tab = id
			message = ""
			refresh()
		end)
	end
end

function GuildePage.build(content: ScrollingFrame)
	if view == nil then
		PageManager.stateCard(content, "loading", T("guilde_titre"), message, 1)
		task.spawn(function()
			local ok, reply = RemoteClient.invoke("GuildeEtat")
			receive(if ok then reply else nil)
			-- Sans vue, on ne reconstruit pas : la page redemanderait sans fin.
			if view ~= nil then
				refresh()
			end
		end)
		return
	end
	if message ~= "" then
		text(content, 1, message, 15, Theme.colors.warn)
	end
	if view.rang == 0 then
		text(content, 2, T("guilde_accueil"), 16)
		button(content, 3, T("guilde_inscrire"), true, function()
			send("GuildeInscrire")
		end)
		return
	end
	local order = header(content)
	tabs(content, order)
	local current = tab == CURRENT
	local shown = 0
	for _, row in if current then view.enCours else view.tableau do
		if current or row.vie == tab then
			shown += 1
			card(content, order + shown, row, current)
		end
	end
	if shown == 0 then
		local key = if current then "guilde_vide_cours" else "guilde_vide"
		text(content, order + 1, T(key), 15, Theme.colors.muted)
	end
end

-- Ouvre la page en redemandant l'état : le tableau change de jour en jour.
function GuildePage.open()
	view, message = nil, ""
	PageManager.open(GuildePage.id)
end

function GuildePage.start()
	if hooked then
		return
	end
	hooked = true
	game:GetService("ProximityPromptService").PromptTriggered
		:Connect(function(prompt: ProximityPrompt)
			if prompt.Name == "GuildeOuvrir" then
				GuildePage.open()
			end
		end)
	-- L'invite est créée en français par le serveur : chaque joueur la lit dans sa langue.
	game:GetService("ProximityPromptService").PromptShown:Connect(function(prompt: ProximityPrompt)
		if prompt.Name == "GuildeOuvrir" then
			local textes = if Strings.getLanguage() == "en"
				then RepereTextes.en
				else RepereTextes.fr
			prompt.ActionText = textes.repere_guilde_action
			prompt.ObjectText = textes.repere_guilde_objet
		end
	end)
	RemoteClient.listen("GuildeChanged", function(payload: any)
		if type(payload) == "table" and payload.vue ~= nil then
			view = payload.vue
			refresh()
		end
	end)
end

return GuildePage
