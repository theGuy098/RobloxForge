--!strict
-- Page des factions des villes, dites « bannières » (drapeau `factionsVilles`), ouverte à la porte de la halle ou
-- à l'étage : ma ville, mon rang, les dons, les onze villes. Liste et fiche (PageListeFiche) ; le serveur décide de
-- tout. NON VÉRIFIÉ EN STUDIO.
--
-- Branchement : PageManager.register(gui, Page.id, Page.titleKey, Page.build), puis Page.start() une fois.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Data = require(Shared.data.FactionsVillesData)
local Strings = require(Shared.data.Strings)
local Textes = require(Shared.data.textes.FactionsVilles)
local RemoteClient = require(script.Parent.Parent.Parent.controllers.RemoteClient)
local SfxController = require(script.Parent.Parent.Parent.controllers.SfxController)
local ItemIcon = require(script.Parent.Parent.ItemIcon)
local PageListeFiche = require(script.Parent.Parent.PageListeFiche)
local PageManager = require(script.Parent.Parent.PageManager)

local BannierePage = {}

BannierePage.id = "bannieres"
BannierePage.titleKey = "banniere_titre"

local state: any = nil
local message = ""
local waiting = false
local hooked = false
local listView = PageListeFiche.newView()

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

local function say(texte: any): string
	return if Strings.getLanguage() == "en" then texte.en else texte.fr
end

local function errorText(reason: any): string
	local key = "banniere_err_" .. tostring(reason)
	return T(if Textes.fr[key] ~= nil then key else "banniere_err_generique")
end

local function send(remote: string, done: (() -> ())?, ...: any)
	if waiting then
		return
	end
	waiting = true
	local args = table.pack(...)
	task.spawn(function()
		local ok, answer = RemoteClient.invoke(remote, table.unpack(args, 1, args.n))
		waiting = false
		if not ok or type(answer) ~= "table" then
			message = errorText(nil)
		else
			local before = state and state.own and state.own.rank
			state = answer.vue or state
			-- Sans effet si le drapeau `sonVivant` est éteint.
			local after = state and state.own and state.own.rank
			if answer.ok and remote == "BanniereRejoindre" then
				SfxController.moment("faction_rejointe")
			elseif type(before) == "number" and type(after) == "number" and after > before then
				SfxController.moment("rang_gagne")
			end
			message = if answer.ok then "" else errorText(answer.reason)
			if answer.ok and done ~= nil then
				done()
			end
		end
		if PageManager.current() == BannierePage.id then
			PageManager.refresh()
		end
	end)
end

local function name(city: string): string
	return say(Data.byId[city].nom)
end

local function face(city: string): string
	local visage = Data.byId[city].visage
	return T("banniere_visage", visage.nom, say(visage.titre))
end

local function swatch(city: string): (Instance, number) -> GuiObject
	return function(parent: Instance, size: number): GuiObject
		local rgb = Data.byId[city].couleur
		local frame = Instance.new("Frame")
		frame.Name = "Couleur"
		frame.BorderSizePixel = 0
		frame.BackgroundColor3 = Color3.fromRGB(rgb[1], rgb[2], rgb[3])
		frame.Size = UDim2.fromOffset(size, size)
		frame.Parent = parent
		return frame
	end
end

local function rankName(index: number): string
	return T("banniere_rang_" .. Data.ranks[index].id)
end

------------------------------------------------------------------------------------------ Fiches

local function mineFiche(): PageListeFiche.Fiche
	local city, own = state.city, state.own
	local next = Data.levels[own.level + 1]
	local notes = {
		T("banniere_niveau", own.level),
		if next
			then T("banniere_richesse", own.wealth, next.wealth)
			else T("banniere_richesse_max", own.wealth),
		if next
			then T("banniere_puissance", own.power, next.power)
			else T("banniere_puissance_max", own.power),
		say(Data.byId[city].devise),
		face(city),
	}
	local leaving = state.inside
	local how: string? = if not leaving and state.here ~= city
		then T("banniere_a_la_porte")
		else nil
	return {
		title = name(city),
		subtitle = T("banniere_etage"),
		icon = swatch(city),
		notes = notes,
		action = {
			caption = T(if leaving then "banniere_sortir" else "banniere_entrer"),
			blocked = how ~= nil,
			how = how,
			run = function()
				send(if leaving then "BanniereSortir" else "BanniereEntrer", function()
					PageManager.close()
				end)
			end,
		},
	}
end

local function payFiche(): PageListeFiche.Fiche
	local own = state.own
	local how: string? = if own.claimed
		then T("banniere_deja")
		elseif state.here ~= state.city then T("banniere_a_la_porte")
		else nil
	return {
		title = T("banniere_solde"),
		notes = { T("banniere_solde_note", own.stipend, own.level) },
		action = {
			caption = T("banniere_prendre"),
			blocked = how ~= nil,
			how = how,
			run = function()
				send("BanniereSolde", nil)
			end,
		},
	}
end

local function leaveFiche(): PageListeFiche.Fiche
	return {
		title = T("banniere_quitter"),
		notes = { T("banniere_quitter_note", Data.leaveDays) },
		action = {
			caption = T("banniere_quitter"),
			hold = true,
			run = function()
				send("BanniereQuitter", nil)
			end,
		},
	}
end

local function rankFiche(): PageListeFiche.Fiche
	local own = state.own
	local notes = {
		T("banniere_merite", own.merit),
		if own.place then T("banniere_place", own.place) else T("banniere_hors"),
	}
	local nextRank = Data.ranks[own.rank + 1]
	if nextRank == nil then
		table.insert(notes, T("banniere_au_sommet"))
	elseif (nextRank :: any).seats then
		local target = math.max(nextRank.merit, own.seat)
		table.insert(notes, T("banniere_manque_siege", target))
	else
		local missing = nextRank.merit - own.merit
		table.insert(notes, T("banniere_manque", rankName(own.rank + 1), missing))
	end
	table.insert(notes, T("banniere_aujourdhui", own.today, Data.powerPerDay))
	table.insert(notes, T("banniere_comment"))
	return { title = T("banniere_mon_rang", rankName(own.rank)), notes = notes }
end

local function giftFiche(
	key: string,
	title: string,
	quantity: number,
	have: number
): PageListeFiche.Fiche
	local how: string? = if have < quantity
		then T("banniere_pas_assez")
		elseif state.here ~= state.city then T("banniere_a_la_porte")
		else nil
	return {
		title = title,
		notes = { T("banniere_don_note") },
		action = {
			caption = T("banniere_donner", quantity),
			blocked = how ~= nil,
			how = how,
			-- Un don ne se reprend pas : appui maintenu.
			hold = true,
			run = function()
				send("BanniereDonner", function()
					message = T("banniere_don_merci")
				end, key, quantity)
			end,
		},
	}
end

local function townFiche(city: string, level: number): PageListeFiche.Fiche
	local action: PageListeFiche.Action? = nil
	if state.city == nil then
		local how: string? = if state.wait > 0
			then T("banniere_attente", state.wait)
			elseif state.here ~= city then T("banniere_va_porte")
			else nil
		action = {
			caption = T("banniere_rejoindre"),
			blocked = how ~= nil,
			how = how,
			run = function()
				send("BanniereRejoindre", function()
					message = T("banniere_rejointe")
					listView.filter, listView.selected = "moi", "ma"
				end, city)
			end,
		}
	end
	return {
		title = name(city),
		subtitle = T("banniere_niveau", level),
		icon = swatch(city),
		notes = { say(Data.byId[city].devise), face(city) },
		action = action,
	}
end

------------------------------------------------------------------------------------------ Liste

local function spec(): PageListeFiche.Spec
	local rows: { PageListeFiche.Row } = {}
	local fiches: { [string]: () -> PageListeFiche.Fiche } = {}
	local function add(row: PageListeFiche.Row, make: () -> PageListeFiche.Fiche)
		table.insert(rows, row)
		fiches[row.id] = make
	end
	local city, own = state.city, state.own

	if city ~= nil and own ~= nil then
		add({
			id = "ma",
			filter = "moi",
			title = name(city),
			note = T("banniere_niveau", own.level),
			icon = swatch(city),
		}, mineFiche)
		add({
			id = "solde",
			filter = "moi",
			title = T("banniere_solde"),
			note = if own.claimed then T("banniere_deja") else nil,
		}, payFiche)
		add({
			id = "rang",
			filter = "rangs",
			title = T("banniere_mon_rang", rankName(own.rank)),
			note = T("banniere_merite", own.merit),
		}, rankFiche)
		for index, entry in own.top do
			local title = T("banniere_ligne_haut", index, entry.name)
			local note = T("banniere_ligne_note", rankName(entry.rank), entry.merit)
			add({
				id = "haut_" .. index,
				filter = "rangs",
				title = title,
				note = note,
				tone = if entry.me then "positif" else nil,
			}, function()
				local notes = if entry.me then { T("banniere_toi") } else {}
				return { title = title, subtitle = note, notes = notes }
			end)
		end
		local function gift(key: string, title: string, quantity: number, have: number)
			add({ id = "don_" .. key .. quantity, filter = "dons", title = title }, function()
				return giftFiche(key, title, quantity, have)
			end)
		end
		for _, amount in Data.ecuGifts do
			gift("ecus", T("banniere_don_ecus", amount), amount, state.ecus)
		end
		local owned = {}
		for id, count in state.materials do
			if count > 0 then
				table.insert(owned, id)
			end
		end
		table.sort(owned)
		for _, id in owned do
			local have = state.materials[id]
			local key = "material:" .. id
			local title = T("banniere_don_materiau", ItemIcon.materialName(key), have)
			gift(key, title, math.min(have, Data.materialGift), have)
		end
		add({ id = "quitter", filter = "moi", title = T("banniere_quitter") }, leaveFiche)
	else
		add({ id = "sans", filter = "moi", title = T("banniere_sans") }, function()
			local notes = { T("banniere_sans_note") }
			if state.wait > 0 then
				table.insert(notes, T("banniere_attente", state.wait))
			end
			return { title = T("banniere_sans"), notes = notes }
		end)
	end
	for _, town in state.cities do
		add({
			id = "ville_" .. town.id,
			filter = "villes",
			title = name(town.id),
			note = T("banniere_niveau", town.level),
			tone = if town.id == city then "positif" else nil,
			icon = swatch(town.id),
		}, function()
			return townFiche(town.id, town.level)
		end)
	end

	return {
		help = if message ~= "" then message else T("banniere_aide"),
		money = T("banniere_coffre", state.ecus),
		empty = T("banniere_vide"),
		filters = {
			{ id = "moi", label = T("banniere_filtre_moi") },
			{ id = "rangs", label = T("banniere_filtre_rangs") },
			{ id = "dons", label = T("banniere_filtre_dons") },
			{ id = "villes", label = T("banniere_filtre_villes") },
		},
		rows = rows,
		fiche = function(id: string)
			local make = fiches[id]
			return if make then make() else nil
		end,
	}
end

function BannierePage.build(content: ScrollingFrame)
	content.ScrollingEnabled = true
	if state == nil then
		PageManager.stateCard(
			content,
			"loading",
			T("banniere_titre"),
			if message ~= "" then message else T("banniere_chargement"),
			1
		)
		if message == "" then
			send("BanniereEtat", nil)
		end
		return
	end
	PageListeFiche.build(content, spec(), listView)
end

-- À la porte d'une ville dont on n'est pas : la page s'ouvre sur elle.
local function arrive()
	if state == nil then
		return
	end
	if state.city == nil and state.here ~= nil then
		listView.filter, listView.selected = "villes", "ville_" .. state.here
	else
		listView.filter, listView.selected = "all", nil
	end
end

function BannierePage.start()
	if hooked then
		return
	end
	hooked = true
	PageManager.onChange(function(id: string?)
		if id == BannierePage.id then
			message = ""
			send("BanniereEtat", arrive)
		end
	end)
	local prompts = game:GetService("ProximityPromptService")
	prompts.PromptTriggered:Connect(function(prompt: ProximityPrompt)
		if prompt.Name == "BanniereVille" then
			state = nil
			PageManager.open(BannierePage.id)
		end
	end)
	-- L'invite est créée en français par le serveur : chaque joueur la lit dans sa langue.
	prompts.PromptShown:Connect(function(prompt: ProximityPrompt)
		if prompt.Name == "BanniereVille" then
			prompt.ActionText = T("banniere_invite")
			local city = prompt.Parent and prompt.Parent:GetAttribute("Ville")
			if type(city) == "string" and Data.byId[city] ~= nil then
				prompt.ObjectText = name(city)
			end
		end
	end)
end

return BannierePage
