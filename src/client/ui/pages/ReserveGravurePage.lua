--!strict
-- Page de la gravure et de la Réserve interdite (drapeau `reserveGravure`). Liste et fiche (PageListeFiche) : on
-- choisit une formule, puis l'arme ou le livre ; la Réserve montre les actes à accomplir. Le serveur décide tout.
-- NON VÉRIFIÉ EN STUDIO.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Data = require(Shared.data.ReserveGravureData)
local Noms = require(Shared.data.noms.Noms)
local Strings = require(Shared.data.Strings)
local Textes = require(Shared.data.textes.ReserveGravure)
local WeaponCatalog = require(Shared.data.WeaponCatalog)
local RemoteClient = require(script.Parent.Parent.Parent.controllers.RemoteClient)
local PageListeFiche = require(script.Parent.Parent.PageListeFiche)
local PageManager = require(script.Parent.Parent.PageManager)

local ReserveGravurePage = {}

ReserveGravurePage.id = "reserveGravure"
ReserveGravurePage.titleKey = "reserve_titre"

local state: any = nil
local message = ""
local chosen: string? = nil
local waiting = false
local hooked = false
local listView = PageListeFiche.newView()

local weaponNames: { [string]: string } = {}
for _, weapon in WeaponCatalog.weapons do
	weaponNames[weapon.id] = weapon.name
end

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
			message = T("reserve_err_generique")
		else
			state = answer.vue or state
			local key = "reserve_err_" .. tostring(answer.reason)
			message = if answer.ok
				then if done then T(done) else ""
				else T(if Textes.fr[key] ~= nil then key else "reserve_err_generique")
		end
		if PageManager.current() == ReserveGravurePage.id then
			PageManager.refresh()
		end
	end)
end

local function sentence(formula: string?): string?
	return if formula then T("gravure_" .. formula) else nil
end

local function carried(formula: string?): string
	local text = sentence(formula)
	return if text then T("reserve_porte", text) else T("reserve_nu")
end

local function formulaFiche(id: string): PageListeFiche.Fiche
	return {
		title = T("gravure_" .. id),
		notes = { T("reserve_formule_note") },
		action = {
			caption = T(if chosen == id then "reserve_formule_choisie" else "reserve_choisir"),
			blocked = chosen == id,
			run = function()
				chosen = id
				message = ""
				PageManager.refresh()
			end,
		},
	}
end

local function engraveFiche(
	kind: string,
	id: string,
	title: string,
	subtitle: string,
	formula: string?
): PageListeFiche.Fiche
	local how: string? = nil
	if not state.canEngrave then
		how = T("reserve_gravure_fermee")
	elseif chosen == nil then
		how = T("reserve_sans_formule")
	elseif chosen == formula then
		how = T("reserve_err_deja_grave")
	end
	local notes = { carried(formula) }
	local picked = sentence(chosen)
	if picked and chosen ~= formula then
		table.insert(notes, "« " .. picked .. " »")
	end
	return {
		title = title,
		subtitle = subtitle,
		notes = notes,
		action = {
			caption = T("reserve_graver"),
			blocked = how ~= nil,
			how = how,
			run = function()
				send("ReserveGravureGraver", "reserve_fait_grave", kind, id, chosen)
			end,
		},
	}
end

local function deedText(book: any): string
	local key = "reserve_acte_" .. book.kind
	if book.kind == "quete" and string.sub(book.quest or "", 1, 2) == "c6" then
		key = "reserve_acte_chapitre"
	end
	return T(key, book.done, book.target)
end

local function reserveNote(book: any): string
	if book.obtained then
		return T("reserve_pris")
	elseif book.owned then
		return T("reserve_possede")
	end
	return `{book.done} / {book.target}`
end

local function reserveFiche(book: any): PageListeFiche.Fiche
	local how: string? = nil
	if book.obtained then
		how = T("reserve_pris")
	elseif book.owned then
		how = T("reserve_possede")
	elseif not state.open then
		how = T("reserve_fermee")
	elseif book.done < book.target then
		how = T("reserve_err_acte")
	elseif not state.near then
		how = T("reserve_pres")
	end
	return {
		title = Strings.get("class_" .. book.classId),
		subtitle = T("reserve_rare"),
		notes = { deedText(book), T("reserve_une_fois") },
		action = {
			caption = T("reserve_prendre"),
			blocked = how ~= nil,
			how = how,
			run = function()
				send("ReserveGravureLivre", "reserve_fait_pris", book.classId)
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
	for _, id in Data.formulas do
		add({
			id = "formule_" .. id,
			filter = "formules",
			title = T("gravure_" .. id),
			note = if chosen == id then T("reserve_formule_choisie") else nil,
			tone = if chosen == id then "positif" else nil,
		}, function()
			return formulaFiche(id)
		end)
	end
	for _, weapon in state.weapons do
		local base = Noms.dire(weaponNames[weapon.defId] or weapon.defId)
		local title = if weapon.givenName then `{weapon.givenName} ({base})` else base
		add({
			id = "arme_" .. weapon.id,
			filter = "objets",
			title = title,
			note = sentence(weapon.formula) or T("reserve_arme"),
		}, function()
			return engraveFiche("arme", weapon.id, title, T("reserve_arme"), weapon.formula)
		end)
	end
	for _, book in state.books do
		local title = T("reserve_livre_titre", Strings.get("class_" .. book.classId))
		add({
			id = "livre_" .. book.id,
			filter = "objets",
			title = title,
			note = sentence(book.formula) or T("reserve_livre"),
		}, function()
			return engraveFiche("livre", book.id, title, T("reserve_livre"), book.formula)
		end)
	end
	for _, book in state.reserve do
		add({
			id = "reserve_" .. book.classId,
			filter = "reserve",
			title = Strings.get("class_" .. book.classId),
			note = reserveNote(book),
		}, function()
			return reserveFiche(book)
		end)
	end
	local picked = sentence(chosen)
	return {
		help = if message ~= "" then message else T("reserve_aide"),
		money = if picked then "« " .. picked .. " »" else "",
		empty = T("reserve_vide"),
		filters = {
			{ id = "formules", label = T("reserve_filtre_formules") },
			{ id = "objets", label = T("reserve_filtre_objets") },
			{ id = "reserve", label = T("reserve_filtre_reserve") },
		},
		rows = rows,
		fiche = function(id: string)
			local make = fiches[id]
			return if make then make() else nil
		end,
	}
end

function ReserveGravurePage.build(content: ScrollingFrame)
	content.ScrollingEnabled = true
	if state == nil then
		PageManager.stateCard(
			content,
			"loading",
			T("reserve_titre"),
			if message ~= "" then message else T("reserve_chargement"),
			1
		)
		if message == "" then
			send("ReserveGravureEtat", nil)
		end
		return
	end
	PageListeFiche.build(content, spec(), listView)
end

function ReserveGravurePage.start()
	if hooked then
		return
	end
	hooked = true
	PageManager.onChange(function(id: string?)
		if id == ReserveGravurePage.id then
			message = ""
			send("ReserveGravureEtat", nil)
		end
	end)
end

return ReserveGravurePage
