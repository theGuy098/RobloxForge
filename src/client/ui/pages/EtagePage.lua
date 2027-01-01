--!strict
-- Page de l'étage de guilde (drapeau `etageGuilde`), ouverte à l'ascenseur de la Tour : monter, meubler, inviter.
-- Liste et fiche (PageListeFiche) ; la pose se fait sur le plan vu de dessus, avec de gros boutons. Le serveur et le
-- document de la guilde décident de tout. NON VÉRIFIÉ EN STUDIO.
--
-- Branchement : PageManager.register(gui, Page.id, Page.titleKey, Page.build), puis Page.start() une fois.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local HouseData = require(Shared.data.HouseData)
local EtageData = require(Shared.data.EtageData)
local Strings = require(Shared.data.Strings)
local Textes = require(Shared.data.textes.Etage)
local HousePlan = require(Shared.logic.HousePlan)
local Etage = require(Shared.logic.Etage)
local RemoteClient = require(script.Parent.Parent.Parent.controllers.RemoteClient)
local ItemIcon = require(script.Parent.Parent.ItemIcon)
local PageListeFiche = require(script.Parent.Parent.PageListeFiche)
local PageManager = require(script.Parent.Parent.PageManager)
local Theme = require(script.Parent.Parent.Theme)

local EtagePage = {}

EtagePage.id = "etage"
EtagePage.titleKey = "etage_titre"

local SIZE = Theme.touchSize

local byId: { [string]: any } = {}
for _, def in HouseData.items do
	byId[def.id] = def
end

local state: any = nil
local message = ""
local waiting = false
local hooked = false
-- Meuble en cours de pose : rien n'est envoyé tant qu'on n'a pas touché « Poser ici ».
local placing: { id: string, x: number, z: number, rot: number }? = nil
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
	local key = "etage_item_" .. id
	local name = T(key)
	return if name == key then byId[id].label else name
end

local function errorText(reason: any): string
	local key = "etage_err_" .. tostring(reason)
	return T(if Textes.fr[key] ~= nil then key else "etage_err_generique")
end

local function refresh()
	if PageManager.current() == EtagePage.id then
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
	return (HousePlan.decode(state.plan or tostring(EtageData.tier)))
end

-- Première case libre, en partant du fond : le fantôme s'ouvre en vert quand c'est possible.
local function freeCell(layout: HousePlan.Layout, id: string): (number, number)
	local tier = HouseData.tiers[layout.tier]
	for z = 0, tier.depth - 1 do
		for x = 0, tier.width - 1 do
			if Etage.fit(layout, id, x, z, 0) ~= nil then
				return x, z
			end
		end
	end
	return 0, 0
end

------------------------------------------------------------------------------------------ Liste et fiches

local function itemFiche(id: string): PageListeFiche.Fiche
	local def = byId[id]
	local inBox = state.box[id] or 0
	local notes = { T(if def.placement == "mur" then "etage_mur" else "etage_sol") }
	if inBox > 0 then
		table.insert(notes, T("etage_gratuit"))
		table.insert(notes, T("etage_carton", inBox))
	else
		table.insert(notes, T("etage_cout", def.cost.ecus))
		for _, need in def.cost.materials do
			local have = state.materials[need.id] or 0
			local name = ItemIcon.materialName(need.id)
			table.insert(notes, T("etage_materiau", name, need.count, have))
		end
	end
	local how: string? = nil
	if not state.rights.place or (inBox == 0 and not state.rights.buy) then
		how = T("etage_rang_dabord")
	elseif not state.own then
		how = T("etage_entre_dabord")
	elseif inBox == 0 and not Etage.affordable(state.ecus, state.materials, id) then
		how = errorText("coffre")
	end
	return {
		title = nameOf(id),
		notes = notes,
		action = {
			caption = T("etage_placer"),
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

-- Monter ou redescendre. `guild` vide : le nôtre.
local function travel(title: string, guild: string, caption: string): PageListeFiche.Fiche
	local leaving = state.inside
	local how: string? = if not leaving and not state.near then T("etage_loin") else nil
	return {
		title = title,
		action = {
			caption = if leaving then T("etage_sortir") else caption,
			blocked = how ~= nil,
			how = how,
			run = function()
				if leaving then
					send("EtageSortir", nil)
				else
					send("EtageEntrer", function()
						PageManager.close()
					end, guild)
				end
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

	if state.inside and not state.own then
		add("sortir", "etage", T("etage_visite"), nil, function()
			return travel(T("etage_visite"), "", T("etage_sortir"))
		end)
	end
	if state.guild ~= nil then
		local where = if state.own then T("etage_dedans") else nil
		add("notre", "etage", T("etage_notre"), where, function()
			local fiche = travel(T("etage_notre"), "", T("etage_entrer"))
			local layout = layoutOf()
			local count = if layout ~= nil then #layout.items else 0
			local notes = { T("etage_meubles_poses", count, state.max) }
			for _, fixture in EtageData.fixtures do
				table.insert(notes, T("etage_fixe_" .. fixture.id))
			end
			fiche.notes = notes
			return fiche
		end)
	end
	if not state.inside then
		for _, offer in state.invites do
			local title = T("etage_t_invite", offer.from)
			add("visite_" .. offer.guild, "etage", title, nil, function()
				return travel(title, offer.guild, T("etage_visiter"))
			end)
		end
	end

	if state.guild ~= nil then
		for _, other in state.players do
			local note = T(
				if other.member
					then "etage_membre"
					elseif other.invited then "etage_invite"
					else "etage_joueur"
			)
			add("ami_" .. other.id, "amis", other.name, note, function()
				local how: string? = if state.rights.invite then nil else T("etage_rang_dabord")
				local action: PageListeFiche.Action? = nil
				if not other.member then
					action = {
						caption = T(if other.invited then "etage_expulser" else "etage_inviter"),
						blocked = how ~= nil,
						how = how,
						run = function()
							local remote = if other.invited then "EtageExpulser" else "EtageInviter"
							send(remote, nil, other.id)
						end,
					}
				end
				return { title = other.name, subtitle = note, action = action }
			end)
		end
		for _, def in HouseData.items do
			local inBox = state.box[def.id] or 0
			if EtageData.models[def.id] ~= nil or inBox > 0 then
				local note = if inBox > 0
					then T("etage_carton", inBox)
					else T("etage_cout", def.cost.ecus)
				add("meuble_" .. def.id, "meubles", nameOf(def.id), note, function()
					return itemFiche(def.id)
				end)
			end
		end
		-- Carton : rendre un meuble au coffre (il faut le faire avant de pouvoir dissoudre la guilde).
		for id, count in state.box do
			local title = nameOf(id)
			add("rendre_" .. id, "poses", title, T("etage_carton", count), function()
				local how: string? = nil
				if not state.rights.buy then
					how = T("etage_rang_dabord")
				elseif not state.own then
					how = T("etage_entre_dabord")
				end
				return {
					title = title,
					subtitle = T("etage_carton", count),
					notes = { T("etage_rendre_note", byId[id].cost.ecus) },
					action = {
						caption = T("etage_rendre"),
						blocked = how ~= nil,
						how = how,
						hold = true,
						run = function()
							send("EtageRendre", nil, id)
						end,
					},
				}
			end)
		end
		local layout = layoutOf()
		local items: { HousePlan.Item } = if layout ~= nil then layout.items else {}
		for _, item in items do
			local square = T("etage_case", item.x + 1, item.z + 1)
			add("pose_" .. item.x .. "_" .. item.z, "poses", nameOf(item.id), square, function()
				local how: string? = nil
				if not state.rights.remove then
					how = T("etage_rang_dabord")
				elseif not state.own then
					how = T("etage_entre_dabord")
				end
				return {
					title = nameOf(item.id),
					subtitle = square,
					notes = { T("etage_retirer_note") },
					action = {
						caption = T("etage_retirer"),
						blocked = how ~= nil,
						how = how,
						run = function()
							send("EtageRetirer", nil, item.id, item.x, item.z)
						end,
					},
				}
			end)
		end
	end

	return {
		help = if message ~= ""
			then message
			elseif state.guild == nil then T("etage_sans_guilde")
			else T("etage_aide"),
		money = if state.guild ~= nil then T("etage_coffre", state.ecus) else "",
		empty = T("etage_vide"),
		filters = {
			{ id = "etage", label = T("etage_filtre_etage") },
			{ id = "meubles", label = T("etage_filtre_meubles") },
			{ id = "poses", label = T("etage_filtre_poses") },
			{ id = "amis", label = T("etage_filtre_amis") },
		},
		rows = rows,
		fiche = function(id: string)
			local make = fiches[id]
			return if make then make() else nil
		end,
	}
end

------------------------------------------------------------------------------------------ Pose sur le plan

local function box(parent: Instance, color: Color3, x: number, y: number, w: number, h: number)
	local frame = Theme.frame(parent, color, UDim2.fromOffset(w, h))
	frame.Position = UDim2.fromOffset(x, y)
	return frame
end

local function placement(content: ScrollingFrame, layout: HousePlan.Layout)
	local ghost = placing :: { id: string, x: number, z: number, rot: number }
	local tier = HouseData.tiers[layout.tier]
	local width, height = PageManager.contentWidth(), PageManager.contentHeight()
	content.ScrollingEnabled = height < 4 * SIZE + 24
	local root = box(content, Theme.colors.panel, 0, 0, width, math.max(height, 4 * SIZE + 24))
	root.BackgroundTransparency = 1
	root.LayoutOrder = 1

	local cell = math.max(4, math.floor(math.min(width * 0.5 / tier.width, height / tier.depth)))
	local planW, planH = tier.width * cell, tier.depth * cell
	local plan = Instance.new("TextButton")
	plan.Text = ""
	plan.AutoButtonColor = false
	plan.BorderSizePixel = 0
	plan.BackgroundColor3 = Theme.colors.panelAlt
	plan.Size = UDim2.fromOffset(planW, planH)
	plan.Parent = root
	local function footprint(id: string, rot: number): (number, number)
		local w, d = HousePlan.footprint(id, rot)
		return w or 1, d or 1
	end
	for _, item in layout.items do
		local w, d = footprint(item.id, item.rot)
		local x, y = item.x * cell + 1, item.z * cell + 1
		box(plan, Theme.colors.muted, x, y, w * cell - 2, d * cell - 2)
	end
	for _, fixture in EtageData.fixtures do
		local x, y = fixture.x * cell, fixture.z * cell
		box(plan, Theme.colors.trim, x, y, fixture.w * cell, fixture.d * cell)
	end
	local doorX = (math.floor(tier.width / 2) - 1) * cell
	box(plan, Theme.colors.accent, doorX, planH - 5, 2 * cell, 5)
	local door = Theme.label(plan, T("etage_porte"), 13, Theme.colors.text)
	door.Size = UDim2.fromOffset(planW, 16)
	door.Position = UDim2.fromOffset(0, planH - 22)
	door.TextXAlignment = Enum.TextXAlignment.Center

	local w, d = footprint(ghost.id, ghost.rot)
	ghost.x = math.clamp(ghost.x, 0, tier.width - w)
	ghost.z = math.clamp(ghost.z, 0, tier.depth - d)
	local _, reason = Etage.fit(layout, ghost.id, ghost.x, ghost.z, ghost.rot)
	local color = if reason == nil then Theme.colors.good else Theme.colors.bad
	box(plan, color, ghost.x * cell, ghost.z * cell, w * cell, d * cell)

	-- Toucher le plan y porte le meuble (centré sous le doigt).
	plan.Activated:Connect(function(input: InputObject)
		local at = Vector2.new(input.Position.X, input.Position.Y) - plan.AbsolutePosition
		ghost.x = math.floor(at.X / cell - w / 2 + 0.5)
		ghost.z = math.floor(at.Y / cell - d / 2 + 0.5)
		message = ""
		refresh()
	end)

	local left = planW + 12
	local side = width - left
	local status = Theme.label(
		root,
		nameOf(ghost.id)
			.. " : "
			.. (
				if message ~= ""
					then message
					else if reason then errorText(reason) else T("etage_libre")
			),
		15,
		if reason == nil and message == "" then Theme.colors.text else Theme.colors.bad
	)
	status.Position = UDim2.fromOffset(left, 0)
	status.Size = UDim2.fromOffset(side, SIZE)
	status.TextWrapped = true

	local function button(
		caption: string,
		x: number,
		y: number,
		wide: number,
		color2: Color3,
		run: () -> ()
	): TextButton
		local made = Theme.button(root, caption, color2, UDim2.fromOffset(wide, SIZE))
		made.Position = UDim2.fromOffset(left + x, y)
		made.Activated:Connect(run)
		return made
	end
	local arrow = math.floor((side - 18) / 4)
	local moves = {
		{ caption = "◀", x = -1, z = 0 },
		{ caption = "▲", x = 0, z = -1 },
		{ caption = "▼", x = 0, z = 1 },
		{ caption = "▶", x = 1, z = 0 },
	}
	for index, step in moves do
		local x = (index - 1) * (arrow + 6)
		button(step.caption, x, SIZE + 4, arrow, Theme.colors.accent, function()
			ghost.x += step.x
			ghost.z += step.z
			message = ""
			refresh()
		end)
	end
	local half = math.floor((side - 6) / 2)
	button(T("etage_tourner"), 0, 2 * SIZE + 10, half, Theme.colors.accent, function()
		ghost.rot = (ghost.rot + 1) % 4
		message = ""
		refresh()
	end)
	button(T("etage_annuler"), half + 6, 2 * SIZE + 10, half, Theme.colors.accent, function()
		placing, message = nil, ""
		refresh()
	end)
	local confirm = button(
		T("etage_poser"),
		0,
		3 * SIZE + 16,
		side,
		if reason == nil then Theme.colors.good else Theme.colors.muted,
		function()
			if reason == nil then
				send("EtagePoser", function()
					placing = nil
				end, ghost.id, ghost.x, ghost.z, ghost.rot)
			end
		end
	)
	PageManager.setInactive(confirm, reason ~= nil)
end

function EtagePage.build(content: ScrollingFrame)
	content.ScrollingEnabled = true
	if state == nil then
		PageManager.stateCard(
			content,
			"loading",
			T("etage_titre"),
			if message ~= "" then message else T("etage_chargement"),
			1
		)
		if message == "" then
			send("EtageEtat", nil)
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

local function notice(text: string)
	pcall(function()
		StarterGui:SetCore("SendNotification", { Title = T("etage_titre"), Text = text })
	end)
end

function EtagePage.start()
	if hooked then
		return
	end
	hooked = true
	-- À chaque ouverture, l'état est redemandé : joueurs et invitations changent.
	PageManager.onChange(function(id: string?)
		if id == EtagePage.id then
			placing, message = nil, ""
			send("EtageEtat", nil)
		end
	end)
	local prompts = game:GetService("ProximityPromptService")
	prompts.PromptTriggered:Connect(function(prompt: ProximityPrompt)
		if prompt.Name == "EtageAscenseur" then
			state = nil
			PageManager.open(EtagePage.id)
		end
	end)
	-- L'invite est créée en français par le serveur : chaque joueur la lit dans sa langue.
	prompts.PromptShown:Connect(function(prompt: ProximityPrompt)
		if prompt.Name == "EtageAscenseur" then
			prompt.ActionText = T("etage_invite_prompt")
			prompt.ObjectText = T("etage_objet")
		end
	end)
	task.spawn(function()
		RemoteClient.listen("EtageAvis", function(payload: any)
			if type(payload) ~= "table" then
				return
			end
			if payload.kind == "invite" and type(payload.name) == "string" then
				notice(T("etage_avis_invite", payload.name))
			else
				notice(T("etage_avis_renvoi"))
			end
			if PageManager.current() == EtagePage.id then
				send("EtageEtat", nil)
			end
		end)
	end)
end

return EtagePage
