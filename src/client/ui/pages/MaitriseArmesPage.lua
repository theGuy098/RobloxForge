--!strict
-- Page de la maîtrise d'arme (drapeau `maitriseArmes`) : le niveau de chaque famille, la traînée choisie, le salut
-- de l'arme. Liste et fiche (PageListeFiche) ; le serveur compte tout. NON VÉRIFIÉ EN STUDIO.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Data = require(Shared.data.MaitriseArmesData)
local Strings = require(Shared.data.Strings)
local Textes = require(Shared.data.textes.MaitriseArmes)
local Logic = require(Shared.logic.MaitriseArmes)
local EmoteController = require(script.Parent.Parent.Parent.controllers.EmoteController)
local RemoteClient = require(script.Parent.Parent.Parent.controllers.RemoteClient)
local PageListeFiche = require(script.Parent.Parent.PageListeFiche)
local PageManager = require(script.Parent.Parent.PageManager)

local MaitriseArmesPage = {}

MaitriseArmesPage.id = "maitriseArmes"
MaitriseArmesPage.titleKey = "armes_titre"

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

local function familyName(id: string): string
	return Strings.get("ui_destin_nom_maitrise_" .. id)
end

local function send(remote: string, ...: any)
	if waiting then
		return
	end
	waiting = true
	local args = table.pack(...)
	task.spawn(function()
		local ok, answer = RemoteClient.invoke(remote, table.unpack(args, 1, args.n))
		waiting = false
		if not ok or type(answer) ~= "table" then
			message = T("armes_err_generique")
		else
			state = answer.vue or state
			local key = "armes_err_" .. tostring(answer.reason)
			message = if answer.ok
				then ""
				else T(if Textes.fr[key] ~= nil then key else "armes_err_generique")
		end
		if PageManager.current() == MaitriseArmesPage.id then
			PageManager.refresh()
		end
	end)
end

-- 0,005 : « 0,5 » en français, « 0.5 » en anglais.
local function percent(bonus: number): string
	local text = tostring(bonus * 100)
	return if Strings.getLanguage() == "en" then text else (string.gsub(text, "%.", ","))
end

local function saluteAction(): PageListeFiche.Action
	local locked = state.best < Data.saluteLevel
	return {
		caption = T("armes_geste"),
		blocked = locked,
		how = if locked then T("armes_geste_bloque", Data.saluteLevel) else nil,
		run = function()
			PageManager.close()
			EmoteController.play(Data.saluteEmote)
		end,
	}
end

local function familyFiche(entry: any): PageListeFiche.Fiche
	local bonus = Logic.damageBonus(entry.level)
	local notes = {
		T("armes_niveau", entry.level),
		if entry.need > 0 then T("armes_xp", entry.xp, entry.need) else T("armes_max"),
		if bonus > 0 then T("armes_degats", percent(bonus)) else T("armes_degats_rien"),
		T("armes_trainee_actuelle", T("armes_trainee_" .. entry.trail)),
		T("armes_geste_note"),
	}
	return {
		title = familyName(entry.id),
		subtitle = T("armes_titre_" .. Logic.title(entry.level)),
		notes = notes,
		action = saluteAction(),
	}
end

local function trailFiche(entry: any, trail: any): PageListeFiche.Fiche
	local chosen = entry.trail == trail.id
	local locked = entry.level < trail.level
	local colors = trail.colors
	return {
		title = T("armes_trainee_titre", familyName(entry.id), T("armes_trainee_" .. trail.id)),
		icon = if colors
			then function(parent: Instance, size: number): GuiObject
				local frame = Instance.new("Frame")
				frame.BorderSizePixel = 0
				frame.BackgroundColor3 = Color3.fromRGB(colors[2][1], colors[2][2], colors[2][3])
				frame.Size = UDim2.fromOffset(size, size)
				frame.Parent = parent
				return frame
			end
			else nil,
		notes = { T("armes_trainee_note") },
		action = {
			caption = T(if chosen then "armes_choisie" else "armes_choisir"),
			blocked = chosen or locked,
			how = if locked then T("armes_au_niveau", trail.level) else nil,
			run = function()
				send("MaitriseArmesTrainee", entry.id, trail.id)
			end,
		},
	}
end

local function spec(): PageListeFiche.Spec
	local rows: { PageListeFiche.Row } = {}
	local fiches: { [string]: () -> PageListeFiche.Fiche } = {}
	local function add(row: PageListeFiche.Row, make: () -> PageListeFiche.Fiche)
		table.insert(rows, row)
		fiches[row.id] = make
	end
	local held: any = nil
	for _, entry in state.families do
		local inHand = entry.id == state.held
		if inHand then
			held = entry
		end
		local note = T("armes_ligne", entry.level, T("armes_titre_" .. Logic.title(entry.level)))
		add({
			id = "arme_" .. entry.id,
			filter = "armes",
			title = familyName(entry.id),
			note = if inHand then T("armes_en_main") .. " · " .. note else note,
			tone = if inHand then "positif" else nil,
		}, function()
			return familyFiche(entry)
		end)
	end
	-- Les traînées sont celles de l'arme tenue (à défaut : la première famille).
	local target = held or state.families[1]
	for _, trail in Data.trails do
		add({
			id = "trainee_" .. trail.id,
			filter = "trainees",
			title = T(
				"armes_trainee_titre",
				familyName(target.id),
				T("armes_trainee_" .. trail.id)
			),
			note = if target.trail == trail.id
				then T("armes_choisie")
				elseif target.level < trail.level then T("armes_au_niveau", trail.level)
				else nil,
		}, function()
			return trailFiche(target, trail)
		end)
	end
	return {
		help = if message ~= "" then message else T("armes_aide"),
		money = T("armes_meilleur", state.best),
		empty = T("armes_vide"),
		filters = {
			{ id = "armes", label = T("armes_filtre_armes") },
			{ id = "trainees", label = T("armes_filtre_trainees") },
		},
		rows = rows,
		fiche = function(id: string)
			local make = fiches[id]
			return if make then make() else nil
		end,
	}
end

function MaitriseArmesPage.build(content: ScrollingFrame)
	content.ScrollingEnabled = true
	if state == nil then
		PageManager.stateCard(
			content,
			"loading",
			T("armes_titre"),
			if message ~= "" then message else T("armes_chargement"),
			1
		)
		if message == "" then
			send("MaitriseArmesEtat")
		end
		return
	end
	PageListeFiche.build(content, spec(), listView)
end

function MaitriseArmesPage.start()
	if hooked then
		return
	end
	hooked = true
	PageManager.onChange(function(id: string?)
		if id == MaitriseArmesPage.id then
			message = ""
			send("MaitriseArmesEtat")
		end
	end)
	task.spawn(function()
		RemoteClient.listen("MaitriseArmesAvis", function(payload: any)
			if type(payload) ~= "table" or type(payload.family) ~= "string" then
				return
			end
			pcall(function()
				StarterGui:SetCore("SendNotification", {
					Title = T("armes_titre"),
					Text = T("armes_avis", familyName(payload.family), payload.level),
				})
			end)
		end)
	end)
end

return MaitriseArmesPage
