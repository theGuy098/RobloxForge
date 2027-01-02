--!strict
-- Page de l'éveil (drapeau `eveil`) : les cinq épreuves, leur avancée, et la voie à choisir une fois réussie.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Data = require(Shared.data.EveilData)
local Logic = require(Shared.logic.Eveil)
local Strings = require(Shared.data.Strings)
local Textes = require(Shared.data.textes.Eveil)
local RemoteClient = require(script.Parent.Parent.Parent.controllers.RemoteClient)
local PageListeFiche = require(script.Parent.Parent.PageListeFiche)
local PageManager = require(script.Parent.Parent.PageManager)

local EveilPage = {}

EveilPage.id = "eveil"
EveilPage.titleKey = "eveil_titre"

local state: any = nil
local message = ""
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
			message = T("eveil_err_generique")
		else
			state = answer.vue or state
			local key = "eveil_err_" .. tostring(answer.reason)
			message = if answer.ok
				then ""
				else T(if Textes.fr[key] ~= nil then key else "eveil_err_generique")
		end
		if PageManager.current() == EveilPage.id then
			PageManager.refresh()
		end
	end)
end

local function trialOf(id: string): any
	for _, trial in Data.trials do
		if trial.id == id then
			return trial
		end
	end
	return nil
end

local function effect(id: string): string
	local voie = Logic.voie(id)
	return T("eveil_effet_" .. id, math.floor((voie.degats + voie.garde) * 100 + 0.5))
end

local function progressNotes(trial: any, entry: any): { string }
	return {
		T("eveil_armes_" .. trial.id),
		T("eveil_monstres", Data.monsterLevel, entry.kills, trial.kills),
		T("eveil_donjons", Data.dungeonLevel, entry.clears, trial.clears),
		T("eveil_comment"),
		effect("ardent"),
		effect("gardien"),
	}
end

local function spec(): PageListeFiche.Spec
	local rows: { PageListeFiche.Row } = {}
	local fiches: { [string]: () -> PageListeFiche.Fiche } = {}
	for _, entry in state.essais do
		local trial = trialOf(entry.id)
		local name = T("eveil_essai_" .. entry.id)
		local done = entry.kills >= trial.kills and entry.clears >= trial.clears
		if done and entry.voie == nil then
			-- Une ligne par voie : chacune a sa fiche et son bouton à maintenir.
			for _, voie in Data.voies do
				local id = entry.id .. ":" .. voie.id
				table.insert(rows, {
					id = id,
					title = T("eveil_ligne", name, T("eveil_" .. voie.id)),
					note = T("eveil_reussie"),
					tone = "positif",
					filter = "a_choisir",
				})
				fiches[id] = function()
					return {
						title = T("eveil_" .. voie.id),
						subtitle = name,
						notes = {
							effect(voie.id),
							T("eveil_definitif"),
							T("eveil_armes_" .. entry.id),
						},
						action = {
							caption = T("eveil_choisir"),
							hold = true,
							run = function()
								send("EveilChoisir", entry.id, voie.id)
							end,
						},
					}
				end
			end
		else
			table.insert(rows, {
				id = entry.id,
				title = name,
				note = if entry.voie
					then T("eveil_" .. entry.voie)
					else T(
						"eveil_en_cours",
						entry.kills,
						trial.kills,
						entry.clears,
						trial.clears
					),
				tone = if entry.voie then "positif" else nil,
				filter = if entry.voie then "eveillees" else "en_cours",
			})
			fiches[entry.id] = function()
				local notes = progressNotes(trial, entry)
				if entry.voie then
					notes = { effect(entry.voie), T("eveil_armes_" .. entry.id) }
				end
				return {
					title = name,
					subtitle = if entry.voie then T("eveil_" .. entry.voie) else nil,
					notes = notes,
				}
			end
		end
	end
	local low = state.level < Data.level
	return {
		help = if message ~= ""
			then message
			elseif low then T("eveil_niveau", state.level, Data.level)
			else T("eveil_aide"),
		money = "",
		empty = T("eveil_vide"),
		filters = {
			{ id = "en_cours", label = T("eveil_filtre_en_cours") },
			{ id = "a_choisir", label = T("eveil_filtre_a_choisir") },
			{ id = "eveillees", label = T("eveil_filtre_eveillees") },
		},
		rows = rows,
		fiche = function(id: string)
			local make = fiches[id]
			return if make then make() else nil
		end,
	}
end

function EveilPage.build(content: ScrollingFrame)
	content.ScrollingEnabled = true
	if state == nil then
		PageManager.stateCard(
			content,
			"loading",
			T("eveil_titre"),
			if message ~= "" then message else T("eveil_chargement"),
			1
		)
		if message == "" then
			send("EveilEtat")
		end
		return
	end
	PageListeFiche.build(content, spec(), view)
end

function EveilPage.start()
	if hooked then
		return
	end
	hooked = true
	PageManager.onChange(function(id: string?)
		if id == EveilPage.id then
			message = ""
			send("EveilEtat")
		end
	end)
	task.spawn(function()
		RemoteClient.listen("EveilAvis", function()
			pcall(function()
				StarterGui:SetCore("SendNotification", {
					Title = T("eveil_titre"),
					Text = T("eveil_avis"),
				})
			end)
		end)
	end)
end

return EveilPage
