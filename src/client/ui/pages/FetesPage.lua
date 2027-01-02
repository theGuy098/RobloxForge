--!strict
-- Page Fêtes : le calendrier, la fête en cours, ses activités et son moment commun, les tenues ; annonces.
-- Modèle de page unique (PageListeFiche). Le serveur décide de tout.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local FetesData = require(Shared.data.FetesData)
local FetesVieData = require(Shared.data.FetesVieData)
local Strings = require(Shared.data.Strings)
local Textes = require(Shared.data.textes.Fetes)
local RemoteClient = require(script.Parent.Parent.Parent.controllers.RemoteClient)
local LootToast = require(script.Parent.Parent.LootToast)
local PageListeFiche = require(script.Parent.Parent.PageListeFiche)
local PageManager = require(script.Parent.Parent.PageManager)
local Theme = require(script.Parent.Parent.Theme)
local FeteBulles = require(script.Parent.Parent.FeteBulles)

local FetesPage = {}

FetesPage.id = "fetes"
FetesPage.titleKey = "fetes_titre"

local state: any = nil
local failed = false
local waiting = false
local hooked = false
local view = PageListeFiche.newView()
local refus: string? = nil

local function T(key: string, ...: any): string
	local pack: { [string]: string } = if Strings.getLanguage() == "en"
		then Textes.en
		else Textes.fr
	local template = pack[key] or key
	return if select("#", ...) == 0 then template else string.format(template, ...)
end

-- Les heures des moments sont en temps universel : on les montre à l'heure du joueur.
local function heureLocale(heure: number): number
	local now = os.time()
	local ecart = os.difftime(now, os.time(os.date("!*t", now) :: any))
	return (heure + math.floor(ecart / 3600 + 0.5)) % 24
end

local render: () -> ()

local function agir(action: string, id: string)
	task.spawn(function()
		local ok, reply = RemoteClient.invoke("FetesAction", action, id)
		if ok and type(reply) == "table" then
			state = reply.etat or state
			refus = if reply.ok then nil else reply.raison
		end
		render()
	end)
end

local function tenueAction(shown: any, tenue: any, enVente: boolean): PageListeFiche.Action?
	local how = if refus then T("fetes_refus_" .. refus) else nil
	if shown.porte == tenue.id then
		return {
			caption = T("fetes_retirer"),
			how = how,
			run = function()
				agir("retirer", tenue.id)
			end,
		}
	elseif shown.possede and shown.possede[tenue.id] then
		return {
			caption = T("fetes_porter"),
			how = how,
			run = function()
				agir("porter", tenue.id)
			end,
		}
	elseif tenue.prix == nil then
		return nil
	end
	local prix = math.ceil(tenue.prix * (1 - (shown.remise or 0)) - 1e-9)
	return {
		caption = T("fetes_acheter", prix),
		blocked = not enVente or shown.ecus < prix,
		how = how or (if not enVente
			then T("fetes_comment_etal")
			elseif shown.ecus < prix then T("fetes_refus_ecus")
			else nil),
		run = function()
			agir("acheter", tenue.id)
		end,
	}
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
			filter = "calendrier",
		})
		local notes = { T(fete.id .. "_texte") }
		for _, activity in fete.activites do
			local label = T("fetes_activite_" .. activity.id)
			local count = if activity.paye then activity.but else activity.fait
			table.insert(notes, T("fetes_ligne", label, count, activity.but))
		end
		table.insert(notes, T("fetes_prime", FetesData.ecusTout, FetesData.ecusActivite))
		local moment = FetesVieData.fetes[fete.id].moment
		table.insert(notes, T("fetes_moment_" .. moment.genre))
		local when_ = if moment.genre == "chasse"
			then "fetes_moment_chasse_heures"
			else "fetes_moment_heures"
		table.insert(
			notes,
			T(
				when_,
				heureLocale(moment.heures[1]),
				heureLocale(moment.heures[2]),
				FetesVieData.momentEcus
			)
		)
		fiches[fete.id] = { title = T(fete.id), subtitle = when, notes = notes }
	end
	-- Les tenues : celles qu'on a, puis celles des fêtes en cours.
	local running: { [string]: boolean } = {}
	for _, fete in shown.fetes do
		running[fete.id] = fete.encours == true
	end
	for _, tenue in FetesVieData.tenues do
		local owned = shown.possede ~= nil and shown.possede[tenue.id] == true
		if owned or running[tenue.fete] then
			local note = if shown.porte == tenue.id
				then T("fetes_tenue_portee")
				elseif owned then T("fetes_tenue_a_toi")
				elseif tenue.prix then T(
					"fetes_tenue_prix",
					math.ceil(tenue.prix * (1 - (shown.remise or 0)) - 1e-9)
				)
				else T("fetes_tenue_offerte")
			table.insert(rows, {
				id = tenue.id,
				title = T(tenue.id),
				note = note,
				tone = if owned then "positif" else nil,
				filter = "tenues",
			})
			local action = tenueAction(shown, tenue, running[tenue.fete] == true)
			fiches[tenue.id] = {
				title = T(tenue.id),
				subtitle = note,
				notes = { T(tenue.fete), T("fetes_tenue_apparence") },
				action = action,
			}
			if not owned and tenue.prix == nil then
				table.insert(fiches[tenue.id].notes :: { string }, T("fetes_comment_offerte"))
			end
		end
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
		filters = {
			{ id = "calendrier", label = T("fetes_filtre_calendrier") },
			{ id = "tenues", label = T("fetes_filtre_tenues") },
		},
		rows = rows,
		fiche = function(id: string)
			return fiches[id]
		end,
	}, view)
end

render = function()
	if PageManager.current() == FetesPage.id then
		PageManager.refresh()
	end
end

local function notice(payload: any)
	if payload.boutique then
		PageManager.open(FetesPage.id)
		view.filter = "tenues"
		return
	elseif payload.moment ~= nil then
		local genre = FetesVieData.fetes[payload.moment].moment.genre
		LootToast.announce(
			if payload.etat == "reussi"
				then T("fetes_moment_reussi", payload.ecus)
				else T(payload.moment) .. " : " .. T("fetes_moment_" .. genre)
		)
		return
	end
	if payload.arrivee ~= nil then
		LootToast.announce(T("fetes_arrivee", T(payload.arrivee)))
		return
	end
	for _, gain in payload.gains or {} do
		if gain.tenue then
			LootToast.announce(T("fetes_nouvelle_tenue", T(gain.tenue)))
		end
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
	FeteBulles.start()
	PageManager.onChange(function(id: string?)
		if id == FetesPage.id then
			state, failed, refus = nil, false, nil
			view = PageListeFiche.newView()
			task.spawn(fetch)
		end
	end)
	task.spawn(function()
		RemoteClient.listen("FetesAvis", notice)
	end)
end

return FetesPage
