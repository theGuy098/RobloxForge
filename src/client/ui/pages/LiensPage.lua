--!strict
-- Page Liens : ce qu'on t'a proposé, l'avis des villes, les factions, les amis et les cadeaux. Le serveur décide de
-- tout ; la page n'envoie que des intentions.
--
-- Branchement : page optionnelle du menu (drapeau « reputation ») ; Hud appelle LiensPage.start() une fois.

local ReputationController = require(script.Parent.Parent.Parent.controllers.ReputationController)
local ItemIcon = require(script.Parent.Parent.ItemIcon)
local PageManager = require(script.Parent.Parent.PageManager)
local Theme = require(script.Parent.Parent.Theme)

local LiensPage = {}

LiensPage.id = ReputationController.pageId
LiensPage.titleKey = ReputationController.titleKey

local T = ReputationController.text
local BUTTON_HEIGHT = Theme.touchSize

local hooked = false
-- Ami à qui l'on choisit un cadeau, et départ de faction à confirmer.
local giftFor: string? = nil
local leaving: string? = nil

-- Écrit les éléments les uns sous les autres.
local function writer(content: ScrollingFrame)
	local order = 0
	local out = {}
	function out.title(value: string)
		order += 1
		Theme.title(content, value).LayoutOrder = order
	end
	function out.text(value: string, color: Color3?, size: number?)
		order += 1
		Theme.label(content, value, size or 15, color).LayoutOrder = order
	end
	function out.button(caption: string, color: Color3?, run: () -> ())
		order += 1
		local button = Theme.button(
			content,
			caption,
			color or Theme.colors.accent,
			UDim2.new(1, 0, 0, BUTTON_HEIGHT)
		)
		button.TextWrapped = true
		button.LayoutOrder = order
		button.Activated:Connect(run)
	end
	return out
end

local function accessList(ids: { string }): string
	local names = {}
	for _, id in ids do
		table.insert(names, T("liens_acces_" .. id))
	end
	return table.concat(names, ", ")
end

local function cards(page: any, state: any)
	for _, card in state.cards do
		if card.title ~= "" then
			page.title(card.title)
		end
		page.text(card.text)
		for _, choice in card.choices do
			page.button(choice.text, nil, function()
				ReputationController.answer(card.id, choice.id)
			end)
		end
	end
	local circle = state.circle
	if circle ~= nil then
		page.title(circle.name)
		page.text(circle.creed)
		page.text(T("liens_rang", tostring(circle.rank)), Theme.colors.muted)
	end
end

local function towns(page: any, state: any)
	page.title(T("liens_villes"))
	if #state.towns == 0 then
		page.text(T("liens_aucune_ville"), Theme.colors.muted)
	end
	for _, town in state.towns do
		page.text(T("rep_ville_" .. town.id) .. " : " .. T("rep_rang_" .. town.rank), nil, 17)
		page.text(T(town.greeting), Theme.colors.muted)
		if town.memory ~= nil then
			page.text(T(town.memory), Theme.colors.muted)
		end
		if town.percent < 0 then
			page.text(T("liens_prix_moins", tostring(-town.percent)), Theme.colors.good)
		elseif town.percent > 0 then
			page.text(T("liens_prix_plus", tostring(town.percent)), Theme.colors.warn)
		else
			page.text(T("liens_prix_normal"), Theme.colors.muted)
		end
		if #town.open > 0 then
			page.text(T("liens_ouvert", accessList(town.open)))
		end
		if #town.closed > 0 then
			page.text(T("liens_ferme", accessList(town.closed)), Theme.colors.warn)
		end
	end
end

local function factions(page: any, state: any)
	local view = state.factions
	page.title(T("liens_factions"))
	if view.public == "" and view.waitDays > 0 then
		page.text(T("liens_attente", tostring(view.waitDays)), Theme.colors.warn)
	end
	for _, faction in view.list do
		page.text(T("fac_" .. faction.id), nil, 17)
		page.text(T("fac_" .. faction.id .. "_don"), Theme.colors.muted)
		if faction.member then
			page.text(T("liens_rang", tostring(faction.rank)))
			if faction.next ~= nil then
				page.text(
					T("liens_merite", tostring(faction.merit), tostring(faction.next)),
					Theme.colors.muted
				)
			end
			page.text(T("liens_missions"))
			for _, mission in faction.missions do
				local line = string.format(
					"%s : %d / %d",
					T("liens_acte_" .. mission.act),
					mission.count,
					mission.required
				)
				if mission.city ~= nil then
					line ..= " (" .. T("rep_ville_" .. mission.city) .. ")"
				end
				page.text(line, Theme.colors.muted)
			end
			local sure = leaving == faction.id
			page.button(
				T(if sure then "liens_quitter_sur" else "liens_quitter"),
				if sure then Theme.colors.bad else Theme.colors.accentDeep,
				function()
					if leaving == faction.id then
						leaving = nil
						ReputationController.faction("quitter", faction.id)
					else
						leaving = faction.id
						PageManager.refresh()
					end
				end
			)
		elseif view.public == "" then
			if faction.blocked == nil then
				page.button(T("liens_entrer", T("fac_" .. faction.id)), nil, function()
					ReputationController.faction("entrer", faction.id)
				end)
			else
				page.text(T("liens_refus_" .. faction.blocked), Theme.colors.muted)
			end
		end
	end
end

local function friends(page: any, state: any)
	page.title(T("liens_amis"))
	if #state.friends == 0 then
		page.text(T("liens_aucun_ami"), Theme.colors.muted)
	end
	for _, friend in state.friends do
		page.text(friend.name .. " : " .. T("liens_palier_" .. tostring(friend.tier)), nil, 17)
		local last = friend.told[#friend.told]
		if last ~= nil then
			page.text(last)
		end
		page.text(T("liens_manque_" .. (friend.missing or "rien")), Theme.colors.muted)
		if friend.tier < 1 then
			continue
		end
		if giftFor ~= friend.id then
			page.button(T("liens_cadeau"), nil, function()
				giftFor = friend.id
				PageManager.refresh()
			end)
			continue
		end
		page.text(T("liens_choisir_cadeau", friend.name))
		if #state.bag == 0 then
			page.text(T("liens_sac_vide"), Theme.colors.muted)
		end
		for _, item in state.bag do
			local caption = string.format("%s x%d", ItemIcon.materialName(item.id), item.count)
			page.button(caption, Theme.colors.accentDeep, function()
				giftFor = nil
				ReputationController.gift(friend.id, item.id, friend.name)
			end)
		end
		page.button(T("liens_annuler"), nil, function()
			giftFor = nil
			PageManager.refresh()
		end)
	end
end

function LiensPage.build(content: ScrollingFrame)
	local state = ReputationController.state()
	local page = writer(content)
	if state == nil then
		page.text(T("liens_indisponible"), Theme.colors.muted)
		return
	end
	local note = ReputationController.message()
	if note ~= "" then
		page.text(note, Theme.colors.warn)
	end
	cards(page, state)
	towns(page, state)
	factions(page, state)
	friends(page, state)
end

-- Écoute le serveur et rafraîchit la page quand il y a du nouveau (une seule fois).
function LiensPage.start()
	if hooked then
		return
	end
	hooked = true
	ReputationController.setOpener(function()
		giftFor, leaving = nil, nil
		PageManager.open(LiensPage.id)
	end)
	ReputationController.onChange(function()
		if PageManager.current() == LiensPage.id then
			PageManager.refresh()
		end
	end)
	ReputationController.start()
end

return LiensPage
