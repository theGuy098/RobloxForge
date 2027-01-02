--!strict
-- Page de la chambre (drapeau `chambre`), ouverte à la porte : entrer, meubler, agrandir, peindre, inviter.
-- Liste et fiche (PageListeFiche), pose sur le plan (PlanDePose, comme l'étage de guilde). Le serveur décide de
-- tout. NON VÉRIFIÉ EN STUDIO.
--
-- Branchement : PageManager.register(gui, Page.id, Page.titleKey, Page.build), puis Page.start() une fois.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ChambreData = require(Shared.data.ChambreData)
local EtageData = require(Shared.data.EtageData)
local HouseData = require(Shared.data.HouseData)
local Strings = require(Shared.data.Strings)
local Textes = require(Shared.data.textes.Chambre)
local Chambre = require(Shared.logic.Chambre)
local HousePlan = require(Shared.logic.HousePlan)
local RemoteClient = require(script.Parent.Parent.Parent.controllers.RemoteClient)
local ItemIcon = require(script.Parent.Parent.ItemIcon)
local PageListeFiche = require(script.Parent.Parent.PageListeFiche)
local PageManager = require(script.Parent.Parent.PageManager)
local PlanDePose = require(script.Parent.Parent.PlanDePose)

local Page = {}

Page.id = "chambre"
Page.titleKey = "chambre_titre"

local byId: { [string]: any } = {}
for _, def in HouseData.items do
	byId[def.id] = def
end

local state: any = nil
local message = ""
local waiting = false
local hooked = false
-- Meuble en cours de pose : rien n'est envoyé tant qu'on n'a pas touché « Poser ici ».
local placing: PlanDePose.Ghost? = nil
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

local function nameOf(id: string): string
	local key = "chambre_item_" .. id
	local name = T(key)
	return if name == key then byId[id].label else name
end

local function errorText(reason: any): string
	local key = "chambre_err_" .. tostring(reason)
	return T(if Textes.fr[key] ~= nil then key else "chambre_err_generique")
end

local function refresh()
	if PageManager.current() == Page.id then
		PageManager.refresh()
	end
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
			state = answer.vue or state
			message = if answer.ok then "" else errorText(answer.reason)
			if answer.ok and done ~= nil then
				done()
			end
		end
		refresh()
	end)
end

local function layoutOf(): HousePlan.Layout?
	return if state.plan ~= nil then (HousePlan.decode(state.plan)) else nil
end

-- Première case libre, en partant du fond : le fantôme s'ouvre en vert quand c'est possible.
local function freeCell(layout: HousePlan.Layout, id: string): (number, number)
	local tier = HouseData.tiers[layout.tier]
	for z = 0, tier.depth - 1 do
		for x = 0, tier.width - 1 do
			if HousePlan.place(layout, id, { x = x, z = z }, 0) ~= nil then
				return x, z
			end
		end
	end
	return 0, 0
end

------------------------------------------------------------------------------------------ Fiches

local function costNotes(notes: { string }, cost: any)
	table.insert(notes, T("chambre_cout", cost.ecus))
	for _, need in cost.materials or {} do
		local have = state.materials[need.id] or 0
		table.insert(notes, T("chambre_materiau", ItemIcon.materialName(need.id), need.count, have))
	end
end

-- Ce qui change la chambre se fait dedans, chez soi.
local function insideOnly(): string?
	return if state.own then nil else T("chambre_entre_dabord")
end

local function itemFiche(id: string): PageListeFiche.Fiche
	local def = byId[id]
	local stored = state.carton[id] or 0
	local notes = { T(if def.placement == "mur" then "chambre_mur" else "chambre_sol") }
	if stored > 0 then
		table.insert(notes, T("chambre_gratuit"))
		table.insert(notes, T("chambre_carton", stored))
	else
		costNotes(notes, def.cost)
	end
	local how = insideOnly()
	if
		how == nil
		and stored == 0
		and not Chambre.affordable(state.ecus, state.materials, def.cost)
	then
		how = errorText("moyens")
	end
	return {
		title = nameOf(id),
		notes = notes,
		action = {
			caption = T("chambre_placer"),
			blocked = how ~= nil,
			how = how,
			run = function()
				local layout = layoutOf()
				if layout ~= nil then
					local x, z = freeCell(layout, id)
					placing, message = { id = id, x = x, z = z, rot = 0 }, ""
					refresh()
				end
			end,
		},
	}
end

-- Entrer ou sortir. `owner` = 0 : chez moi.
local function travel(title: string, owner: number, caption: string): PageListeFiche.Fiche
	local leaving = state.inside or state.mode == "chambre"
	local how: string? = if not leaving and not state.near then T("chambre_loin") else nil
	return {
		title = title,
		action = {
			caption = if leaving then T("chambre_sortir") else caption,
			blocked = how ~= nil,
			how = how,
			run = function()
				if leaving then
					send("ChambreSortir", function()
						PageManager.close()
					end)
				else
					send("ChambreEntrer", function()
						PageManager.close()
					end, owner)
				end
			end,
		},
	}
end

local function upgradeFiche(layout: HousePlan.Layout): PageListeFiche.Fiche
	local cost = Chambre.nextCost(layout.tier)
	if cost == nil then
		return { title = T("chambre_agrandir"), notes = { T("chambre_max") } }
	end
	local target = layout.tier + 1
	local tier = HouseData.tiers[target]
	local notes = { T("chambre_taille", tier.width, tier.depth), T("chambre_agrandir_note") }
	costNotes(notes, cost)
	local how = insideOnly()
	if how == nil and not Chambre.affordable(state.ecus, state.materials, cost) then
		how = errorText("moyens")
	end
	return {
		title = T("chambre_niveau_" .. ChambreData.levels[target]),
		subtitle = T("chambre_agrandir"),
		notes = notes,
		action = {
			caption = T("chambre_agrandir"),
			blocked = how ~= nil,
			how = how,
			-- Appui maintenu : c'est la grosse dépense.
			hold = true,
			run = function()
				send("ChambreAmeliorer", nil, target)
			end,
		},
	}
end

local function spec(): PageListeFiche.Spec
	local rows: { PageListeFiche.Row } = {}
	local fiches: { [string]: () -> PageListeFiche.Fiche } = {}
	local function add(id: string, filter: string, title: string, note: string?, make: any)
		table.insert(rows, { id = id, filter = filter, title = title, note = note })
		fiches[id] = make
	end
	local layout = layoutOf()

	local where = if state.own
		then T("chambre_dedans")
		elseif state.inside then T("chambre_visite")
		else nil
	add("porte", "chambre", T("chambre_titre"), where, function()
		local fiche = travel(T("chambre_titre"), 0, T("chambre_entrer"))
		if layout ~= nil then
			local tier = HouseData.tiers[layout.tier]
			fiche.subtitle = T("chambre_niveau_" .. ChambreData.levels[layout.tier])
			fiche.notes = { T("chambre_taille", tier.width, tier.depth), T("chambre_utile_note") }
		end
		return fiche
	end)
	if not state.inside then
		for _, offer in state.invites do
			local title = T("chambre_chez", offer.name)
			add("visite_" .. offer.owner, "chambre", title, nil, function()
				return travel(title, offer.owner, T("chambre_visiter"))
			end)
		end
	end

	if layout ~= nil and state.mode ~= nil then
		local level = T("chambre_niveau_" .. ChambreData.levels[layout.tier])
		add("niveau", "chambre", T("chambre_agrandir"), level, function()
			return upgradeFiche(layout)
		end)
		for index, style in ChambreData.styles do
			local title = T("chambre_couleur_" .. style.id)
			local current = index == state.style
			add(
				"couleur_" .. style.id,
				"chambre",
				title,
				if current then T("chambre_choisie") else T("chambre_couleur"),
				function()
					local how = insideOnly()
					return {
						title = title,
						subtitle = T("chambre_couleur"),
						action = if current
							then nil
							else {
								caption = T("chambre_choisir"),
								blocked = how ~= nil,
								how = how,
								run = function()
									send("ChambreStyle", nil, index)
								end,
							},
					}
				end
			)
		end
		add("jardin", "chambre", T("chambre_jardin"), nil, function()
			local planted = layout.tier >= ChambreData.gardenLevel
			local how = insideOnly()
			if how == nil and not planted then
				how = T("chambre_jardin_plus_tard")
			elseif how == nil and not state.gardenReady then
				how = errorText("deja")
			end
			return {
				title = T("chambre_jardin"),
				notes = { T("chambre_jardin_note", ChambreData.garden.count) },
				action = {
					caption = T("chambre_cueillir"),
					blocked = how ~= nil,
					how = how,
					run = function()
						send("ChambreJardin", nil)
					end,
				},
			}
		end)
		add("trophees", "chambre", T("chambre_trophees"), tostring(state.trophies), function()
			return {
				title = T("chambre_trophees"),
				notes = { T("chambre_trophees_note", state.trophies) },
			}
		end)

		for _, def in HouseData.items do
			if EtageData.models[def.id] ~= nil then
				local stored = state.carton[def.id] or 0
				local note = if stored > 0 then T("chambre_carton", stored) else nil
				add("meuble_" .. def.id, "meubles", nameOf(def.id), note, function()
					return itemFiche(def.id)
				end)
			end
		end
		for _, item in layout.items do
			local square = T("chambre_case", item.x, item.z)
			add("pose_" .. item.x .. "_" .. item.z, "poses", nameOf(item.id), square, function()
				local how = insideOnly()
				return {
					title = nameOf(item.id),
					subtitle = square,
					action = {
						caption = T("chambre_retirer"),
						blocked = how ~= nil,
						how = how,
						run = function()
							send("ChambreRetirer", nil, item.id, item.x, item.z)
						end,
					},
				}
			end)
		end
	end

	for _, other in state.players do
		local note = if other.invited then T("chambre_invite_deja") else nil
		add("ami_" .. other.id, "amis", other.name, note, function()
			return {
				title = other.name,
				action = {
					caption = T(if other.invited then "chambre_renvoyer" else "chambre_inviter"),
					run = function()
						local remote = if other.invited then "ChambreExpulser" else "ChambreInviter"
						send(remote, nil, other.id)
					end,
				},
			}
		end)
	end

	return {
		help = if message ~= "" then message else T("chambre_aide"),
		money = T("chambre_argent", state.ecus),
		empty = T("chambre_vide"),
		filters = {
			{ id = "chambre", label = T("chambre_filtre_chambre") },
			{ id = "meubles", label = T("chambre_filtre_meubles") },
			{ id = "poses", label = T("chambre_filtre_poses") },
			{ id = "amis", label = T("chambre_filtre_amis") },
		},
		rows = rows,
		fiche = function(id: string)
			local make = fiches[id]
			return if make then make() else nil
		end,
	}
end

local function placement(content: ScrollingFrame, layout: HousePlan.Layout)
	local ghost = placing :: PlanDePose.Ghost
	PlanDePose.build(content, {
		layout = layout,
		ghost = ghost,
		name = nameOf(ghost.id),
		message = message,
		fixtures = {},
		refusal = function(): string?
			local cell = { x = ghost.x, z = ghost.z }
			local after, reason = HousePlan.place(layout, ghost.id, cell, ghost.rot)
			return if after == nil then errorText(Chambre.code(reason)) else nil
		end,
		labels = {
			free = T("chambre_libre"),
			door = T("chambre_porte_plan"),
			turn = T("chambre_tourner"),
			cancel = T("chambre_annuler"),
			confirm = T("chambre_poser"),
		},
		moved = function()
			message = ""
			refresh()
		end,
		cancel = function()
			placing, message = nil, ""
			refresh()
		end,
		confirm = function()
			send("ChambrePoser", function()
				placing = nil
			end, ghost.id, ghost.x, ghost.z, ghost.rot)
		end,
	})
end

function Page.build(content: ScrollingFrame)
	content.ScrollingEnabled = true
	if state == nil then
		PageManager.stateCard(
			content,
			"loading",
			T("chambre_titre"),
			if message ~= "" then message else T("chambre_chargement"),
			1
		)
		if message == "" then
			send("ChambreEtat", nil)
		end
		return
	end
	local layout = layoutOf()
	if placing ~= nil and state.own and layout ~= nil then
		placement(content, layout)
		return
	end
	placing = nil
	PageListeFiche.build(content, spec(), listView)
end

local function toast(text: string)
	pcall(function()
		StarterGui:SetCore("SendNotification", { Title = T("chambre_titre"), Text = text })
	end)
end

local PROMPTS: { [string]: string } = {
	ChambrePorte = "chambre_porte",
	ChambreRepos = "chambre_se_reposer",
	ChambreJardin = "chambre_cueillir",
}

function Page.start()
	if hooked then
		return
	end
	hooked = true
	-- À chaque ouverture, l'état est redemandé : joueurs, invitations et boss vaincus changent.
	PageManager.onChange(function(id: string?)
		if id == Page.id then
			placing, message = nil, ""
			send("ChambreEtat", nil)
		end
	end)
	local prompts = game:GetService("ProximityPromptService")
	prompts.PromptTriggered:Connect(function(prompt: ProximityPrompt)
		if prompt.Name == "ChambrePorte" then
			state = nil
			PageManager.open(Page.id)
		end
	end)
	-- Les invites sont créées en français par le serveur : chaque joueur les lit dans sa langue.
	prompts.PromptShown:Connect(function(prompt: ProximityPrompt)
		local key = PROMPTS[prompt.Name]
		if key ~= nil then
			prompt.ActionText = T(key)
			prompt.ObjectText = T("chambre_titre")
		end
	end)
	task.spawn(function()
		RemoteClient.listen("ChambreAvis", function(payload: any)
			if type(payload) ~= "table" then
				return
			end
			if payload.kind == "invite" and type(payload.name) == "string" then
				toast(T("chambre_avis_invite", payload.name))
			else
				local key = "chambre_avis_" .. tostring(payload.kind)
				toast(T(if Textes.fr[key] ~= nil then key else "chambre_avis_echec"))
			end
			if PageManager.current() == Page.id then
				send("ChambreEtat", nil)
			end
		end)
	end)
end

return Page
