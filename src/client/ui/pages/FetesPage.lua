--!strict
-- Page Fêtes : le calendrier de l'année, la fête en cours et ses activités ; annonce à l'arrivée et à chaque gain.
-- Modèle de page unique (PageListeFiche), lecture seule.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local FetesData = require(Shared.data.FetesData)
local Strings = require(Shared.data.Strings)
local Textes = require(Shared.data.textes.Fetes)
local RemoteClient = require(script.Parent.Parent.Parent.controllers.RemoteClient)
local LootToast = require(script.Parent.Parent.LootToast)
local PageListeFiche = require(script.Parent.Parent.PageListeFiche)
local PageManager = require(script.Parent.Parent.PageManager)
local Theme = require(script.Parent.Parent.Theme)

local FetesPage = {}

FetesPage.id = "fetes"
FetesPage.titleKey = "fetes_titre"

local state: any = nil
local failed = false
local waiting = false
local hooked = false
local view = PageListeFiche.newView()

local function T(key: string, ...: any): string
	local pack: { [string]: string } = if Strings.getLanguage() == "en"
		then Textes.en
		else Textes.fr
	local template = pack[key] or key
	return if select("#", ...) == 0 then template else string.format(template, ...)
end

function FetesPage.content(shown: any): ({ PageListeFiche.Row }, { [string]: PageListeFiche.Fiche })
	local rows: { PageListeFiche.Row } = {}
	local fiches: { [string]: PageListeFiche.Fiche } = {}
	for _, fete in shown.fetes do
		local when = if fete.encours
			then T("fetes_encours", fete.jusquaJour, fete.jusquaMois)
			else T("fetes_bientot", fete.jour, fete.mois, fete.jusquaJour, fete.jusquaMois)
		table.insert(rows, {
			id = fete.id,
			title = T(fete.id),
			note = when,
			tone = if fete.encours then "positif" else nil,
			filter = if fete.encours then "encours" else "bientot",
		})
		local notes = { T(fete.id .. "_texte") }
		for _, activity in fete.activites do
			local label = T("fetes_activite_" .. activity.id)
			local count = if activity.paye then activity.but else activity.fait
			table.insert(notes, T("fetes_ligne", label, count, activity.but))
		end
		table.insert(notes, T("fetes_prime", FetesData.ecusTout, FetesData.ecusActivite))
		fiches[fete.id] = { title = T(fete.id), subtitle = when, notes = notes }
	end
	return rows, fiches
end

local function fetch()
	if waiting then
		return
	end
	waiting = true
	local ok, reply = RemoteClient.invoke("FetesEtat")
	waiting = false
	failed = not ok or type(reply) ~= "table"
	if not failed then
		state = reply
	end
	if PageManager.current() == FetesPage.id then
		PageManager.refresh()
	end
end

function FetesPage.build(content: ScrollingFrame)
	Theme.clear(content)
	if content:FindFirstChildOfClass("UIListLayout") == nil then
		Theme.listLayout(content, Theme.gap)
	end
	if state == nil then
		content.ScrollingEnabled = true
		PageManager.stateCard(
			content,
			if failed then "error" else "loading",
			T(if failed then "fetes_erreur" else "fetes_chargement"),
			nil,
			1
		)
		return
	end
	local rows, fiches = FetesPage.content(state)
	PageListeFiche.build(content, {
		help = T("fetes_aide"),
		money = T("fetes_bourse", state.ecus),
		empty = T("fetes_rien"),
		filters = {},
		rows = rows,
		fiche = function(id: string)
			return fiches[id]
		end,
	}, view)
end

local function notice(payload: any)
	if payload.arrivee ~= nil then
		LootToast.announce(T("fetes_arrivee", T(payload.arrivee)))
		return
	end
	for _, gain in payload.gains or {} do
		LootToast.announce(
			if gain.activite ~= nil
				then T("fetes_gain", T(gain.fete), T("fetes_activite_" .. gain.activite), gain.ecus)
				else T("fetes_gain_tout", T(gain.fete), gain.ecus)
		)
	end
end

function FetesPage.start()
	if hooked then
		return
	end
	hooked = true
	PageManager.onChange(function(id: string?)
		if id == FetesPage.id then
			state, failed = nil, false
			view = PageListeFiche.newView()
			task.spawn(fetch)
		end
	end)
	task.spawn(function()
		RemoteClient.listen("FetesAvis", notice)
	end)
end

return FetesPage
