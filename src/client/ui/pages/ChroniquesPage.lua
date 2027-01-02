--!strict
-- Salle des Chroniques (drapeau `chroniques`) : les premiers du monde et ses propres pages, à feuilleter. Lecture
-- seule ; le serveur ne montre pas ce que le joueur n'a pas encore vécu. NON VÉRIFIÉ EN STUDIO.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ArmorData = require(Shared.data.ArmorData)
local Noms = require(Shared.data.noms.Noms)
local Strings = require(Shared.data.Strings)
local Textes = require(Shared.data.textes.Chroniques)
local WeaponCatalog = require(Shared.data.WeaponCatalog)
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

local KEYS = { chapitre = "chapitre", niveau = "niveau", aide = "soins", boss = "boss" }

local weaponNames: { [string]: string } = {}
for _, weapon in WeaponCatalog.weapons do
	weaponNames[weapon.id] = weapon.name
end

local function label(prefix: string, fait: any): string
	local value: any = fait.value
	if fait.kind == "boss" then
		value = if fait.nameKey then Strings.get(fait.nameKey) else Noms.dire(fait.bossName)
	end
	return T(prefix .. KEYS[fait.kind], value)
end

local function itemName(entry: any): string
	if entry.g then
		return entry.g
	end
	local piece = ArmorData.byId[entry.d]
	return Noms.dire(if piece then piece.name else weaponNames[entry.d] or entry.d)
end

-- Les classements : forgeron de la saison, guilde, objet, bâtisseurs de chaque chantier.
local function records(add: (id: string, title: string, note: string, notes: { string }) -> ())
	local found = state.records or { chantiers = {} }
	local empty = T("chroniques_libre")
	local forge, guild, object = found.forge, found.guilde, found.objet
	local function line(id: string, note: string)
		add(id, T("chroniques_" .. id), note, { note })
	end
	line("forge", if forge then T("chroniques_forge_note", forge.n, forge.level) else empty)
	line("guilde", if guild then T("chroniques_guilde_note", guild.n, guild.xp) else empty)
	line("objet", if object then T("chroniques_objet_note", itemName(object), object.n) else empty)
	for _, chantier in found.chantiers do
		local title = T("chroniques_bati", Strings.get("monde_chantier_" .. chantier.id))
		local notes = {}
		for rank, row in chantier.list do
			table.insert(notes, T("chroniques_bati_ligne", rank, row.n, row.s))
		end
		add(
			"bati_" .. chantier.id,
			title,
			if chantier.list[1] then chantier.list[1].n else empty,
			if #notes > 0 then notes else { empty }
		)
	end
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
	records(function(id: string, title: string, note: string, notes: { string })
		table.insert(rows, { id = "rec_" .. id, filter = "records", title = title, note = note })
		fiches["rec_" .. id] = { title = title, notes = notes }
	end)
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
			{ id = "records", label = T("chroniques_filtre_records") },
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
