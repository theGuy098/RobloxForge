--!strict
-- Page de l'hospice (drapeau `hospice`). Liste et fiche (PageListeFiche) : sa blessure d'un côté, un malade à aider
-- de l'autre. Le serveur décide tout. NON VÉRIFIÉ EN STUDIO.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Data = require(Shared.data.HospiceData)
local Strings = require(Shared.data.Strings)
local Textes = require(Shared.data.textes.Hospice)
local RemoteClient = require(script.Parent.Parent.Parent.controllers.RemoteClient)
local PageListeFiche = require(script.Parent.Parent.PageListeFiche)
local PageManager = require(script.Parent.Parent.PageManager)

local HospicePage = {}

HospicePage.id = "hospice"
HospicePage.titleKey = "hospice_titre"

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

local function send(remote: string, done: string?, ...: any)
	if waiting then
		return
	end
	waiting = true
	local args = table.pack(...)
	task.spawn(function()
		local ok, answer = RemoteClient.invoke(remote, table.unpack(args, 1, args.n))
		waiting = false
		if not ok or type(answer) ~= "table" then
			message = T("hospice_err_generique")
		else
			state = answer.vue or state
			local key = "hospice_err_" .. tostring(answer.reason)
			message = if answer.ok
				then if done then T(done) else ""
				else T(if Textes.fr[key] ~= nil then key else "hospice_err_generique")
		end
		if PageManager.current() == HospicePage.id then
			PageManager.refresh()
		end
	end)
end

local function minutes(): number
	return math.ceil(state.left / 60)
end

local function woundFiche(): PageListeFiche.Fiche
	if state.left <= 0 then
		return { title = T("hospice_sain"), notes = { T("hospice_aider_note") } }
	end
	local how: string? = nil
	if not state.near then
		how = T("hospice_loin")
	elseif state.ecus < state.price then
		how = T("hospice_err_ecus")
	end
	return {
		title = T("hospice_blesse", minutes()),
		notes = {
			T("hospice_effet", math.floor(Data.damagePenalty * 100)),
			T("hospice_temps"),
			T("hospice_aider_note"),
		},
		action = {
			caption = T("hospice_payer", state.price),
			blocked = how ~= nil,
			how = how,
			run = function()
				send("HospicePayer", "hospice_fait_gueri")
			end,
		},
	}
end

local function careFiche(need: string): PageListeFiche.Fiche
	local how: string? = nil
	if not state.near then
		how = T("hospice_loin")
	elseif state.helps >= state.cap then
		how = T("hospice_err_assez")
	end
	return {
		title = T("hospice_soin_" .. need),
		subtitle = T("hospice_malade"),
		notes = {
			T("hospice_signe_" .. state.patient),
			T("hospice_compte", state.helps, state.cap),
		},
		action = {
			caption = T("hospice_faire"),
			blocked = how ~= nil,
			how = how,
			run = function()
				send("HospiceAider", "hospice_fait_aide", need)
			end,
		},
	}
end

local function spec(): PageListeFiche.Spec
	local rows: { PageListeFiche.Row } = {
		{
			id = "blessure",
			filter = "soin",
			title = if state.left > 0 then T("hospice_blesse", minutes()) else T("hospice_sain"),
			tone = if state.left > 0 then "negatif" else "positif",
		},
	}
	for _, need in Data.needs do
		table.insert(rows, {
			id = "soin_" .. need,
			filter = "aider",
			title = T("hospice_soin_" .. need),
			note = T("hospice_signe_" .. state.patient),
		})
	end
	return {
		help = if message ~= "" then message else T("hospice_aide"),
		money = T("hospice_ecus", state.ecus),
		empty = T("hospice_vide"),
		filters = {
			{ id = "soin", label = T("hospice_filtre_soin") },
			{ id = "aider", label = T("hospice_filtre_aider") },
		},
		rows = rows,
		fiche = function(id: string)
			if id == "blessure" then
				return woundFiche()
			end
			local need = string.match(id, "^soin_(%a+)$")
			return if need then careFiche(need) else nil
		end,
	}
end

function HospicePage.build(content: ScrollingFrame)
	content.ScrollingEnabled = true
	if state == nil then
		PageManager.stateCard(
			content,
			"loading",
			T("hospice_titre"),
			if message ~= "" then message else T("hospice_chargement"),
			1
		)
		if message == "" then
			send("HospiceEtat", nil)
		end
		return
	end
	PageListeFiche.build(content, spec(), listView)
end

function HospicePage.start()
	if hooked then
		return
	end
	hooked = true
	PageManager.onChange(function(id: string?)
		if id == HospicePage.id then
			message = ""
			send("HospiceEtat", nil)
		end
	end)
	task.spawn(function()
		RemoteClient.listen("HospiceAvis", function()
			pcall(function()
				StarterGui:SetCore("SendNotification", {
					Title = T("hospice_titre"),
					Text = T("hospice_avis"),
				})
			end)
		end)
	end)
end

return HospicePage
