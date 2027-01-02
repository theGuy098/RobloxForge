--!strict
-- Salle des Chroniques (drapeau `chroniques`) : les premiers du monde et ses propres pages, à feuilleter. Lecture
-- seule ; le serveur ne montre pas ce que le joueur n'a pas encore vécu. NON VÉRIFIÉ EN STUDIO.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Strings = require(Shared.data.Strings)
local Textes = require(Shared.data.textes.Chroniques)
local RemoteClient = require(script.Parent.Parent.Parent.controllers.RemoteClient)
local PageListeFiche = require(script.Parent.Parent.PageListeFiche)
local PageManager = require(script.Parent.Parent.PageManager)

local ChroniquesPage = {}

ChroniquesPage.id = "chroniques"
ChroniquesPage.titleKey = "chroniques_titre"

local state: any = nil
local failed = false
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

local function fetch()
	if waiting then
		return
	end
	waiting = true
	failed = false
	task.spawn(function()
		local ok, answer = RemoteClient.invoke("ChroniquesEtat")
		waiting = false
		if ok and type(answer) == "table" and answer.vue then
			state = answer.vue
		else
			failed = true
		end
		if PageManager.current() == ChroniquesPage.id then
			PageManager.refresh()
		end
	end)
end

local KEYS = { chapitre = "chapitre", niveau = "niveau", aide = "soins" }

local function label(prefix: string, fait: any): string
	return T(prefix .. KEYS[fait.kind], fait.value)
end

local function spec(): PageListeFiche.Spec
	local rows: { PageListeFiche.Row } = {}
	local fiches: { [string]: PageListeFiche.Fiche } = {}
	for index, fait in state.server do
		local id = "monde_" .. index
		local title = if fait.hidden then T("chroniques_cache") else label("chroniques_", fait)
		local who = if fait.hidden
			then T("chroniques_cache_note")
			else fait.name or T("chroniques_libre")
		table.insert(rows, { id = id, filter = "monde", title = title, note = who })
		local notes = { who }
		if fait.day then
			table.insert(notes, T("chroniques_par", os.date("!%Y-%m-%d", fait.day * 86400)))
		end
		fiches[id] = { title = title, notes = notes }
	end
	local counts = state.counts
	local totals = T("chroniques_bilan", counts.quetes, counts.lieux, counts.malades)
	for index, fait in state.mine do
		local id = "moi_" .. index
		local title = label("chroniques_moi_", fait)
		table.insert(rows, { id = id, filter = "moi", title = title, tone = "positif" })
		fiches[id] = { title = title, notes = { totals } }
	end
	return {
		help = T("chroniques_aide"),
		money = "",
		empty = T("chroniques_vide"),
		filters = {
			{ id = "monde", label = T("chroniques_filtre_monde") },
			{ id = "moi", label = T("chroniques_filtre_moi") },
		},
		rows = rows,
		fiche = function(id: string)
			return fiches[id]
		end,
	}
end

function ChroniquesPage.build(content: ScrollingFrame)
	content.ScrollingEnabled = true
	if state == nil then
		PageManager.stateCard(
			content,
			"loading",
			T("chroniques_titre"),
			T("chroniques_chargement"),
			1
		)
		if not failed then
			fetch()
		end
		return
	end
	PageListeFiche.build(content, spec(), listView)
end

function ChroniquesPage.start()
	if hooked then
		return
	end
	hooked = true
	PageManager.onChange(function(id: string?)
		if id == ChroniquesPage.id then
			fetch()
		end
	end)
end

return ChroniquesPage
